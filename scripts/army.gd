# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Sun Jino's soldiers: which one comes next, and how each of the four thinks. They live in world.beasts,
## so every blow, shot and space already reaches them. Rules only, no drawing.

const SIZE := {"knight": Vector2(40, 74), "hound": Vector2(54, 38), "giant": Vector2(74, 106), "wyvern": Vector2(64, 36)}


static func box(b: Dictionary) -> Rect2:
	var s: Vector2 = SIZE[b.kind]
	return Rect2(b.pos + Vector2(-s.x / 2.0, -s.y), s)


## The soldiers someone keeps, without the ones a super lends them.
static func kept(w, id: int) -> Array:
	return w.beasts.filter(func(b): return b.owner == id and b.has("rank") and not b.temp)


## What S+K would raise now: {kind, price, echo}. Empty = every place is taken.
static func recruit(w, f) -> Dictionary:
	var m: Dictionary = f.cfg.moves.kd
	if not m.has("muster") or f.might < m.get("level", 0):
		return {}
	var have := kept(w, f.id).map(func(b): return b.kind)
	for kind in m.muster.kinds:
		if not have.has(kind):
			var near := {}
			for e in w.echoes:
				if e.pos.distance_to(f.pos) < w.t.army.echo_reach and (near.is_empty() or e.pos.distance_to(f.pos) < near.pos.distance_to(f.pos)):
					near = e
			return {"kind": kind, "price": w.t.army[kind].price * (1.0 if near.is_empty() else w.t.army.echo_share), "echo": near}
	return {}


## Raise the next soldier, out of an echo if one is near.
static func call_one(w, f) -> void:
	var next := recruit(w, f)
	if next.is_empty() or next.price > f.umbra:
		return
	f.umbra -= next.price
	var at: Vector2 = f.pos + Vector2(f.face * 50.0, -2)
	if not next.echo.is_empty():
		at = next.echo.pos
		w.echoes.erase(next.echo)
	raise(w, f, next.kind, at, false)
	f.recruit = recruit(w, f)


static func raise(w, f, kind: String, at: Vector2, temp: bool) -> void:
	var row: Dictionary = w.t.army[kind]
	w.shot_count += 1
	var half: float = w.t.stage.half_width - 20.0
	w.beasts.append({"n": w.shot_count, "owner": f.id, "kind": kind, "rank": true, "temp": temp, "pos": Vector2(clampf(at.x, -half, half), minf(at.y, -2.0)), "vel": Vector2.ZERO, "face": f.face,
		"seen": {}, "adapt": 0, "turn": 0, "wheel": 0.0, "hug_cd": 0, "hp": row.hp, "full": row.hp, "row": row, "age": 0, "cd": 20, "guard_cd": 0, "act": "rise", "st": 0, "flash": 0, "grounded": false, "bit": false, "turns": 0, "aim": Vector2.ZERO})
	w.event("raise", {"pos": w.beasts[-1].pos, "id": f.id, "what": kind})


## One at a time, and never on someone already reeling: the rival always gets a moment to answer.
static func _may(w, b: Dictionary, foe) -> bool:
	return b.cd == 0 and w.fighters[b.owner].drum == 0 and foe.invuln == 0 and foe.state in ["free", "squat", "attack", "block", "mend", "lift", "hurl", "dash", "stumble"]


static func _begin(w, b: Dictionary, act: String, foe) -> void:
	b.act = act
	b.st = 0
	b.bit = false
	b.turns += 1
	if absf(foe.pos.x - b.pos.x) > 6.0:
		b.face = 1 if foe.pos.x > b.pos.x else -1
	w.fighters[b.owner].drum = int(w.t.army.gap)


static func _rest(w, b: Dictionary) -> void:
	var f = w.fighters[b.owner]
	b.act = "run"
	b.st = 0
	b.cd = int(b.row.every / (f.boon.soldier_speed if f.reign > 0 else 1.0))


## A soldier's blow. It feeds neither the super nor the energy of its master.
static func _hit(w, b: Dictionary, foe, area: Rect2, what: String) -> bool:
	if foe == null or not area.intersects(foe.hurtbox()):
		return false
	var m: Dictionary = b.row[what].merged({"shot": {}, "needs": "none", "cls": "mage", "quiet": true})
	var res: String = foe.take_hit(m, b.kind + "_" + what, b.face, 1.0, w, area.get_center().y)
	if res == "parry":
		w._hurt_beast(b, 6.0, -b.face, 9.0)
	elif res != "none":
		w._landed(w.fighters[b.owner], foe, m, 1.0, res)
		foe.freeze = 2
	return res != "none"


static func _front(b: Dictionary, wide: float, top: float, tall: float) -> Rect2:
	return Rect2(b.pos + Vector2(-8.0 if b.face > 0 else 8.0 - wide, top), Vector2(wide, tall))


## A knight with the shield up takes a blow from the front and answers it. Returns true if it did.
static func parries(b: Dictionary, dir: int) -> bool:
	if b.kind != "knight" or b.act != "guard" or dir * b.face > 0:
		return false
	b.act = "counter"
	b.st = 0
	b.bit = false
	return true


static func step(w, b: Dictionary) -> void:
	var f = w.fighters[b.owner]
	var foe = w.rival(b.owner, b.pos)
	b.guard_cd = maxi(0, b.guard_cd - 1)
	var want := 0.0
	var mark: Variant = w.mark_of(b.owner)
	if mark != null and not b.act in ["rise", "reel", "rally"]:
		b.act = "rally"
		b.st = 0
	match b.act:
		"rise":
			if b.st > b.row.rise:
				b.act = "run"
		"reel":
			want = b.vel.x * 0.92
			if b.st > 22:
				b.act = "run"
		"rally":  # everyone to the mark for the last blow
			if mark == null:
				b.act = "run"
			else:
				if b.kind == "wyvern":
					b.vel = b.vel.lerp((mark + Vector2(0, -130) - b.pos).limit_length(10.0), 0.2)
				want = clampf((mark.x - b.pos.x) * 0.2, -8.0, 8.0) if b.st > 12 else 0.0
				if absf(want) > 0.5:
					b.face = 1 if want > 0.0 else -1
		_:
			if foe == null:
				b.act = "run"
			else:
				want = {"knight": _knight, "hound": _hound, "giant": _giant, "wyvern": _wyvern}[b.kind].call(w, b, f, foe)
	if b.kind == "wyvern":
		if b.act in ["reel", "rise"]:
			b.vel = b.vel * 0.9 + Vector2(0, -0.12 if b.act == "rise" else 0.05)
		b.pos += b.vel
		return
	_walk(w, b, want, foe)


static func _knight(w, b: Dictionary, f, foe) -> float:
	var to: Vector2 = foe.pos - b.pos
	match b.act:
		"slash":
			for i in 3:
				if b.st == [14, 30, 48][i]:
					_hit(w, b, foe, _front(b, 82, -72, 66), "finish" if i == 2 else "cut")
			if b.act == "slash" and b.st > 68:
				_rest(w, b)
			return b.face * 2.2 if b.st < 48 else 0.0
		"lunge":
			if b.st in range(18, 30) and not b.bit:
				b.bit = _hit(w, b, foe, _front(b, 76, -62, 40), "lunge")
			if b.act == "lunge" and b.st > 48:
				_rest(w, b)
			return b.face * 9.5 if b.st in range(16, 30) else 0.0
		"guard":
			if b.st > 34:
				b.act = "run"
			return 0.0
		"counter":
			if b.st == 9:
				_hit(w, b, foe, _front(b, 84, -76, 70), "counter")
			if b.act == "counter" and b.st > 28:
				_rest(w, b)
			return 0.0
	_look(b, to)
	var near: bool = absf(to.y) < 56.0
	if foe.state == "attack" and foe.st < foe.move.windup and foe.face * to.x < 0.0 and near and absf(to.x) < 105.0 and b.guard_cd == 0 and b.grounded:
		b.act = "guard"
		b.st = 0
		b.guard_cd = int(b.row.guard_every)
		return 0.0
	if near and b.grounded and _may(w, b, foe):
		if absf(to.x) < 64.0:
			_begin(w, b, "slash", foe)
			return 0.0
		if absf(to.x) > 100.0 and absf(to.x) < 190.0:
			_begin(w, b, "lunge", foe)
			return 0.0
	var close: bool = foe.pos.distance_to(f.pos) < 170.0  # his master is in danger
	return signf(to.x) * b.row.speed * (1.3 if close else 1.0) if absf(to.x) > 46.0 else 0.0


static func _hound(w, b: Dictionary, _f, foe) -> float:
	var to: Vector2 = foe.pos - b.pos
	match b.act:
		"crouch":
			if b.st >= 14:
				b.act = "leap"
				b.st = 0
				b.vel = Vector2(clampf(to.x / 16.0, -11.0, 11.0), clampf(to.y / 16.0 - 3.6, -13.0, -3.6))
				b.grounded = false
			return 0.0
		"leap":
			if not b.bit:
				b.bit = _hit(w, b, foe, box(b).grow(4), "bite")
			if b.act == "leap" and b.st > 5 and b.grounded:
				b.act = "rake" if absf(to.x) < 60.0 and absf(to.y) < 40.0 else "run"
				b.st = 0
				_look(b, to)
				if b.act == "run":
					_rest(w, b)
			return b.vel.x
		"rake":
			if b.st in [16, 26]:
				_hit(w, b, foe, _front(b, 66, -44, 44), "claw")
			if b.act == "rake" and b.st > 40:
				_rest(w, b)
			return b.face * 1.5
	_look(b, to)
	if b.grounded and _may(w, b, foe) and absf(to.x) < 150.0 and absf(to.x) > 24.0 and to.y > -210.0 and to.y < 40.0:
		_begin(w, b, "crouch", foe)
		return 0.0
	var fleeing: bool = foe.vel.x * to.x > 0.0 and absf(foe.vel.x) > 2.0 and absf(to.x) > 160.0
	var goal: float = foe.pos.x - foe.face * 88.0  # round to the back
	return signf(goal - b.pos.x) * b.row.speed * (1.25 if fleeing else 1.0) if absf(goal - b.pos.x) > 14.0 else 0.0


static func _giant(w, b: Dictionary, f, foe) -> float:
	var to: Vector2 = foe.pos - b.pos
	if b.act == "slam":
		if b.st == int(b.row.windup):
			w.event("beast_slam", {"pos": b.pos + Vector2(b.face * 40, 0), "shadow": true})
			_hit(w, b, foe, Rect2(b.pos + Vector2(-b.row.reach, -46), Vector2(b.row.reach * 2.0, 50)), "slam")
		if b.act == "slam" and b.st > b.row.windup + 32:
			_rest(w, b)
		return 0.0
	_look(b, to)
	if b.grounded and _may(w, b, foe) and absf(to.x) < b.row.reach - 14.0 and absf(to.y) < 44.0:
		_begin(w, b, "slam", foe)
		return 0.0
	var goal: float = foe.pos.x
	if f.state == "mend" or foe.pos.distance_to(f.pos) < 300.0:  # stands between the two
		goal = f.pos.x + clampf((foe.pos.x - f.pos.x) * 0.5, -90.0, 90.0)
	return signf(goal - b.pos.x) * b.row.speed * (1.7 if f.state == "mend" else 1.0) if absf(goal - b.pos.x) > 10.0 else 0.0


static func _wyvern(w, b: Dictionary, _f, foe) -> float:
	var to: Vector2 = foe.pos + Vector2(0, -36) - b.pos
	match b.act:
		"dive":
			if b.st < 18:
				b.vel = b.vel.lerp(Vector2(-b.face * 1.5, -2.0), 0.2)
				b.aim = to.normalized()
			elif b.st < 46:
				b.vel = b.aim * 11.5
				if not b.bit:
					b.bit = _hit(w, b, foe, box(b).grow(6), "dive")
				if b.act == "dive" and (b.bit or b.pos.y > -8.0 and absf(b.pos.x) < w.t.stage.half_width):
					_rest(w, b)
			elif b.act == "dive":
				_rest(w, b)
			return 0.0
		"breath":
			b.vel *= 0.86
			if b.st >= 26 and b.st < 62 and b.st % 12 == 2:
				var from: Vector2 = b.pos + Vector2(b.face * 28, -16)
				var way: Vector2 = breath_way(b)
				var mid: Vector2 = foe.pos + Vector2(0, -30)
				if Geometry2D.get_closest_point_to_segment(mid, from, from + way * b.row.length).distance_to(mid) < 36.0:
					_hit(w, b, foe, foe.hurtbox(), "flame")
			if b.act == "breath" and b.st > 76:
				_rest(w, b)
			return 0.0
	_look(b, to)
	var side := -1.0 if to.x > 0.0 else 1.0
	var perch := Vector2(foe.pos.x + side * 135.0, clampf(foe.pos.y - 165.0, -420.0, -130.0) + sin(b.age * 0.05) * 10.0)
	b.vel = b.vel.lerp(((perch - b.pos) * 0.06).limit_length(b.row.speed), 0.12)
	if b.pos.distance_to(perch) < 70.0 and _may(w, b, foe):
		_begin(w, b, "dive" if not foe.grounded or b.turns % 2 == 0 else "breath", foe)
	return 0.0


## Slanting down to the ground in front.
static func breath_way(b: Dictionary) -> Vector2:
	return Vector2(b.face * 0.7, 0.72).normalized()


static func _look(b: Dictionary, to: Vector2) -> void:
	if absf(to.x) > 10.0:
		b.face = 1 if to.x > 0.0 else -1


## Floors, jumps between platforms, and room for each other.
static func _walk(w, b: Dictionary, want: float, foe) -> void:
	var stage: Dictionary = w.t.stage
	var g: float = w.t.global.gravity
	var hunts: bool = b.act == "run" and foe != null and absf(foe.pos.x) < stage.half_width
	if hunts and b.grounded and foe.grounded and foe.pos.y < b.pos.y - 60.0 and absf(foe.pos.x - b.pos.x) < 150.0:
		b.vel.y = -minf(14.2, sqrt(2.0 * g * (b.pos.y - foe.pos.y + 16.0)))
	b.vel.x = move_toward(b.vel.x, want, 1.2 if b.act != "leap" else 0.0)
	b.vel.y = minf(b.vel.y + g, w.t.global.max_fall)
	var from: Vector2 = b.pos
	var inside: bool = absf(from.x) <= stage.half_width and from.y <= 0.0
	b.pos += b.vel
	if b.grounded:
		for o in w.beasts:
			var gap: float = b.pos.x - o.pos.x
			if o.n != b.n and o.owner == b.owner and o.kind != "wyvern" and absf(gap) < 38.0 and absf(o.pos.y - b.pos.y) < 30.0:
				b.pos.x += (1.3 if gap > 0.0 or gap == 0.0 and b.n > o.n else -1.3)
	if inside and b.act != "reel":  # only a blow takes one over the edge
		b.pos.x = clampf(b.pos.x, 10.0 - stage.half_width, stage.half_width - 10.0)
	b.grounded = false
	for p in [[0.0, 0.0, stage.half_width]] + stage.platforms:
		var through: bool = p[1] < 0.0 and hunts and foe.pos.y > p[1] + 40.0
		if b.vel.y > 0.0 and not through and from.y <= p[1] + 0.01 and b.pos.y >= p[1] and absf(b.pos.x - p[0]) <= p[2]:
			b.pos.y = p[1]
			b.vel.y = 0.0
			b.grounded = true
			break
