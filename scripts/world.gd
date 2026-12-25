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
var shot_count := 0
var over := false
var winner := -1


func _init(tuning: Dictionary, people: Array) -> void:
	t = tuning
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
	_melee()
	_step_shots()
	if not over:
		_falls()


func _melee() -> void:
	var hits := []  # collected first, so two blows on the same frame trade
	for a in fighters:
		for box in a.melee_boxes():
			for d in fighters:
				if d.id != a.id and not a.hit_ids.has(d.id) and box.intersects(d.hurtbox()):
					a.hit_ids.append(d.id)
					hits.append([a, d, a.move, a.move_id, a.power()])
	for h in hits:
		var a = h[0]
		var d = h[1]
		var dir: int = a.face if h[2].get("both", false) == false else (1 if d.pos.x >= a.pos.x else -1)
		var res: String = d.take_hit(h[2], h[3], dir, h[4], self)
		if res == "parry":
			a.stun = int(t.global.parry_stun)
			a.set_state("daze")
			d.meter = minf(100.0, d.meter + 15.0)
		elif res != "none":
			_landed(a, d, h[2], h[4], res)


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
	shot_count += 1
	shots.append({
		"n": shot_count,
		"kind": s.kind, "cls": f.cls, "pos": p, "vel": Vector2(cos(aim) * f.face, -sin(aim)) * s.speed, "face": f.face,
		"owner": f.id, "move": f.move, "id": f.move_id, "life": int(s.life), "age": 0, "arm": int(s.get("arm", 0)),
		"size": Vector2(s.w, s.h), "power": f.power(), "pierce": s.get("pierce", false), "hits": [],
	})


func _step_shots() -> void:
	var keep := []
	for s in shots:
		s.age += 1
		s.pos += s.vel
		if s.kind == "trap":
			_drop_trap(s)
		var alive: bool = s.age < s.life and absf(s.pos.x) < t.stage.blast_x
		if alive and s.age >= s.arm:
			var box := Rect2(s.pos - s.size / 2.0, s.size)
			for d in fighters:
				if not alive or d.id == s.owner or s.hits.has(d.id) or not box.intersects(d.hurtbox()):
					continue
				if d.invuln > 0 or d.state == "dead":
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
	shots = keep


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
		if f.state == "dead":
			continue
		if absf(f.pos.x) < s.blast_x and f.pos.y < s.blast_bottom and f.pos.y > s.blast_top:
			continue
		f.lives -= 1
		event("ko", {"pos": f.pos, "id": f.id, "lives": f.lives})
		f.vel = Vector2.ZERO
		if f.lives <= 0:
			f.set_state("dead")
			continue
		f.cls = f.me.main
		f.cfg = t.classes[f.cls]
		f.heal()
		f.pos = Vector2(0, -300)
		f.air_jumps = 1
		f.used_up = false
		f.used_side = false
		f.freeze = 0
		f.invuln = int(t.global.respawn_invuln)
		f.set_state("free")
	var alive := fighters.filter(func(f): return f.state != "dead")
	if alive.size() <= 1:
		over = true
		winner = alive[0].id if alive.size() == 1 else -1
		if winner >= 0:
			alive[0].invuln = 999999
		event("over", {"id": winner})
