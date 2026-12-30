# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## The fight: any number of fighters, their shots, hits, falls and the winner.

const Fighter := preload("res://scripts/fighter.gd")
const Army := preload("res://scripts/army.gd")
const Street := preload("res://scripts/street.gd")

var t: Dictionary
var fighters: Array = []
var shots: Array = []
var events: Array = []     ## things the view draws or plays; it empties the list
var frame := 0
var items: Array = []      ## severed limbs lying around: {n, id, limb, pos, vel, turn, still}
var props: Array = []      ## what stands on the stage and can be wrecked, see Street
var lights: Array = []     ## upgrades to take: {n, what, pos, age, still}
var next_light := 0
var beasts: Array = []     ## Sukana's pair: {n, owner, kind arito|maho, pos, vel, face, hp, age, cd, act, st, flash, grounded}
var crowns := []           ## a fallen Maho's wheel on its way to Sukana: {owner, pos, vel, seen, turn, wheel}
var realms := []           ## the round spaces a super opens, oldest first: {owner, move, age, pos, r, caught, spared, hp and side of its wall, blades}
var echoes := []           ## shadows left where a limb or a beast fell: {pos, age}
var nights := []           ## Sun Jino's super while it lasts: {owner, age, row, mark}
var strain := 0.0          ## two of them pressing on each other: 1 = about to shatter
var shot_count := 0
var rng := RandomNumberGenerator.new()
var practice := false       ## a training fight: no life is lost and no level either
var over := false
var winner := -1


func _init(tuning: Dictionary, people: Array, p_seed := 1) -> void:
	t = Street.own(tuning)
	rng.seed = p_seed
	next_light = int(t.lights.first)
	for i in people.size():
		var f = Fighter.new(i, people[i], t)
		f.face = 1 if i % 2 == 0 else -1
		f.pos = Vector2(-f.face * (t.stage.spawn_x + 190.0 * (i / 2)), 0)
		fighters.append(f)
	Street.build(self)


func use_tuning(tuning: Dictionary) -> void:
	t = Street.own(tuning)
	Street.floors(self)
	for f in fighters:
		f.use_tuning(t)


func event(kind: String, data: Dictionary) -> void:
	data.kind = kind
	events.append(data)


func step(inputs: Array) -> void:
	frame += 1
	for f in fighters:
		f.drum = maxi(0, f.drum - 1)
		f.recruit = Army.recruit(self, f)
	for i in fighters.size():
		fighters[i].step(inputs[i], self)
	_holding()
	_step_realms()
	_leashes()
	_flurries()
	_tugs()
	_step_late()
	_step_walls()
	_step_nights()
	for e in echoes:
		e.age += 1
	echoes = echoes.filter(func(e): return e.age < t.army.echo_stay)
	_clashes()
	_fuse_orbs()
	_melee()
	_cones()
	_fields()
	_step_beasts()
	_step_crowns()
	_step_shots()
	_step_lights()
	_step_items()
	Street.step(self)
	if t.stage.get("walled", false):
		Street.hold_in(self)
	if not over:
		_falls()


func _melee() -> void:
	var hits := []  # collected first, so two blows on the same frame trade
	for a in fighters:
		for box in a.melee_boxes():
			for b in beasts.duplicate():
				if b.owner != a.id and not a.hit_ids.has(-b.n) and box.intersects(_beast_box(b)):
					a.hit_ids.append(-b.n)
					if b.kind == "maho" and not a.move.has("whirl") and absf(b.pos.x - fighters[b.owner].pos.x) < 80.0 and (b.pos.x - a.pos.x) * (fighters[b.owner].pos.x - a.pos.x) > 0.0:
						a.hit_ids.append(b.owner)  # it took the blow for its master
					a.freeze = int(t.global.hit_pause)
					a.connected = true
					_hurt_beast(b, a.move.dmg * a.power(), a.face, a.move.kb, a.move_id)
			if _strike_walls(a, box, a.move.dmg * a.power(), a.hit_ids):
				a.freeze = int(t.global.hit_pause)
			for d in fighters:
				if d.id != a.id and not a.hit_ids.has(d.id) and not apart(a, d) and box.intersects(d.hurtbox()):
					a.hit_ids.append(d.id)
					var behind: bool = a.edge > 1.0 and (a.pos.x - d.pos.x) * d.face < 0.0  # unseen, and from the back
					hits.append([a, d, a.move, a.move_id, a.power() * a.clash * a.edge * (a.me.stealth.back if behind else 1.0), box.get_center().y, behind])
	for h in hits:
		var a = h[0]
		var d = h[1]
		var dir: int = a.face if h[2].get("both", false) == false else (1 if d.pos.x >= a.pos.x else -1)
		var string: Dictionary = a.combo if t.classes[a.me.main].get("strikes", {}).has(h[3]) or a.role_links.has(h[3]) else {}
		var last := false
		if not string.is_empty():  # a long string fades, and its last blow throws them clear
			h[4] *= maxf(string.least, 1.0 - string.fade * maxf(0.0, d.strung + 1 - string.from))
			last = d.strung + 1 >= string.hits
			if last:
				h[2] = h[2].merged({"kb": maxf(h[2].kb, string.throw), "hold": 0}, true)
		if h[2].has("armored_damage") and d.armor > 0:
			h[2] = h[2].merged({"dmg": h[2].armored_damage}, true)
		# Only the jab meeting its own returning passenger gets the heavy finish.
		var red := red_carry(a) if h[3] == "j1" else {}
		var pulse: bool = red.has("loop") and red.caught == d.id
		if pulse:
			h[2] = h[2].merged(red.loop.row.punch, true)
		var res: String = d.take_hit(h[2], h[3], dir, h[4], self, h[5])
		if res == "hit" and not string.is_empty():
			d.strung += 1
			if last:
				d.invuln = maxi(d.invuln, int(string.safe))
		if res == "parry":
			if not a.gone():
				a.stun = int(t.global.parry_stun)
				a.set_state("daze")
			d.meter = minf(100.0, d.meter + 15.0)
		elif res != "none":
			_landed(a, d, h[2], h[4], res)
			if res == "hit" and pulse:
				red.spent = true
				red.life = 0
				event("pulse", {"pos": d.pos + Vector2(0, -40), "dir": dir})
			if res == "hit" and h[2].has("web") and a.me.has("kiln") and d.grounded and not d.gone():
				_pincer(a, d, dir)
			if res == "hit" and h[6]:
				event("crit", {"pos": d.pos, "id": a.id})
			if res == "block" and d.state == "block" and d.me.get("untouched", false):
				a.shove = Vector2(-dir * 5.0, 0)


# ---- fire and beasts -------------------------------------------------------
## One blast: a front of fire leaves the hands and each body takes it once, as it goes by.
func _cones() -> void:
	const LOOSED := 99  # in hit_ids: neither a fighter nor a beast
	for a in fighters:
		if a.state != "attack" or not a.move.has("cone"):
			continue
		var c: Dictionary = a.move.cone
		var since: int = a.st - int(a.move.windup)
		if since < 0 or since >= a.move.active:
			continue
		var from: Vector2 = a.pos + Vector2(a.face * 26.0, -46)
		if not a.hit_ids.has(LOOSED):
			a.hit_ids.append(LOOSED)
			_strike_walls(a, Rect2(from + Vector2(minf(0.0, a.face * c.length), -20), Vector2(c.length, 40)), a.move.dmg * a.power(), a.hit_ids)
			event("blaze", {"white": a.move.has("white_fire"), "pos": from, "id": a.id, "face": a.face, "length": c.length, "spread": c.spread, "spreads": c.spreads})
		var reach: float = c.length * minf(1.0, (since + 1) / float(c.spreads)) + 12.0
		var inside := func(p: Vector2) -> bool:
			var ahead: float = (p.x - from.x) * a.face
			return ahead > -14.0 and ahead < reach and absf(p.y - from.y) < 34.0 + ahead * c.spread
		for b in beasts.duplicate():
			if b.owner != a.id and not a.hit_ids.has(-b.n) and inside.call(b.pos + Vector2(0, -20)):
				a.hit_ids.append(-b.n)
				if b.kind == "maho" and (b.pos.x - a.pos.x) * (fighters[b.owner].pos.x - b.pos.x) > 0.0:
					a.hit_ids.append(b.owner)
				_hurt_beast(b, a.move.dmg * a.power(), a.face, a.move.kb, a.move_id)
		var m: Dictionary = a.move.duplicate()
		m.shot = {}  # it is not a blow of the hand: the caster does not pause with it
		for d in fighters:
			if d.id == a.id or a.hit_ids.has(d.id) or apart(a, d) or not inside.call(d.pos + Vector2(0, -36)):
				continue
			var res: String = d.take_hit(m, "kp", a.face, a.power(), self)
			if res == "none":
				continue
			a.hit_ids.append(d.id)
			if res == "parry":
				a.stun = int(t.global.parry_stun)
				a.set_state("daze")
				break
			_landed(a, d, m, a.power(), res)


## A horizontal cut resolves once. Jump above the line, roll, or interrupt the sign.
func split_line(f) -> void:
	var r: Dictionary = f.move.split
	var start: Vector2 = f.pos + Vector2(0, -43)
	var end: Vector2 = start + Vector2(f.face * r.reach, 0)
	var area := Rect2(start.min(end) - Vector2(0, r.height * 0.5), Vector2(r.reach, r.height))
	_strike_walls(f, area, f.move.dmg, [])
	event("split", {"pos": start, "to": end, "id": f.id})
	for b in beasts.duplicate():
		if b.owner != f.id and area.intersects(_beast_box(b)):
			_hurt_beast(b, f.move.dmg, f.face, 12.0, "lf")
	for d in fighters:
		if d.id == f.id or d.gone() or d.invuln > 0 or apart(f, d) or not area.intersects(d.hurtbox()):
			continue
		f.stats.dealt += f.move.dmg
		lose_life(d, "cleave", f.face)


## Fault Web opens two fixed shadows. Leave busy beasts, ledges and domain walls alone.
func _pincer(f, d, dir: int) -> void:
	var row: Dictionary = f.me.kiln.pincer
	for b in beasts:
		if b.owner != f.id or b.kind not in ["maho", "arito"] or b.act != "run" or _split_by_wall(b, d):
			continue
		var side := dir if b.kind == "maho" else -dir
		var at: Vector2 = d.pos + Vector2(side * row[b.kind], 0)
		if _parted(at + Vector2(0, -40), d):
			continue
		for floor_row in [[0.0, 0.0, t.stage.half_width]] + t.stage.platforms:
			if absf(at.y - floor_row[1]) > 0.1 or absf(at.x - floor_row[0]) > floor_row[2] - 12:
				continue
			event("pincer", {"pos": at, "from": b.pos, "dir": -side, "life": int(row.rise)})
			b.pos = at
			b.vel = Vector2.ZERO
			b.face = -side
			b.act = "flank"
			b.st = 0
			b.rise = int(row.rise)
			break


## Both hunt until killed or their master falls. Each fighter gets one pact per match.
func call_beasts(f) -> void:
	for kind in ["arito", "maho"]:
		shot_count += 1
		beasts.append({"n": shot_count, "owner": f.id, "kind": kind, "pos": f.pos + Vector2(f.face * (62 if kind == "maho" else -40), -6), "vel": Vector2.ZERO, "face": f.face, "adapt": int(f.move.beasts.adapt), "seen": {}, "turn": 0, "wheel": 0.0, "hug_cd": 60,
			"hp": f.move.beasts[kind + "_hp"], "row": f.move.beasts, "age": 0, "cd": 30, "act": "rise", "st": 0, "flash": 0, "grounded": false, "bit": false, "full": f.move.beasts[kind + "_hp"]})
		event("beast", {"pos": beasts[-1].pos, "id": f.id})


# ---- Yunta's phantom -------------------------------------------------------
func call_phantom(f) -> void:
	var row: Dictionary = f.move.phantom if f.move.has("phantom") else f.cfg.moves.ld.phantom
	shot_count += 1
	f.phantom = {"n": shot_count, "owner": f.id, "kind": "phantom", "pos": _behind(f), "vel": Vector2.ZERO, "face": f.face, "hp": float(row.hp), "full": float(row.hp), "row": row,
		"age": 0, "cd": 40, "act": "rise", "st": 0, "flash": 0, "seen": {}, "turn": 0, "wheel": 0.0, "hug_cd": 0, "grounded": false}
	f.phantom_called = true
	beasts.append(f.phantom)
	event("phantom", {"pos": f.phantom.pos, "id": f.id})


func _behind(f) -> Vector2:
	return f.pos + Vector2(-f.face * 46.0, -12.0)


## It gathers for a moment, then fires where its master was facing.
func order_beam(f) -> void:
	if f.phantom.is_empty():
		return
	f.phantom.merge({"act": "charge", "st": 0, "face": f.face, "order": f.move.order}, true)
	event("gather", {"pos": f.phantom.pos, "id": f.id})


## Sent at the nearest rival, claws out, whichever way he points. One right beside it is seized instead.
## With nobody left to hunt it goes the way he points.
func sic(f) -> void:
	var b: Dictionary = f.phantom
	if b.is_empty():
		return
	var foe = rival(f.id, b.pos)
	var seize: bool = foe != null and b.hug_cd == 0 and foe.pos.distance_to(b.pos) < b.row.hug.near and not _parted(b.pos + Vector2(0, -40), foe)
	b.merge({"act": "grasp" if seize else "rake", "st": 0, "way": f.cast_way(), "sic": f.move.sic, "fly": int(f.move.sic.frames), "bit": false}, true)
	if seize:
		b.face = 1 if foe.pos.x >= b.pos.x else -1
		b.hug_cd = int(b.row.hug.miss)
	elif b.way.x != 0.0:
		b.face = 1 if b.way.x > 0.0 else -1


func _split_by_wall(b: Dictionary, f) -> bool:
	return realms.any(func(it): return it.side.has(f.id) and it.side.has(-b.n) and it.side[f.id] != it.side[-b.n])


## Floats at his back, goes for a rival who comes near him, and is never far away.
func _step_phantom(b: Dictionary, f) -> void:
	var row: Dictionary = b.row
	if b.pos.distance_to(f.pos) > row.tether and b.act != "rake" or _split_by_wall(b, f):
		event("phantom", {"pos": b.pos, "id": f.id})
		b.pos = _behind(f)
		b.vel = Vector2.ZERO
		if b.act in ["hug", "grasp", "rake"]:
			_loosen(b)
			b.act = "run"
		for it in realms:
			it.side.erase(-b.n)
		event("phantom", {"pos": b.pos, "id": f.id})
	var foe = rival(f.id, b.pos)
	var near: bool = foe != null and foe.pos.distance_to(f.pos) < row.hunt and not _parted(b.pos + Vector2(0, -40), foe)
	var goal := _behind(f)
	match b.act:
		"rise":
			if b.st > 20:
				b.act = "run"
		"charge":
			goal = Vector2(b.pos.x, goal.y)
			if b.st == int(b.order.charge):
				var m: Dictionary = b.order.beam
				_shoot(f, m.shot, 0.0, b.pos + Vector2(b.face * m.shot.x, m.shot.y), 1.0, 1.0, {"move": m, "id": "kp", "face": b.face, "born": b.pos + Vector2(0, -40)})
			elif b.st > b.order.charge + b.order.beam.shot.life:
				b.act = "run"
		"rake":
			goal = b.pos
			if b.st == int(b.sic.windup) and foe != null:  # aimed once, as it leaves: who moves on slips it
				var to: Vector2 = foe.pos + Vector2(0, -10) - b.pos
				b.way = to.normalized()
				b.fly = clampi(ceili(to.length() / b.sic.speed) + 3, int(b.sic.frames), int(b.sic.far))
				b.face = 1 if to.x >= 0.0 else -1
			if b.st > b.sic.windup and b.st <= b.sic.windup + b.fly:
				b.vel = b.way * b.sic.speed
				b.pos += b.vel
				if absf(b.pos.x) < t.stage.half_width:
					b.pos.y = minf(b.pos.y, -4.0)
				if not b.bit and foe != null and not _parted(b.pos + Vector2(0, -40), foe) and Rect2(b.pos + Vector2(-46, -100), Vector2(92, 104)).intersects(foe.hurtbox()):
					b.bit = true
					_claw(b, f, foe, b.sic.claw)
				return
			if b.st > b.sic.windup + b.fly + 10:
				b.act = "run"
				b.cd = maxi(b.cd, 60)
		"grasp":  # arms wide, then shut. No block helps; a jump, a roll or a dash does
			if foe != null and b.st < row.hug.windup:
				goal = foe.pos + Vector2(-b.face * 30.0, -6.0)
			if b.st == int(row.hug.windup) and foe != null and foe.invuln == 0 and foe.state in ["free", "squat", "attack", "block", "hitstun", "daze", "stumble", "mend"] \
					and not _parted(b.pos + Vector2(0, -40), foe) and Rect2(b.pos + Vector2(-14 if b.face > 0 else -62, -84), Vector2(76, 90)).intersects(foe.hurtbox()):
				foe.set_state("held")
				foe.hug = b
				foe.struggle = 0
				foe.grounded = false
				foe.face = -b.face
				b.act = "hug"
				b.st = 0
				b.hug_cd = int(row.hug.every)
				event("hug", {"pos": foe.pos, "id": foe.id})
			elif b.st > row.hug.windup + 18:
				b.act = "run"
		"hug":
			goal = b.pos
			if foe == null or foe.hug.get("n", -1) != b.n:  # knocked out of its arms
				b.act = "run"
			elif b.st == int(row.hug.at):  # the teeth go in, and what he can do comes out
				b.act = "run"
				foe.set_state("daze")
				foe.stun = 10
				if f.vigorous():  # a thief's Phantom only bites
					f.borrow(foe, int(row.hug.keep), self)
				_claw(b, f, foe, row.hug.bite)
			else:
				foe.pos = b.pos + Vector2(b.face * 27.0, -2.0)
				foe.vel = Vector2.ZERO
		"reel":  # they broke out
			if b.st > 26:
				b.act = "run"
		"claw", "strike":  # strike: the blow after his own, dealt by _step_late
			if b.act == "claw" and b.st == int(row.windup) and near and Rect2(b.pos + Vector2(-10 if b.face > 0 else 10 - row.reach, -84), Vector2(row.reach, 84)).intersects(foe.hurtbox()):
				_claw(b, f, foe, row.claw)
			if b.st > row.windup + 14:
				b.act = "run"
				b.cd = maxi(b.cd, int(row.every))
		"run":
			b.face = f.face
			if near:
				var off: Vector2 = foe.pos - b.pos
				b.face = 1 if off.x >= 0.0 else -1
				goal = foe.pos + Vector2(-b.face * 48.0, -10.0)
				if b.cd == 0 and absf(off.x) < row.reach - 8.0 and absf(off.y) < 50.0:
					b.act = "claw"
					b.st = 0
	b.vel = b.vel.lerp((goal - b.pos).limit_length(row.hug.speed if b.act == "grasp" else row.speed), 0.2)
	b.pos += b.vel


## A blow of the Phantom's own.
func _claw(b: Dictionary, f, foe, row: Dictionary) -> void:
	var m: Dictionary = row.merged({"shot": {}, "needs": "none", "cls": "mage", "quiet": true})
	var res: String = foe.take_hit(m, "phantom", b.face, f.power(), self)
	if res == "parry":
		_hurt_beast(b, 4.0, -b.face)
	elif res != "none":
		_landed(f, foe, m, f.power(), res)


func _beast_box(b: Dictionary) -> Rect2:
	if b.kind == "phantom":
		return Rect2(b.pos + Vector2(-24, -92), Vector2(48, 88))
	if b.has("rank"):
		return Army.box(b)
	return Rect2(b.pos + Vector2(-24, -64), Vector2(48, 64)) if b.kind == "arito" else Rect2(b.pos + Vector2(-22, -84), Vector2(44, 84))


## Whoever wears the wheel learns a move from being hit by it: every repeat turns the wheel and hurts less, down to
## nothing. Returns the share of the damage that still gets through.
func adapt(wearer: Dictionary, by: String, at: Vector2, learn := true) -> float:
	if by in ["j1", "j2", "j3"]:
		by = "j"
	var full := int(wearer.adapt)
	var same: int = wearer.seen.get(by, 0)
	if learn:
		# Once inherited, the wheel retains only the most recently used attack families.
		if wearer.has("memory"):
			wearer.seen.erase(by)
			while wearer.seen.size() >= wearer.memory:
				wearer.seen.erase(wearer.seen.keys()[0])
		wearer.seen[by] = mini(same + 1, full)
		if same > 0:
			wearer.turn += 1
			event("adapt", {"pos": at, "done": same + 1 == full})
	return 1.0 - same / float(full)


## by: the move that struck.
func _hurt_beast(b: Dictionary, dmg: float, dir: int, kb := 3.0, by := "", learn := true) -> void:
	if b.kind == "maho" and by != "":
		var share := adapt(b, by, b.pos + Vector2(b.face * 3, -104), learn)
		dmg *= share
		if share == 0.0:
			kb = 0.0
	if b.has("rank"):
		if Army.parries(b, dir):
			event("beast_guard", {"pos": b.pos + Vector2(b.face * 20, -44)})
			return
		dmg *= fighters[b.owner].boon.soldier_taken if fighters[b.owner].reign > 0 else 1.0
	if b.kind == "phantom":  # too heavy to be thrown about
		dmg *= b.row.taken
	b.hp -= dmg
	b.flash = 8
	if b.kind != "phantom" and (b.kind in ["arito", "iris", "ant"] or kb >= (6.0 if b.kind == "maho" else 8.0)):  # only a heavy blow moves the guard
		b.vel = Vector2(dir * (2.0 + kb * (0.8 if b.kind == "arito" else 0.4)), -3.0)
		b.act = "reel"
		b.st = 0
	event("beast_hit", {"pos": b.pos + Vector2(0, -26), "dir": dir, "dmg": dmg})
	if b.hp <= 0.0 and beasts.has(b):
		echo(b.pos)
		for a in fighters:
			if a.id != b.owner:
				a.absorb("beast", b.pos + Vector2(0, -30), self)
		_end_beast(b)
		var f = fighters[b.owner]
		if b.kind == "phantom" and not f.gone():  # its death is felt
			f.umbra *= 1.0 - b.row.loss
			if f.held_by < 0 and not f.state in ["held", "hitstun", "daze"]:
				f.set_state("daze")
				f.stun = int(b.row.stun)
			event("phantom_lost", {"pos": b.pos, "id": f.id})


func _end_beast(b: Dictionary) -> void:
	_loosen(b)
	if b.kind == "maho" and not fighters[b.owner].gone() and fighters[b.owner].me.has("kiln"):  # no thief can wear his wheel
		var from: Vector2 = b.pos + Vector2(0, -108)
		from.y = minf(from.y, 120.0)  # thrown into the void, it still finds its way
		crowns.append({"owner": b.owner, "pos": from, "vel": Vector2(0, -7.0), "age": 0, "adapt": b.adapt, "seen": b.seen, "turn": b.turn, "wheel": b.wheel})
	if b.kind == "phantom":
		fighters[b.owner].phantom = {}
	beasts.erase(b)
	event("beast_gone", {"pos": b.pos, "shadow": b.has("rank")})


## The wheel of a fallen Maho rises, then flies to his master, who wears it from then on.
func _step_crowns() -> void:
	for c in crowns.duplicate():
		var f = fighters[c.owner]
		if f.gone():
			crowns.erase(c)
			continue
		c.age += 1
		var to: Vector2 = f.pos + Vector2(0, -98) - c.pos
		if c.age > 18:
			c.vel = c.vel.lerp(to.limit_length(minf(20.0, 4.0 + c.age * 0.3)), 0.25)
		else:
			c.vel *= 0.86
		c.pos += c.vel
		if c.age > 18 and to.length() < 14.0:
			crowns.erase(c)
			f.wheel = {"memory": maxi(1, int(f.me.kiln.memory)), "adapt": c.adapt, "seen": c.seen, "turn": c.turn, "wheel": c.wheel}
			while f.wheel.seen.size() > f.wheel.memory:
				f.wheel.seen.erase(f.wheel.seen.keys()[0])
			event("crown", {"pos": c.pos, "id": f.id})
	for f in fighters:
		if not f.wheel.is_empty():
			f.wheel.wheel = move_toward(f.wheel.wheel, f.wheel.turn, 0.07)


## Whoever it was hugging is free.
func _loosen(b: Dictionary) -> void:
	for d in fighters:
		if d.hug.get("n", -1) == b.n:
			let_go(d, false)


func _step_beasts() -> void:
	for b in beasts.duplicate():
		var f = fighters[b.owner]
		b.age += 1
		b.st += 1
		b.cd = maxi(0, b.cd - 1)
		b.flash = maxi(0, b.flash - 1)
		b.wheel = move_toward(b.wheel, b.turn, 0.07)
		b.hug_cd = maxi(0, b.hug_cd - 1)
		if b.act != "hug":  # struck while holding on
			_loosen(b)
		if f.gone() or b.pos.y > t.stage.blast_bottom:
			_end_beast(b)
			continue
		if b.kind == "phantom":
			_step_phantom(b, f)
			continue
		if b.has("rank"):
			Army.step(self, b)
			continue
		var foe = null
		for d in fighters:
			if d.id != b.owner and not d.gone() and (foe == null or d.pos.distance_to(b.pos) < foe.pos.distance_to(b.pos)):
				foe = d
		if b.kind == "arito" and b.age % int(b.row.regen_every) == 0 and b.hp < b.full:
			b.hp = minf(b.full, b.hp + b.row.regen)
			event("renew", {"pos": b.pos, "id": b.owner})
		var want := 0.0
		match b.act:
			"storm":
				if b.st == 20:
					event("bolt", {"pos": b.aim, "id": f.id})
					if foe != null and Rect2(b.aim - Vector2(38, 170), Vector2(76, 184)).intersects(foe.hurtbox()):
						var res: String = foe.take_hit(b.row.lightning, "bolt", b.face, 1.0, self)
						if res == "hit":
							_landed(f, foe, b.row.lightning, 1.0, res)
				if b.st >= 34:
					b.act = "run"
					b.cd = int(b.row.claw_every)
			"flank":
				if b.st >= b.rise:
					b.act = "raise" if b.kind == "maho" else "claw"
					b.st = 0
			"rise":
				if b.st > 24:
					b.act = "run"
			"reel":
				b.vel.x *= 0.92
				want = b.vel.x
				if b.st > 26:
					b.act = "run"
			"crouch":
				if b.st > 15:
					b.act = "leap"
					b.st = 0
					b.bit = false
					b.vel = Vector2(b.face * 9.0, -4.0)
					b.grounded = false
			"leap":
				want = b.face * 9.0
				if not b.bit and foe != null and _beast_box(b).intersects(foe.hurtbox()):
					b.bit = true
					var res: String = foe.take_hit(b.row.bite, "bite", b.face, 1.0, self, b.pos.y - 24.0)
					if res == "parry":
						_hurt_beast(b, 4.0, -b.face)
					elif res != "none":
						_landed(f, foe, b.row.bite, 1.0, res)
				if b.act == "leap" and b.st > 6 and b.grounded:
					b.act = "run"
					b.cd = int(b.row.every)
			"grasp":  # arms wide, then shut. No block helps; a jump, a roll or a dash does
				if b.st == int(b.row.hug.windup) and foe != null and foe.invuln == 0 and foe.state in ["free", "squat", "attack", "block", "hitstun", "daze", "stumble", "mend"] \
						and Rect2(b.pos + Vector2(-4 if b.face > 0 else -58, -60), Vector2(62, 58)).intersects(foe.hurtbox()) and foe.pos.y > b.pos.y - 24.0:
					foe.set_state("held")
					foe.hug = b
					foe.struggle = 0
					foe.grounded = false
					foe.face = -b.face
					b.act = "hug"
					b.st = 0
					event("hug", {"pos": foe.pos, "id": foe.id})
				elif b.st > b.row.hug.windup + 20:
					b.act = "run"
					b.cd = int(b.row.claw_every)
			"hug":
				b.cd = int(b.row.claw_every)
				if foe == null or foe.hug.get("n", -1) != b.n:  # knocked out of its arms
					b.act = "run"
			"claw":  # left, then right
				want = b.face * 2.0
				if b.st in [10, 22] and foe != null and Rect2(b.pos + Vector2(-8 if b.face > 0 else -62, -66), Vector2(70, 60)).intersects(foe.hurtbox()):
					var res: String = foe.take_hit(b.row.claw, "claw", b.face, 1.0, self, b.pos.y - 46.0)
					if res == "parry":
						_hurt_beast(b, 4.0, -b.face)
					elif res != "none":
						_landed(f, foe, b.row.claw, 1.0, res)
				if b.act == "claw" and b.st > 34:
					b.act = "run"
					b.cd = int(b.row.claw_every)
			"raise":
				if b.st == int(b.row.slam_windup):
					event("beast_slam", {"pos": b.pos + Vector2(b.face * 34, 0)})
					for d in fighters:
						if d.id == b.owner or not d.hug.is_empty() or not Rect2(b.pos + Vector2(-10 if b.face > 0 else -b.row.slam_reach, -50), Vector2(b.row.slam_reach + 10, 54)).intersects(d.hurtbox()):
							continue
						var counter: bool = b.turn > 0
						var strike: Dictionary = b.row.blade if counter else b.row.slam
						if counter:
							event("blade", {"pos": b.pos + Vector2(0, -40), "id": f.id, "dir": b.face})
						var res: String = d.take_hit(strike, "blade" if counter else "slam", b.face, 1.0, self)
						if res == "parry":
							_hurt_beast(b, 4.0, -b.face)
						elif res != "none":
							_landed(f, d, strike, 1.0, res)
				if b.act == "raise" and b.st > b.row.slam_windup + 18:
					b.act = "run"
					b.cd = int(b.row.slam_every)
			"run":
				if b.kind == "arito" and foe != null and b.grounded and b.age >= b.get("storm_at", 150) and b.pos.distance_to(foe.pos) < 360 and foe.hug.is_empty():
					b.aim = foe.pos
					b.act = "storm"
					b.st = 0
					b.storm_at = b.age + int(b.row.volt_every)
				elif b.kind == "maho" and foe != null and foe.hug.is_empty() and b.cd == 0 and b.grounded and absf(foe.pos.x - b.pos.x) < b.row.slam_reach and absf(foe.pos.y - b.pos.y) < 40.0:
					b.face = 1 if foe.pos.x >= b.pos.x else -1
					b.act = "raise"
					b.st = 0
				elif b.kind == "maho":  # walks them down by itself
					if foe != null:
						var off: Vector2 = foe.pos - b.pos
						if absf(off.x) > 8.0:
							b.face = 1 if off.x > 0.0 else -1
						if absf(off.x) > b.row.slam_reach - 22.0:
							want = b.face * b.row.maho_speed
						if b.grounded and foe.grounded and off.y < -60.0 and absf(off.x) < 160.0:
							b.vel.y = -11.0
				elif foe != null:
					var gap: Vector2 = foe.pos - b.pos
					if absf(gap.x) > 8.0:
						b.face = 1 if gap.x > 0.0 else -1
					if absf(gap.x) < 110.0 and absf(gap.y) < 60.0 and b.grounded:
						if b.cd == 0:
							b.act = "crouch" if absf(gap.x) >= 58.0 else "grasp" if b.hug_cd == 0 else "claw"
							if b.act == "grasp":
								b.hug_cd = int(b.row.hug.every)
							b.st = 0
					else:
						want = b.face * b.row.speed
						if b.grounded and gap.y < -60.0 and absf(gap.x) < 160.0:
							b.vel.y = -11.0
				if b.grounded and absf(b.pos.x + want * 3.0) > t.stage.half_width - 12.0 and absf(b.pos.x) < t.stage.half_width:
					want = 0.0  # it will not run off the stage
		b.vel.x = move_toward(b.vel.x, want, 0.9)
		b.vel.y = minf(b.vel.y + t.global.gravity, t.global.max_fall)
		var from: float = b.pos.y
		var inside: bool = absf(b.pos.x) <= t.stage.half_width and from <= 0.0
		b.pos += b.vel
		if inside and b.act != "reel":  # only a blow takes it over the edge
			b.pos.x = clampf(b.pos.x, 8.0 - t.stage.half_width, t.stage.half_width - 8.0)
		b.grounded = false
		if b.kind == "maho":
			_stand_firm(b)
		for p in [[0.0, 0.0, t.stage.half_width]] + t.stage.platforms:
			var through: bool = p[1] < 0.0 and b.act == "run" and (f if foe == null else foe).pos.y > p[1] + 40.0
			if b.vel.y > 0.0 and not through and from <= p[1] + 0.01 and b.pos.y >= p[1] and absf(b.pos.x - p[0]) <= p[2]:
				b.pos.y = p[1]
				b.vel.y = 0.0
				b.grounded = true
				break
		if b.act == "hug" and foe != null:
			foe.pos = b.pos + Vector2(b.face * 25.0, -3.0)
			foe.vel = Vector2.ZERO


## The guard is a body: a rival on foot is pushed back out of it. A roll or a dash slips past.
func _stand_firm(b: Dictionary) -> void:
	for d in fighters:
		if d.id == b.owner or not d.grounded or not d.state in ["free", "squat", "attack", "block"] or absf(d.pos.y - b.pos.y) > 30.0:
			continue
		var gap: float = d.pos.x - b.pos.x
		if absf(gap) < 34.0:
			d.pos.x = clampf(d.pos.x + (4.5 if gap >= 0.0 else -4.5), -t.stage.half_width, t.stage.half_width)


## A shot runs into the pair. Returns true if it stops there.
func _into_beasts(s: Dictionary, box: Rect2) -> bool:
	for b in beasts.duplicate():
		if b.owner == s.owner or s.hits.has(-b.n) or not box.intersects(_beast_box(b)):
			continue
		if s.move.has("shot") and s.move.shot.get("burst", false):
			return true
		s.hits.append(-b.n)
		_hurt_beast(b, s.move.dmg * s.power, s.face, s.move.kb, s.id)
		if s.kind != "boom" and not _stays(s) and (b.kind == "maho" or not s.pierce):
			return true
	return false


# ---- the hollow sky --------------------------------------------------------
## Everyone near enough is held where they are. A full armour shell saves its wearer, once.
const HEART := Vector2(0, -56)  ## the middle of a space, seen from its owner's feet


func open_realm(f) -> void:
	var r: Dictionary = f.move.realm
	shot_count += 1
	var it := {"n": shot_count, "owner": f.id, "id": f.move_id, "move": f.move, "power": f.move.get("echo", 1.0), "age": 0, "pos": f.pos + HEART, "r": r, "caught": [], "spared": [], "hp": float(r.wall), "side": {}, "blades": []}
	realms.append(it)
	event("realm", {"pos": it.pos, "id": f.id, "style": r.get("style", "sky"), "radius": r.radius, "grow": r.grow})


## How much of its full size a space has reached. It spreads from its owner, fast and then slower.
static func grown(age: float, grow: float) -> float:
	return 1.0 - pow(1.0 - minf(age / grow, 1.0), 2.0)


func _within(it: Dictionary, p: Vector2) -> bool:
	return it.pos.distance_to(p + Vector2(0, -40)) <= it.r.radius * grown(it.age, it.r.grow)


static func _signing(f) -> bool:
	return f.state == "attack" and f.move.has("realm")


## Someone caught may answer with a space of their own, for a short while.
func may_answer(d) -> bool:
	return d.cfg.moves.super.has("realm") and not realms.any(func(it): return it.owner == d.id) and realms.any(func(it): return it.caught.has(d.id) and it.age <= it.r.answer)


func _step_realms() -> void:
	for it in realms.duplicate():
		it.age += 1
		if fighters[it.owner].gone() or it.age >= it.r["for"]:
			if it.r.has("aftershock") and not fighters[it.owner].gone():  # only a space that runs its full time leaves them dizzy
				for d in fighters:
					if d.id != it.owner and it.side.get(d.id, false) and _felt_by(d) and d.state in ["free", "block", "squat"]:
						d.set_state("daze")
						d.stun = int(it.r.aftershock)
			_close(it)
		elif it.age == int(it.r.grow) and it.r.has("blades") and fighters[it.owner].vigorous():  # not for a thief
			_plant(it)
		elif not it.blades.is_empty():
			draw_blade(fighters[it.owner], true)
	strain = 0.0
	var pair := _pressing()
	if not pair.is_empty():
		var first: Dictionary = pair[0]
		var need: int = first.r.crush
		var left: int = need - pair[1].age
		strain = clampf(1.0 - left / float(need), 0.05, 1.0)
		if left <= 0:
			_shatter(pair)
			return
	for it in realms:
		if pair.is_empty() or not is_same(it, pair[1]) and (not is_same(it, pair[0]) or it.age != pair[1].age):  # the faster one is felt, the slower one is not
			_feel(it)


## The two oldest spaces that share a place.
func _pressing() -> Array:
	for i in realms.size():
		for j in range(i + 1, realms.size()):
			if realms[i].pos.distance_to(realms[j].pos) < realms[i].r.radius + realms[j].r.radius:
				return [realms[i], realms[j]]
	return []


## The space ends: its swords and its wall go with it.
func _close(it: Dictionary) -> void:
	realms.erase(it)
	var f = fighters[it.owner]
	if not f.gone():
		f.exhaust()
	event("realm_end", {"id": it.owner})


## Whom a space can touch at all. Fresh from a lost life nobody is struck, but a roll is no way out.
func _felt_by(d) -> bool:
	return not d.gone() and not d.me.has("unbound") and d.invuln <= t.global.roll_frames


## What a space does to whoever stands in it.
func _feel(it: Dictionary) -> void:
	var f = fighters[it.owner]
	var r: Dictionary = it.r
	var since: int = it.age - int(r.opens)
	var blow: bool = since >= 0 and since % int(r.every) == 0
	var dmg: float = it.move.dmg * it.power
	if blow:
		Street.strike(self, Rect2(it.pos - Vector2.ONE * r.radius * 0.8, Vector2.ONE * r.radius * 1.6), dmg, [])
		for b in beasts.duplicate():
			if b.owner != f.id and _within(it, b.pos):
				_hurt_beast(b, dmg, 0, 0.0, "super", since == 0)
	for d in fighters:
		if d.id == f.id or not _felt_by(d) or not _within(it, d.pos):
			continue
		if it.age <= r.hold and not it.caught.has(d.id) and not it.spared.has(d.id):
			if d.held_by >= 0:
				continue
			if d.invuln > 0:  # rolling as its edge goes by: not held, and the first blow misses
				it.spared.append(d.id)
			elif d.armor > 0 and d.shell_cd == 0:
				d.shell_cd = int(t.lights.shell_cooldown)
				it.spared.append(d.id)
				event("shell", {"pos": d.pos, "id": d.id})
			else:
				it.caught.append(d.id)
		var answers := _signing(d)  # held by nothing, and spared the worst
		if it.caught.has(d.id) and it.age <= r.hold and d.held_by < 0:
			if not answers:
				if d.state != "daze":
					d.set_state("daze")
				d.st = 0
				d.stun = 3
			d.shove = Vector2.ZERO
			d.vel = Vector2(0, 0.0 if d.grounded else -t.global.gravity)
		elif r.has("drag"):
			d.slowed = maxi(d.slowed, 2)
			d.slow_share = r.drag
		if not blow or since == 0 and it.spared.has(d.id):
			continue
		var share: float = 1.0 if d.wheel.is_empty() else adapt(d.wheel, "super", d.pos + Vector2(0, -98), since == 0)
		if share == 0.0:
			continue
		f.stats.dealt += dmg * share
		if f.me.has("kiln") and r.get("style") == "shrine":
			it.slices = it.get("slices", 0) + 1
			if it.slices == f.me.kiln.shrine_hits:
				f.kindle(3, self)
		if not r.has("weak_head"):  # from everywhere: any part, and one broken limb comes off
			var left: Array = d.LIMBS.filter(func(l): return not d.lost[l])
			if d.sear(dmg * share, false, self, left[rng.randi() % left.size()], not answers and not it.has("cut")):
				it.cut = true
				f.stats.cut += 1
			continue
		var weak: bool = not answers and since == 0 and (d.wounds.head >= r.weak_head or d.frail() >= r.weak_frail)
		d.sear(dmg * share, weak, self)


# ---- the black wall --------------------------------------------------------
## Once a space has its full size nobody walks in or out. Only the floor under the stage is open:
## who falls there falls, and who climbs back from off the stage is let in.
func _step_walls() -> void:
	for it in realms:
		if it.age < it.r.grow:
			continue
		for d in fighters:
			if d.gone() or d.held_by >= 0 or d.me.has("unbound"):
				it.side.erase(d.id)
			else:
				_keep(it, d, d.id)
		for b in beasts:
			_keep(it, b, -b.n)


func _keep(it: Dictionary, body, key: int) -> void:
	const THICK := 14.0
	var rel: Vector2 = body.pos + Vector2(0, -40) - it.pos
	var radius: float = it.r.radius
	var inside: bool = rel.length() < radius
	if not it.side.has(key) or rel.y > radius * 0.6 or not it.side[key] and absf(body.pos.x) >= t.stage.half_width:
		it.side[key] = inside
		return
	inside = it.side[key]
	var keep: float = radius - THICK if inside else radius + THICK
	if rel.length() <= keep if inside else rel.length() >= keep:
		return
	if absf(rel.y) < keep * 0.8:  # sideways, so feet stay on the floor
		var out := 1.0 if rel.x >= 0.0 else -1.0
		body.pos.x = it.pos.x + out * sqrt(keep * keep - rel.y * rel.y)
		if body.vel.x * out * (1.0 if inside else -1.0) > 0.0:
			body.vel.x = 0.0
	else:
		body.pos = it.pos + (rel.normalized() if rel != Vector2.ZERO else Vector2.UP) * keep + Vector2(0, 40)
		body.vel.y = maxf(body.vel.y, 0.0) if inside else minf(body.vel.y, 0.0)
		if not inside:  # slides off the top
			body.pos.x += 2.0 if rel.x >= 0.0 else -2.0


## Is a wall between two fighters? Never for someone no space can hold.
func apart(a, b) -> bool:
	return realms.any(func(it): return it.side.has(a.id) and it.side.has(b.id) and it.side[a.id] != it.side[b.id])


## Close enough to a wall to hit it?
func at_wall(f) -> bool:
	return realms.any(func(it): return absf(f.pos.distance_to(it.pos - Vector2(0, 40)) - it.r.radius) < 60.0)


func blade_near(f) -> bool:
	return realms.any(func(it): return it.owner == f.id and it.blades.any(func(b): return absf(b.x - f.pos.x) <= it.r.blades.call))


func _parted(p: Vector2, d) -> bool:
	return realms.any(func(it): return it.side.has(d.id) and it.side[d.id] != (p.distance_to(it.pos) < it.r.radius))


## Whatever crosses a wall wears it down, unless it is its owner's. Worn out, the whole space breaks.
func _strike_walls(f, area: Rect2, dmg: float, marks: Array) -> bool:
	Street.strike(self, area, dmg, marks)
	var struck := false
	for it in realms.duplicate():
		var mark := "wall%d" % it.n
		if it.owner == f.id or it.age < it.r.grow or marks.has(mark):
			continue
		var near: Vector2 = it.pos.clamp(area.position, area.end) - it.pos
		var far := Vector2(maxf(absf(area.position.x - it.pos.x), absf(area.end.x - it.pos.x)), maxf(absf(area.position.y - it.pos.y), absf(area.end.y - it.pos.y)))
		if near.length() > it.r.radius or far.length() < it.r.radius:
			continue
		marks.append(mark)
		struck = true
		var way: Vector2 = (area.get_center() - it.pos).normalized()
		_wear(it, dmg * (1.0 if it.side.get(f.id, f.pos.distance_to(it.pos) < it.r.radius) else t.global.wall_outside), it.pos + way * it.r.radius)
	return struck


func _wear(it: Dictionary, dmg: float, at: Vector2) -> void:
	it.hp -= dmg
	event("wall", {"pos": at, "id": it.owner, "left": maxf(0.0, it.hp / it.r.wall)})
	if it.hp > 0.0:
		return
	var f = fighters[it.owner]
	event("shatter", {"pos": at, "way": (at - it.pos).normalized(), "id": it.owner})
	_close(it)
	if not f.gone() and f.held_by < 0:
		f.set_state("daze")
		f.stun = int(it.r.reel)


## A flying shot ends at the wall. Returns true if it did.
func _into_wall(s: Dictionary, from: Vector2) -> bool:
	if s.vel == Vector2.ZERO or fighters[s.owner].me.has("unbound"):
		return false
	for it in realms.duplicate():
		if it.age <= it.r.grow or (from.distance_to(it.pos) < it.r.radius) == (s.pos.distance_to(it.pos) < it.r.radius):
			continue
		if s.owner != it.owner:
			_wear(it, s.move.dmg * s.power * (1.0 if from.distance_to(it.pos) < it.r.radius else t.global.wall_outside), s.pos)
		s.pos = from
		return true
	return false


# ---- the swords in it ------------------------------------------------------
func _plant(it: Dictionary) -> void:
	var row: Dictionary = it.r.blades
	var wide: float = it.r.radius * 0.85
	var from := maxf(it.pos.x - wide, 20.0 - t.stage.half_width)
	var to := minf(it.pos.x + wide, t.stage.half_width - 20.0)
	for i in 40:
		if it.blades.size() >= row.count:
			break
		var x := rng.randf_range(from, to)
		if absf(x - fighters[it.owner].pos.x) >= row.gap and it.blades.all(func(b): return absf(b.x - x) >= row.gap):
			it.blades.append({"x": x, "lean": rng.randf_range(-0.35, 0.35)})


## The owner walks into a sword, or calls the nearest with L: it is gone, and it gives a move of anyone in the match, his own too, for nothing.
func draw_blade(f, touch: bool) -> bool:
	for it in realms:
		if it.owner != f.id or it.blades.is_empty() or f.state != "free" or f.loaded() or f.pos.y < -60.0 or touch and not f.grounded:
			continue
		var near: Dictionary = it.blades[0]
		for b in it.blades:
			if absf(b.x - f.pos.x) < absf(near.x - f.pos.x):
				near = b
		if absf(near.x - f.pos.x) > (it.r.blades.touch if touch else it.r.blades.call):
			continue
		var foe = rival(f.id, f.pos)
		if foe != null:
			f.face = 1 if foe.pos.x >= f.pos.x else -1
		var pool := []
		for who in fighters:
			pool += who.sword_moves().filter(func(m): return f.able(m.needs))
		if pool.is_empty():
			return false
		f.cfg.moves.blade = pool[rng.randi() % pool.size()]
		if f.start("blade", {"x": 0, "up": false, "down": false}, self):
			it.blades.erase(near)
			event("blade_drawn", {"pos": Vector2(near.x, 0), "id": f.id, "name": f.move.name})
			return true
	return false


# ---- blows that come late --------------------------------------------------
var late := []             ## second blows on their way: {by, foe, left, row, id, dir}


func _step_late() -> void:
	for l in late.duplicate():
		l.left -= 1
		var f = fighters[l.by]
		var d = fighters[l.foe]
		if f.gone() or d.gone():
			late.erase(l)
		elif l.left <= 0:
			late.erase(l)
			event("gash", {"pos": d.pos + Vector2(0, -42), "id": f.id, "n": 1, "last": false})
			var res: String = d.take_hit(l.row, l.id, l.dir, f.power(), self)
			if not res in ["none", "parry"]:
				_landed(f, d, l.row, f.power(), res)


func _later(f, d, m: Dictionary, row: Dictionary, wait: int, id: String) -> void:
	late.append({"by": f.id, "foe": d.id, "left": wait, "id": id, "dir": f.face, "row": row.merged({"shot": {}, "needs": "weapon", "cls": m.cls, "quiet": true})})


## Two spaces cannot share one place: both break, and both owners are thrown back.
func _shatter(two: Array) -> void:
	var side := 1.0 if two[1].pos.x >= two[0].pos.x else -1.0
	var way: Vector2 = two[1].pos - two[0].pos
	event("shatter", {"ids": [two[0].owner, two[1].owner], "pos": (two[0].pos + two[1].pos) / 2.0, "way": way.normalized() if way.length() > 12.0 else Vector2(side, 0)})
	for i in 2:
		var f = fighters[two[i].owner]
		f.exhaust()
		f.set_state("daze")
		f.stun = int(two[i].r.reel)
		f.vel = Vector2(side * (7.0 if i == 1 else -7.0), -3.0)
		f.grounded = false
	for it in two:
		realms.erase(it)
	strain = 0.0


## A chain round someone pulls its owner to them, for the blow given there.
func _leashes() -> void:
	for f in fighters:
		if f.leash.is_empty():
			continue
		var d = fighters[f.leash.foe]
		f.leash.left -= 1
		if f.leash.left < 0 or d.state != "hitstun" or f.state != "attack" or f.move != f.leash.move:
			f.leash = {}
			continue
		var goal: Vector2 = d.pos + Vector2(34.0 if f.pos.x >= d.pos.x else -34.0, 0)
		f.face = 1 if d.pos.x >= f.pos.x else -1
		f.pos = f.pos.move_toward(goal, t.global.leash_speed)
		f.vel = Vector2(0, -t.global.gravity - 0.01)  # hangs on the chain, over the floor or the void
		f.grounded = false
		f.st = int(f.move.windup)
		d.st = 0
		d.vel = Vector2(0, 0.0 if d.grounded else -t.global.gravity)
		if f.pos.distance_to(goal) < 4.0:
			var m: Dictionary = f.move.duplicate()
			m.merge(m.zip, true)
			for k in ["zip", "shot"]:
				m.erase(k)
			f.leash = {}
			f.vel = Vector2.ZERO
			f.used_up = false
			f.air_jumps = 1
			var res: String = d.take_hit(m, "ku2", f.face, f.power(), self)
			f.set_state("free")
			if res != "none":
				_landed(f, d, m, f.power(), res)


# ---- shadows ---------------------------------------------------------------
## The nearest one who can be fought.
func rival(id: int, from: Vector2):
	var best = null
	for d in fighters:
		if d.id != id and not d.gone() and (best == null or d.pos.distance_to(from) < best.pos.distance_to(from)):
			best = d
	return best


## A shadow stays where something fell, if there is anyone here to use it.
func echo(at: Vector2, fallen := false) -> void:
	if absf(at.x) < t.stage.half_width and at.y < 4.0 and fighters.any(func(f): return f.shady()):
		echoes.append({"pos": at, "age": 0, "fallen": fallen})


## One blow to everyone in a box, beasts too. Those already hit by the running move are left out.
func blow(f, area: Rect2, row: Dictionary, id: String) -> void:
	var m: Dictionary = row.merged({"shot": {}, "needs": "none", "cls": "mage"})
	Street.strike(self, area, m.dmg * f.power(), f.hit_ids)
	for b in beasts.duplicate():
		if b.owner != f.id and not f.hit_ids.has(-b.n) and area.intersects(_beast_box(b)):
			_hurt_beast(b, m.dmg * f.power(), 1 if b.pos.x >= area.get_center().x else -1, m.kb, id)
	for d in fighters:
		if d.id == f.id or f.hit_ids.has(d.id) or d.gone() or apart(f, d) or not area.intersects(d.hurtbox()):
			continue
		var dir := 1 if d.pos.x >= area.get_center().x else -1
		var res: String = d.take_hit(m, id, dir, f.power(), self)
		if res != "none" and res != "parry":
			_landed(f, d, m, f.power(), res)


## The first cut caught someone: the rest follow from every side, quicker than they can turn.
func _flurries() -> void:
	for f in fighters:
		if f.flurry.is_empty():
			continue
		var c: Dictionary = f.flurry
		var d = fighters[c.foe]
		if f.state != "attack" or d.state != "hitstun":
			f.flurry = {}
			continue
		if f.freeze > 0:
			continue
		var r: Dictionary = c.row.flurry
		c.t += 1
		var cuts: int = r.spots.size() if f.able("both") else ceili(r.spots.size() / 2.0)
		var n := ceili(c.t / float(r.every))
		var last: bool = n > cuts
		var due: bool = c.t == cuts * int(r.every) + int(r.get("finish", r.every)) if last else c.t % int(r.every) == 0
		var spot: Array = r.last if last else r.spots[n - 1]
		f.pos = f.pos.move_toward(d.pos + Vector2(spot[0] * c.dir, spot[1]), r.speed)
		f.vel = Vector2(0, -t.global.gravity - 0.01)
		f.grounded = false
		f.st = int(f.move.windup)
		d.st = 0
		d.freeze = 0
		d.vel = Vector2(0, 0.0 if d.grounded else -t.global.gravity)
		if absf(d.pos.x - f.pos.x) > 4.0:
			f.face = 1 if d.pos.x > f.pos.x else -1
		c.fin = last and r.has("finish")
		if c.fin and c.t == cuts * int(r.every) + int(r.sink):  # the blade is in; the throw comes when it is torn out
			event("gash", {"pos": d.pos + Vector2(0, -68), "id": f.id, "n": n, "last": true, "stab": true})
		if not due:
			continue
		var m: Dictionary = c.row.duplicate()
		m.erase("flurry")
		m.merge(r.end if last else r.cut, true)
		if not last:
			m.quiet = true
			if r.has("parts"):
				m.part = r.parts[n - 1]
		var dir: int = f.face if last and absf(spot[0]) > 4.0 else c.dir
		if not c.fin:
			event("gash", {"pos": d.pos + Vector2(0, -38), "id": f.id, "n": n, "last": last})
		var res: String = d.take_hit(m, f.move_id, dir, f.power(), self)
		_landed(f, d, m, f.power(), res)
		if last:
			f.flurry = {}
			f.vel = Vector2.ZERO
			f.st = int(f.move.windup + f.move.active)
			if r.has("finish"):  # he stays in the pose of the last blow
				f.move = f.move.merged({"anim": r.end.anim, "wield": r.end.wield}, true)
			f.air_jumps = 1
			f.used_up = false
			f.used_side = false
		else:
			f.freeze = 0


func anchor(owner: int) -> Dictionary:
	for s in shots:
		if s.kind == "blue" and s.owner == owner and s.life > s.age:
			return s
	return {}


## Consume the blue field to land just behind it. With no anchor, close the gap on this side.
func fold(f) -> void:
	var r: Dictionary = f.move.fold
	var orb := anchor(f.id)
	var start: Vector2 = f.pos
	var foe = rival(f.id, start)
	if not orb.is_empty():
		f.pos = orb.pos + Vector2(orb.face * r.offset, -orb.move.shot.y)
		shots.erase(orb)
	else:
		var travel: float = r.distance
		if foe != null and (foe.pos.x - start.x) * f.face > 0:
			travel = clampf(absf(foe.pos.x - start.x) - r.offset, 0.0, travel)
		f.pos.x += f.face * travel
	f.pos.x = clampf(f.pos.x, -t.stage.half_width + 8, t.stage.half_width - 8)
	f.pos.y = minf(0.0, f.pos.y)
	f.grounded = false
	f.vel = Vector2.ZERO
	f.shove = Vector2.ZERO
	if foe != null:
		f.face = 1 if foe.pos.x >= f.pos.x else -1
	f.invuln = maxi(f.invuln, int(r.safe))
	event("fold", {"pos": start, "to": f.pos, "id": f.id})


## A/D+K: change places with a soldier on that side, else a short step through the dark.
func exchange(f) -> void:
	var r: Dictionary = f.move.swap
	var from: Vector2 = f.pos
	var best := {}
	for b in Army.kept(self, f.id) + beasts.filter(func(x): return x.owner == f.id and x.get("temp", false)):
		var gap: Vector2 = b.pos - f.pos
		if gap.x * f.face > 20.0 and gap.length() <= r.range and b.act != "rise" and (best.is_empty() or gap.length() > f.pos.distance_to(best.pos)):
			best = b
	if not best.is_empty() and f.umbra >= r.cost:
		f.umbra -= r.cost
		f.veil = int(r.veil) if f.me.has("stealth") else 0
		f.pos = best.pos
		best.pos = from
		best.vel = Vector2.ZERO
		if best.act != "reel":
			best.act = "run"
		var foe = rival(f.id, f.pos)
		if foe != null:
			f.face = 1 if foe.pos.x >= f.pos.x else -1
		f.grounded = false
	else:
		f.pos.x += f.face * r.step
		if f.grounded:
			f.pos.x = clampf(f.pos.x, f.plat[0] - f.plat[2], f.plat[0] + f.plat[2])
	f.vel = Vector2.ZERO
	f.shove = Vector2.ZERO
	f.invuln = maxi(f.invuln, int(r.safe))
	event("swap", {"pos": from, "to": f.pos, "id": f.id, "soldier": not best.is_empty() and best.pos == from})


## W+K: on the floor an open hand draws in a rival, or a limb to throw; in the air it pushes him up and others off.
func rule(f) -> void:
	var r: Dictionary = f.move.rule
	if not f.grounded:
		f.vel.y = -r.rise
		event("force", {"pos": f.pos + Vector2(0, -8), "id": f.id, "push": true})
		blow(f, Rect2(f.pos - Vector2(r.push_reach, r.push_reach), Vector2(r.push_reach * 2.0, r.push_reach * 2.0)), r.push, "push")
		return
	event("force", {"pos": f.pos + Vector2(f.face * 26, -46), "id": f.id, "push": false})
	var ahead := func(p: Vector2) -> bool:
		var gap: Vector2 = p - f.pos
		return gap.x * f.face > -6.0 and gap.length() <= r.range and absf(gap.y) < 150.0
	for d in fighters:
		if d.id == f.id or d.gone() or d.invuln > 0 or d.state in ["held", "ledge", "climb"] or not ahead.call(d.pos):
			continue
		var m: Dictionary = f.move.merged({"shot": {}})
		var res: String = d.take_hit(m, "ku", -f.face, f.power(), self)
		if res == "hit":
			d.face = -f.face
			f.tug = {"foe": d.id, "left": 30}
			_landed(f, d, m, f.power(), res)
			d.freeze = 0
		return
	var near := {}
	for i in items:
		if ahead.call(i.pos) and (near.is_empty() or i.pos.distance_to(f.pos) < near.pos.distance_to(f.pos)):
			near = i
	if not near.is_empty():
		near.still = true
		f.tug = {"item": near, "left": 40}


func _tugs() -> void:
	for f in fighters:
		if f.tug.is_empty():
			continue
		f.tug.left -= 1
		var lame: bool = f.gone() or f.state in ["hitstun", "daze", "held"] or f.tug.left < 0
		if f.tug.has("item"):
			var i: Dictionary = f.tug.item
			if lame or not items.has(i):
				i.still = false
				f.tug = {}
				continue
			var hand: Vector2 = f.pos + Vector2(f.face * 26.0, -46)
			i.pos = i.pos.move_toward(hand, 20.0)
			i.turn += 0.3
			if i.pos.distance_to(hand) < 2.0:  # and away with it
				items.erase(i)
				var was: Array = [f.move, f.move_id]
				f.move = f.cfg.moves.limb
				f.move_id = "limb"
				spawn_shot(f)
				Street.load_shot(self, shots[-1], i)
				f.move = was[0]
				f.move_id = was[1]
				f.tug = {}
			continue
		var d = fighters[f.tug.foe]
		if lame or d.state != "hitstun":
			f.tug = {}
			continue
		var goal: Vector2 = f.pos + Vector2(f.face * 50.0, -12.0)
		d.pos = d.pos.move_toward(goal, 22.0)
		d.vel = Vector2(0, -t.global.gravity)
		d.grounded = false
		d.st = 0
		if d.pos.distance_to(goal) < 2.0:  # lands within reach, still reeling
			d.vel = Vector2(0, -2.0)
			d.stun = 24
			f.tug = {}


func open_night(f) -> void:
	for n in nights.duplicate():
		if n.owner == f.id:
			_end_night(n)
	f.boon = f.move.night
	f.reign = int(f.boon["for"])
	if f.shady():
		f.umbra = minf(100.0, f.umbra + f.boon.energy)
	nights.append({"owner": f.id, "age": 0, "row": f.move.night, "mark": null})
	event("night", {"pos": f.pos, "id": f.id})


## Where the last blow will fall, once it is known.
func mark_of(id: int) -> Variant:
	for n in nights:
		if n.owner == id:
			return n.mark
	return null


func _end_night(n: Dictionary) -> void:
	nights.erase(n)
	for b in beasts.duplicate():
		if b.owner == n.owner and b.get("temp", false):
			_end_beast(b)
	event("dawn", {"id": n.owner})


## Three waves, each announced by what rises from the floor, then one marked blow. All of it can be walked out of.
func _step_nights() -> void:
	for n in nights.duplicate():
		n.age += 1
		var f = fighters[n.owner]
		var row: Dictionary = n.row
		var foe = rival(f.id, f.pos)
		var at: Vector2 = foe.pos if foe != null else f.pos
		at.x = clampf(at.x, 40.0 - t.stage.half_width, t.stage.half_width - 40.0)
		for v in row.waves:
			if n.age != int(v.at):
				continue
			for i in v.units.size():
				Army.raise(self, f, v.units[i], Vector2(at.x + (250.0 + i / 2 * 60.0) * (1 if i % 2 == 0 else -1), -2.0), true)
			for i in int(v.get("pillars", 0)):
				_pillar(f, row.pillar, clampf(at.x + (i - (v.pillars - 1) / 2.0) * row.pillar.apart, 20.0 - t.stage.half_width, t.stage.half_width - 20.0))
		var left: int = n.age - int(row["for"])
		if left == 0:
			n.mark = Vector2(at.x, minf(at.y, 0.0))
			event("mark", {"pos": n.mark, "id": f.id})
		elif left == int(row.verdict.warn):
			event("verdict", {"pos": n.mark, "id": f.id})
			f.hit_ids = []
			blow(f, Rect2(n.mark - Vector2(row.verdict.radius, 150), Vector2(row.verdict.radius * 2.0, 170)), row.verdict.merged({"quiet": true}), "verdict")
		elif left > int(row.verdict.warn) + 18:
			_end_night(n)


func _pillar(f, row: Dictionary, x: float) -> void:
	shot_count += 1
	event("umbra", {"pos": Vector2(x, 0)})
	shots.append({"n": shot_count, "kind": "umbra", "cls": "mage", "pos": Vector2(x, -75), "vel": Vector2.ZERO, "face": 1, "owner": f.id, "move": row.merged({"shot": {}, "needs": "none", "cls": "mage", "quiet": true}),
		"id": "pillar", "life": int(row.arm) + 22, "age": 0, "arm": int(row.arm), "size": Vector2(row.wide, 150), "power": f.power(), "tier": -1, "pierce": true, "hits": []})


# ---- specials meeting ------------------------------------------------------
func _tier(f, m: String) -> int:
	return int(t.clash.tier.get(f.move.get("from", m), 0))


## Shots and special blows of two fighters that touch: equal ones cancel out,
## a stronger one swallows the other and goes on weaker.
func _clashes() -> void:
	var all := []  # [rect, tier, owner, shot or null]
	for s in shots:
		if not s.kind in ["trap", "boom"] and s.age >= s.arm and s.life > 0:
			all.append([Rect2(s.pos - s.size / 2.0, s.size), s.tier, s.owner, s])
	for f in fighters:
		if f.state == "attack" and f.move.get("from", f.move_id) in ["k", "kf", "kd", "super"]:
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
func in_reach(f, near := Vector2.INF) -> Dictionary:
	var from: Vector2 = f.pos if near == Vector2.INF else near
	for d in fighters:
		if d.id != f.id and d.can_be_lifted() and not apart(f, d) and _near(f, d.pos):
			return {"foe": d.id}
	var best := {}
	for i in items:
		if _near(f, i.pos) and (not i.has("scrap") or f.bare()) and (best.is_empty() or i.pos.distance_to(from) < best.item.pos.distance_to(from)):
			best = {"item": i}
	var p := Street.whole(self, f, from.x) if best.is_empty() and f.bare() else {}  # who has a weapon in hand takes no other
	if not p.is_empty():
		best = {"item": {"scrap": t.scrap.props[p.kind].take, "pos": Vector2(p.x, 0)}, "prop": p}
	return best


func _near(f, p: Vector2) -> bool:
	return absf(p.x - f.pos.x) <= t.carry.reach and absf(p.y - f.pos.y) < 46.0


func pick_up(f) -> bool:
	var got := in_reach(f, f.lift_at)  # what the hands went for, however close the next thing is
	if got.has("foe"):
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
		if got.has("prop"):
			props.erase(got.prop)
			f.item = Street.make(self, got.item.scrap)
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
		Street.load_shot(self, shots[-1], f.item)
		shots[-1].vel = f.aim.normalized() * f.move.shot.speed if f.aim.y < -0.9 else Vector2(f.face * f.move.shot.speed, 0)
		f.item = {}
		f.move_id = ""


## The carried fighter comes loose. broke_out = they fought their way free.
func let_go(d, broke_out: bool) -> void:
	if not d.hug.is_empty():
		var b: Dictionary = d.hug
		if b.act == "hug":
			b.act = "reel" if broke_out else "run"
			b.st = 0
		d.set_state("free")
		d.vel = Vector2(b.face * 3.0, -4.0)
		d.invuln = int(t.carry.safe_after)
		if broke_out:
			event("escape", {"pos": d.pos, "id": d.id})
		return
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
				var to: Vector2 = f.pos + Vector2(f.face * 6.0, -33.0)  # over the far shoulder
				d.slung = 1.0
				if f.state == "lift":  # drawn in close first, then up
					var near := smoothstep(Fighter.LIFT_GRAB + 1, Fighter.LIFT_DONE - 8, f.st)
					d.slung = smoothstep(Fighter.LIFT_GRAB + 4, Fighter.LIFT_DONE, f.st)
					to = Vector2(lerpf(f.lift_at.x, to.x, near), lerpf(f.pos.y, to.y, d.slung))
				elif f.state == "hurl":  # off the shoulder, back over the head, and round
					var u := smoothstep(0, Fighter.HURL_AT - 3, f.st)
					d.slung = 1.0 - u
					to += Vector2(-f.face * 18.0, -24.0) * u + Vector2(f.face * 22.0, -4.0) * smoothstep(Fighter.HURL_AT - 4, Fighter.HURL_AT, f.st)
				d.pos = to
				d.face = -f.face  # face down over the back
				d.vel = f.vel
		if f.item.has("scrap") and not f.bare():  # the power light puts a weapon there instead
			steady = false
		if not f.item.is_empty() and not steady and not (f.wielding() and f.state in ["attack", "block", "dash", "roll", "mend", "hitstun"]):
			_drop(f.item, f.pos + Vector2(0, -50), Vector2(-f.face * 1.5, -4.0))
			f.item = {}


func _drop(i: Dictionary, p: Vector2, v: Vector2) -> void:
	i.pos = p
	i.vel = v
	i.still = false
	if i.has("scrap"):
		if i.uses <= 0:
			event("scrap_gone", {"pos": p, "scrap": i.scrap})
			return
		var lying := items.filter(func(x): return x.has("scrap"))
		if lying.size() >= t.scrap.most:
			items.erase(lying[0])
	elif items.size() >= 18:
		var limbs := items.filter(func(x): return not x.has("scrap"))
		if limbs.size() >= 18:
			items.erase(limbs[0])
	items.append(i)


## limb: a body part, or "top" and "bottom" for the halves of a body.
func shed(f, limb: String, dir: int, v := Vector2.ZERO) -> void:
	shot_count += 1
	_drop({"n": shot_count, "id": f.id, "limb": limb, "turn": 0.0, "gone": f.lost.duplicate(), "bare": f.bare()}, f.pos + Vector2(0, -44), v if v != Vector2.ZERO else Vector2(dir * 3.4, -7.0))


## how: "fall" off the stage, "blast" to pieces, "cleave" in two. "halves": Gozo's body never bursts, it just comes apart.
func lose_life(f, how: String, dir := 0) -> void:
	if f.me.get("halves", false) and how in ["blast", "cleave"]:
		how = "halves"
	if not practice:
		f.lives -= 1
		if how != "fall" and fighters.any(func(other): return other.id != f.id and other.shady()):
			echo(f.pos, true)
	for b in beasts.duplicate():
		if b.owner == f.id:
			_end_beast(b)
	crowns = crowns.filter(func(c): return c.owner != f.id)  # the wheel is lost with him
	nights = nights.filter(func(n): return n.owner != f.id)
	f.reign = 0
	f.flurry = {}
	for a in fighters:
		if a.id != f.id:
			a.absorb("life", f.pos + Vector2(0, -40), self)
	f.wheel = {}
	for it in realms.duplicate():
		if it.owner == f.id:
			_close(it)
	late = late.filter(func(l): return l.by != f.id and l.foe != f.id)
	event("ko", {"pos": f.pos, "id": f.id, "lives": f.lives, "how": how, "dir": dir})
	if how == "cleave":
		shed(f, "top", dir, Vector2(dir * 5.0, -8.5))
		shed(f, "bottom", dir, Vector2(-dir * 1.6, -3.5))
	elif how == "halves":
		for half in ["bottom", "top"]:  # still one body: it topples backwards, head and feet at opposite ends
			shed(f, half, dir, Vector2(-f.face * 1.9, -1.6) if half == "top" else Vector2(f.face * 0.4, -0.1))
			items[-1].way = -f.face
			items[-1].turn = f.face * PI / 2.0
			items[-1].pos = f.pos + Vector2(0, -52 if half == "top" else -28)
	elif how == "head":
		shed(f, "body", dir, Vector2(-f.face * 1.5, -3.0))
	elif how == "blast":
		var parts: Array = f.LIMBS.filter(func(l): return l != "torso" and not f.lost[l])
		for i in parts.size():
			shed(f, parts[i], dir, Vector2.from_angle(-PI * (i + 0.5) / parts.size()) * (7.5 + i % 2 * 2.5) + Vector2(dir * 1.5, -1.0))
	f.vel = Vector2.ZERO
	if f.lives <= 0:
		f.set_state("dead")
	elif not practice:  # a way back: an upgrade falls where they return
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
	if not practice:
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
		i.turn = move_toward(i.turn, 0.0, 0.055) if i.has("way") else i.turn + i.vel.x * 0.07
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
	var pause := int(t.global.hit_pause) + int(m.dmg / 5.0) + int(m.get("impact", 0))
	d.freeze = pause
	if a == d:  # caught in their own blast: nothing to be proud of
		return
	if not m.has("shot"):
		a.freeze = pause
		a.connected = true
		if a.move_id.begins_with("js") and a.move == m and a.item.has("scrap"):
			Street.wear(self, a)
	if res == "hit":
		a.meter = minf(100.0, a.meter + m.dmg * power * t.global.meter_per_damage_dealt * (0.0 if m.get("sever", "") == "any" or m.has("quiet") else 1.0))
		a.stats.dealt += m.dmg * power
		if m.has("brand"):
			a.kindle(int(m.brand), self)
		if not m.has("quiet"):
			a.charge_up(a.me.get("energy", {}).get("hit", 0.0))
			if m.has("after") and not d.gone():
				_later(a, d, m, m.after, int(m.after.at), a.move_id)
			if not a.phantom.is_empty() and a.phantom.act in ["run", "claw"] and a.state == "attack" and a.move_id.begins_with("j") and not m.has("shot") and not d.gone() and a.phantom.pos.distance_to(d.pos) < a.phantom.row.hunt:
				a.phantom.merge({"act": "strike", "st": 0, "face": 1 if d.pos.x >= a.phantom.pos.x else -1}, true)
				_later(a, d, m, a.phantom.row.row, int(a.phantom.row.at), "phantom")
		if m.has("mute") and not d.gone():  # the way back to the stage stays open, as with any cooldown
			for key in ["k", "kf", "ku", "kd", "kp", "lf", "ld"]:
				if d.cfg.moves.has(key):
					d.cool[key] = maxi(d.cool.get(key, 0), int(m.mute))
			d.again = 0
			event("mute", {"pos": d.pos, "id": d.id})
		if m.has("reel") and not d.gone():
			# Friction removes 16% of shove per frame. Stop short of the caster.
			var gap: float = a.pos.x - d.pos.x
			d.vel.x = 0.0
			d.shove.x = signf(gap) * maxf(0.0, absf(gap) - m.reel) * 0.16
			event("reel", {"pos": a.pos, "id": a.id, "foe": d.id})
		if m.has("extend") and not a.stolen.is_empty():
			a.stolen_left = mini(int(a.cfg.moves.super.steal), a.stolen_left + int(m.extend))
		if not a.role_links.is_empty() and a.state == "attack" and a.move == m:
			a.flow_hit = true
			a.flow_foe = d.id
			if m.has("spike"):  # both go through the ledges, down to the floor
				a.drop = int(m.spike)
				d.drop = int(m.spike)
				a.vel.y = maxf(a.vel.y, d.vel.y)
			if m.has("renew"):  # a heavy blow in the air gives the way up, and the way back, again
				a.used_up = false
				a.used_side = false
			if not a.combo.is_empty() and (a.move_id in ["ju", "ku"] or m.has("carry")):  # rises with whoever he threw up
				a.vel = Vector2(0, minf(d.vel.y, 0.0))
			if a.move_id == "kd" and m.has("reel") and a.hit_ids.size() == 1:
				a.face = 1 if d.pos.x >= a.pos.x else -1
			if a.focused() and a.move_id.begins_with("j") and not m.has("shot"):
				a.focus = minf(100.0, a.focus + a.me.focus.hit)
			if (m.has("draw_in") or a.move_id in ["jf", "j1", "j2", "jd", "ja"]) and not d.gone():
				# Stop a lunge on contact. Leave time for a buffered follow-up.
				a.vel.x = 0.0
				d.stun = maxi(d.stun, int(a.combo.get("stun", 17)))
				if a.move_id == "ja":
					d.vel.y = maxf(d.vel.y, 0.0)
				if a.move_id == "kd":
					d.shove = Vector2.ZERO  # stop the consumed anchor carrying them past the palm
				var gap: float = d.pos.x - a.pos.x
				d.vel.x = -signf(gap) * clampf((absf(gap) - 35.0) / 6.0, 0.0, m.get("draw_in", 5.0))
		if not m.has("quiet"):
			a.absorb("hit", d.pos + Vector2(0, -40), self)
			if a.state == "attack" and a.move_id == "j3" and not m.has("shot"):
				a.absorb("combo", d.pos + Vector2(0, -40), self)
			if d.broke_now or d.cut_now:
				a.absorb("cut" if d.cut_now else "broken", d.pos + Vector2(0, -40), self)
		if m.has("flurry") and a.flurry.is_empty() and a.state == "attack" and not d.gone():
			a.flurry = {"foe": d.id, "row": m, "t": 0, "dir": a.face, "from": a.pos}
		if m.has("steal") and a.cfg.moves.super.has("steal"):  # not whoever threw the chain back
			a.steal(d, int(m.steal), self)
		if m.has("zip") and a.move == m and not d.gone():
			a.leash = {"foe": d.id, "left": int(m.zip.left), "move": m}
		if m.has("refund"):
			var key: String = m.refund.move
			a.cool[key] = maxi(0, a.cool.get(key, 0) - int(m.refund.frames))
		if m.has("drain"):
			var bonus: float = m.drain.bound if d.rooted > 0 or d.slowed > 0 else 0.0
			a.restore(m.drain.least + m.drain.more * a.frail() + bonus)
			event("drain", {"pos": a.pos, "id": a.id, "to": d.pos})
		a.stats.cut += int(d.cut_now)
		if a.move_id == "js2" and a.move == m:
			event("art", {"pos": d.pos + Vector2(0, -40), "id": a.id, "dir": a.face})
		a.stats.broken += int(d.broke_now)


func spawn_shot(f) -> void:
	var s: Dictionary = f.move.shot
	var aim := deg_to_rad(s.get("aim", 0.0))
	var p: Vector2 = f.pos + Vector2(f.face * s.get("x", 30.0), s.y)
	if s.has("snap"):
		var foe = rival(f.id, f.pos)
		if foe != null and (foe.pos.x - f.pos.x) * f.face > 0:
			p.x = f.pos.x + f.face * clampf(absf(foe.pos.x - f.pos.x), s.snap[0], s.snap[1])
	if s.has("aimed"):
		_cast(f, s)
		return
	if f.move.has("overload"):  # the longer it was held, the bigger
		var held: float = f.hold_t / float(f.move.overload)
		_shoot(f, s, aim, p, 0.8 + 0.6 * held, 0.8 + 0.6 * held)
		if f.hold_t >= f.move.get("through", INF):
			var bolt: Dictionary = shots.back()
			bolt.move = f.move.duplicate(true)
			bolt.move.shot.burst = false
			bolt.pierce = true
		return
	for i in int(s.get("count", 1)):
		_shoot(f, s, aim + deg_to_rad((i - (s.get("count", 1) - 1) / 2.0) * s.get("fan", 0.0)), p, 1.0, 1.0)


## Thrown in one of 8 directions. A rival within `aimed` degrees of it, and in reach, is thrown at where they are now:
## the chain does not follow, so moving on makes it miss.
func _cast(f, s: Dictionary) -> void:
	var mid: Vector2 = f.pos + Vector2(0, s.y)
	var aim: Vector2 = f.cast_way()
	var way := aim
	var best: float = s.speed * s.life + s.x + s.w / 2.0
	for d in fighters:
		var to: Vector2 = d.pos + Vector2(0, -d.hurtbox().size.y * 0.55) - mid
		if d.id != f.id and not d.gone() and to.length() < best and absf(rad_to_deg(aim.angle_to(to))) <= s.aimed:
			best = to.length()
			way = to.normalized()
	if absf(way.x) > 0.1:
		f.face = 1 if way.x > 0.0 else -1
	f.cast = way
	_shoot(f, s, atan2(-way.y, way.x * f.face), mid + way * s.x, 1.0, 1.0)


## by: what differs when a helper fires it.
func _shoot(f, s: Dictionary, aim: float, p: Vector2, big: float, strong: float, by := {}) -> void:
	shot_count += 1
	shots.append({
		"n": shot_count,
		"kind": s.kind, "cls": f.move.get("cls", f.cls), "pos": p, "vel": Vector2(cos(aim) * f.face, -sin(aim)) * s.speed, "face": f.face,
		"born": f.pos + Vector2(0, -40), "owner": f.id, "move": f.move, "id": f.move_id, "life": int(s.life), "age": 0, "arm": int(s.get("arm", 0)),
		"size": Vector2(s.w, s.h) * big, "power": f.power() * strong, "tier": _tier(f, f.move_id), "pierce": s.get("pierce", false), "hits": [],
	}.merged(by, true))


## Hangs where it was put and goes off there, whoever it touched before.
func _stays(s: Dictionary) -> bool:
	return s.move.get("boom", {}).get("again", false)


## A red orb can ignite its owner's blue one. Resolve after hostile clashes.
func _fuse_orbs() -> void:
	if shots.size() < 2:
		return
	var blasts := []
	for red in shots:
		if red.kind != "red" or red.life <= 0:
			continue
		for blue in shots:
			if blue.kind != "blue" or blue.owner != red.owner or blue.life <= 0:
				continue
			if red.pos.distance_to(blue.pos) > (red.size.x + blue.size.x) * 0.5:
				continue
			red.life = 0
			blue.life = 0
			red.spent = true
			blue.spent = true
			var source: Dictionary = red.duplicate()
			source.kind = "purple"
			source.pos = red.pos.lerp(blue.pos, 0.5)
			source.power = minf(red.power, blue.power)
			source.move = red.move.merged({"boom": red.move.shot.fusion})
			source.hits = []
			blasts.append(_boom(source))
			break
	shots.append_array(blasts)


## A second side K trades the rest of Red's drive for a dodgeable return.
func red_carry(f) -> Dictionary:
	if not f.focused() or not (f.state == "free" or f.state == "attack" and f.move_id in ["kf", "j1"]):
		return {}
	for s in shots:
		if s.kind == "red" and s.owner == f.id and s.has("caught") and s.life > s.age and not s.has("reflected") and fighters[s.caught].state == "hitstun":
			return s
	return {}


## Show the follow-up when a neutral jab started now can meet the return.
func pulse_ready(f, red: Dictionary) -> bool:
	if not red.has("loop") or f.state != "free" or not f.grounded or not f.can_use("j1") or f.wielding():
		return false
	var jab: Dictionary = f.cfg.moves.j1
	var gap: float = (fighters[red.caught].pos.x - f.pos.x) * f.face
	return red.life - red.age > jab.windup and gap > 0 and gap <= jab.box[0] + jab.box[2] + red.loop.row.speed * jab.windup


func recall_red(f, s: Dictionary) -> void:
	var row: Dictionary = f.me.return_red
	var home: float = f.pos.x + s.face * row.stop
	var travel := ceili(((s.pos.x - home) * s.face + row.width) / row.speed)
	s.loop = {"from": s.pos, "home": home, "row": row, "original": s.move, "trail": PackedVector2Array()}
	s.hits.erase(s.caught)
	s.erase("caught")
	s.face *= -1
	s.age = 0
	s.arm = int(row.arc) + 1
	s.life = int(row.arc + row.wait) + maxi(1, travel)
	s.move = s.move.merged({"dmg": row.dmg}, true)
	s.move.erase("sever")
	event("recall", {"pos": s.pos})


func _turn_red(s: Dictionary) -> void:
	var loop: Dictionary = s.loop
	var row: Dictionary = loop.row
	loop.trail.push_back(s.pos)
	if loop.trail.size() > 15:
		loop.trail.remove_at(0)
	if s.age < s.arm:
		var angle: float = PI * s.age / row.arc
		var next: Vector2 = loop.from + Vector2(-s.face * row.width * (1.0 - cos(angle)) * 0.5, -row.height * sin(angle))
		s.vel = next - s.pos
	else:
		s.vel = Vector2(move_toward(s.pos.x, loop.home, row.speed) - s.pos.x, 0)


func _step_shots() -> void:
	var keep := []
	for s in shots:
		s.age += 1
		if s.move.has("shot") and s.age == int(s.move.shot.get("stop", -1)):
			s.vel = Vector2.ZERO
		if s.has("loop") and s.life > 0:
			_turn_red(s)
		var from: Vector2 = s.pos
		s.pos += s.vel
		if s.move.has("shot"):
			s.vel *= s.move.shot.get("drag", 1.0)
		if s.kind == "trap":
			_drop_trap(s)
		var alive: bool = s.age < s.life and absf(s.pos.x) < t.stage.blast_x and not (s.has("item") and t.stage.get("walled", false) and absf(s.pos.x) > t.stage.half_width)
		if alive and _into_wall(s, from):
			alive = false
		elif s.kind == "beam" and s.age == 1:
			_strike_walls(fighters[s.owner], Rect2(s.pos - s.size / 2.0, s.size), s.move.dmg * s.power, s.hits)
		if s.move.get("shot", {}).has("every") and s.age % int(s.move.shot.every) == 0:  # keeps burning
			s.hits = s.hits.filter(func(h): return h is String)
		_haul(s, not alive)
		if alive and s.age >= s.arm and s.age <= s.move.get("shot", {}).get("live", 99999):
			var box := Rect2(s.pos - s.size / 2.0, s.size)
			if s.kind != "beam":  # that one has struck already
				Street.strike(self, box, s.move.dmg * s.power, s.hits)
			if not beasts.is_empty() and _into_beasts(s, box):
				alive = false
			for d in fighters:
				if alive and d.id != s.owner and _stopped_short(s, d):
					alive = false
				if not alive or (d.id == s.owner and not s.has("self")) or s.hits.has(d.id) or not box.intersects(d.hurtbox()):
					continue
				if d.invuln > 0 or d.gone() or _parted(s.born if s.kind == "beam" else s.pos, d):
					continue
				if s.move.has("shot") and s.move.shot.get("burst", false):  # a touch sets it off
					alive = false
					break
				s.hits.append(d.id)
				var dir: int = s.face if s.vel.x != 0.0 or s.kind == "beam" else (1 if d.pos.x >= s.pos.x else -1)
				var hit: Dictionary = s.move
				if hit.get("shot", {}).has("end") and s.age >= s.life - int(hit.shot.every):
					hit = hit.merged(hit.shot.end, true)
				var res: String = d.take_hit(hit, s.id, dir, s.power * (s.self if d.id == s.owner else 1.0), self, INF if s.kind == "boom" else s.pos.y)
				if res == "hit" and s.move.has("shot") and s.move.shot.has("haul"):
					s.caught = d.id
				if res == "parry":
					d.meter = minf(100.0, d.meter + 15.0)
					if s.vel == Vector2.ZERO:
						alive = false
						if _stays(s):
							s.spent = true
					else:  # a parried shot flies back and now belongs to the parrier
						if s.kind == "red":
							s.reflected = true
							s.erase("caught")
							if s.has("loop"):
								s.move = s.loop.original
								s.erase("loop")
								s.arm = 0
								s.life = int(s.move.shot.life)
								s.vel = Vector2(s.face * s.move.shot.speed, 0)
						s.owner = d.id
						s.vel = -s.vel
						s.face = -s.face
						s.hits = []
						s.age = 0
					break
				_landed(fighters[s.owner], d, hit, s.power, res)
				if not s.pierce or res == "block" and not _stays(s):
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
	if not (d.barrier() or d.state == "block" and d.me.get("untouched", false)) or s.kind in ["trap", "boom"] or s.vel == Vector2.ZERO:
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
	for k in ["shot", "sever", "boom", "slow"]:
		m.erase(k)
	m.merge(b, true)
	shot_count += 1
	event("boom", {"pos": s.pos, "radius": b.radius, "purple": s.kind == "purple", "by": s.kind})
	var out := {"n": shot_count, "kind": "boom", "cls": s.cls, "pos": s.pos, "vel": Vector2.ZERO, "face": s.face, "owner": s.owner, "move": m, "id": s.id,
		"life": 6, "age": 0, "arm": 0, "size": Vector2.ONE * b.radius * 1.7, "power": s.power, "pierce": true, "hits": [] if _stays(s) else s.hits.duplicate()}
	if b.has("self"):
		out.self = b.self
	return out


## The red orb takes whoever it hit along, wounding them on the way, and throws them off at the end.
func _haul(s: Dictionary, done: bool) -> void:
	if not s.has("caught"):
		return
	var d = fighters[s.caught]
	var h: Dictionary = s.move.shot.haul
	if d.state != "hitstun" or d.invuln > 0 or s.has("spent"):  # gone, or free again
		s.erase("caught")
		return
	d.pos = Vector2(s.pos.x + s.face * h.ahead, minf(d.pos.y, s.pos.y + 38.0))
	if not s.has("loop") and (done or s.age % int(h.every) == 0):
		var m: Dictionary = s.move.duplicate()
		m.erase("sever")
		if done:
			m.merge(h.end, true)
		m.dmg = h.end.dmg if done else h.dmg
		var res: String = d.take_hit(m, s.id, s.face, s.power, self)
		_landed(fighters[s.owner], d, m, s.power, res)
		if not done:
			d.freeze = 0
	if not done and d.state == "hitstun":
		d.st = 0
		d.vel = Vector2.ZERO
		d.shove = Vector2.ZERO
		d.grounded = false


## Orbs draw everyone else in, or push them away. Blocking holds against most of it.
func _fields() -> void:
	for s in shots:
		var row: Dictionary = s.move.get("shot", {})
		if s.life <= 0 or not row.has("pull"):
			continue
		for f in fighters:
			if f.id == s.owner or f.gone() or _parted(s.pos, f) or f.invuln > 0 or f.state in ["held", "ledge", "climb", "roll"]:
				continue
			var to: Vector2 = s.pos - f.pos - Vector2(0, -36)
			if to.length() < row.radius and to.length() > 12.0:
				var k: float = row.pull * (1.0 - 0.6 * to.length() / row.radius) * (0.35 if f.state == "block" else 1.0) / f.me.weight
				f.shove = (f.shove + to.normalized() * k).limit_length(minf(row.get("grip", 10.0), 1.0 + to.length() * 0.3))  # settles in the middle
		for b in beasts:
			var to: Vector2 = s.pos - b.pos - Vector2(0, -26)
			if b.owner != s.owner and to.length() < row.radius and to.length() > 12.0:
				b.vel = (b.vel + to.normalized() * row.pull * (1.0 - 0.6 * to.length() / row.radius)).limit_length(9.0)
		for i in items:
			var to: Vector2 = s.pos - i.pos
			if to.length() < row.radius and to.length() > 12.0:
				i.vel = (i.vel + to.normalized() * row.pull).limit_length(9.0)
				i.still = false


## Held too long: it goes off in the hands, as big as if it had been let go.
func backfire(f) -> void:
	var m: Dictionary = f.move
	event("backfire", {"pos": f.pos + Vector2(f.face * 24, -46), "id": f.id})
	spawn_shot(f)
	var burst := _boom(shots.pop_back())
	burst.hits = [f.id]  # its owner pays below
	shots.append(burst)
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
				_light("might", x * float(t.stage.light_x if t.stage.has("light_x") else absf(t.stage.platforms[0][0])))
		else:
			var kinds := ["might", "armor"].filter(func(k): return fighters.any(func(f): return f.wants(k)))
			if not kinds.is_empty():
				var spots := [-385.0, -190.0, 0.0, 190.0, 385.0]
				_light(kinds[rng.randi() % kinds.size()], spots[rng.randi() % spots.size()])
	for l in lights.duplicate():
		l.age += 1
		l.was = l.pos
		if l.has("to"):
			_fly(l)
			continue
		if l.still:
			continue
		var from: float = l.pos.y
		l.pos.y += t.lights.fall
		for p in [[0.0, 0.0, t.stage.half_width]] + t.stage.platforms:
			if from <= p[1] and l.pos.y >= p[1] and absf(l.pos.x - p[0]) <= p[2]:
				l.pos.y = p[1]
				l.still = true
	lights = lights.filter(func(l): return l.age < t.lights.stay or l.has("to"))


## The nearest light this fighter can use and get a hand to, on the floor or in the air. Empty = none.
func light_near(f) -> Dictionary:
	var best := {}
	var r: Array = t.lights.reach
	for l in lights:
		var to: Vector2 = l.pos - f.pos
		if not l.has("to") and f.wants(l.what) and absf(to.x) <= r[0] and to.y >= -r[1] and to.y <= r[2] and (best.is_empty() or to.length() < (best.pos - f.pos).length()):
			best = l
	return best


## It lets go of its place and flies to the hand.
func take_light(f, l: Dictionary) -> void:
	l.to = f.id
	l.from = l.pos
	l.gone = 0
	f.taking = int(t.lights.fly) + 9
	event("take", {"pos": l.pos, "id": f.id, "what": l.what})


func _fly(l: Dictionary) -> void:
	var f = fighters[l.to]
	if f.gone():  # nobody there any more: it falls again
		l.erase("to")
		l.still = false
		return
	l.gone += 1
	var u: float = l.gone / float(t.lights.fly)
	l.pos = l.from.lerp(f.pos + Vector2(0, -10), u * u) + Vector2(0, -26.0 * sin(u * PI))
	f.light_at = l.pos + Vector2(0, -34)
	if u >= 1.0:
		lights.erase(l)
		f.gain(l.what)
		event("upgrade", {"pos": f.pos, "id": f.id, "what": l.what})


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
		if s.get("walled", false) or absf(f.pos.x) < s.blast_x and f.pos.y < s.blast_bottom and f.pos.y > s.blast_top:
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
