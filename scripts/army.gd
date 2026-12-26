# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Sun Jino's soldiers: which one comes next, and how each of the three thinks. They live in world.beasts,
## so every blow, shot and space already reaches them. Rules only, no drawing.

const SIZE := {"iris": Vector2(40, 84), "ant": Vector2(44, 88), "lion": Vector2(52, 98)}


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
				if e.pos.distance_to(f.pos) >= w.t.army.echo_reach:
					continue
				if e.fallen:
					return {"kind": kind, "price": 0.0, "echo": e}
				if near.is_empty() or e.pos.distance_to(f.pos) < near.pos.distance_to(f.pos):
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
	var master = w.fighters[b.owner]
	var power := 1.0
	if master.shady() and master.reign > 0 and master.pos.distance_to(b.pos) <= master.boon.domain:
		power = master.boon.domain_power
	var res: String = foe.take_hit(m, b.kind + "_" + what, b.face, power, w, area.get_center().y)
	if res == "parry":
		w._hurt_beast(b, 6.0, -b.face, 9.0)
	elif res != "none":
		w._landed(master, foe, m, power, res)
		foe.freeze = 2
	return res != "none"


static func _front(b: Dictionary, wide: float, top: float, tall: float) -> Rect2:
	return Rect2(b.pos + Vector2(-8.0 if b.face > 0 else 8.0 - wide, top), Vector2(wide, tall))


## Iris with his sword up takes a blow from the front and answers it. Returns true if it did.
static func parries(b: Dictionary, dir: int) -> bool:
	if b.kind != "iris" or b.act != "guard" or dir * b.face > 0:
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
				want = clampf((mark.x - b.pos.x) * 0.2, -8.0, 8.0) if b.st > 12 else 0.0
				if absf(want) > 0.5:
					b.face = 1 if want > 0.0 else -1
		_:
			if foe == null:
				b.act = "run"
			else:
				want = {"iris": _iris, "ant": _ant, "lion": _lion}[b.kind].call(w, b, f, foe)
	_walk(w, b, want, foe)


## The quick one: three cuts, a lunge, and a guard that answers.
static func _iris(w, b: Dictionary, f, foe) -> float:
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


## Claws: goes round to the back, leaps at whoever flies or runs, rakes three times.
static func _ant(w, b: Dictionary, _f, foe) -> float:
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
			if b.st in [16, 26, 36]:
				_hit(w, b, foe, _front(b, 70, -76, 70), "claw")
			if b.act == "rake" and b.st > 52:
				_rest(w, b)
			return b.face * 1.5
	_look(b, to)
	if b.grounded and _may(w, b, foe) and absf(to.x) < 150.0 and absf(to.x) > 24.0 and to.y > -210.0 and to.y < 40.0:
		_begin(w, b, "crouch", foe)
		return 0.0
	var fleeing: bool = foe.vel.x * to.x > 0.0 and absf(foe.vel.x) > 2.0 and absf(to.x) > 160.0
	var goal: float = foe.pos.x - foe.face * 88.0  # round to the back
	return signf(goal - b.pos.x) * b.row.speed * (1.25 if fleeing else 1.0) if absf(goal - b.pos.x) > 14.0 else 0.0


## Big Lion: slow, and hard to get away from. The whip drags them in and pins them; what is close gets the sweep.
static func _lion(w, b: Dictionary, f, foe) -> float:
	var to: Vector2 = foe.pos - b.pos
	match b.act:
		"lash":
			if b.st >= b.row.windup and b.st < b.row.windup + 5 and not b.bit:
				b.bit = _hit(w, b, foe, _front(b, b.row.reach, -76, 62), "lash")
				if b.bit and b.act == "lash" and foe.state == "hitstun":  # hauled in, not thrown away
					foe.vel = Vector2(clampf(-to.x * 0.07, -11.0, 11.0), -3.0)
			if b.act == "lash" and b.st > b.row.windup + 34:
				_rest(w, b)
			return 0.0
		"sweep":
			if b.st == 34:
				_hit(w, b, foe, _front(b, 104, -84, 80), "sweep")
			if b.act == "sweep" and b.st > 72:
				_rest(w, b)
			return 0.0
	_look(b, to)
	if b.grounded and _may(w, b, foe) and absf(to.y) < 60.0 and absf(to.x) < b.row.reach - 16.0:
		_begin(w, b, "sweep" if absf(to.x) < 78.0 else "lash", foe)
		return 0.0
	var goal: float = foe.pos.x - signf(to.x) * 120.0
	if f.state == "mend":  # stands between the two while his master heals
		goal = f.pos.x + clampf((foe.pos.x - f.pos.x) * 0.5, -90.0, 90.0)
	return signf(goal - b.pos.x) * b.row.speed if absf(goal - b.pos.x) > 14.0 else 0.0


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
			if o.n != b.n and o.owner == b.owner and absf(gap) < 38.0 and absf(o.pos.y - b.pos.y) < 30.0:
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
