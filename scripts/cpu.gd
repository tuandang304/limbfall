# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## The computer rival. It only sees the opponent as they were `react` frames ago.

var me: int
var cls := "warrior"
var d: Dictionary          ## its difficulty row in tuning.json
var rng := RandomNumberGenerator.new()
var seen: Array = []
var wait := 40
var called := 0      ## how many of its own beasts are out
var world_nights := 0      ## great nights already running
var queue: Array = []      ## presses still to make: {at, press, x, up, down}
var clock := 0
var guard := 0
var holding := 0           ## frames L stays down
var hauled := 0            ## frames it has carried someone
var judged := ""           ## the attack it already decided about
var drift := 0
var last_jump := 0
var smart := false        ## plays the next exchange well; rolled once per exchange
var broken_at := 70.0
var saving := false        ## keeps the bar for the super; rolled each time some of it is spent
var bar := 0.0
var route := []      ## remaining moves in a main-role combo
var strung := 0            ## the blow of its string it has already answered
var closing := false      ## walking in instead of shooting


func _init(p_me: int, row: Dictionary, p_seed: int) -> void:
	me = p_me
	d = row
	rng.seed = p_seed


## The small moves on L share the bar with the super: without this no rival would ever fill it.
func _afford(f, m: String) -> bool:
	return f.ready(m) and not (saving and f.toll(m) > 0.0)


static func blank() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "block": false, "jump_held": true, "j": false, "k": false, "k_held": false, "l": false, "l_held": false, "jump": false, "dash": false, "grab": false}


func think(world) -> Dictionary:
	clock += 1
	var out := blank()
	var f = world.fighters[me]
	cls = f.cls
	broken_at = world.t.wounds.broken_at
	var foe = null
	for o in world.fighters:
		if o.id != me and o.state != "dead" and (foe == null or o.pos.distance_to(f.pos) < foe.pos.distance_to(f.pos)):
			foe = o
	if f.meter < bar:
		saving = rng.randf() < 0.5
	bar = f.meter
	if foe == null or f.gone():
		return out
	seen.append({"pos": foe.pos, "state": foe.state, "move": foe.move_id, "face": foe.face, "air": not foe.grounded, "damage": foe.damage, "bound": foe.rooted > 0 or foe.slowed > 0, "wounds": foe.wounds.duplicate(), "lost": foe.lost.duplicate()})
	if seen.size() > int(d.react):
		seen.pop_front()
	var s: Dictionary = seen[0]
	var gap: Vector2 = s.pos - f.pos
	var side := 1 if gap.x >= 0 else -1
	var edge: float = world.t.stage.half_width
	wait -= 1
	holding = maxi(0, holding - 1)
	out.l_held = holding > 0

	if f.state == "daze" and f.meter >= f.toll("super") and world.may_answer(f):  # answer a space with their own
		out.l = rng.randf() < 0.02 + d.smart * 0.1
		return out
	if f.state == "held":  # wriggle: better rivals press faster
		queue.clear()
		out.j = rng.randf() < 0.04 + d.smart * 0.07
		return out
	if f.loaded():
		_haul(f, side, edge, out)
		return out
	hauled = 0
	if f.state == "ledge":
		queue.clear()
		if f.st > 8 + int(d.react) / 2:
			out.jump = true
			out.x = -signi(int(f.pos.x))
		return out
	if absf(f.pos.x) > edge - 4 and not f.grounded or f.pos.y > 8:
		_recover(f, out, edge)
		return out

	if f.focused() and f.grounded and smart and queue.is_empty():
		var red: Dictionary = world.red_carry(f)
		if not red.is_empty() and not red.has("loop") and red.age >= 14 and absf(red.pos.x) < edge - 110:
			out.l = true
			out.x = red.face
			return out
		for shot in world.shots:
			if shot.owner == me and shot.has("loop"):
				if shot.has("caught") and world.pulse_ready(f, shot):
					out.j = true
				return out  # hold position for the return
	if f.state == "free" and not f.downed() and queue.is_empty() and _fetch(world, f, foe, out):
		return out
	var room: bool = absf(gap.x) > 210 or foe.state == "burst"  # time to patch up?
	if f.state == "mend":
		out.down = absf(foe.pos.x - f.pos.x) > 120 or foe.state == "burst"
		out.block = out.down
		return out
	if f.mender.has("whole") and f.state == "free" and f.lost.values().has(true) and f.can_mend() and f.wounds.head < 60.0 and rng.randf() < 0.05 + d.smart * 0.15:
		queue.clear()  # a limb back at once: worth it anywhere
		out.down = true
		out.block = true
		return out
	if room and f.state == "free" and f.can_mend() and _bad(f) and rng.randf() < 0.01 + d.smart * 0.05:
		queue.clear()
		out.down = true
		out.block = true
		return out
	if foe.state == "burst":
		return out

	if not f.melee_link(world) or not f.loan.is_empty():
		strung = 0
	elif world.fighters[f.flow_foe].strung != strung:
		strung = world.fighters[f.flow_foe].strung
		_string(f, side)

	if not queue.is_empty():
		var q: Dictionary = queue[0]
		if clock >= q.at:
			queue.pop_front()
			out[q.press] = true
			if q.has("also"):
				out[q.also] = true
		out.x = q.x
		out.up = q.up
		out.down = q.down
		return out

	if _defend(world, f, s, gap, side, out):
		return out
	if s.state == "dead" or absf(s.pos.x) > edge + 30 or s.pos.y > 20:
		# the foe is off the stage: hold the edge and shoot at them
		var hold := signf(s.pos.x) * (edge - 70)
		out.x = signi(int((hold - f.pos.x) / 20.0))
		if wait <= 0 and absf(hold - f.pos.x) < 30:
			if rng.randf() < d.smart * 0.4 and f.ready("k") and not f.me.has("kiln"):
				_press("k", 0, false, false, 1)
				f.face = side
			_rest()
		return out

	if f.state == "free" and f.grounded and f.able("arm") and not f.downed():
		var got: Dictionary = world.in_reach(f)
		if got.has("foe") and rng.randf() < 0.1 + d.smart * 0.4 or got.has("item") and absf(gap.x) > 160 and not f.wielding() and rng.randf() < (0.12 if got.item.has("scrap") else 0.02):
			out.grab = true
			return out
	called = world.beasts.filter(func(b): return b.owner == me).size()
	world_nights = world.nights.size()
	for b in world.beasts:  # something of theirs in the way: beat it down
		var off: float = b.pos.x - f.pos.x
		if b.owner != me and wait <= 0 and f.state == "free" and f.grounded and absf(off) < 72.0 and absf(b.pos.y - f.pos.y) < 40.0 and absf(off) < absf(gap.x) and rng.randf() < (0.06 if b.kind == "phantom" else 0.3 + d.smart * 0.5):  # the Phantom outlasts them: its master is the target
			var way := "jf"  # Maho learns what it is hit with: use what it knows least
			for m in ["jd", "ju"]:
				if b.seen.get(m, 0) < b.seen.get(way, 0):
					way = m
			_press("j", 1 if off >= 0.0 else -1, way == "ju", way == "jd")
			_rest()
			return out
	if foe.held_by < 0 and world.apart(f, foe):  # a black wall between them: break it
		out.x = side
		if wait <= 0 and f.state == "free" and world.at_wall(f):
			_press("j", side, false, false)
			_rest()
		return out
	if wait <= 0 and f.state == "free" and _attack(world, f, s, gap, side):
		_rest()
		return out

	# spacing: each class likes its own distance
	var spacing: String = f.me.main if f.me.main == "warrior" else f.cls
	var like: float = {"warrior": 46.0, "archer": 130.0, "mage": 150.0}[spacing]
	if closing or s.damage > 110 or foe.bad_leg() or not f.can_use("k"):
		like = 44.0
	elif not f.ready("k"):  # nothing to shoot yet: come closer
		like -= 50.0 if spacing != "warrior" else 0.0
	elif f.me.main != "warrior" and f.me.has("own") and (f.cfg.moves.has("kp") or f.cfg.moves.super.has("steal")) and not f.me.has("arsenal"):  # fists first, orbs in between
		like = 70.0 if f.cfg.moves.super.has("steal") else 95.0
	if clock % 40 == 0:
		drift = rng.randi_range(-1, 1)
	var dist := absf(gap.x)
	if dist > like + 22:
		out.x = side
	elif dist < like - 26 and absf(f.pos.x + -side * 30) < edge - 40:
		out.x = -side
	elif f.grounded and rng.randf() < 0.3:
		out.x = drift if absf(f.pos.x + drift * 40) < edge - 30 else 0
	if out.x != 0 and absf(f.pos.x + out.x * 22) > edge - 6 and f.pos.y > -40:
		out.x = 0
	if gap.y < -60 and dist < 130 and (f.can_use("ju") or s.pos.y < -90 and not s.air) and clock - last_jump > 34 and f.state == "free" \
			and (not s.air or rng.randf() < 0.12):  # two rivals leaping at each other in step never meet
		out.jump = true
		last_jump = clock
	elif f.plat[1] < 0.0 and f.grounded and gap.y > 50 and clock - last_jump > 20:
		out.down = true
		out.jump = true
		last_jump = clock
	elif dist > 230 and f.grounded and not f.bad_leg() and rng.randf() < 0.04:
		out.dash = true
		out.x = side
	return out


func _rest() -> void:
	wait = int(d.cooldown * rng.randf_range(0.55, 1.35))
	smart = rng.randf() < d.smart
	closing = rng.randf() > {"warrior": 0.18, "archer": 0.5, "mage": 0.5}[cls]


## Follow the same routes shown on pause. Confirm each hit before the next input.
func _string(f, side: int) -> void:
	queue.clear()
	var links: Dictionary = f.role_links.get(f.move_id, {})
	if strung == 1:
		route = []
		var options: Array = f.combo_routes().filter(func(r): return r[0] == f.move_id)
		if not options.is_empty() and rng.randf() < d.combo:
			route = options[rng.randi() % options.size()].slice(1)
	if not route.is_empty():
		var follow: String = route.pop_front()
		var button = links.find_key(follow)
		if button != null and f.ready(follow):
			_link(button, side, 2)
			return
		route = []
	if rng.randf() > d.combo:
		return
	var keys: Array = links.keys().filter(func(k): return not k.begins_with("k") or f.ready(links[k]))
	if "k" in keys and not f.ready("kd") and not f.role_links.get("k", {}).has("j"):
		keys.erase("k")
	if keys.is_empty():
		return
	var key: String = keys[rng.randi() % keys.size()]
	_link(key, side, rng.randi_range(2, 7))


func _link(key: String, side: int, delay: int) -> void:
	_press("k" if key.begins_with("k") else "j", side if key in ["side", "kf"] else 0, key in ["up", "ku"], key in ["down", "kd"], delay)


func _press(btn: String, x: int, up: bool, down: bool, delay := 1) -> void:
	queue.append({"at": clock + delay, "press": btn, "x": x, "up": up, "down": down})


func _recover(f, out: Dictionary, edge: float) -> void:
	queue.clear()
	out.x = -signi(int(f.pos.x))
	if f.state != "free" or f.vel.y < 0.5:
		return
	var below: bool = f.pos.y > -30
	if below and f.air_jumps > 0 and clock - last_jump > 12:
		out.jump = true
		last_jump = clock
	elif (f.pos.y > 25 or below and absf(f.pos.x) > edge + 90) and f.air_jumps == 0 and f.ready("ku"):
		out.up = true
		out.k = true


## Someone or something in the hands: carry a fighter to the nearer edge, throw a limb at once.
func _haul(f, side: int, edge: float, out: Dictionary) -> void:
	queue.clear()
	var way := 1 if f.pos.x >= 0 else -1
	if f.holds < 0:
		out.x = side
		out.grab = f.state == "free"
		return
	out.x = way
	hauled += 1
	if f.state == "free" and (absf(f.pos.x) > edge - 60 or hauled > 95):
		out.grab = true


func _defend(world, f, s: Dictionary, gap: Vector2, side: int, out: Dictionary) -> bool:
	if guard > 0:
		guard -= 1
		out.block = true
		out.x = 0
		return true
	var threat := ""
	if s.state == "attack" and absf(gap.x) < 125 and absf(gap.y) < 90 and s.face == -side:
		threat = s.move
	for shot in world.shots:
		var eta: float = (f.pos.x - shot.pos.x) * signf(shot.vel.x)
		if shot.owner != me and shot.age >= d.react and eta > 0 and eta < 130 and absf(shot.pos.y - f.pos.y + 36) < 60:
			threat = "shot%d" % shot.n
	if threat == "":
		judged = ""
		return false
	if threat == judged:
		return false
	judged = threat
	if not f.grounded or f.state != "free" or not f.can_guard() or rng.randf() > d.block:
		return false
	guard = rng.randi_range(12, 24)
	out.block = true
	return true


func _attack(world, f, s: Dictionary, gap: Vector2, side: int) -> bool:
	var dist := absf(gap.x)
	var takes: bool = f.cfg.moves.super.has("steal")
	if dist < 200 and absf(gap.y) < 60 and smart and world.blade_near(f):
		_press("l", 0, false, false)
		return true
	if f.meter >= f.toll("super") and not (takes and not f.stolen.is_empty()) and not world.realms.any(func(r): return r.owner == f.id) and dist < (330 if takes or f.cfg.moves.super.has("realm") else 420 if f.cfg.moves.super.has("night") and world_nights == 0 else 170) and absf(gap.y) < 60 and smart and f.can_use("super"):
		holding = 0
		f.face = side
		_press("l", 0, false, false)
		return true
	if smart and f.might > 0 and absf(gap.y) < 52:
		if f.cfg.moves.has("lf") and not (f.summoner() or f.focused() or f.me.has("kiln")):
			var sweep := "kd" if f.shady() else "ld"
			if dist < 120 and _afford(f, sweep) and rng.randf() < 0.18:
				_press(sweep[0], 0, false, true)
				return true
			if dist > 120 and dist < 235 and _afford(f, "lf") and rng.randf() < 0.23:
				_press("l", side, false, false)
				return true
		if f.me.has("kiln"):
			if called > 0 and _afford(f, "ld") and dist < f.cfg.web.reach and absf(gap.y) < 25 and world.beasts.any(func(b): return b.owner == me and b.act == "run"):
				_press("l", 0, false, true)
				return true
			if f.brands == 3 and _afford(f, "kp") and dist > 85 and dist < 410:
				f.face = side
				holding = 60
				_press("l", 0, false, false)
				return true
			if f.brands == 1 and dist < _reach(f, "kf"):
				_press("k", side, false, false)
				return true
			if f.brands == 2 and f.ready("k") and dist < f.cfg.moves.k.reach:
				f.face = side
				_press("k", 0, false, false)
				return true
		if takes and f.grounded:
			if f.charges == f.me.passive.max and dist < 165 and f.can_use("jr"):
				_press("j", 0, false, true)
				return true
			if s.bound and f.ready("kf") and dist < 220:
				_press("k", side, false, false)
				return true
			if f.charges > 0 and dist < 85 and f.can_use("jp"):
				_press("j", 0, false, false)
				return true
			if f.ready("k") and dist < f.cfg.moves.k.reach:
				f.face = side
				_press("k", 0, false, false)
				return true
	if f.focused() and smart:
		var orb: Dictionary = world.anchor(f.id)
		if not orb.is_empty() and absf(orb.pos.y - f.pos.y + 46) < 45:
			if f.ready("lf") and (orb.pos.x - f.pos.x) * side > 150 and orb.life - orb.age > 48:
				_press("l", side, false, false)
				return true
		elif orb.is_empty() and f.grounded and 130 < dist and dist < 290 and absf(gap.y) < 36 and rng.randf() < 0.35:
			# Blue first when there is enough to send Red after it.
			var both: bool = f.meter >= f.toll("ld") + f.toll("lf") and dist > 200
			if _afford(f, "ld" if both else "lf"):
				_press("l", 0 if both else side, false, both)
				return true
	if gap.y < -50:
		if dist < 50 and f.can_use("ju"):
			_press("j" if rng.randf() < 0.65 or not f.grounded else "k", 0, true, false)
			return true
		return false
	if not f.grounded:
		if dist < 60 and gap.y > 40:
			_press("j", 0, false, true)
			return true
		if dist < 70:
			_press("j", side, false, not f.can_use("ja"))
			return true
		return false
	if smart:  # cut a red limb, or finish a worn-out foe
		var arm := _red(s, "arm")
		var leg := _red(s, "leg")
		var reach := _reach(f, "kf")
		if arm and dist < reach:
			_press("k", side, false, false)
			return true
		if leg and dist < _reach(f, "kd"):
			_press("k", side, false, true)
			return true
		if s.damage > 95 and dist < reach * 0.8 and rng.randf() < 0.5:
			_press("k", side, false, false)
			return true
	if dist < 66 and not f.can_use("j1"):  # no weapon arm: whatever is left
		_press("j", side, false, true)
		return true
	if dist < 66:
		var r := rng.randf()
		if s.state == "block" and rng.randf() < 0.5 and f.can_throw():
			guard = 3
			queue.append({"at": clock + 3, "press": "j", "also": "block", "x": 0, "up": false, "down": false})
			return true
		if r < 0.36:
			f.face = side
			_press("j", 0, false, false)
			if f.combo.is_empty() and rng.randf() < d.combo:
				_press("j", 0, false, false, 14)
				_press("j", 0, false, false, 28)
				if rng.randf() < d.combo:
					_press("k", side, false, false, 40)
		elif r < 0.62:
			_press("j", side, false, true)
			if f.combo.is_empty() and rng.randf() < d.combo:
				_press("k", side, false, false, 12)
		elif r < 0.88:
			_press("j", side, false, false)
		else:
			_press("j", side, true, false)
			if rng.randf() < d.combo:
				_press("jump", side, false, false, 13)
				_press("j", side, false, false, 24)
		return true
	if dist < 110 and rng.randf() < 0.55:
		_press("j", side, false, false)
		return true
	if f.summoner():
		var even: bool = absf(gap.y) < 45
		if not f.phantom.is_empty():
			var off: Vector2 = f.pos + gap - f.phantom.pos
			var close: bool = off.length() < f.phantom.row.hug.near - 12.0
			if _afford(f, "lf") and (close and f.phantom.hug_cd == 0 and f.loan.is_empty() or not close and off.length() < 220.0) and rng.randf() < 0.15 + d.smart * 0.35:
				_press("l", 1 if off.x >= 0.0 else -1, false, false)
				return true
			if _afford(f, "kp") and even and dist > 90 and dist < 430 and rng.randf() < 0.15 + d.smart * 0.35:
				f.face = side
				holding = 24
				_press("l", 0, false, false)
				return true
		elif f.ready("ld") and dist > 120 and rng.randf() < 0.2 + d.smart * 0.3:
			_press("l", 0, false, true)
			return true
		if f.ready("k") and even and dist > 40 and dist < f.cfg.moves.k.get("reach", 230) and rng.randf() < 0.25 + d.smart * 0.4:
			f.face = side
			_press("k", 0, false, false)
			return true
		if not f.loan.is_empty() and f.ready("kd") and dist < 130 and rng.randf() < 0.1 + d.smart * 0.2:
			_press("k", 0, false, true)
			return true
		if f.ready("kf") and even and dist > 60 and dist < 190 and rng.randf() < 0.2 + d.smart * 0.4:
			_press("k", side, false, false)
			return true
		return false
	if f.me.has("arsenal"):
		var level: bool = absf(gap.y) < 45
		if _afford(f, "kp") and f.reign == 0 and dist > 150 and rng.randf() < 0.15 + d.smart * 0.3:
			holding = 30
			_press("l", 0, false, false)
			return true
		if f.ready("kd") and level and dist > 85 and dist < 200 and rng.randf() < 0.25 + d.smart * 0.4:
			f.face = side
			_press("k", 0, false, true)
			if rng.randf() < d.combo:
				_press("k", side, false, false, 46)
			return true
		if f.ready("kf") and level and dist > 60 and dist < 215 and rng.randf() < 0.25 + d.smart * 0.4:
			_press("k", side, false, false)
			if rng.randf() < d.combo:
				_press("k", 0, false, false, 34)
			return true
		if f.ready("k") and level and dist < 85 and rng.randf() < 0.5:
			f.face = side
			_press("k", 0, false, false)
			return true
		return false
	if f.shady():
		if _afford(f, "ld") and dist > 110 and rng.randf() < 0.35 + d.smart * 0.5:
			_press("l", 0, false, true)
			return true
		if _afford(f, "kp") and dist < 190 and dist > 60 and absf(gap.y) < 40 and rng.randf() < 0.2 + d.smart * 0.4:
			f.face = side
			holding = 45 + rng.randi_range(0, 14)
			_press("l", 0, false, false)
			return true
		if f.ready("k") and dist < 215 and absf(gap.y) < 40 and rng.randf() < 0.5:
			f.face = side
			_press("k", 0, false, false)
			return true
		if f.ready("ku") and dist > 90 and dist < 280 and absf(gap.y) < 90 and rng.randf() < 0.4:
			f.face = side
			_press("k", 0, true, false)
			_press("j", side, false, false, 26)
			return true
		if f.ready("kf") and dist > 230 and rng.randf() < 0.3 + d.smart * 0.3:
			_press("k", side, false, false)
			return true
		return false
	if f.again > 0 and not f.grounded and gap.length() > 60.0 and gap.length() < 330.0:  # in the air it goes any way
		_press("k", side if dist > absf(gap.y) * 0.4 else 0, gap.y < -dist * 0.4, gap.y > dist * 0.4)
		return true
	if f.again > 0 and dist > 70 and dist < 340 and absf(gap.y) < 45:  # the second half: the chain
		f.face = side
		_press("k", side, true, false)
		return true
	if f.cfg.moves.kf.has("seek") and f.ready("kf") and dist > 60 and dist < 230 and absf(gap.y) < 60 and rng.randf() < 0.2 + f.frail():
		_press("k", side, false, false)
		return true
	if f.cfg.moves.ku.has("slip") and f.ready("ku") and dist > 170 and dist < 420 and rng.randf() < 0.25 + d.smart * 0.3:
		_press("k", side, true, false)
		return true
	if f.me.has("kiln"):
		if dist > 140 and not f.pair_called and f.ready("ld") and rng.randf() < 0.4:
			_press("l", 0, false, true)
			return true
		var slash: Dictionary = f.move_for("lf")
		var reach: float = 650.0 if slash.has("split") else slash.shot.speed * slash.shot.life
		if _afford(f, "lf") and absf(gap.y) < 40 and dist < reach and (s.bound or dist > 190) and rng.randf() < 0.35:
			_press("l", side, false, false)
			return true
	if f.might > 0 and f.me.get("air_combo", false) and f.loan.is_empty() and absf(gap.y) < 45:  # a step out of J's reach: K, a little further A/D+K
		if f.ready("k") and dist > 70 and dist < f.cfg.moves.k.reach:
			f.face = side
			_press("k", 0, false, false)
			return true
		if f.ready("kf") and dist > 90 and dist < f.cfg.moves.kf.reach and rng.randf() < 0.5:
			_press("k", side, false, false)
			return true
	if f.cfg.moves.has("kp") and f.cfg.moves.kp.has("cone"):
		if _afford(f, "kp") and dist > 80 and dist < 250 and absf(gap.y) < 60 and rng.randf() < 0.25 + d.smart * 0.4:
			f.face = side
			holding = 75
			_press("l", 0, false, false)
			return true
	elif not f.stolen.is_empty():  # a copy in hand: let it go
		if _afford(f, "kp") and dist > 40 and dist < (300 if f.stolen.has("realm") else 140) and absf(gap.y) < 60 and rng.randf() < 0.3 + d.smart * 0.5:
			f.face = side
			holding = 0
			_press("l", 0, false, false)
			return true
	elif f.cfg.moves.has("kp") and _afford(f, "kp") and dist > 110 and absf(gap.y) < 60 and rng.randf() < 0.3 + d.smart * 0.5:
		f.face = side
		holding = 46 + rng.randi_range(0, 30) if rng.randf() < 0.6 + d.smart * 0.4 else 130  # a weak rival forgets to let go
		_press("l", 0, false, false)
		return true
	if f.me.main != "warrior" and not closing and f.ready("k") and dist > 90 and absf(gap.y) < 45 and (dist < 165 or f.cfg.moves.k.get("shot", {}).get("speed", 1) != 0):
		if f.cls == "archer" and f.ready("kd") and rng.randf() < 0.2:
			_press("k", 0, false, true)
		else:
			f.face = side
			_press("k", 0, false, false)
		return true
	return false


## How far away a cutting move still lands; 0 when the part it is done with is gone.
func _reach(f, m: String) -> float:
	if not f.ready(m) or not f.cfg.moves[m].has("sever"):
		return 0.0
	if f.cfg.moves[m].has("reach"):
		return f.cfg.moves[m].reach
	return {"warrior": {"kf": 130.0, "kd": 90.0}, "archer": {"kf": 330.0, "kd": 90.0}, "mage": {"kf": 240.0, "kd": 125.0}}[f.cfg.moves[m].cls][m]


## Go and take an upgrade light, unless the foe is in the way.
func _fetch(world, f, foe, out: Dictionary) -> bool:
	var best = null
	for l in world.lights:
		if not l.has("to") and f.wants(l.what) and (best == null or l.pos.distance_to(f.pos) < best.pos.distance_to(f.pos)):
			best = l
	if best == null or not f.able("arm") or absf(foe.pos.x - f.pos.x) < 75 and foe.state != "burst" and rng.randf() > d.smart * 0.5:
		return false
	var to: Vector2 = best.pos - f.pos
	if not world.light_near(f).is_empty():
		out.grab = true
	out.x = signi(int(to.x / 14.0))
	if to.y < -50 and absf(to.x) < 120 and best.still and clock - last_jump > 26:
		out.jump = true
		last_jump = clock
	elif to.y > 50 and f.plat[1] < 0.0 and f.grounded and absf(to.x) < 90 and clock - last_jump > 20:
		out.down = true
		out.jump = true
		last_jump = clock
	return true


## Hurt enough to stop and heal?
func _bad(f) -> bool:
	return f.LIMBS.any(func(l): return f.regrows() if f.lost[l] else f.wounds[l] >= 55.0 and f._mends(l))


func _red(s: Dictionary, part: String) -> bool:
	for l in [part + "_l", part + "_r"]:
		if not s.lost[l] and s.wounds[l] >= broken_at:
			return true
	return false
