# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SubViewport
## A jointed fighter: head, body, two arms, two legs, weapon and shield, drawn small
## and shown large as pixel art. It poses from a fighter's state and never changes it.
## Angles are degrees from straight down; positive = the way the fighter faces.
## Right arm = weapon arm, left arm = shield arm, as in fighter.gd.

const Shape := preload("res://scripts/shape.gd")
const Chains := preload("res://scripts/chains.gd")
const SIZE := Vector2i(260, 230)
const FEET := Vector2(130, 160)
const INK := Color("20141c")
const WRAP := Color("fff4e0")
const BLOOD := Color("c8323c")
const THIGH := 14.0
const SHIN := 15.0
const BODY := 23.0
const ARM := 12.0
const SPREAD := 8.0

## What each person looks like. The main colour is the fighter's own.
const LOOKS := {
	"suit": {"head": "visor", "skin": "d29a3c", "dark": "2a2834", "trim": "f0c058", "weapon": "", "suit": true, "wide": 8.6},
	"duelist": {"head": "mask", "skin": "c9d2dc", "dark": "3a3f52", "trim": "f0c040", "weapon": "sword", "cape": true, "wide": 8.0},
	"convict": {"head": "veil", "skin": "d8c4b4", "dark": "2c3436", "trim": "b8c4cc", "weapon": "", "chains": true, "wide": 8.0},
	"ronin": {"head": "mane", "skin": "e2b494", "dark": "2a2030", "trim": "e8dcc4", "weapon": "", "cape": true, "wide": 8.5},
	"monk": {"head": "knot", "skin": "c98a5e", "dark": "2c3050", "trim": "48e0c8", "weapon": "", "cape": true, "wide": 8.0},
}

## Standing at ease. Every other pose changes some of these.
const REST := {"lean": 4.0, "nod": 0.0, "ur": 14.0, "fr": 62.0, "ul": 26.0, "fl": 78.0, "tr": -14.0, "sr": -20.0, "tl": 20.0, "sl": 6.0,
	"wp": 148.0, "ox": 0.0, "oy": 0.0, "roll": 0.0, "pull": 0.0}

## Attack poses: [pulled back, struck out].
const BLOWS := {
	"slash": [{"lean": -10, "ur": 150, "fr": 200, "wp": 225, "ul": 40, "fl": 80}, {"lean": 18, "ur": 70, "fr": 62, "wp": 58, "tr": -38, "sr": -46, "tl": 34, "sl": 4}],
	"back": [{"lean": 12, "ur": -20, "fr": 40, "wp": 20}, {"lean": 8, "ur": 95, "fr": 110, "wp": 118, "tr": -30, "sr": -40, "tl": 30, "sl": 6}],
	"thrust": [{"lean": -8, "ur": -50, "fr": 60, "wp": 90, "tl": 34, "sl": 0}, {"lean": 24, "ur": 84, "fr": 88, "wp": 90, "tr": -48, "sr": -56, "tl": 48, "sl": 8}],
	"up": [{"lean": 14, "ur": -30, "fr": 0, "wp": 20, "tl": 44, "sl": -20, "tr": 10, "sr": -50}, {"lean": -8, "ur": 165, "fr": 175, "wp": 178, "tr": -16, "sr": -20, "tl": 14, "sl": 0}],
	"low": [{"lean": 16, "ur": -40, "fr": -10, "wp": -20, "tl": 62, "sl": -30, "tr": -10, "sr": -70}, {"lean": 34, "ur": 50, "fr": 66, "wp": 74, "tl": 72, "sl": -20, "tr": -30, "sr": -80}],
	"down": [{"lean": -6, "ur": 170, "fr": 200, "wp": 200, "tl": 50, "sl": -30, "tr": 20, "sr": -60}, {"lean": 22, "ur": 30, "fr": 8, "wp": 2, "tl": 30, "sl": -50, "tr": -20, "sr": -70}],
	"heavy": [{"lean": -22, "ur": 172, "fr": 236, "wp": 262, "ul": 160, "fl": 210, "tl": 40, "sl": 10, "tr": -20, "sr": -40}, {"lean": 32, "ur": 64, "fr": 50, "wp": 44, "ul": 60, "fl": 56, "tr": -56, "sr": -64, "tl": 50, "sl": 4}],
	"bash": [{"lean": -12, "ul": -40, "fl": 40, "ur": -10, "fr": 40}, {"lean": 24, "ul": 84, "fl": 92, "ur": -40, "fr": 10, "tr": -46, "sr": -54, "tl": 44, "sl": 6}],
	"palm": [{"lean": -10, "ul": -30, "fl": 60, "ur": -10, "fr": 40}, {"lean": 16, "ul": 86, "fl": 90, "ur": -30, "fr": 30, "tr": -36, "sr": -44, "tl": 34, "sl": 4}],
	"cast": [{"lean": -14, "ul": 150, "fl": 200, "ur": 20, "fr": 70}, {"lean": 14, "ul": 88, "fl": 92, "ur": -20, "fr": 40, "tr": -34, "sr": -42, "tl": 32, "sl": 4}],
	"call": [{"lean": 6, "ul": 40, "fl": 110, "ur": 40, "fr": 110}, {"lean": -12, "ul": 165, "fl": 172, "ur": 150, "fr": 165, "tr": -24, "sr": -30, "tl": 26, "sl": 4}],
	"shoot": [{"lean": -4, "ur": 88, "fr": 90, "wp": 90, "ul": 60, "fl": -60, "pull": 1.0, "tr": -28, "sr": -34, "tl": 28, "sl": 6}, {"lean": -8, "ur": 90, "fr": 92, "wp": 90, "ul": -50, "fl": -80, "tr": -28, "sr": -34, "tl": 28, "sl": 6}],
	"trap": [{"lean": 30, "ul": 40, "fl": 20, "tl": 66, "sl": -30, "tr": -4, "sr": -76}, {"lean": 40, "ul": 44, "fl": 40, "tl": 70, "sl": -30, "tr": -4, "sr": -80}],
	"kick": [{"lean": -8, "tr": 40, "sr": -50, "tl": 6, "sl": -8, "ur": -20, "fr": 40}, {"lean": -30, "tr": 88, "sr": 92, "tl": -8, "sl": -14, "ur": -40, "fr": 10, "ul": 10, "fl": 60}],
	"slide": [{"lean": -10, "tr": 50, "sr": -30}, {"lean": -50, "tr": 82, "sr": 86, "tl": 40, "sl": -60, "ur": -50, "fr": -20}],
	"flip": [{"lean": 14, "tr": -20, "sr": -60, "tl": 30, "sl": -40}, {"lean": -46, "tr": 150, "sr": 160, "tl": -10, "sl": -20, "ur": -50, "fr": -30}],
	"stomp": [{"lean": 0, "tr": 70, "sr": -40, "tl": 60, "sl": -50}, {"lean": 10, "tr": 8, "sr": 4, "tl": 50, "sl": -60, "ur": -70, "fr": -100, "ul": 80, "fl": 110}],
	"jab": [{"lean": -8, "ur": -40, "fr": 80, "ul": 50, "fl": 120}, {"lean": 20, "ur": 86, "fr": 90, "ul": 20, "fl": 120, "tr": -42, "sr": -50, "tl": 38, "sl": 4}],
	"fuse": [{"lean": -6, "ul": 70, "fl": 104, "ur": 62, "fr": 92, "tr": -30, "sr": -40, "tl": 34, "sl": 6}, {"lean": 26, "ul": 88, "fl": 90, "ur": 84, "fr": 90, "tr": -52, "sr": -60, "tl": 46, "sl": 4}],
	"whirl": [{"lean": 10, "ur": -70, "fr": -30, "ul": 80, "fl": 130, "tr": -20, "sr": -50, "tl": 40, "sl": -20}, {"lean": 4, "ur": 88, "fr": 94, "ul": -88, "fl": -94, "tr": -40, "sr": -50, "tl": 42, "sl": 0}],
	"cross": [{"lean": -16, "ur": 160, "fr": 205, "ul": 150, "fl": 200, "tr": -26, "sr": -34, "tl": 30, "sl": 8}, {"lean": 30, "ur": 58, "fr": 74, "ul": 72, "fl": 50, "tr": -52, "sr": -60, "tl": 50, "sl": 4}],
	"slip": [{"lean": 20, "tr": -20, "sr": -60, "tl": 50, "sl": -20}, {"lean": 52, "nod": 14, "ur": -70, "fr": -54, "ul": -50, "fl": -30, "tr": -64, "sr": -84, "tl": 64, "sl": -8}],
	"seal": [{"lean": -3, "nod": 6, "tr": -62, "sr": -4, "tl": 62, "sl": 4, "ur": 74, "fr": 172, "ul": -42, "fl": 58}, {"lean": -3, "nod": 6, "tr": -62, "sr": -4, "tl": 62, "sl": 4, "ur": 74, "fr": 172, "ul": -42, "fl": 58}],
	"volley": [{"lean": 10, "nod": 8, "ul": 40, "fl": 100, "ur": 30, "fr": 96, "tr": -34, "sr": -46, "tl": 40, "sl": 4}, {"lean": -8, "ul": 74, "fl": 96, "ur": 66, "fr": 92, "tr": -44, "sr": -52, "tl": 42, "sl": 8}],
	"ray": [{"lean": 16, "nod": 20, "ul": 30, "fl": 124, "ur": 24, "fr": 118, "tr": -40, "sr": -50, "tl": 44, "sl": 0}, {"lean": -8, "nod": -6, "ul": -52, "fl": -20, "ur": -64, "fr": -30, "tr": -50, "sr": -58, "tl": 50, "sl": 10}],
	"jet": [{"lean": 12, "tr": 40, "sr": -50, "tl": 60, "sl": -40, "ur": -10, "fr": 30, "ul": 20, "fl": 40}, {"lean": 8, "nod": -14, "tr": -8, "sr": -10, "tl": 8, "sl": -4, "ur": -34, "fr": -18, "ul": 30, "fl": 16}],
	"pound": [{"lean": -14, "ur": 170, "fr": 200, "ul": 150, "fl": 190, "tr": -10, "sr": -60, "tl": 50, "sl": -30}, {"lean": 46, "nod": -20, "ur": 24, "fr": 6, "ul": -50, "fl": -90, "tr": -20, "sr": -86, "tl": 84, "sl": 2}],
	"butt": [{"lean": -20}, {"lean": 50, "nod": 20}],
}
const ANIM := {
	"warrior": {"j1": "slash", "j2": "back", "j3": "bash", "jf": "thrust", "ju": "up", "jd": "low", "ja": "slash", "jad": "down", "k": "slash", "kf": "heavy", "ku": "up", "kd": "low", "throw": "palm", "super": "heavy"},
	"archer": {"j1": "thrust", "j2": "palm", "j3": "kick", "jf": "slide", "ju": "flip", "jd": "low_kick", "ja": "kick", "jad": "stomp", "k": "shoot", "kf": "shoot", "ku": "shoot", "kd": "trap", "throw": "palm", "super": "shoot"},
	"mage": {"j1": "thrust", "j2": "slash", "j3": "palm", "jf": "thrust", "ju": "call", "jd": "low", "ja": "palm", "jad": "stomp", "k": "cast", "kf": "cast", "ku": "call", "kd": "call", "throw": "palm", "super": "call"},
}

var look: Dictionary
var tint := Color.WHITE
var now := REST.duplicate()     ## the pose on screen, always easing towards the wanted one
var flip := 1.0                 ## 1 faces right, -1 left; in between the body really turns
var level := {"head": 0, "torso": 0, "arm_l": 0, "arm_r": 0, "leg_l": 0, "leg_r": 0}
var only := ""                  ## draw just this severed limb, or "top" / "bottom" of a body
var hold_at := Vector2(6, -40)  ## the carrying hand, seen from the feet
var hands := {"l": Vector2(6, -40), "r": Vector2(-6, -40)}  ## both hands, seen from the feet
var feet := {"l": Vector2(-6, 0), "r": Vector2(6, 0)}  ## both soles, seen from the feet
var jets := {"fl": 0.0, "fr": 0.0, "hl": 0.0, "hr": 0.0}  ## how hard each nozzle burns, soles and palms
var ways := {"fl": Vector2.DOWN, "fr": Vector2.DOWN, "hl": Vector2.DOWN, "hr": Vector2.DOWN}  ## where each one points
var core := 0.4                 ## the light in the chest
var pods := 0.0                 ## how far the hatches on shoulders and forearms stand open
var chain_out := false          ## the chains are busy: the view draws them
var tick_at := 0.0
var fingers := false            ## two fingers of the right hand held up together
var hide_shield := false
var bare := false               ## no weapon, no shield
var shine := 0.0                ## the weapon or fists glow at full power
var plated := false             ## wears the armour upgrade
var hands_full := false         ## busy with a bandage: the weapon is put away
var glow := Color.TRANSPARENT   ## magic in the off hand
var stage_y := false            ## feet stay on the floor
var step_phase := 0.0
var sway := 0.0                 ## cape and loose limbs lag behind the movement
var _c := Node2D.new()


func _init(p_look: String, p_tint: Color, p_only := "", gone := {}, p_bare := false) -> void:
	look = LOOKS[p_look]
	tint = p_tint
	only = p_only
	bare = p_bare
	for l in gone:
		level[l] = 3 if gone[l] else 0
	size = SIZE
	transparent_bg = true
	disable_3d = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_ONCE if only != "" else SubViewport.UPDATE_ALWAYS
	add_child(_c)
	_c.draw.connect(_paint)


## For menus: breathing on the spot.
func stand(clock: float, p_flip: float) -> void:
	flip = p_flip
	now = _rest()
	stage_y = true
	_breathe(now, clock, 0.0)
	_c.queue_redraw()


## The suit stands with its arms back, so the light in the chest shows.
func _rest() -> Dictionary:
	var p := REST.duplicate()
	if look.has("suit"):
		p.merge({"ur": -14.0, "fr": 24.0}, true)
	return p


func _breathe(p: Dictionary, clock: float, weak: float) -> void:
	var b := sin(clock * (0.06 + weak * 0.09))
	p.ul += b * 3.0
	p.ur += b * 2.0
	p.tr -= weak * 14.0 + b * 1.5
	p.sr -= weak * 10.0
	p.tl += weak * 16.0 + b * 1.5
	p.sl -= weak * 16.0
	p.lean += weak * 16.0 + b * (1.0 + weak * 3.0)
	p.nod += weak * 18.0


## Take the pose for this fighter's state. delta 0 = jump straight to it.
func follow(f, clock: float, delta: float, spin: float, kick: float) -> void:
	for l in level:
		level[l] = f.level(l)
	var p := _rest()
	var quick := 18.0
	var weak: float = f.frail()
	var going: float = f.vel.x * f.face
	var walking: bool = f.grounded and absf(f.vel.x) > 0.6
	var turn_speed := 11.0
	var loose := 1.0            ## how far a broken limb just hangs, 1 = fully
	hide_shield = (f.state == "block" and f.cfg.guard == "shield") or not f.item.is_empty()
	bare = f.bare()
	plated = f.armor > 0 and not f.me.get("untouched", false)
	shine = 0.35 + 0.15 * sin(clock * 0.12) if f.might == 2 else 0.0
	hands_full = f.state == "mend" and f.mender.kind == "bandage"
	glow = Color.TRANSPARENT
	fingers = f.state == "attack" and f.move.get("anim", "") == "seal" and f.st > 8 and f.st < f.move.windup + f.move.active
	stage_y = f.grounded
	tick_at = clock
	if look.has("suit"):
		_power(f, clock, 1.0 if delta == 0.0 else 1.0 - exp(-delta * 16.0))
	chain_out = not f.leash.is_empty() or f.state == "attack" and (f.move.has("chain") or f.move.has("steal"))
	step_phase += going * delta * 3.6
	sway = lerpf(sway, clampf(going * 7.0, -60, 60) + (clampf(-f.vel.y * 4.0, -30, 50) if not f.grounded else 0.0), 1.0 if delta == 0.0 else 1.0 - exp(-delta * 9.0))
	match f.state:
		"free", "squat":
			if f.downed() and f.grounded:
				_crawl(p, going)
			elif f.state == "squat":
				_bend(p, 1.0)
				quick = 34.0
			elif f.crouch:
				_bend(p, 1.25)
			elif walking and going < -0.5 and f.item.is_empty() and f.holds < 0:  # turning back: feet brace, hips lead
				p.merge({"lean": 24.0, "tr": -46.0, "sr": -58.0, "tl": 34.0, "sl": -8.0, "ur": -30.0, "fr": 30.0, "ul": 50.0, "fl": 100.0, "wp": 110.0}, true)
				quick = 30.0
			elif walking:
				_run(p, f)
				quick = 30.0
			elif not f.grounded:
				_air(p, f, clock)
				quick = 16.0
			elif f.aura > 0:
				_aura(p, clock)
			else:
				_breathe(p, clock, weak)
			if f.shove.length() > 1.0:
				_tugged(p, f, clock)
				quick = 22.0
			if f.loaded():
				_lift_arms(p, f)
		"lift":
			loose = 0.0
			quick = _lift(p, f)
		"hurl":
			loose = 0.0
			_hurl(p, f)
			quick = 24.0 if f.st < f.HURL_AT else 38.0
		"mend":
			loose = 0.3
			quick = 11.0
			_mend(p, f, clock)
		"held":
			p.merge({"lean": 0.0, "roll": 88.0, "ur": 60.0 + sin(clock * 0.6) * 60.0, "fr": 90.0 + sin(clock * 0.7) * 60.0, "ul": -40.0 + cos(clock * 0.55) * 60.0, "fl": cos(clock * 0.6) * 80.0, "tr": sin(clock * 0.5) * 40.0, "sr": sin(clock * 0.5) * 40.0 - 30.0, "tl": -sin(clock * 0.5) * 40.0, "sl": -sin(clock * 0.5) * 40.0 - 30.0}, true)
		"dash":
			p.merge({"lean": 44.0, "tr": -58.0, "sr": -80.0, "tl": 58.0, "sl": 0.0, "ur": -60.0, "fr": -40.0, "ul": 30.0, "fl": 90.0, "wp": -70.0}, true)
			quick = 34.0
		"roll":
			p.merge({"lean": 50.0, "nod": 40.0, "tr": 95.0, "sr": -50.0, "tl": 105.0, "sl": -40.0, "ur": 60.0, "fr": 120.0, "ul": 60.0, "fl": 120.0, "roll": f.st / float(f.t.global.roll_frames) * 360.0}, true)
			quick = 60.0
		"attack":
			loose = 0.0
			quick = 40.0
			turn_speed = 30.0
			_strike(p, f)
		"block":
			p.merge({"lean": -4.0 - kick * 14.0, "ul": 70.0, "fl": 92.0, "ur": -24.0, "fr": 30.0, "tr": -34.0, "sr": -44.0, "tl": 34.0, "sl": 0.0, "ox": -kick * 7.0}, true)
			if f.me.get("untouched", false):  # does not even brace: one open hand
				p.merge({"lean": -5.0, "nod": -5.0, "ul": 8.0, "fl": 14.0, "ur": 78.0, "fr": 98.0, "tr": -12.0, "sr": -16.0, "tl": 14.0, "sl": 4.0, "ox": 0.0}, true)
			if f.cfg.guard_needs == "weapon":
				p.merge({"ur": 74.0, "fr": 90.0}, true)
		"hitstun" when not f.grounded and f.vel.length() > 4.0:
			_flung(p, f, clock)
			quick = 26.0
		"hitstun":
			var far: float = clampf(f.vel.length() / 9.0, 0.3, 1.0)
			p.merge({"lean": -34.0 * far, "nod": -26.0 * far, "ur": 60.0 * far, "fr": 100.0 * far, "ul": 80.0 * far, "fl": 110.0 * far, "tr": 30.0 * far, "sr": 10.0, "tl": 50.0 * far, "sl": 14.0, "wp": 60.0}, true)
			if f.grounded and absf(f.vel.x) > 2.5:  # driven back along the floor, heels dug in
				p.merge({"lean": 30.0, "nod": 14.0, "tl": 58.0, "sl": 30.0, "tr": 34.0, "sr": 4.0, "ul": 96.0, "fl": 128.0, "ur": 84.0, "fr": 118.0}, true)
			p.ox = sin(clock * 2.0) * 2.5 if f.freeze > 0 else 0.0
			quick = 45.0
		"stumble":
			var w: float = sin(f.st * 0.55)
			p.merge({"lean": f.push * f.face * (24.0 + w * 16.0), "ur": 100.0 + w * 50.0, "fr": 130.0 + w * 40.0, "ul": -90.0 + w * 50.0, "fl": -120.0 + w * 40.0, "tr": -40.0 * w, "sr": -40.0 * w - 20.0, "tl": 40.0 * w, "sl": 40.0 * w - 20.0}, true)
			quick = 30.0
		"daze":
			var w: float = sin(clock * 0.14)
			p.merge({"lean": w * 14.0, "nod": 20.0 + w * 16.0, "ur": 4.0, "fr": 14.0, "ul": 4.0, "fl": 10.0, "wp": 20.0, "tr": -18.0, "sr": -34.0, "tl": 24.0, "sl": -10.0}, true)
		"ledge":
			var w: float = sin(clock * 0.07) * 5.0
			p.merge({"lean": 0.0, "ur": 168.0, "fr": 176.0, "ul": 164.0, "fl": 172.0, "tr": -8.0 + w, "sr": -22.0 + w, "tl": 10.0 + w, "sl": -10.0 + w, "wp": 10.0}, true)
		"climb":
			p.merge({"lean": 40.0, "ur": 60.0, "fr": 20.0, "ul": 60.0, "fl": 20.0, "tr": 80.0, "sr": -20.0, "tl": -20.0, "sl": -50.0}, true)
			quick = 34.0
	if f.taking > 0 and f.state in ["free", "squat"]:
		_take(p, f)
		quick = maxf(quick, 30.0)
	_hurt(p, clock, loose, f)
	p.roll += rad_to_deg(spin) * f.face
	var k := 1.0 if delta == 0.0 else 1.0 - exp(-delta * quick)
	for a in now:
		now[a] = p[a] if a == "roll" else lerpf(now[a], p[a], k)
	flip = float(f.face) if delta == 0.0 else move_toward(flip, f.face, delta * turn_speed)
	_c.queue_redraw()


## What the suit does with its light: jets when it flies, the core before a ray, hatches for the rockets.
func _power(f, clock: float, k: float) -> void:
	var m: Dictionary = f.move if f.state == "attack" else {}
	var act: bool = not m.is_empty() and f.st >= m.windup and f.st < m.windup + m.active
	var lift := 0.0
	if f.state == "dash":
		lift = 1.0
	elif m.has("steer"):
		lift = 1.7 if act else 0.3
	elif m.has("hover"):
		lift = 0.0 if f.grounded else 0.7
	elif not f.grounded and f.state in ["free", "squat", "attack"]:
		lift = 1.0 if f.vel.y < -1.0 else 0.45
	var palm := 0.6 if f.state == "dash" or m.has("steer") and act else 0.0
	for side in ["l", "r"]:
		jets["f" + side] = lerpf(jets["f" + side], lift, k) if not f.lost["leg_" + side] else 0.0
		jets["h" + side] = lerpf(jets["h" + side], palm, k) if not f.lost["arm_" + side] else 0.0
	var want: float = 0.35 + 0.4 * f.meter / 100.0
	if m.has("cone"):
		want = 1.0
	elif not m.is_empty() and (m.has("shot") or m.has("plunge")) or f.state == "mend":
		want = 0.85 + 0.15 * sin(clock * 0.4)
	core = lerpf(core, want, k)
	pods = lerpf(pods, 1.0 if m.get("shot", {}).get("kind", "") in ["rocket", "pulse"] else 0.0, k)


# ---- poses ----------------------------------------------------------------
func _bend(p: Dictionary, k: float) -> void:
	p.merge({"lean": 18.0 * k, "tr": 20.0 * k, "sr": -58.0 * k, "tl": 62.0 * k, "sl": -20.0 * k, "ur": -20.0, "fr": 40.0}, true)


func _run(p: Dictionary, f) -> void:
	var s := sin(step_phase)
	var c := cos(step_phase)
	p.merge({"lean": 14.0, "tr": s * 44.0, "sr": s * 44.0 - 12.0 - maxf(0.0, c) * 58.0, "tl": -s * 44.0, "sl": -s * 44.0 - 12.0 - maxf(0.0, -c) * 58.0,
		"ur": -s * 32.0, "fr": -s * 26.0 + 56.0, "ul": s * 28.0 + 10.0, "fl": s * 24.0 + 70.0, "wp": 128.0 - s * 10.0, "oy": -absf(c) * 3.0}, true)
	for side in ["l", "r"]:
		match f.level("leg_" + side):
			2:  # the bad leg drags stiff behind, the body dips onto it
				p["t" + side] = -20.0 + p["t" + side] * 0.25
				p["s" + side] = p["t" + side] - 8.0
				p.lean = 20.0 + s * 12.0
			3:  # hops on the other one
				p.oy = -absf(sin(step_phase * 0.8)) * 11.0
				p.lean = 14.0 + s * 9.0


## Drawn or pushed by an orb: the body goes with it, the feet slide after, the arms claw the other way.
func _tugged(p: Dictionary, f, clock: float) -> void:
	var way: float = signf(f.shove.x) * f.face
	var k: float = clampf(f.shove.length() / 5.0, 0.3, 1.0)
	var w := sin(clock * 0.8) * 14.0
	var goal := {"lean": 36.0 * way, "nod": -14.0 * way, "ur": -78.0 * way + w, "fr": -104.0 * way - w, "ul": -60.0 * way - w, "fl": -92.0 * way + w,
		"tr": -44.0 * way, "sr": -52.0 * way, "tl": -14.0 * way, "sl": -30.0 * way}
	if not f.grounded:
		goal.merge({"roll": 0.0, "tr": -60.0 * way + w, "sr": -74.0 * way - w}, true)
	_mix(p, goal, k)


## In the air one pose flows into the next with the speed: stretched on the way up, gathered at the top,
## spread out like wings on the way down. The body leans into the flight; a second jump turns a somersault.
func _air(p: Dictionary, f, clock: float) -> void:
	const RISE := {"lean": 9.0, "nod": -12.0, "tr": -30.0, "sr": -48.0, "tl": 16.0, "sl": -34.0, "ur": -32.0, "fr": -18.0, "ul": -46.0, "fl": -34.0, "wp": 150.0}
	const TOP := {"lean": 13.0, "nod": 4.0, "tr": 18.0, "sr": -62.0, "tl": 60.0, "sl": -28.0, "ur": 48.0, "fr": 92.0, "ul": -52.0, "fl": -20.0, "wp": 156.0}
	const DROP := {"lean": 5.0, "nod": 14.0, "tr": -26.0, "sr": -44.0, "tl": 34.0, "sl": 2.0, "ur": 104.0, "fr": 128.0, "ul": -100.0, "fl": -122.0, "wp": 164.0}
	var u: float = f.vel.y / 8.0
	p.merge(TOP, true)
	_mix(p, RISE if u < 0.0 else DROP, smoothstep(0.0, 1.0, absf(u)))
	var along: float = clampf(f.vel.x * f.face / 5.0, -1.0, 1.0)
	var beat := sin(clock * 0.16)
	p.lean += along * 17.0
	p.tr -= along * 13.0 - beat * 6.0
	p.sr -= along * 17.0 - beat * 8.0
	p.tl -= along * 8.0 + beat * 6.0
	p.sl -= along * 14.0 + beat * 8.0
	p.ur += beat * 6.0
	p.ul -= beat * 6.0
	if f.flip_t > 0:
		var turn: float = 1.0 - f.flip_t / 22.0
		_mix(p, {"lean": 30.0, "nod": 34.0, "tr": 96.0, "sr": -48.0, "tl": 106.0, "sl": -38.0, "ur": 62.0, "fr": 118.0, "ul": 58.0, "fl": 112.0}, sin(turn * PI))
		p.roll = 360.0 * smoothstep(0.0, 1.0, turn)


## Knocked through the air: chest first, arms and legs dragged along behind and flapping.
func _flung(p: Dictionary, f, clock: float) -> void:
	var k: float = clampf(f.vel.length() / 10.0, 0.4, 1.0)
	var way: float = signf(f.vel.x) * f.face if absf(f.vel.x) > 0.5 else -1.0
	var w := sin(clock * 0.5) * 16.0
	var v := cos(clock * 0.43) * 16.0
	_mix(p, {"lean": 38.0 * way, "nod": 20.0 * way, "ur": -96.0 * way + w, "fr": -112.0 * way + v, "ul": -70.0 * way - v, "fl": -92.0 * way - w,
		"tr": -46.0 * way + v, "sr": -66.0 * way + w, "tl": -14.0 * way - w, "sl": -40.0 * way - v, "wp": -90.0 * way}, k)


## Both legs useless: flat on the belly, pulled along by the arms.
func _crawl(p: Dictionary, going: float) -> void:
	var s := sin(step_phase * 2.4) if absf(going) > 0.2 else 0.0
	p.merge({"lean": 74.0, "nod": -52.0, "tr": -84.0, "sr": -88.0, "tl": -76.0, "sl": -84.0, "ur": 50.0 + s * 40.0, "fr": 80.0 + s * 20.0, "ul": 50.0 - s * 40.0, "fl": 80.0 - s * 20.0, "wp": 92.0}, true)


func _lift_arms(p: Dictionary, f) -> void:
	if f.holds >= 0:
		p.merge({"ur": 156.0, "fr": 176.0, "ul": 164.0, "fl": 184.0, "wp": 250.0}, true)
	else:
		p.merge({"ul": 16.0, "fl": 104.0} if f.able("off") else {"ur": 16.0, "fr": 104.0}, true)


## Kneel and reach for the thing itself, take hold, then drive up with the legs. Returns how fast to move.
func _lift(p: Dictionary, f) -> float:
	const KNEEL := {"lean": 58.0, "nod": -18.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ur": 34.0, "fr": 62.0, "wp": 100.0}
	if f.st <= f.LIFT_GRAB + 3 or not f.loaded():
		p.merge(KNEEL, true)
		var far: float = (f.lift_at.x - f.pos.x) * f.face - 20.0
		var reach := rad_to_deg(atan2(far, maxf(6.0, f.lift_at.y - f.pos.y + 24.0)))
		var side := "l" if f.able("off") else "r"
		p["u" + side] = reach + 10.0
		p["f" + side] = reach - 4.0
		if f.holds >= 0 or f.item.is_empty() and f.able("both"):
			p.merge({"ur": reach + 2.0, "fr": reach - 12.0}, true)
		if f.st > f.LIFT_GRAB + 3:  # nothing there: get up again
			_mix(p, REST, smoothstep(f.LIFT_GRAB + 3, f.LIFT_DONE - 6, f.st))
		return 36.0
	if f.holds >= 0 and f.st < f.LIFT_GRAB + 10:  # the weight on the thighs
		p.merge({"lean": -6.0, "nod": 8.0, "tl": 64.0, "sl": -22.0, "tr": 26.0, "sr": -56.0, "ur": 62.0, "fr": 112.0, "ul": 70.0, "fl": 118.0, "wp": 200.0}, true)
		return 32.0
	_lift_arms(p, f)
	return 28.0


## One hand goes out to a light, whatever the legs are doing, and brings it to the chest.
func _take(p: Dictionary, f) -> void:
	var side := "r" if bare and f.able("weapon") or not f.able("off") else "l"  # the near one, unless it holds a weapon
	var to: Vector2 = f.light_at - f.pos - Vector2(0, -50)
	var home: float = clampf(1.0 - (f.taking - 9) / float(f.t.lights.fly), 0.0, 1.0)  # 1 = it has arrived
	var on := rad_to_deg(atan2(to.x * f.face, to.y))
	var k := smoothstep(0.0, 9.0, f.taking)
	_mix(p, {"u" + side: lerpf(on, 30.0, home * home), "f" + side: lerpf(on, 128.0, home * home), "nod": clampf((90.0 - on) * 0.2, -16.0, 16.0), "lean": p.lean + 8.0 * (1.0 - home)}, k)


## Wind up with the whole body, step in, follow through.
func _hurl(p: Dictionary, f) -> void:
	var side := "l" if f.able("off") else "r"
	if f.st < f.HURL_AT:
		var u := smoothstep(0.0, 1.0, f.st / float(f.HURL_AT))
		_lift_arms(p, f)
		if f.holds >= 0:
			_mix(p, {"lean": -26.0, "ur": 186.0, "fr": 206.0, "ul": 190.0, "fl": 212.0, "tr": -30.0, "sr": -62.0, "tl": 40.0, "sl": 14.0}, u)
		else:
			_mix(p, {"lean": -24.0, "u" + side: -70.0, "f" + side: -130.0, "tr": -26.0, "sr": -58.0, "tl": 46.0, "sl": 20.0}, u)
		return
	var hit := {"lean": 42.0, "tr": -50.0, "sr": -66.0, "tl": 54.0, "sl": 2.0, "u" + side: 78.0, "f" + side: 66.0}
	if f.able("both") and f.item.is_empty() and f.aim.y > -0.9:
		hit.merge({"ur": 84.0, "fr": 70.0, "ul": 80.0, "fl": 68.0}, true)
	_mix(p, hit, 1.0 - smoothstep(0.45, 1.0, (f.st - f.HURL_AT) / 16.0))


## Hanging a hand above the floor, chin up, arms loose and open, cape on the wind of it.
func _aura(p: Dictionary, clock: float) -> void:
	var b := sin(clock * 0.07)
	p.merge({"lean": -9.0, "nod": -20.0 + b * 3.0, "ur": 42.0 + b * 5.0, "fr": 74.0 + b * 6.0, "ul": -40.0 - b * 5.0, "fl": -58.0 - b * 6.0,
		"tr": -10.0, "sr": -34.0, "tl": 16.0, "sl": -4.0, "oy": -13.0 - b * 4.0}, true)
	sway = 62.0 + sin(clock * 0.4) * 16.0


## Healing: a mage gathers light, an archer winds a bandage, a knight rests on one knee.
func _mend(p: Dictionary, f, clock: float) -> void:
	var b := sin(clock * 0.09)
	match f.mender.kind:
		"aura": _aura(p, clock)
		"focus":
			p.merge({"lean": -2.0, "nod": -10.0 + b * 4.0, "ul": 58.0 + b * 8.0, "fl": 138.0 + b * 10.0, "ur": 46.0 + b * 8.0, "fr": 120.0 + b * 10.0, "wp": 178.0, "tr": -14.0, "sr": -24.0, "tl": 18.0, "sl": 4.0, "oy": -5.0 - b * 3.0}, true)
			glow = Color(Color("7af0a0"), 0.75 + b * 0.25)
		"bandage":  # one hand holds, the other goes round and round
			var w := sin(clock * 0.3)
			var v := cos(clock * 0.3)
			p.merge({"lean": 26.0, "nod": 24.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ul": 40.0, "fl": 96.0, "ur": 34.0 + w * 16.0, "fr": 92.0 + v * 30.0}, true)
		"core":  # folds up round the core
			p.merge({"lean": 20.0, "nod": 24.0 + b * 3.0, "ul": 34.0, "fl": 128.0 + b * 4.0, "ur": 26.0, "fr": 116.0 + b * 4.0, "tr": -30.0, "sr": -62.0, "tl": 54.0, "sl": -10.0}, true)
		"brace":
			p.merge({"lean": 22.0 + b * 5.0, "nod": 26.0 + b * 6.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ul": 44.0, "fl": 62.0, "ur": 82.0 + b * 3.0, "fr": 162.0 + b * 3.0, "wp": 4.0}, true)


func _strike(p: Dictionary, f) -> void:
	var m: Dictionary = f.move
	var kind: String = "kick" if f.move_id == "kick" else m.get("anim", ANIM[m.cls].get(m.get("from", f.move_id), "slash"))
	if kind == "low_kick":
		kind = "slide"
	if f.move_id == "kick" and not f.able("legs"):
		kind = "butt"
	if kind == "cast" and f.lost.arm_l:  # the other hand does it
		kind = "slash"
	if m.has("from"):
		glow = Color(Chains.SOUL[1], 0.9)
	elif m.cls == "mage" and f.able("off") and not f.me.has("own"):
		var pal := Color("ffc83c")
		glow = Color(pal, clampf(f.st / float(m.windup), 0.2, 1.0)) if f.st < m.windup + m.active else Color.TRANSPARENT
	var pair: Array = BLOWS[kind]
	if f.st < m.windup:
		_mix(p, pair[0], ease(f.st / float(m.windup), 0.45))
	elif f.st < m.windup + m.active:
		_mix(p, pair[1], 1.0)
	else:
		_mix(p, pair[1], 1.0 - smoothstep(0.35, 1.0, (f.st - m.windup - m.active) / float(m.recover)))
	if m.get("both", false) and not (m.has("whirl") or m.has("steer") or m.has("plunge")) and f.st >= m.windup:
		p.roll = 0.0
		p.lean = -10.0 + 40.0 * (f.st % 6) / 6.0
	if not f.grounded and not kind in ["kick", "slide", "flip", "stomp", "seal", "slip", "jet"]:
		p.merge({"tr": -30.0, "sr": -62.0, "tl": 46.0, "sl": -26.0}, true)


func _mix(p: Dictionary, to: Dictionary, k: float) -> void:
	for a in to:
		p[a] = lerpf(p[a], float(to[a]), k)


## Broken limbs hang and swing; the bone is no longer straight.
func _hurt(p: Dictionary, clock: float, loose: float, f) -> void:
	var swing: float = sin(clock * 0.13) * 7.0 - clampf(f.vel.x * f.face * 5.0, -34, 34)
	for side in ["l", "r"]:
		if level["arm_" + side] == 2:
			var k := loose if f.state != "held" else 0.0
			p["u" + side] = lerpf(p["u" + side], swing - 4.0, k)
			p["f" + side] = lerpf(p["f" + side] - 26.0, swing - 34.0, k)
			if side == "r":
				p.wp = lerpf(p.wp, swing + 6.0, k)
		if level["leg_" + side] == 2 and not f.state in ["roll", "held", "lift", "mend"]:
			p["s" + side] += 52.0  # bent the wrong way at the knee
	if level.leg_l == 3 and level.leg_r < 2 and f.grounded:
		p.merge({"tr": minf(p.tr, 6.0) if f.state != "attack" else p.tr}, true)


# ---- drawing ----------------------------------------------------------------
## A bone's direction. The turn shortens it sideways, so the body really rotates.
func _dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a) * flip, cos(a))


func _bone(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	if look.has("suit") and a.distance_to(b) > 1.0:  # a plate with an edge, and a dark joint above it
		var n := (b - a).normalized().orthogonal() * w
		_fill([a - n * 0.36, a.lerp(b, 0.3) - n * 0.72, b - n * 0.55, b + n * 0.55, a.lerp(b, 0.3) + n * 0.72, a + n * 0.36], c)
		_c.draw_line(a.lerp(b, 0.3) - n * 0.4, b - n * 0.3, c.lightened(0.3), 1.6)
		_c.draw_circle(a, w * 0.5 + 1.0, INK)
		_c.draw_circle(a, w * 0.5 - 1.0, Color(look.dark).lightened(0.12))
		return
	_c.draw_line(a, b, INK, w + 4.0)
	_c.draw_circle(a, w / 2.0 + 2.0, INK)
	_c.draw_circle(b, w / 2.0 + 2.0, INK)
	_c.draw_line(a, b, c, w)
	_c.draw_circle(a, w / 2.0, c)
	_c.draw_circle(b, w / 2.0, c)


func _fill(pts: Array, c: Color, line := 2.0) -> void:
	var v := PackedVector2Array(pts)
	Shape.fill(_c, v, c, line * 2.0)


## Weapon side is nearer the viewer when facing right, and stays readable both ways.
func _side(s: float) -> float:
	return s * SPREAD * sqrt(maxf(0.0, 1.0 - flip * flip)) + s * 2.0 * flip


func _paint() -> void:
	if only != "":
		_severed()
		return
	var hip_at := _hip_height()
	var root := FEET + Vector2(now.ox * flip, now.oy - hip_at)
	_c.draw_set_transform_matrix(_spun())
	var up := Vector2(sin(deg_to_rad(now.lean)) * flip, -cos(deg_to_rad(now.lean)))
	var neck: Vector2 = root + up * BODY
	if look.get("cape", false):
		_cape(neck, root)
	_leg("l", root + Vector2(_side(-0.7), 0), true)
	if not look.get("shield", false):
		_arm("l", neck + Vector2(_side(-1.0), 3), true)
	_leg("r", root + Vector2(_side(0.7), 0), false)
	_torso(root, neck, up)
	_head(neck, up)
	if look.get("shield", false):
		_arm("l", neck + Vector2(_side(-1.0), 3), true)
	_arm("r", neck + Vector2(_side(1.0), 3), false)
	if look.has("suit"):
		_heart(root + up * 14 + Vector2(flip * 6.5, 0))
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Feet on the floor: the hips sit as high as the lower foot (or a lying body) allows.
func _hip_height() -> float:
	if not stage_y:
		return THIGH + SHIN
	var best := 7.0
	for s in ["l", "r"]:
		var lv: int = level["leg_" + s]
		if lv < 3:
			best = maxf(best, cos(deg_to_rad(now["t" + s])) * THIGH + cos(deg_to_rad(now["s" + s])) * SHIN)
		else:
			best = maxf(best, cos(deg_to_rad(now["t" + s])) * THIGH * 0.6)
	return best + 2.0


func _leg(s: String, hip: Vector2, far: bool) -> void:
	var lv: int = level["leg_" + s]
	var cloth := _cloth(false).darkened(0.25 if far else 0.0)
	var shin := _cloth(true).darkened(0.25 if far else 0.0)
	var knee: Vector2 = hip + _dir(now["t" + s]) * THIGH
	if lv == 3:
		var cut: Vector2 = hip + _dir(now["t" + s]) * THIGH * 0.55
		_bone(hip, cut, 7.0, cloth)
		_stump(cut)
		return
	var foot: Vector2 = knee + _dir(now["s" + s]) * SHIN
	_bone(hip, knee, 7.0, cloth)
	_bone(knee, foot, 6.0, shin)
	feet[s] = _spun() * (foot + Vector2(0, 3)) - FEET
	ways["f" + s] = _spun().basis_xform(_dir(now["s" + s])).normalized()
	_fill([foot + Vector2(-4, -3), foot + Vector2(3 + 5 * flip, -2), foot + Vector2(3 + 6 * flip, 3), foot + Vector2(-4, 3)] if flip >= 0 else [foot + Vector2(4, -3), foot + Vector2(4, 3), foot + Vector2(-3 + 6 * flip, 3), foot + Vector2(-3 + 5 * flip, -2)], Color(look.dark).darkened(0.4))
	_wound(knee, foot, lv)


## The light in the chest, over the arms so it always shows.
func _heart(at: Vector2) -> void:
	_c.draw_circle(at, 7.0 + core * 5.0, Color(0.3, 0.75, 1.0, core * 0.4))
	_c.draw_circle(at, 5.6, INK)
	_c.draw_circle(at, 4.2, Color("4aa8ff").lerp(Color("c8f4ff"), core))
	_c.draw_circle(at, 1.2 + core * 2.0, Color.WHITE)


func _cloth(lower: bool) -> Color:
	if look.has("suit"):
		return tint if lower else Color(look.skin).darkened(0.08)
	return Color(look.dark).lightened(0.12 if lower else 0.0)


## The suit's own parts on an arm: shoulder plate, hatches, the light in the palm.
func _fittings(s: String, shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color) -> void:
	var out := signf(flip) if absf(flip) > 0.1 else 1.0
	_fill([shoulder + Vector2(-6, 1), shoulder + Vector2(-5, -5), shoulder + Vector2(1, -7), shoulder + Vector2(6, -4), shoulder + Vector2(6, 2)], sleeve, 1.8)
	_c.draw_line(shoulder + Vector2(-4, 0), shoulder + Vector2(5, 0), Color(look.trim), 1.6)
	if pods > 0.05:
		var up := shoulder + Vector2(-3 * out, -7)
		var lid := up + Vector2(-9 * out, -10) * pods
		_fill([up + Vector2(-5, 0), up + Vector2(5, 0), up + Vector2(5, -8 * pods), up + Vector2(-5, -8 * pods)], Color(look.dark), 1.8)
		for i in 2:
			_c.draw_circle(up + Vector2(-2.4 + i * 4.8, -5.0 * pods), 1.9, Color("ff6a48"))
		_c.draw_line(up + Vector2(-5 * out, 0), lid, INK, 5.0)
		_c.draw_line(up + Vector2(-5 * out, 0), lid, sleeve, 2.6)
		var n := (hand - elbow).orthogonal().normalized() * 6.0 * pods
		_c.draw_line(elbow.lerp(hand, 0.25), elbow.lerp(hand, 0.6) - n, INK, 4.5)
		_c.draw_line(elbow.lerp(hand, 0.25), elbow.lerp(hand, 0.6) - n, Color(look.trim), 2.2)
	_c.draw_circle(hand, 3.6, INK)
	_c.draw_circle(hand, 2.4, Color("8fe4ff").lerp(Color.WHITE, jets["h" + s]))


func _arm(s: String, shoulder: Vector2, far: bool) -> void:
	var lv: int = level["arm_" + s]
	var sleeve := tint.darkened(0.3 if far else 0.05)
	if lv == 3:
		var cut: Vector2 = shoulder + _dir(now["u" + s]) * 4.0
		_bone(shoulder, cut, 6.0, sleeve)
		_stump(cut)
		return
	var elbow: Vector2 = shoulder + _dir(now["u" + s]) * ARM
	var hand: Vector2 = elbow + _dir(now["f" + s]) * ARM
	if shine > 0.0 and bare and not look.has("suit"):
		_c.draw_circle(hand, 9.0, Color(Chains.SOUL[1] if look.has("chains") else Color("ff4050") if s == "r" else Color("4080ff"), shine))
	if s == "r" and not hands_full and not bare:
		_weapon(hand, now.wp)
	_bone(shoulder, elbow, 6.0, sleeve)
	_bone(elbow, hand, 5.0, Color(look.skin).darkened(0.2 if far else 0.0))
	hands[s] = _spun() * hand - FEET
	ways["h" + s] = _spun().basis_xform(_dir(now["f" + s])).normalized()
	if look.has("suit"):
		_fittings(s, shoulder, elbow, hand, sleeve)
	if look.has("chains"):  # an iron cuff, and what is left of the chain
		var cuff: Vector2 = elbow.lerp(hand, 0.72)
		var n := (hand - elbow).orthogonal().normalized() * 4.5
		_c.draw_line(cuff - n * 1.4, cuff + n * 1.4, INK, 7.0)
		_c.draw_line(cuff - n, cuff + n, Color(look.trim), 4.0)
		if not chain_out:
			var p := hand
			for i in 5:
				var q := p + Vector2(-sway * 0.045 * flip * (i + 1) * 0.5 + sin(tick_at * 0.09 + i * 0.7) * 0.9, 5.2)
				q.y = minf(q.y, FEET.y + 1.0) if stage_y else q.y
				_c.draw_line(p, q, INK, 6.0)
				_c.draw_line(p, q, Color(look.trim).darkened(0.25 * (i % 2)), 3.4 if i % 2 == 0 else 2.0)
				p = q
	_wound(elbow, hand, lv)
	if s == "r" and fingers:
		_two_fingers(hand)
	if s == "l" and look.get("shield", false) and not hide_shield and not bare:
		_shield(hand)
	if s == ("r" if level.arm_l == 3 else "l"):
		hold_at = hand - FEET
	if glow.a > 0.0 and s == ("r" if level.arm_l == 3 else "l"):
		_c.draw_circle(hand, 8.0 * glow.a, Color(glow, 0.5))
		_c.draw_circle(hand, 5.0 * glow.a, Color.WHITE)


## First and middle finger straight up and pressed together, crossing at the tips; the rest folded.
func _two_fingers(hand: Vector2) -> void:
	var skin := Color(look.skin)
	var up := hand + Vector2(0, -3)
	for pass_no in 2:
		for i in 2:
			var from := up + Vector2((i * 3.4 - 1.7) * flip, 0)
			var to := up + Vector2((1.3 - i * 2.2) * flip, -12.0 + i)
			_c.draw_line(from, to + Vector2(0, -1.5 if pass_no == 0 else 0.0), INK if pass_no == 0 else skin.lightened(0.18 - i * 0.12), 5.5 if pass_no == 0 else 2.6)
	_c.draw_circle(hand, 5.0, INK)
	_c.draw_circle(hand, 3.6, skin)
	for i in 2:
		_c.draw_line(hand + Vector2(-1.5 * flip, 0.2 + i * 1.8), hand + Vector2(3.0 * flip, 0.2 + i * 1.8), INK, 0.8)


func _wound(a: Vector2, b: Vector2, lv: int) -> void:
	if lv == 1:
		_c.draw_line(a.lerp(b, 0.3) + Vector2(-2, -1), a.lerp(b, 0.5) + Vector2(2, 1), BLOOD, 2.0)
	elif lv == 2:  # the break: swollen joint, splint and bandage
		var n := (b - a).orthogonal().normalized()
		_c.draw_circle(a, 5.5, INK)
		_c.draw_circle(a, 4.0, BLOOD)
		_c.draw_line(a.lerp(b, 0.1) + n * 4, b + n * 4, INK, 4.0)
		_c.draw_line(a.lerp(b, 0.1) + n * 4, b + n * 4, Color("c08048"), 2.0)
		for u in [0.35, 0.7]:
			_c.draw_line(a.lerp(b, u) - n * 4, a.lerp(b, u) + n * 5, WRAP, 3.0)


func _stump(p: Vector2) -> void:
	_c.draw_circle(p, 6.5, INK)
	_c.draw_circle(p, 5.0, WRAP)
	_c.draw_circle(p, 2.5, BLOOD)


func _torso(root: Vector2, neck: Vector2, up: Vector2) -> void:
	var n := Vector2(1, 0) if absf(up.y) > 0.5 else Vector2(0, 1)
	var w: float = look.wide * lerpf(1.15, 0.9, absf(flip))
	var chest: Vector2 = neck + up * 1.0
	if look.get("robe", false):
		var low: Vector2 = root - up * 13.0
		_fill([chest - n * w, chest + n * w, root + n * w * 0.8, low + n * (w + 4) - Vector2(sway * 0.08 * flip, 0), low - n * (w + 4) - Vector2(sway * 0.12 * flip, 0), root - n * w * 0.8], tint)
		_c.draw_line(low - n * (w + 2), low + n * (w + 2), Color(look.trim), 2.0)
	else:
		_fill([chest - n * w, chest + n * w, root + n * w * 0.7, root - up * 4 + n * w * 0.8, root - up * 4 - n * w * 0.8, root - n * w * 0.7], tint)
	_c.draw_line(chest + n * (w - 2) * signf(flip + 0.01) * -1.0, root - n * (w * 0.6) * signf(flip + 0.01), tint.darkened(0.25), 3.0)
	_c.draw_line(root - n * w * 0.7, root + n * w * 0.7, Color(look.trim), 3.0)
	if look.wide > 9.0:  # shoulder plates
		for s in [-1, 1]:
			_c.draw_circle(chest + n * w * s - up * 2, 6.0, INK)
			_c.draw_circle(chest + n * w * s - up * 2, 4.0, Color(look.trim))
	if plated:  # the armour light: a breastplate and shoulders
		var teal := Color("60f0d0")
		_fill([chest - n * (w - 1), chest + n * (w - 1), root + up * 9 + n * w * 0.5, root + up * 5, root + up * 9 - n * w * 0.5], teal.darkened(0.35), 1.5)
		_c.draw_line(chest - n * (w - 3) - up * 2, chest + n * (w - 3) - up * 2, teal, 2.0)
	if look.has("suit"):
		_fill([root - n * w * 0.6 + up * 9, root + n * w * 0.6 + up * 9, root + n * w * 0.55 + up * 2, root - n * w * 0.55 + up * 2], Color(look.skin), 1.2)
		_c.draw_line(root - n * w * 0.5 + up * 5.5, root + n * w * 0.5 + up * 5.5, Color(look.dark), 1.2)
	if level.torso >= 1:
		_c.draw_line(root + up * 14 - n * 4, root + up * 9 + n * 4, BLOOD, 2.0)
	if level.torso == 2:
		for u in [0.3, 0.55, 0.8]:
			_c.draw_line(root + up * BODY * u - n * w * 0.85, root + up * (BODY * u + 3) + n * w * 0.85, WRAP, 3.0)


func _head(neck: Vector2, up: Vector2) -> void:
	if level.head == 3:
		_stump(neck + up * 2)
		return
	var tilt := deg_to_rad(now.lean * 0.45 + now.nod) * flip
	var at: Vector2 = neck + up * 3 + Vector2(sin(tilt), -cos(tilt)) * 9.0
	var put := func(x: float, y: float) -> Vector2: return at + Vector2(x * flip, y).rotated(tilt)
	var flat := func(x: float, y: float) -> Vector2: return at + Vector2(x, y).rotated(tilt)
	var skin := Color(look.skin)
	var trim := Color(look.trim)
	_c.draw_circle(at, 11.0, INK)
	_c.draw_circle(at, 9.0, skin)
	match look.head:
		"visor":  # a closed helmet: one long slit, a ridge over the crown, a bronze jaw
			_fill([put.call(-10, 5), put.call(-10, -5), put.call(-5, -12), put.call(4, -12), put.call(10, -6), put.call(10, 2), put.call(5, 10), put.call(-5, 10)], tint)
			_fill([put.call(-1, 2), put.call(10, 2), put.call(9, 6), put.call(5, 10), put.call(0, 9)], skin, 1.2)
			_fill([put.call(-11, -3), put.call(-8, -14), put.call(4, -14), put.call(9, -9), put.call(-3, -9)], tint.darkened(0.22), 1.2)
			_c.draw_line(put.call(-9, -10), put.call(5, -13), trim, 2.2)
			_c.draw_line(put.call(-5, 0), put.call(-5, 7), tint.darkened(0.4), 1.6)
			_c.draw_line(put.call(-1, -2), put.call(10, -2), INK, 5.5)
			_c.draw_line(put.call(1, -2), put.call(9.5, -2), Color("9cecff"), 2.8)
			_c.draw_line(put.call(5, -2), put.call(9, -2), Color.WHITE, 1.4)
		"mask":
			_fill([flat.call(-9, -5), flat.call(-9, -13), flat.call(-4, -8), flat.call(0, -15), flat.call(4, -8), flat.call(9, -13), flat.call(9, -5)], trim)
			_c.draw_line(put.call(2, 0), put.call(8, -1), INK, 3.0)
			_c.draw_rect(Rect2(put.call(5, -1) - Vector2(1, 1), Vector2(2, 2)), Color("ff5040"))
			_c.draw_line(put.call(3, 5), put.call(8, 5), INK, 1.5)
		"knot":  # shaved sides, a knot of dark hair, a band across the brow
			_fill([flat.call(-9, -3), flat.call(-7, -10), flat.call(0, -12), flat.call(7, -10), flat.call(9, -3)], Color("33202c"), 1.5)
			_c.draw_circle(put.call(-4, -15), 6.0, INK)
			_c.draw_circle(put.call(-4, -15), 4.0, Color("33202c"))
			_c.draw_line(flat.call(-9, -5), flat.call(9, -5), trim, 3.0)
			_c.draw_line(put.call(-9, -5), put.call(-17, -1 + sway * 0.05), trim, 2.5)
			_eyes(put)
		"mane":  # ash hair standing up like a fire, a bone jaw, one broken horn
			_fill([put.call(-6, 5), put.call(-13, 1), put.call(-11, -4), put.call(-18, -8), put.call(-10, -10), put.call(-13, -19), put.call(-4, -14), put.call(0, -23), put.call(4, -13), put.call(11, -16), put.call(9, -6), put.call(4, -8), put.call(-2, -4)], Color("d9d6e0"), 1.5)
			_fill([put.call(1, 3), put.call(9, 2), put.call(8, 9), put.call(2, 11)], Color(look.trim), 1.5)
			for i in 3:
				_c.draw_line(put.call(3.0 + i * 2, 4), put.call(3.0 + i * 2, 8), INK, 1.0)
			_fill([put.call(5, -9), put.call(9, -8), put.call(12, -15)], Color(look.trim), 1.5)
			_c.draw_line(put.call(2, -2), put.call(8, -1), INK, 4.0)
			_c.draw_rect(Rect2(put.call(6, -1) - Vector2(1.5, 1), Vector2(3, 2)), Color("ff4040"))
		"veil":  # long pale hair, a strip of cloth over the eyes with one light behind it, an iron collar
			var blow := maxf(0.0, sway) * 0.16
			_fill([put.call(3, -12), put.call(-6, -13), put.call(-12, -6), put.call(-13 - blow, 6), put.call(-17 - blow, 19 - blow), put.call(-9 - blow * 0.6, 15), put.call(-6, 21 - blow), put.call(-3, 9), put.call(-3, -3), put.call(6, -6), put.call(10, -3), put.call(9, -9)], Color("e4ecea"), 1.5)
			_c.draw_line(put.call(-8, -2), put.call(9, -1), INK, 6.0)
			_c.draw_line(put.call(-8, -2), put.call(9, -1), Color(look.dark).lightened(0.12), 3.6)
			_c.draw_line(put.call(-9, -2), put.call(-17 - blow, 2 + sin(tick_at * 0.1) * 2.0), Color(look.dark).lightened(0.12), 2.5)
			_c.draw_circle(put.call(5, -1), 1.8, Chains.SOUL[1])
			_c.draw_line(flat.call(-6, 9), flat.call(6, 9), INK, 6.0)
			_c.draw_line(flat.call(-5, 9), flat.call(5, 9), trim, 3.2)
	if level.head == 1:
		_c.draw_line(put.call(3, -7), put.call(7, -3), BLOOD, 2.0)
	elif level.head == 2:
		_c.draw_line(flat.call(-9, -5), flat.call(9, -7), WRAP, 5.0)
		_c.draw_circle(put.call(5, -6), 2.5, BLOOD)
		_c.draw_line(put.call(6, -3), put.call(6, 5), BLOOD, 2.0)


func _eyes(put: Callable) -> void:
	_c.draw_line(put.call(2, -2), put.call(2, 1), INK, 2.0)
	_c.draw_line(put.call(7, -2), put.call(7, 1), INK, 2.0)


func _cape(neck: Vector2, root: Vector2) -> void:
	var back := -signf(flip) if flip != 0.0 else -1.0
	var drift := 8.0 + maxf(0.0, sway) * 0.42
	var low := root + Vector2(back * drift, 18.0 - maxf(0.0, sway) * 0.3)
	_fill([neck + Vector2(-5, 0), neck + Vector2(5, 0), root + Vector2(4, 4), low + Vector2(5, 2), low + Vector2(back * 7, -3), neck.lerp(low, 0.45) + Vector2(back * 5, 0)], tint.darkened(0.35))


func _at(from: Vector2, d: Vector2, along: float, off := 0.0) -> Vector2:
	return from + d * along + d.orthogonal() * off


func _weapon(hand: Vector2, deg: float) -> void:
	var d := _dir(deg)
	if d.length() < 0.2:
		d = Vector2(0, -1)
	var metal := Color("dff4f0")
	if shine > 0.0:
		_c.draw_line(_at(hand, d, -16), _at(hand, d, 44), Color(1.0, 0.8, 0.25, shine), 16.0)
	match look.weapon:
		"sword":
			_fill([_at(hand, d, 4, -3), _at(hand, d, 36, -3), _at(hand, d, 43), _at(hand, d, 36, 3), _at(hand, d, 4, 3)], metal)
			_c.draw_line(_at(hand, d, 6, 1.5), _at(hand, d, 37, 1.5), Color("8cc0c4"), 2.0)
			_c.draw_line(_at(hand, d, 4, -8), _at(hand, d, 4, 8), INK, 6.0)
			_c.draw_line(_at(hand, d, 4, -7), _at(hand, d, 4, 7), Color(look.trim), 3.0)
			_c.draw_line(_at(hand, d, -7), _at(hand, d, 2), INK, 5.0)
		"staff":
			_c.draw_line(_at(hand, d, -26), _at(hand, d, 32), INK, 6.0)
			_c.draw_line(_at(hand, d, -25), _at(hand, d, 32), Color("a87048"), 3.0)
			_c.draw_circle(_at(hand, d, 36), 8.0, INK)
			_c.draw_circle(_at(hand, d, 36), 6.0, Color("ff7a3c"))
			_c.draw_circle(_at(hand, d, 35), 2.5, Color("fff0a0"))
		"bow":
			var way := 1.0 if flip >= 0 else -1.0
			var arc := PackedVector2Array()
			var turn: Vector2 = Vector2(way, 0) if now.pull > 0.05 or deg < 100.0 and deg > 80.0 else d.rotated(way * PI / 2.0)
			for i in 9:
				var a := lerpf(-1.25, 1.25, i / 8.0)
				arc.append(hand + turn * (cos(a) * 14 - 11) + turn.orthogonal() * sin(a) * 25)
			var nock: Vector2 = hand - turn * (6.0 + now.pull * 14.0)
			_c.draw_polyline(PackedVector2Array([arc[0], nock, arc[8]]), Color("fff4e0"), 1.0)
			_c.draw_polyline(arc, INK, 7.0)
			_c.draw_polyline(arc, Color("c87838"), 3.0)
			if now.pull > 0.3:
				_c.draw_line(nock, hand + turn * 14, INK, 3.0)


func _shield(at: Vector2) -> void:
	var w := 11.0 * lerpf(1.0, 0.75, absf(flip))
	var rim := [Vector2(-w, -14), Vector2(0, -17), Vector2(w, -14), Vector2(w, 3), Vector2(0, 17), Vector2(-w, 3)]
	_fill(rim.map(func(p): return at + p), Color(look.trim))
	_fill(rim.map(func(p): return at + p * 0.65), tint.lightened(0.2), 0.0)
	_c.draw_circle(at, 3.0, Color(look.trim))


func _spun() -> Transform2D:
	if absf(now.roll) <= 0.5:
		return Transform2D.IDENTITY
	var mid := FEET + Vector2(0, -36)
	return Transform2D(0, mid) * Transform2D(deg_to_rad(now.roll) * signf(flip), Vector2.ZERO) * Transform2D(0, -mid)


## A limb by itself, lying flat around FEET, with what it was holding.
func _severed() -> void:
	flip = 1.0
	var a := FEET + Vector2(-13, -4)
	var b := FEET + Vector2(0, -6)
	var c := FEET + Vector2(13, -4)
	match only:
		"head":
			now.lean = 0.0
			now.nod = 78.0
			_stump(FEET + Vector2(-9, -9))
			_head(FEET + Vector2(-9, -9), Vector2.ZERO)
			return
		"top":
			now.merge({"lean": 82.0, "nod": 10.0, "ul": 60.0, "fl": 84.0, "ur": 100.0, "fr": 84.0, "wp": 88.0}, true)
			var root := FEET + Vector2(-20, -8)
			var up := Vector2(sin(deg_to_rad(82.0)), -cos(deg_to_rad(82.0)))
			_stump(root)
			_arm("l", root + up * BODY, true)
			_torso(root, root + up * BODY, up)
			_head(root + up * BODY, up)
			_arm("r", root + up * BODY, false)
			return
		"body":  # whole, but for the head
			now.merge({"lean": 84.0, "ul": 60.0, "fl": 84.0, "ur": 104.0, "fr": 84.0, "wp": 88.0, "tl": -86.0, "sl": -88.0, "tr": -80.0, "sr": -90.0}, true)
			var mid := FEET + Vector2(2, -8)
			var way := Vector2(sin(deg_to_rad(84.0)), -cos(deg_to_rad(84.0)))
			_leg("l", mid, true)
			_leg("r", mid, false)
			_arm("l", mid + way * BODY, true)
			_torso(mid, mid + way * BODY, way)
			_head(mid + way * BODY, way)
			_arm("r", mid + way * BODY, false)
			return
		"bottom":
			now.merge({"tl": 78.0, "sl": 86.0, "tr": 88.0, "sr": 92.0}, true)
			var hip := FEET + Vector2(-14, -7)
			_leg("l", hip, true)
			_leg("r", hip, false)
			_bone(hip, hip + Vector2(-3, 0), 9.0, tint)
			_stump(hip + Vector2(-6, 0))
			return
	if only.begins_with("leg"):
		_bone(a, b, 7.0, _cloth(false))
		_bone(b, c, 6.0, _cloth(true))
		_fill([c + Vector2(-2, -9), c + Vector2(4, -9), c + Vector2(4, 3), c + Vector2(-2, 3)], Color(look.dark).darkened(0.4))
	else:
		if bare:
			pass
		elif only == "arm_r":
			_weapon(c, 84.0)
		elif look.get("shield", false):
			_shield(c + Vector2(4, -10))
		_bone(a, b, 6.0, tint)
		_bone(b, c, 5.0, Color(look.skin))
	_stump(a)
