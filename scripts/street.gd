# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-28
extends RefCounted
## What stands on a stage and can be wrecked, and the wreckage people fight with. Rules only; Town draws it.
## A prop: {n, kind, x, hp, full, flash, bump}. What is wrecked is gone for the match. Small ones can be taken whole. Wreckage lies in world.items as
## {n, scrap (its kind), uses, ...}, next to the severed limbs.


## A stage whose floors can break needs its own copy of them.
static func own(tuning: Dictionary) -> Dictionary:
	if not tuning.stage.has("props"):
		return tuning
	var copy := tuning.duplicate()
	copy.stage = tuning.stage.duplicate(true)
	return copy


static func build(w) -> void:
	w.props = []
	for row in w.t.stage.get("props", []):
		w.shot_count += 1
		var hp := float(w.t.scrap.props[row[0]].hp)
		w.props.append({"n": w.shot_count, "kind": row[0], "x": float(row[1]), "hp": hp, "full": hp, "flash": 0, "bump": 0})
	floors(w)


## The roofs of whatever still stands. What lay on one that is gone falls.
static func floors(w) -> void:
	if not w.t.stage.has("props"):
		return
	w.t.stage.platforms = []
	for p in w.props:
		var row: Dictionary = w.t.scrap.props[p.kind]
		if p.hp > 0.0 and row.has("roof"):
			w.t.stage.platforms.append([p.x, -float(row.roof), float(row.wide) / 2.0])
	for list in [w.items, w.lights]:
		for i in list:
			if i.pos.y < -1.0:
				i.still = false


static func boxes(w, p: Dictionary) -> Array:
	var row: Dictionary = w.t.scrap.props[p.kind]
	return row.get("parts", [[-row.wide / 2.0, -row.tall, row.wide, row.tall]]).map(func(b): return Rect2(p.x + b[0], b[1], b[2], b[3]))


## A blow over an area: what stands there, and what lies there, remains too. marks: what this blow has touched already.
static func strike(w, area: Rect2, dmg: float, marks: Array) -> void:
	for p in w.props.duplicate():
		var mark := "prop%d" % p.n
		if p.hp > 0.0 and dmg > 0.0 and not marks.has(mark) and boxes(w, p).any(func(b): return b.intersects(area)):
			marks.append(mark)
			hurt(w, p, dmg, area.get_center())
	for i in w.items.duplicate():
		var mark := "item%d" % i.n
		if i.still and dmg > 0.0 and not marks.has(mark) and lying(i).intersects(area):
			marks.append(mark)
			i.hp = i.get("hp", toughness(w, i)) - dmg
			if i.hp <= 0.0:
				w.items.erase(i)
				if i.has("scrap"):
					w.event("scrap_gone", {"pos": i.pos, "scrap": i.scrap})
				else:
					w.event("remains_gone", {"pos": i.pos, "id": i.id, "big": i.limb in ["body", "top", "bottom"]})


static func lying(i: Dictionary) -> Rect2:
	var wide := 34.0 if i.has("scrap") or i.limb in ["body", "top", "bottom"] else 16.0
	return Rect2(i.pos - Vector2(wide, 30), Vector2(wide * 2.0, 30))


static func toughness(w, i: Dictionary) -> float:
	return float(w.t.scrap.kinds[i.scrap].hp if i.has("scrap") else w.t.scrap.remains["body" if i.limb in ["body", "top", "bottom"] else "limb"])


static func make(w, kind: String) -> Dictionary:
	w.shot_count += 1
	return {"n": w.shot_count, "scrap": kind, "uses": int(w.t.scrap.kinds[kind].uses), "limb": "", "id": -1, "turn": 0.0}


## The nearest thing small enough to be picked up as it stands.
static func whole(w, f, x: float) -> Dictionary:
	var best := {}
	for p in w.props:
		if w.t.scrap.props[p.kind].has("take") and w._near(f, Vector2(p.x, 0)) and (best.is_empty() or absf(p.x - x) < absf(best.x - x)):
			best = p
	return best


static func hurt(w, p: Dictionary, dmg: float, at: Vector2) -> void:
	var row: Dictionary = w.t.scrap.props[p.kind]
	p.hp -= dmg
	p.flash = 8
	w.event("chipped", {"pos": Vector2(clampf(at.x, p.x - row.wide / 2.0, p.x + row.wide / 2.0), clampf(at.y, -row.tall, 0.0)), "prop": p.kind})
	if p.hp > 0.0:
		return
	p.hp = 0.0
	w.props.erase(p)
	w.event("wreck", {"pos": Vector2(p.x, -row.tall / 2.0), "prop": p.kind, "size": Vector2(row.wide, row.tall)})
	floors(w)
	for i in row.drops.size():
		var off: float = (i + 0.5) / row.drops.size() - 0.5
		w._drop(make(w, row.drops[i]), Vector2(p.x + off * row.wide * 0.7, -row.tall * 0.6), Vector2(off * 5.0, -5.5 - i % 2))


static func step(w) -> void:
	for p in w.props.duplicate():
		p.flash = maxi(0, p.flash - 1)
		p.bump = maxi(0, p.bump - 1)
		for f in w.fighters:  # someone thrown into it
			if p.hp > 0.0 and p.bump == 0 and f.state == "hitstun" and f.vel.length() > w.t.scrap.driven.speed and boxes(w, p).any(func(b): return b.intersects(f.hurtbox())):
				p.bump = 30
				hurt(w, p, w.t.scrap.driven.dmg, f.pos + Vector2(0, -36))


## Someone at arm's length of a closed street: held in, never lost.
static func hold_in(w) -> void:
	var edge: float = w.t.stage.half_width - 15.0
	for b in w.fighters + w.beasts:
		b.pos.x = clampf(b.pos.x, -edge, edge)
		if b.pos.y < w.t.stage.blast_top:
			b.pos.y = w.t.stage.blast_top
			b.vel.y = maxf(b.vel.y, 0.0)
	for i in w.items:
		if absf(i.pos.x) > edge:
			i.pos.x = clampf(i.pos.x, -edge, edge)
			i.vel.x *= -0.5


# ---- in the hands ----------------------------------------------------------
## A swing as heavy and as long as what is swung.
static func fit(w, move: Dictionary, item: Dictionary) -> Dictionary:
	var k: Dictionary = w.t.scrap.kinds[item.scrap]
	var b: Array = move.box.duplicate()
	b[2] += k.reach
	return move.merged({"box": b, "dmg": move.dmg * k.dmg, "windup": move.windup + k.heavy, "recover": move.recover + k.heavy, "kb": move.kb + k.kb}, true)


## It leaves the hand as a missile.
static func load_shot(w, s: Dictionary, item: Dictionary) -> void:
	s.item = item
	if not item.has("scrap"):
		return
	var k: Dictionary = w.t.scrap.kinds[item.scrap]
	item.uses -= 2
	s.move = s.move.merged({"name": k.name, "dmg": k.hurl, "kb": 6.0 + k.kb, "impact": 2, "part": "torso"}, true)
	s.size = Vector2(k.long * 0.8, 34)


## A blow landed with it: it does not last for ever.
static func wear(w, f) -> void:
	f.item.uses -= 1
	if f.item.uses <= 0:
		w.event("scrap_gone", {"pos": f.pos + Vector2(f.face * 40, -50), "scrap": f.item.scrap})
		f.item = {}


## Before the blow everyone in front is drawn into its reach.
static func gather(w, f) -> void:
	w.event("art_pull", {"pos": f.pos + Vector2(f.face * 50, -46), "id": f.id})
	for d in w.fighters:
		var gap: float = (d.pos.x - f.pos.x) * f.face
		if d.id == f.id or d.gone() or d.invuln > 0 or d.state in ["held", "ledge", "climb", "roll", "block"] or w.apart(f, d) or gap < 0.0 or gap > f.move.gather or absf(d.pos.y - f.pos.y) > 110.0:
			continue
		d.shove.x = -f.face * maxf(0.0, gap - 46.0) * 0.16  # friction takes 16% of it each frame
