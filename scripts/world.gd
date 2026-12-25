# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## The fight: any number of fighters, their shots, hits, falls and the winner.

const Fighter := preload("res://scripts/fighter.gd")

var t: Dictionary
var fighters: Array = []
var shots: Array = []
var events: Array = []     ## things the view draws or plays; it empties the list
var frame := 0
var items: Array = []      ## severed limbs lying around: {n, id, limb, pos, vel, turn, still}
var lights: Array = []     ## upgrades to take: {n, what, pos, age, still}
var next_light := 0
var shot_count := 0
var rng := RandomNumberGenerator.new()
var over := false
var winner := -1


func _init(tuning: Dictionary, people: Array, p_seed := 1) -> void:
	t = tuning
	rng.seed = p_seed
	next_light = int(t.lights.first)
	for i in people.size():
		var f = Fighter.new(i, people[i], t)
		f.face = 1 if i % 2 == 0 else -1
		f.pos = Vector2(-f.face * t.stage.spawn_x, 0)
		fighters.append(f)


func use_tuning(tuning: Dictionary) -> void:
	t = tuning
	for f in fighters:
		f.use_tuning(t)


func event(kind: String, data: Dictionary) -> void:
	data.kind = kind
	events.append(data)


func step(inputs: Array) -> void:
	frame += 1
	for i in fighters.size():
		fighters[i].step(inputs[i], self)
	_holding()
	_clashes()
	_melee()
	_fields()
	_step_shots()
	_step_lights()
	_step_items()
	if not over:
		_falls()


func _melee() -> void:
	var hits := []  # collected first, so two blows on the same frame trade
	for a in fighters:
		for box in a.melee_boxes():
			for d in fighters:
				if d.id != a.id and not a.hit_ids.has(d.id) and box.intersects(d.hurtbox()):
					a.hit_ids.append(d.id)
					hits.append([a, d, a.move, a.move_id, a.power() * a.clash])
	for h in hits:
		var a = h[0]
		var d = h[1]
		var dir: int = a.face if h[2].get("both", false) == false else (1 if d.pos.x >= a.pos.x else -1)
		var res: String = d.take_hit(h[2], h[3], dir, h[4], self)
		if res == "parry":
			if not a.gone():
				a.stun = int(t.global.parry_stun)
				a.set_state("daze")
			d.meter = minf(100.0, d.meter + 15.0)
		elif res != "none":
			_landed(a, d, h[2], h[4], res)
			if res == "block" and d.state == "block" and d.me.get("untouched", false):
				a.shove = Vector2(-dir * 5.0, 0)


# ---- specials meeting ------------------------------------------------------
func _tier(f, m: String) -> int:
	return int(t.clash.tier[m]) + int(f.might == 2)


## Shots and special blows of two fighters that touch: equal ones cancel out,
## a stronger one swallows the other and goes on weaker.
func _clashes() -> void:
	var all := []  # [rect, tier, owner, shot or null]
	for s in shots:
		if not s.kind in ["trap", "boom"] and s.age >= s.arm and s.life > 0:
			all.append([Rect2(s.pos - s.size / 2.0, s.size), s.tier, s.owner, s])
	for f in fighters:
		if f.move_id in ["k", "kf", "kd", "super"]:
			for box in f.melee_boxes():
				all.append([box, _tier(f, f.move_id), f.id, null])
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: Array = all[i]
			var b: Array = all[j]
			if a[2] == b[2] or a[1] < 0 or b[1] < 0 or not a[0].intersects(b[0]):
				continue
			event("clash", {"pos": a[0].intersection(b[0]).get_center(), "even": a[1] == b[1]})
			var low: int = mini(a[1], b[1])
			for c in [a, b]:
				if c[1] == low:
					c[1] = -1  # spent
					if c[3] != null:
						c[3].life = 0
						c[3].spent = true
					elif fighters[c[2]].state == "attack":
						var f = fighters[c[2]]
						f.stun = int(t.clash.recoil)
						f.vel = Vector2(-f.face * 4.0, f.vel.y)
						f.push = -f.face
						f.set_state("hitstun")
				elif c[3] != null:
					c[3].power *= t.clash.keep
				else:
					fighters[c[2]].clash *= t.clash.keep


# ---- lifting and throwing -------------------------------------------------
## The nearest downed fighter in reach, else the nearest limb.
func in_reach(f) -> Dictionary:
	for l in lights:
		if f.wants(l.what) and _near(f, l.pos):
			return {"light": l}
	for d in fighters:
		if d.id != f.id and d.can_be_lifted() and _near(f, d.pos):
			return {"foe": d.id}
	for i in items:
		if _near(f, i.pos):
			return {"item": i}
	return {}


func _near(f, p: Vector2) -> bool:
	return absf(p.x - f.pos.x) <= t.carry.reach and absf(p.y - f.pos.y) < 46.0


func pick_up(f) -> bool:
	var got := in_reach(f)
	if got.has("light"):
		f.gain(got.light.what)
		lights.erase(got.light)
		event("upgrade", {"pos": f.pos, "id": f.id, "what": got.light.what, "level": f.might if got.light.what == "might" else f.armor})
	elif got.has("foe"):
		var d = fighters[got.foe]
		f.holds = d.id
		f.face = 1 if d.pos.x >= f.pos.x else -1
		d.held_by = f.id
		d.struggle = 0
		d.grounded = false
		d.set_state("held")
		event("lift", {"pos": f.pos, "id": f.id})
	elif got.has("item"):
		f.item = got.item
		items.erase(got.item)
	return not got.is_empty()


func hurl(f) -> void:
	if f.holds >= 0:
		var d = fighters[f.holds]
		let_go(d, false)
		d.invuln = 0
		d.vel = f.aim.normalized() * t.carry.throw_speed / d.me.weight
		d.damage += t.carry.throw_damage
		d.air_jumps = 1
		d.used_up = false
		d.used_side = false
		d.push = f.face
		d.face = -f.face
		d.stun = 26
		d.set_state("hitstun")
		f.stats.dealt += t.carry.throw_damage
		event("hurl", {"pos": f.pos, "id": f.id, "speed": t.carry.throw_speed})
	elif not f.item.is_empty():
		f.move = f.cfg.moves.limb
		f.move_id = "limb"
		spawn_shot(f)
		shots[-1].item = f.item
		shots[-1].vel = f.aim.normalized() * f.move.shot.speed if f.aim.y < -0.9 else Vector2(f.face * f.move.shot.speed, 0)
		f.item = {}
		f.move_id = ""


## The carried fighter comes loose. broke_out = they fought their way free.
func let_go(d, broke_out: bool) -> void:
	var c = fighters[d.held_by]
	c.holds = -1
	d.held_by = -1
	d.set_state("free")
	d.vel = Vector2(-c.face * 3.0, -5.0)
	d.invuln = int(t.carry.safe_after)
	if broke_out:
		c.stun = 24
		c.set_state("daze")
		event("escape", {"pos": d.pos, "id": d.id})


func _holding() -> void:
	for f in fighters:
		var steady: bool = f.state in ["free", "squat", "lift", "hurl"]
		if f.holds >= 0:
			var d = fighters[f.holds]
			if d.state != "held":  # hit out of the hands
				f.holds = -1
				d.held_by = -1
			elif not steady:
				let_go(d, false)
			else:
				var over_head: Vector2 = f.pos + Vector2(f.face * 4.0, -84.0)
				if f.state == "lift":  # up past the chest, not in a straight line
					var u := smoothstep(Fighter.LIFT_GRAB + 2, Fighter.LIFT_DONE, f.st)
					over_head = Vector2(f.lift_at.x, f.pos.y).lerp(over_head, u) + Vector2(f.face * 10.0 * sin(u * PI), 0)
				elif f.state == "hurl":
					over_head += Vector2(-f.face * 14.0, 6.0) * smoothstep(0, Fighter.HURL_AT, f.st)
				d.pos = over_head
				d.vel = f.vel
		if not f.item.is_empty() and not steady:
			_drop(f.item, f.pos + Vector2(0, -50), Vector2(-f.face * 1.5, -4.0))
			f.item = {}


func _drop(i: Dictionary, p: Vector2, v: Vector2) -> void:
	i.pos = p
	i.vel = v
	i.still = false
	items.append(i)
	if items.size() > 18:
		items.pop_front()


## limb: a body part, or "top" and "bottom" for the halves of a body.
func shed(f, limb: String, dir: int, v := Vector2.ZERO) -> void:
	shot_count += 1
	_drop({"n": shot_count, "id": f.id, "limb": limb, "turn": 0.0, "gone": f.lost.duplicate(), "bare": f.bare()}, f.pos + Vector2(0, -44), v if v != Vector2.ZERO else Vector2(dir * 3.4, -7.0))


## how: "fall" off the stage, "blast" to pieces, "cleave" in two.
func lose_life(f, how: String, dir := 0) -> void:
	f.lives -= 1
	event("ko", {"pos": f.pos, "id": f.id, "lives": f.lives, "how": how, "dir": dir})
	if how == "cleave":
		shed(f, "top", dir, Vector2(dir * 5.0, -8.5))
		shed(f, "bottom", dir, Vector2(-dir * 1.6, -3.5))
	elif how == "blast":
		var parts: Array = f.LIMBS.filter(func(l): return l != "torso" and not f.lost[l])
		for i in parts.size():
			shed(f, parts[i], dir, Vector2.from_angle(-PI * (i + 0.5) / parts.size()) * (7.5 + i % 2 * 2.5) + Vector2(dir * 1.5, -1.0))
	f.vel = Vector2.ZERO
	if f.lives <= 0:
		f.set_state("dead")
	else:  # a way back: an upgrade falls where they return
		var lost_level := "might" if f.might > 0 or f.armor == 0 else "armor"
		_light(lost_level, 0.0)
		next_light = maxi(next_light, 300)
	if f.lives <= 0:
		pass
	elif how == "fall":
		respawn(f)
	else:
		f.set_state("burst")


func respawn(f) -> void:
	f.demote()
	f.heal()
	f.pos = Vector2(0, -300)
	f.grounded = false
	f.air_jumps = 1
	f.used_up = false
	f.used_side = false
	f.freeze = 0
	f.invuln = int(t.global.respawn_invuln)
	f.set_state("free")


func _step_items() -> void:
	for i in items:
		if i.still:
			continue
		var from: float = i.pos.y
		i.vel.y = minf(i.vel.y + t.global.gravity, t.global.max_fall)
		i.pos += i.vel
		i.turn += i.vel.x * 0.07
		for p in [[0.0, 0.0, t.stage.half_width]] + t.stage.platforms:
			if i.vel.y > 0.0 and from <= p[1] and i.pos.y >= p[1] and absf(i.pos.x - p[0]) <= p[2]:
				i.pos.y = p[1]
				i.vel = Vector2(i.vel.x * 0.5, -i.vel.y * 0.4)
				if absf(i.vel.y) < 1.2:
					i.still = true
					i.turn = 0.0
				break
	items = items.filter(func(i): return i.pos.y < t.stage.blast_bottom)


func _landed(a, d, m: Dictionary, power: float, res: String) -> void:
	var pause := int(t.global.hit_pause) + int(m.dmg / 5.0)
	d.freeze = pause
	if not m.has("shot"):
		a.freeze = pause
		a.connected = true
	if res == "hit":
		a.meter = minf(100.0, a.meter + m.dmg * power * t.global.meter_per_damage_dealt * (0.0 if m.get("sever", "") == "any" else 1.0))
		a.stats.dealt += m.dmg * power
		a.stats.cut += int(d.cut_now)
		a.stats.broken += int(d.broke_now)


func spawn_shot(f) -> void:
	var s: Dictionary = f.move.shot
	var aim := deg_to_rad(s.get("aim", 0.0))
	var p: Vector2 = f.pos + Vector2(f.face * s.get("x", 30.0), s.y)
	if f.move.has("overload"):  # the longer it was held, the bigger
		var held: float = f.hold_t / float(f.move.overload)
		_shoot(f, s, aim, p, 0.8 + 0.6 * held, 0.8 + 0.6 * held)
		return
	for i in int(s.get("count", 1)):
		_shoot(f, s, aim + deg_to_rad((i - (s.get("count", 1) - 1) / 2.0) * s.get("fan", 0.0)), p, 1.0, 1.0)


func _shoot(f, s: Dictionary, aim: float, p: Vector2, big: float, strong: float) -> void:
	shot_count += 1
	shots.append({
		"n": shot_count,
		"kind": s.kind, "cls": f.move.cls, "pos": p, "vel": Vector2(cos(aim) * f.face, -sin(aim)) * s.speed, "face": f.face,
		"owner": f.id, "move": f.move, "id": f.move_id, "life": int(s.life), "age": 0, "arm": int(s.get("arm", 0)),
		"size": Vector2(s.w, s.h) * big, "power": f.power() * strong, "tier": _tier(f, f.move_id), "pierce": s.get("pierce", false), "hits": [],
	})


func _step_shots() -> void:
	var keep := []
	for s in shots:
		s.age += 1
		s.pos += s.vel
		if s.move.has("shot"):
			s.vel *= s.move.shot.get("drag", 1.0)
		if s.kind == "trap":
			_drop_trap(s)
		var alive: bool = s.age < s.life and absf(s.pos.x) < t.stage.blast_x
		if alive and s.age >= s.arm:
			var box := Rect2(s.pos - s.size / 2.0, s.size)
			for d in fighters:
				if alive and d.id != s.owner and _stopped_short(s, d):
					alive = false
				if not alive or d.id == s.owner or s.hits.has(d.id) or not box.intersects(d.hurtbox()):
					continue
				if d.invuln > 0 or d.gone():
					continue
				s.hits.append(d.id)
				var dir: int = s.face if s.vel.x != 0.0 or s.kind == "beam" else (1 if d.pos.x >= s.pos.x else -1)
				var res: String = d.take_hit(s.move, s.id, dir, s.power, self)
				if res == "parry":
					d.meter = minf(100.0, d.meter + 15.0)
					if s.vel == Vector2.ZERO:
						alive = false
					else:  # a parried shot flies back and now belongs to the parrier
						s.owner = d.id
						s.vel = -s.vel
						s.face = -s.face
						s.hits = []
						s.age = 0
					break
				_landed(fighters[s.owner], d, s.move, s.power, res)
				if not s.pierce or res == "block":
					alive = false
		if alive:
			keep.append(s)
		elif s.move.has("boom") and s.kind != "boom" and not s.has("spent"):
			keep.append(_boom(s))
		elif s.has("item"):
			_drop(s.item, s.pos, Vector2(-signf(s.vel.x) * 1.5, -3.0))
	shots = keep


## Against an untouched guard a flying shot runs slower and slower and never arrives.
func _stopped_short(s: Dictionary, d) -> bool:
	if not (d.state == "block" and d.me.get("untouched", false)) or s.kind in ["trap", "boom"] or s.vel == Vector2.ZERO:
		return false
	var to: Vector2 = d.pos + Vector2(0, -40) - s.pos
	if to.length() > 95.0 + s.size.x / 2.0 or s.vel.dot(to) <= 0.0:
		return false
	s.vel *= 0.72
	if s.vel.length() > 0.7:
		return false
	s.spent = true
	d.take_hit(s.move, s.id, s.face, s.power, self)
	return true


func _boom(s: Dictionary) -> Dictionary:
	var b: Dictionary = s.move.boom
	var m: Dictionary = s.move.duplicate()
	for k in ["shot", "sever", "boom"]:
		m.erase(k)
	m.merge({"dmg": b.dmg, "kb": b.kb}, true)
	shot_count += 1
	event("boom", {"pos": s.pos, "radius": b.radius, "red": s.kind == "red"})
	return {"n": shot_count, "kind": "boom", "cls": s.cls, "pos": s.pos, "vel": Vector2.ZERO, "face": s.face, "owner": s.owner, "move": m, "id": s.id,
		"life": 6, "age": 0, "arm": 0, "size": Vector2.ONE * b.radius * 1.7, "power": s.power, "pierce": true, "hits": s.hits.duplicate()}


## Orbs draw everyone else in, or push them away. Blocking holds against most of it.
func _fields() -> void:
	for s in shots:
		var row: Dictionary = s.move.get("shot", {})
		if not row.has("pull"):
			continue
		for f in fighters:
			if f.id == s.owner or f.gone() or f.invuln > 0 or f.state in ["held", "ledge", "climb", "roll"]:
				continue
			var to: Vector2 = s.pos - f.pos - Vector2(0, -36)
			if to.length() < row.radius and to.length() > 12.0:
				var k: float = row.pull * (1.0 - 0.6 * to.length() / row.radius) * (0.35 if f.state == "block" else 1.0) / f.me.weight
				f.shove = (f.shove + to.normalized() * k).limit_length(10.0)
		for i in items:
			var to: Vector2 = s.pos - i.pos
			if to.length() < row.radius and to.length() > 12.0:
				i.vel = (i.vel + to.normalized() * row.pull).limit_length(9.0)
				i.still = false


## Held too long: it goes off in the hands.
func backfire(f) -> void:
	var m: Dictionary = f.move
	event("backfire", {"pos": f.pos + Vector2(f.face * 24, -46), "id": f.id})
	for d in fighters:
		if d.id != f.id and d.pos.distance_to(f.pos) < 130.0:
			d.take_hit(m, "kp", 1 if d.pos.x >= f.pos.x else -1, 0.5, self)
	for l in ["arm_l", "arm_r"]:
		f.wounds[l] = minf(100.0, f.wounds[l] + 45.0)
	f.wounds.torso = minf(100.0, f.wounds.torso + 20.0)
	f.damage += m.dmg
	f.push = -f.face
	f.vel = Vector2(-f.face * 6.0, -5.0)
	f.grounded = false
	f.stun = 50
	f.set_state("hitstun")
	if f.wounds.torso >= 100.0:
		lose_life(f, "blast", -f.face)


# ---- upgrade lights --------------------------------------------------------
func _step_lights() -> void:
	next_light -= 1
	if next_light <= 0:
		next_light = int(t.lights.every)
		if frame < t.lights.first + 5:  # one power light each to begin with
			for x in [-1, 1]:
				_light("might", x * absf(t.stage.platforms[0][0]))
		else:
			var kinds := ["might", "armor"].filter(func(k): return fighters.any(func(f): return f.wants(k)))
			if not kinds.is_empty():
				var spots := [-385.0, -190.0, 0.0, 190.0, 385.0]
				_light(kinds[rng.randi() % kinds.size()], spots[rng.randi() % spots.size()])
	for l in lights:
		l.age += 1
		if l.still:
			continue
		var from: float = l.pos.y
		l.pos.y += t.lights.fall
		for p in [[0.0, 0.0, t.stage.half_width]] + t.stage.platforms:
			if from <= p[1] and l.pos.y >= p[1] and absf(l.pos.x - p[0]) <= p[2]:
				l.pos.y = p[1]
				l.still = true
	lights = lights.filter(func(l): return l.age < t.lights.stay)


func _light(what: String, x: float) -> void:
	shot_count += 1
	lights.append({"n": shot_count, "what": what, "pos": Vector2(x, -430.0), "age": 0, "still": false})


func _drop_trap(s: Dictionary) -> void:
	var foot: float = s.pos.y + s.size.y / 2.0
	var ground: float = 0.0 if absf(s.pos.x) <= t.stage.half_width and foot <= 6.0 else 9999.0
	for p in t.stage.platforms:
		if foot <= p[1] + 4.0 and absf(s.pos.x - p[0]) <= p[2]:
			ground = minf(ground, p[1])
	s.pos.y = minf(s.pos.y + 6.0, ground - s.size.y / 2.0)


func _falls() -> void:
	var s: Dictionary = t.stage
	for f in fighters:
		if f.gone():
			continue
		if absf(f.pos.x) < s.blast_x and f.pos.y < s.blast_bottom and f.pos.y > s.blast_top:
			continue
		if f.held_by >= 0:
			let_go(f, false)
		lose_life(f, "fall")
	var alive := fighters.filter(func(f): return f.state != "dead")
	if alive.size() <= 1:
		over = true
		winner = alive[0].id if alive.size() == 1 else -1
		if winner >= 0:
			alive[0].invuln = 999999
		event("over", {"id": winner})
