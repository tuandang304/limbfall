# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Every sound of the fight. Reads the world and its events, never changes them.
## The sounds are made by assets/make_sounds.py.

const FILES := ["step", "jump", "land", "dash", "blink", "ledge", "swing", "swing_big", "hit_light", "hit", "hit_big", "block", "parry", "guard_break",
	"bone", "sever", "slam", "stumble", "lift", "hurl", "arrow", "fireball", "beam", "pillar", "trap", "blue", "red", "fuse", "purple", "cut", "cross",
	"boom", "boom_big", "clash", "shell", "backfire", "call", "bite", "beast_hurt", "beast_gone", "power", "armor", "surge", "regrow", "deny", "full",
	"free", "go", "fall", "gore", "win", "lose", "ui_move", "ui_ok", "sky_open", "shrine_open", "sear", "space_close",
	"chain", "steal",
	"sea", "sky_hum", "shrine_hum", "fire", "charge", "heal"]
const LOOPS := {"sea": -21.0, "sky_hum": -13.0, "shrine_hum": -10.0, "fire": -5.0, "charge": -9.0, "heal": -14.0}
const VOICES := 20

## event -> [sound, decibels]. Those that need a closer look are in _hear().
const PLAIN := {"take": ["full", -15], "jump": ["jump", -13], "land": ["land", -11], "dash": ["dash", -9], "blink": ["blink", -8], "ledge": ["ledge", -9],
	"split": ["cross", 0], "web": ["cut", -4], "bolt": ["clash", -6], "renew": ["regrow", -12], "blade": ["swing_big", -5],
	"chipped": ["block", -9], "wreck": ["slam", 0], "scrap_gone": ["guard_break", -6], "remains_gone": ["gore", -8], "art": ["hit_big", -5], "art_pull": ["blue", -8],
	"kindle": ["fuse", -10], "mute": ["guard_break", -7], "wall": ["block", -4], "phantom": ["call", -8], "gather": ["fuse", -6], "phantom_lost": ["beast_gone", -2], "blade_drawn": ["power", -9], "frenzy": ["power", -5], "reel": ["chain", -5],
	"recall": ["red", -8], "pulse": ["boom_big", -4], "pincer": ["blink", -10],
	"intercept": ["shell", -8], "fold": ["blink", -6], "anchor": ["blue", -11],
	"block": ["block", -7], "parry": ["parry", -4], "break": ["guard_break", -3], "slam": ["slam", -3], "stumble": ["stumble", -8], "topple": ["stumble", -5],
	"lift": ["lift", -7], "hurl": ["hurl", -5], "escape": ["free", -7], "slip": ["stumble", -6], "pinned": ["trap", -5], "clash": ["clash", -3],
	"shell": ["shell", -6], "backfire": ["backfire", -2], "fuse": ["fuse", -6], "surge": ["surge", -4], "regrow": ["regrow", -6],
	"beast": ["call", -6], "beast_hit": ["beast_hurt", -8], "beast_gone": ["beast_gone", -8], "beast_slam": ["slam", -8], "adapt": ["parry", -11], "crown": ["power", -5], "immune": ["shell", -9], "hug": ["lift", -5], "steal": ["steal", -4], "borrow": ["steal", -3], "drain": ["regrow", -8], "sever": ["sever", -3], "sear": ["sear", -10], "realm_end": ["space_close", -9], "shatter": ["guard_break", 1],
	"raise": ["call", -9], "swap": ["blink", -5], "crash": ["slam", -3], "night": ["shrine_open", -2], "mark": ["fuse", -3], "verdict": ["boom_big", 0], "dawn": ["space_close", -7], "crit": ["cross", -5], "beast_guard": ["block", -6], "umbra": ["pillar", -9]}
const SHOTS := {"arrow": ["arrow", -7], "power": ["arrow", -3], "fireball": ["fireball", -7], "comet": ["fireball", -4], "beam": ["beam", -6], "pillar": ["pillar", -5], "sun": ["pillar", -2],
	"trap": ["trap", -8], "wave": ["swing_big", -5], "blue": ["blue", -5], "red": ["red", -4], "purple": ["purple", -3], "cut": ["cut", -7], "cross": ["cross", -5], "siphon": ["chain", -5], "snare": ["chain", -3], "xchain": ["chain", -3]}

var played := {}           ## how often each sound was started; tests read it
var _files := {}           ## loaded at the start, so nothing stutters later
var _voices: Array = []
var _loops := {}
var _last := {}            ## the frame each sound last began
var _rung := {}            ## fighters whose present move has been heard
var _full := {}
var _walked := {}
var _clock := 0
var _rng := RandomNumberGenerator.new()
var _bus := -1


func _ready() -> void:
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, "Fight")
	var hall := AudioEffectReverb.new()  # only inside a realm
	hall.wet = 0.32
	hall.room_size = 0.85
	var wall := AudioEffectLowPassFilter.new()  # only while paused
	wall.cutoff_hz = 500
	for e in [hall, wall]:
		AudioServer.add_bus_effect(_bus, e)
	_effects(false, false)
	for f in FILES:
		_files[f] = load("res://assets/sfx/%s.wav" % f)
	for i in VOICES:
		_voices.append(_voice())
	for l in LOOPS:
		var s: AudioStreamWAV = _files[l].duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		_loops[l] = _voice()
		_loops[l].stream = s
		_loops[l].volume_db = -60.0


func _exit_tree() -> void:
	for v in _voices + _loops.values():
		v.stop()
		v.stream = null


func _voice() -> AudioStreamPlayer2D:
	var v := AudioStreamPlayer2D.new()
	v.bus = "Fight"
	v.attenuation = 0.0001  # left and right only; the fight is always near
	v.max_distance = 100000.0
	v.position = Vector2(640, 360)
	add_child(v)
	return v


func _effects(hall: bool, wall: bool) -> void:
	AudioServer.set_bus_effect_enabled(_bus, 0, hall)
	AudioServer.set_bus_effect_enabled(_bus, 1, wall)


## 0..1 for everything the game plays.
func loudness(u: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(u, 0.0001)))
	AudioServer.set_bus_mute(0, u <= 0.0)


## at = a place on the 1280x720 screen. The same sound twice within 3 frames is one sound.
func play(what: String, db := 0.0, at := Vector2(640, 360), pitch := 1.0) -> void:
	if _clock - _last.get(what, -9) < 3:
		return
	_last[what] = _clock
	played[what] = played.get(what, 0) + 1
	var use: AudioStreamPlayer2D = _voices[0]
	for v in _voices:  # a silent voice, else the one that has played longest
		if not v.playing:
			use = v
			break
	_voices.erase(use)
	_voices.append(use)
	use.stream = _files[what]
	use.position = at.clamp(Vector2(60, 0), Vector2(1220, 720))
	use.volume_db = db
	use.pitch_scale = pitch * _rng.randf_range(0.94, 1.06)
	use.play()


func ui(what: String) -> void:
	_last.erase(what)
	play(what, -12.0)


func reset() -> void:
	_rung.clear()
	_full.clear()
	_walked.clear()


## Once per frame in every screen: what hums, and what the walls do to it.
func hum(world, screen: String) -> void:
	_clock += 1
	var want := {"sea": 1.0}
	var inside: bool = world != null and screen != "select" and not world.realms.is_empty()
	_effects(inside, screen == "pause")
	if inside:
		for r in world.realms:
			want["shrine_hum" if r.r.get("style", "") == "shrine" else "sky_hum"] = 1.0
		want.sea = 0.0
	if screen == "fight":
		for f in world.fighters:
			if f.state == "mend" and f.st > 10:
				want.heal = 1.0
			if f.state == "attack" and f.move.has("cone"):
				want["charge" if f.st < f.move.windup else "fire" if f.st < f.move.windup + f.move.active else "sea"] = 1.0
			elif f.state == "attack" and f.move.has("overload") and f.st >= f.move.windup - 2:
				want.charge = 1.0
	for l in _loops:
		var v: AudioStreamPlayer2D = _loops[l]
		var goal: float = LOOPS[l] if want.get(l, 0.0) > 0.0 else -60.0
		v.volume_db = move_toward(v.volume_db, goal, 6.0 if l != "sea" else 1.5)
		if goal > -60.0 and not v.playing:
			v.play()
		elif v.volume_db <= -59.0 and v.playing:
			v.stop()


## Once per game frame, before the picture takes the events.
func tick(world, to: Transform2D) -> void:
	if world.frame == 60:
		play("go", -7.0)
	for e in world.events:
		_hear(e, world, to * e.get("pos", Vector2(0, -60)))
	for b in world.beasts:
		if b.act == "leap" and b.st == 1 or b.act == "claw" and b.st in [8, 20]:
			play("bite", -9.0, to * b.pos)
	for f in world.fighters:
		var here: Vector2 = to * f.pos
		if f.state == "attack" and not _rung.get(f.id, true) and f.st >= f.move.windup + int(f.move.has("overload")):
			_rung[f.id] = true
			_strike(f, here)
		if f.grounded and f.state == "free" and absf(f.vel.x) > 1.0:
			_walked[f.id] = _walked.get(f.id, 0.0) + absf(f.vel.x)
			if _walked[f.id] > 62.0:
				_walked[f.id] = 0.0
				play("step", -20.0, here)
		if f.meter >= f.toll("super") and not _full.get(f.id, false):
			play("full", -10.0, here)
		_full[f.id] = f.meter >= f.toll("super")


## A move lets go: the sound of what leaves the hand, or of the air it cuts.
func _strike(f, here: Vector2) -> void:
	var m: Dictionary = f.move
	if m.has("force_color"):
		play(m.force_color, -7.0, here, 1.2)
	if m.has("cone"):  # the string goes
		play("arrow", -2.0, here, 0.6)
		play("boom", 0.0, here, 0.7)
		return
	if m.has("realm") or m.has("beasts") or m.has("muster") or m.has("swap") or m.has("rule") or m.has("night"):
		return
	if m.has("shot") and SHOTS.has(m.shot.get("kind", "")):
		play(SHOTS[m.shot.kind][0], SHOTS[m.shot.kind][1], here)
	elif m.has("chain"):
		play("chain", -8.0, here, 1.2 if m.dmg < 8 else 0.9)
	else:
		var big: bool = m.dmg >= 10
		play("swing_big" if big else "swing", -9.0 if big else -12.0, here, 1.15 if f.bare() else 1.0)


func _hear(e: Dictionary, world, at: Vector2) -> void:
	match e.kind:
		"move":
			_rung[e.id] = false
		"hit":
			var hard: float = e.speed + e.dmg * 0.25
			play("hit_light" if hard < 5.0 else "hit" if hard < 10.5 else "hit_big", clampf(-10.0 + hard * 0.5, -9.0, -2.0), at)
		"wound":
			if e.level == 2:
				play("bone", -3.0, at)
		"upgrade": play("power" if e.what == "might" else "armor", -5.0, at)
		"boom": play("boom_big" if e.purple else "boom", 0.0 if e.purple else -4.0, at)
		"realm": play("shrine_open" if e.style == "shrine" else "sky_open", -1.0)
		"force": play("red" if e.push else "blue", -7.0, at)
		"gash": play("cross" if e.last else "cut", -4.0 if e.last else -9.0, at, 1.2)
		"cooling", "locked", "starved", "unpaid":
			if e.id == 0:
				play("deny", -14.0, at)
		"ko": play({"fall": "fall", "halves": "cut"}.get(e.how, "gore"), -1.0, at)
		"over": play("win" if e.id == 0 else "lose", -5.0)
	if e.kind == "fuse":
		_rung[e.id] = false
	if PLAIN.has(e.kind):
		play(PLAIN[e.kind][0], PLAIN[e.kind][1], at)
