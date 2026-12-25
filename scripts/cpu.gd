# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## The computer rival. It only sees the opponent as they were `react` frames ago.

var me: int
var cls := "warrior"
var main := ""
var sub := ""
var d: Dictionary          ## its difficulty row in tuning.json
var rng := RandomNumberGenerator.new()
var seen: Array = []
var wait := 40
var queue: Array = []      ## presses still to make: {at, press, x, up, down}
var clock := 0
var guard := 0
var judged := ""           ## the attack it already decided about
var drift := 0
var last_jump := 0
var smart := false        ## plays the next exchange well; rolled once per exchange
var broken_at := 70.0
var want := ""             ## the class it wants in hand for the next exchange
var closing := false      ## walking in instead of shooting


func _init(p_me: int, row: Dictionary, p_seed: int) -> void:
	me = p_me
	d = row
	rng.seed = p_seed


static func blank() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "block": false, "jump_held": true, "j": false, "k": false, "jump": false, "dash": false, "swap": false}


func think(world) -> Dictionary:
	clock += 1
	var out := blank()
	var f = world.fighters[me]
	cls = f.cls
	broken_at = world.t.wounds.broken_at
	main = f.me.main
	sub = f.me.sub
	var foe = null
	for o in world.fighters:
		if o.id != me and o.state != "dead" and (foe == null or o.pos.distance_to(f.pos) < foe.pos.distance_to(f.pos)):
			foe = o
	if foe == null or f.state == "dead":
		return out
	seen.append({"pos": foe.pos, "state": foe.state, "move": foe.move_id, "face": foe.face, "air": not foe.grounded, "damage": foe.damage, "wounds": foe.wounds.duplicate(), "lost": foe.lost.duplicate()})
	if seen.size() > int(d.react):
		seen.pop_front()
	var s: Dictionary = seen[0]
	var gap: Vector2 = s.pos - f.pos
	var side := 1 if gap.x >= 0 else -1
	var edge: float = world.t.stage.half_width
	wait -= 1

	if f.state == "ledge":
		queue.clear()
		if f.st > 8 + int(d.react) / 2:
			out.jump = true
			out.x = -signi(int(f.pos.x))
		return out
	if absf(f.pos.x) > edge - 4 and not f.grounded or f.pos.y > 8:
		_recover(f, out, edge)
		return out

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
			if rng.randf() < d.smart * 0.4:
				_press("k", 0, false, false, 1)
				f.face = side
			_rest()
		return out

	if want != "" and f.state == "free" and f.swap_cd == 0:
		out.swap = want != f.cls
		want = ""
	if wait <= 0 and f.state == "free" and _attack(f, s, gap, side):
		_rest()
		return out

	# spacing: each class likes its own distance
	var like: float = {"warrior": 46.0, "archer": 130.0, "mage": 150.0}[f.cls]
	if closing or s.damage > 110:
		like = 44.0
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
	if gap.y < -60 and dist < 130 and clock - last_jump > 34 and f.state == "free":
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
	if sub != "" and rng.randf() < 0.3:
		want = sub if cls == main else main


func _press(btn: String, x: int, up: bool, down: bool, delay := 1, also := "") -> void:
	var q := {"at": clock + delay, "press": btn, "x": x, "up": up, "down": down}
	if also != "":
		q.also = also
	queue.append(q)


func _recover(f, out: Dictionary, edge: float) -> void:
	queue.clear()
	out.x = -signi(int(f.pos.x))
	if f.state != "free" or f.vel.y < 0.5:
		return
	var below: bool = f.pos.y > -30
	if below and f.air_jumps > 0 and clock - last_jump > 12:
		out.jump = true
		last_jump = clock
	elif (f.pos.y > 25 or below and absf(f.pos.x) > edge + 90) and f.air_jumps == 0 and not f.used_up:
		out.up = true
		out.k = true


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
	if not f.grounded or f.state != "free" or rng.randf() > d.block:
		return false
	guard = rng.randi_range(12, 24)
	out.block = true
	return true


func _attack(f, s: Dictionary, gap: Vector2, side: int) -> bool:
	var dist := absf(gap.x)
	if f.meter >= 100.0 and dist < 170 and absf(gap.y) < 60 and smart:
		_press("j", side, false, false, 1, "k")
		return true
	if gap.y < -50:
		if dist < 50:
			_press("j" if rng.randf() < 0.65 or not f.grounded else "k", 0, true, false)
			return true
		return false
	if not f.grounded:
		if dist < 60 and gap.y > 40:
			_press("j", 0, false, true)
			return true
		if dist < 70:
			_press("j", side, false, false)
			return true
		return false
	if smart:  # cut a red limb, or finish a worn-out foe
		var arm := _red(s, "arm")
		var leg := _red(s, "leg")
		var reach: float = {"warrior": 130.0, "archer": 330.0, "mage": 240.0}[f.cls]
		if arm and dist < reach:
			_press("k", side, false, false)
			return true
		if leg and dist < (90.0 if f.cls != "mage" else 125.0):
			_press("k", side, false, true)
			return true
		if s.damage > 95 and dist < reach * 0.8 and rng.randf() < 0.5:
			_press("k", side, false, false)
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
			if rng.randf() < d.combo:
				_press("j", 0, false, false, 14)
				_press("j", 0, false, false, 28)
				if rng.randf() < d.combo:
					_press("k", side, false, false, 40)
		elif r < 0.62:
			_press("j", side, false, true)
			if rng.randf() < d.combo:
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
	if not closing and dist > 90 and absf(gap.y) < 45:
		if f.cls == "archer" and rng.randf() < 0.2:
			_press("k", 0, false, true)
		else:
			f.face = side
			_press("k", 0, false, false)
		return true
	return false


func _red(s: Dictionary, part: String) -> bool:
	for l in [part + "_l", part + "_r"]:
		if not s.lost[l] and s.wounds[l] >= broken_at:
			return true
	return false
