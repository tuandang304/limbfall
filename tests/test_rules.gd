# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd
## Faster, all five at once: add -- rules | warrior | archer | mage | levels

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const CLASSES := ["warrior", "archer", "mage"]
## The tests bring one plain fighter of each class, so the rules stay checked whoever is in the game.
const WARRIOR := {"name": "Bram", "title": "The Old Wall", "main": "warrior", "sub": "", "sub_moves": [], "look": "knight", "color": "f0a040", "run": 4.1, "jump": 10.0, "air_jump": 9.4, "weight": 1.24, "air_speed": 3.9, "fast_fall": false, "note": "Pure warrior. Slow and hard to move.", "mend": {"name": "SECOND WIND", "kind": "brace", "needs": "none", "start": 30, "rate": 0.112, "max": 300, "cooldown": 878, "regrow": 0}}
const MAGE := {"name": "Orrin", "title": "The Ember", "main": "mage", "sub": "", "sub_moves": [], "look": "mage", "color": "d060c0", "run": 4.6, "jump": 10.4, "air_jump": 10.0, "weight": 0.98, "air_speed": 4.4, "fast_fall": false, "note": "Pure mage. Never lets you come close.", "mend": {"name": "REBIRTH FLAME", "kind": "focus", "needs": "none", "start": 26, "rate": 0.24, "max": 300, "cooldown": 878, "regrow": 170}}
const ARCHER := {"name": "Wren", "title": "The Quick String", "main": "archer", "sub": "mage", "sub_moves": ["ku", "kd", "jad"], "look": "archer", "color": "4cb8f0", "run": 5.4, "jump": 10.9, "air_jump": 10.4, "weight": 0.9, "air_speed": 4.9, "fast_fall": false, "note": "Spell archer. Blinks away, burns your legs.", "mend": {"name": "FIELD BANDAGE", "kind": "bandage", "needs": "arm", "start": 24, "rate": 0.2, "max": 210, "cooldown": 780, "regrow": 0}}
var t: Dictionary
var fails := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", what)


func duel(a := "warrior", b := "warrior", gap := 40.0):
	var w = World.new(t, [a, b])
	w.fighters[0].pos.x = -gap / 2
	w.fighters[1].pos.x = gap / 2
	for f in w.fighters:  # these tests are about the full move sets
		f.gain("might")
	return w


## Hold and press things for player 0 (p) and 1 (q) for n frames; presses only on the first.
func play(w, n: int, p := {}, q := {}) -> void:
	for i in n:
		var ins := []
		for src in [p, q]:
			var inp: Dictionary = Cpu.blank()
			for k in src:
				if i == 0 or k in ["x", "up", "down", "block", "k_held", "l_held"]:
					inp[k] = src[k]
			ins.append(inp)
		w.step(ins)


func _init() -> void:
	t = JSON.parse_string(FileAccess.get_file_as_string("res://tuning.json"))
	for who in t.fighters.keys():  # nobody in development is tested until they are back
		if t.fighters[who].has("dev"):
			t.fighters.erase(who)
	t.fighters.warrior = WARRIOR.duplicate(true)
	t.fighters.mage = MAGE.duplicate(true)
	t.fighters.archer = ARCHER.duplicate(true)
	var only: Array = OS.get_cmdline_user_args()  # none = everything
	if only.is_empty() or only[0] in ["rules", "duo"]:
		_return_red()
		_pincer()
	if only.is_empty() or only[0] == "rules":
		var stray: float = t.global.stray
		t.global.stray = 0.0  # these tests aim at one body part
		for c in CLASSES:
			var moves: Dictionary = t.classes[c].moves
			check(moves.size() == 14, c + " has 14 moves")
			for m in moves:
				check(moves[m].has("box") or moves[m].has("shot"), "%s %s can hit" % [c, m])
			for part in ["arm", "leg"]:
				check(moves.values().any(func(m): return m.get("sever", "") == part), "%s can cut a %s" % [c, part])
			_moves(c)
			_recovery(c)
		_wounds()
		_guard()
		_second_class()
		_missing()
		_lifting()
		_footing()
		_lives()
		_cooldowns()
		_destroyed()
		_bones()
		_healing()
		_upgrades()
		_orbs()
		_horizon()
		_gozo_melee()
		_input_contract()
		_heavy_strings()
		_clash()
		_untouched()
		_head_blows()
		_realm()
		_saku()
		_pact_moves()
		_kiln()
		_links()
		_beasts()
		_sylos()
		if t.fighters.has("jino"):
			_jino()
		_tojill()
		_yunta()
		_phantom()
		_borrowed()
		_taking()
		_practice()
		_town()
		_crowd()
		t.global.stray = stray
		_straying()
	if not only.is_empty() and only[0] == "combos":
		t.global.stray = 0.0
		_input_contract()
		_heavy_strings()
		_gozo_melee()
		_kiln()
		_pincer()
	for c in CLASSES:
		if only.is_empty() or only[0] == c:
			_fights(c)
	if only.is_empty() or only[0] == "levels":
		_levels()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


func _in_town(a: String, b: String, gap := 60.0):
	var town: Dictionary = t.duplicate()
	town.stage = t.maps.shinjuku
	var w = World.new(town, [a, b])
	w.fighters[0].pos = Vector2(-gap / 2, 0)
	w.fighters[1].pos = Vector2(gap / 2, 0)
	return w


func _armed(w, kind: String) -> void:
	w.fighters[0].item = {"n": 9999, "scrap": kind, "uses": int(t.scrap.kinds[kind].uses), "limb": "", "id": -1, "turn": 0.0, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "still": true}


## Shinjuku: no way to fall out, things that break, and the wreckage as a weapon.
func _town() -> void:
	var w = _in_town("gozo", "tojill")
	var f = w.fighters[0]
	var d = w.fighters[1]
	for way in [Vector2(30, -8), Vector2(-30, -8), Vector2(0, -60)]:
		d.set_state("hitstun")
		d.stun = 60
		d.grounded = false
		d.vel = way
		play(w, 120)
		check(d.lives == 3 and absf(d.pos.x) <= w.t.stage.half_width and d.pos.y <= 0.5, "%s does not throw him out of the street, at %s" % [way, d.pos])
	w = _in_town("gozo", "tojill")
	f = w.fighters[0]
	check(w.t.stage.platforms.size() == 5, "five things have a roof")
	var stall: Dictionary = w.props.filter(func(p): return p.kind == "karaoke")[0]
	f.pos = Vector2(stall.x, -stall_top(w, stall))
	f.grounded = true
	play(w, 3)
	check(f.grounded and f.pos.y < -100.0, "one stands on the roof, at %.0f" % f.pos.y)
	w.Street.hurt(w, stall, 999.0, f.pos)
	check(w.t.stage.platforms.size() == 4 and t.maps.shinjuku.platforms.is_empty(), "wrecked: its roof is gone, the numbers in the file are not touched")
	check(w.items.size() == 3 and w.items.all(func(i): return i.has("scrap")), "it leaves three pieces")
	play(w, 120)
	check(f.grounded and absf(f.pos.y) < 0.5 and w.items.all(func(i): return i.still and absf(i.pos.y) < 1.0), "whoever stood on it, and the pieces, come down to the street")
	play(w, 1800)
	check(w.t.stage.platforms.size() == 4 and not w.props.has(stall), "what is wrecked stays wrecked")
	for p in w.props.duplicate():
		w.Street.hurt(w, p, 9999.0, Vector2.ZERO)
	check(w.t.stage.platforms.is_empty(), "with everything down there is no roof left")

	# small things are taken as they stand, by whoever has no weapon in hand
	for who in ["gozo", "tojill"]:
		for power in [0, 1]:
			w = _in_town(who, "saku", 500.0)
			f = w.fighters[0]
			if power:
				f.gain("might")
			var machine: Dictionary = w.props.filter(func(p): return p.kind == "vending")[0]
			f.pos.x = machine.x + 20.0
			play(w, 40, {"grab": true})
			var may: bool = power == 0 or who == "gozo"
			check((f.item.get("scrap", "") == "vend") == may and w.props.has(machine) != may, "%s, power %d: takes a vending machine: %s, has %s at %s" % [who, power, may, f.item, f.pos])
	w = _in_town("tojill", "saku", 500.0)
	_armed(w, "sign")
	w.fighters[0].gain("might")
	play(w, 2)
	check(w.fighters[0].item.is_empty(), "the power light brings his swords: the sign falls")

	# what lies there can be destroyed, remains too
	w = _in_town("gozo", "tojill", 500.0)
	w.props.clear()
	f = w.fighters[0]
	f.pos.x = 0.0
	f.face = 1
	w.shed(f, "body", 1, Vector2(0.1, 0))
	w._drop(w.Street.make(w, "sign"), Vector2(30, -3), Vector2.ZERO)
	w.items[0].pos = Vector2(30, -3)
	play(w, 60)
	check(w.items.size() == 2, "a body and a sign lie there")
	var blows := 0
	while w.items.size() > 0 and blows < 30:
		f.pos.x = 0.0
		f.face = 1
		play(w, 40, {"j": true, "down": true})
		blows += 1
	check(w.items.is_empty() and blows > 3, "enough blows destroy both: %d" % blows)

	w = _in_town("gozo", "tojill", 500.0)
	f = w.fighters[0]
	var vending: Dictionary = w.props.filter(func(p): return p.kind == "vending")[0]
	f.pos.x = vending.x - 40.0
	f.face = 1
	play(w, 30, {"j": true, "x": 1})
	check(vending.hp < vending.full or not w.props.has(vending), "a fist dents a vending machine")
	w = _in_town("gozo", "tojill", 500.0)
	f = w.fighters[0]
	f.pos.x = -100.0
	w._drop(w.Street.make(w, "pole"), Vector2(-100, -4), Vector2.ZERO)
	play(w, 10)
	play(w, 40, {"grab": true})
	check(f.item.get("scrap", "") == "pole" and f.wielding() and not f.loaded(), "U picks a piece up, and fists make it a weapon")
	play(w, 40, {"grab": true, "x": 1})
	check(f.item.is_empty(), "U again throws it")

	for who in t.scrap.arts:
		if not t.fighters.has(who):  # "anyone", and whoever is in development
			continue
		w = _in_town(who, "saku" if who != "saku" else "gozo", 60.0)
		w.props.clear()
		f = w.fighters[0]
		d = w.fighters[1]
		_armed(w, "sign")
		play(w, 2, {"j": true})
		check(f.move_id == "js1", who + ": J swings the wreckage")
		var first := 0
		while f.move_id != "js2" and first < 40:
			play(w, 1, {"j": true})
			first += 1
		check(f.move_id == "js2" and d.damage > 0.0, "%s: J J is their own blow, got %s" % [who, f.move_id])
		var before: float = d.damage
		play(w, 70)
		check(d.damage > before, who + ": and it lands")
		check(f.item.get("uses", 0) == int(t.scrap.kinds.sign.uses) - 2, "%s: two hits wear it down by two: %s" % [who, f.item])
		f.item.uses = 1
		f.set_state("free")
		f.pos = d.pos - Vector2(50, 0)
		f.face = 1
		d.invuln = 0
		d.set_state("free")
		play(w, 30, {"j": true})
		check(f.item.is_empty(), who + ": worn out, it breaks")
		f.gain("might")
		_armed(w, "sign")
		check(f.wielding() == f.me.get("fists", false), who + ": upgraded, only those who fight bare-handed still swing it")
	w = _in_town("gozo", "saku", 200.0)
	w.props.clear()
	_armed(w, "sign")
	w.fighters[0].start("js2", Cpu.blank(), w)
	play(w, 12)
	check(w.fighters[1].pos.x - w.fighters[0].pos.x < 120.0, "Gozo's blow draws them in first: %.0f" % (w.fighters[1].pos.x - w.fighters[0].pos.x))
	check(World.new(t, ["gozo", "saku"]).props.is_empty(), "nothing of it in the ruins")


func stall_top(w, p: Dictionary) -> float:
	return float(w.t.scrap.props[p.kind].roof)


func _moves(c: String) -> void:
	var keys := {"j1": {"j": true}, "jf": {"j": true, "x": 1}, "ju": {"j": true, "up": true}, "jd": {"j": true, "down": true},
		"k": {"k": true}, "kf": {"k": true, "x": 1}, "ku": {"k": true, "up": true, "jump": true}, "kd": {"k": true, "down": true}}
	for m in keys:
		var w = duel(c, "warrior", 60.0 if m != "ku" and m != "ju" else 26.0)
		var kind: String = w.fighters[0].cfg.moves[m].cls  # some moves come from the second class
		if kind == "mage" and m == "kd":
			w.fighters[1].pos.x = w.fighters[0].pos.x + 104
		if kind == "archer" and m == "ku":  # shoots down and forward from the air
			w.fighters[0].pos = Vector2(-60, -60)
			w.fighters[0].grounded = false
		play(w, 2, keys[m])
		check(w.fighters[0].move_id == m, "%s keys give %s, got '%s'" % [c, m, w.fighters[0].move_id])
		play(w, 58, {})
		check(w.fighters[1].damage > 0 or (kind == "mage" and m == "ku"), "%s %s lands" % [c, m])
	var w2 = duel(c)
	w2.fighters[0].meter = 100.0
	play(w2, 2, {"l": true})
	check(w2.fighters[0].move_id == "super" and w2.fighters[0].meter < 1.0, c + " one press of L gives the super")
	var w3 = duel(c)
	play(w3, 1, {"j": true})
	for i in 40:
		play(w3, 1, {"j": true})
	check(w3.fighters[1].damage >= t.classes[c].moves.j1.dmg * 2, c + " J J J chains")


func _recovery(c: String) -> void:
	for side in [-1, 1]:
		var w = duel(c)
		var brain = Cpu.new(0, t.cpu.hard, 1)
		w.fighters[0].pos = Vector2(side * (t.stage.half_width + 120.0), 10.0)
		w.fighters[0].grounded = false
		w.fighters[1].pos.x = 0
		for i in 260:
			w.step([brain.think(w), Cpu.blank()])
			if w.fighters[0].grounded:
				break
		check(w.fighters[0].grounded and w.fighters[0].lives == 3, "%s gets back from side %d, at %s" % [c, side, w.fighters[0].pos])


func _wounds() -> void:
	var w = duel()
	var f = w.fighters[1]
	var cut: Dictionary = t.classes.warrior.moves.kf
	f.take_hit(cut, "kf", 1, 1.0, w)
	check(not f.lost.arm_l and f.wounds.arm_l > 0, "a cutting move only hurts a healthy arm")
	var full: float = f.power()
	f.wounds.arm_l = 90.0
	f.take_hit(t.classes.warrior.moves.jf, "jf", 1, 1.0, w)
	check(not f.lost.arm_l, "a normal move never cuts")
	f.take_hit(cut, "kf", 1, 1.0, w)
	check(f.lost.arm_l and not f.can_throw() and f.power() < full, "a red arm comes off: weaker, no throw")
	f.wounds.head = 99.0
	f.wounds.torso = 99.0
	check(not f._can_cut("head", "any") and not f._can_cut("torso", "any"), "head and torso never come off")
	f.wounds.leg_l = 90.0
	var jump: float = f.jump_mult()
	f.take_hit(t.classes.warrior.moves.kd, "kd", 1, 1.0, w)
	check(f.lost.leg_l and not f.can_dash() and f.jump_mult() < jump and f.speed_mult() < 0.9, "a red leg comes off: slower, lower jump, no dash")
	for l in f.LIMBS:
		f.lost[l] = l.begins_with("arm") or l.begins_with("leg")
	f.damage = 900.0
	check(f.power() >= t.wounds.min_power and f.speed_mult() >= 0.3 and f.jump_mult() > 0.5, "a wreck can still fight")
	check(f.pick_limb("arm") == "torso", "no arms left: the torso takes it")


func _guard() -> void:
	var w = duel("archer", "warrior")
	play(w, 12, {}, {"block": true})
	play(w, 14, {"j": true}, {"block": true})
	check(w.fighters[1].damage == 0.0 and w.fighters[1].state == "block", "block stops a jab")
	w = duel("archer", "warrior")
	play(w, 2, {"j": true})
	play(w, 6, {}, {"block": true})
	check(w.fighters[0].state == "daze" and w.fighters[1].damage == 0.0, "a late block parries")
	w = duel("warrior", "warrior", 30.0)
	play(w, 10, {"block": true}, {"block": true})
	play(w, 1, {"block": true, "j": true}, {"block": true})
	play(w, 14, {}, {"block": true})
	check(w.fighters[1].damage > 0.0, "a throw beats a block")
	w = duel("warrior", "archer")
	play(w, 10, {"block": true})
	play(w, 2, {"block": true, "x": 1})
	check(w.fighters[0].state == "roll" and w.fighters[0].invuln > 0, "block + side rolls")
	w = duel("mage", "warrior")
	w.fighters[0].meter = 50.0
	play(w, 60, {"block": true})
	check(w.fighters[0].meter < 50.0 and w.fighters[0].shield == t.classes.mage.guard_max, "the mage's barrier burns meter first")


func _lives() -> void:
	var w = duel()
	var f = w.fighters[1]
	f.damage = 80.0
	f.lost.arm_l = true
	f.pos = Vector2(2000, 0)
	f.grounded = false
	play(w, 1)
	check(f.lives == 2 and f.damage == 0.0 and not f.lost.arm_l and f.invuln > 0, "a fall costs a life and heals")
	for i in 2:
		f.pos = Vector2(2000, 0)
		f.grounded = false
		play(w, 1)
	check(w.over and w.winner == 0 and f.state == "dead", "three falls end the match")


## A shot cannot be repeated until its time is up; melee can.
func _cooldowns() -> void:
	for c in CLASSES:
		for m in ["k", "kf", "kd"]:
			var row: Dictionary = t.classes[c].moves[m]
			check(row.has("shot") == row.has("cooldown"), "%s %s: every shot, and only a shot, has a cooldown" % [c, m])
	var w = duel("mage", "warrior", 500.0)
	var wait: int = int(t.classes.mage.moves.k.cooldown)
	var at := []
	for i in wait * 2 + 40:
		play(w, 1, {"k": true})
		at.append_array(w.events.filter(func(e): return e.kind == "move").map(func(_e): return i))
		w.events.clear()
	check(at.size() == 3 and at[1] - at[0] >= wait, "mashing K fires once per cooldown, at frames %s" % [at])
	w = duel("mage", "warrior", 500.0)
	play(w, 60, {"k": true})
	play(w, 2, {"k": true, "x": 1})
	check(w.fighters[0].move_id == "kf", "another special is still free")


## The bones of a body fall limp, stay together, bend the right way and come to rest on the floor.
func _bones() -> void:
	const Doll := preload("res://scripts/doll.gd")
	var stand := {"lean": 4.0, "ur": -34.0, "fr": 16.0, "ul": 34.0, "fl": 72.0, "tr": -16.0, "sr": -14.0, "tl": 20.0, "sl": 6.0}
	for only in ["body", "top", "bottom", "head", "arm_r", "leg_l"]:
		for side in [1.0, -1.0]:
			var b = Doll.new(only, stand, side, {"head": only == "body"}, true, Vector2(0, -30), Vector2(side * 3.0, -5.0), side * 0.06)
			var v := Vector2(side * 3.0, -5.0)
			var goal := Vector2(0, -30)
			var frames := 0
			while not b.asleep and frames < 600:
				v.y += t.global.gravity
				goal += v
				if goal.y >= 0.0:
					goal.y = 0.0
					v = Vector2.ZERO
				b.step(goal, v, frames > 60, false, t.global.gravity, [[0.0, 0.0, 600.0]])
				frames += 1
			var torn: float = b.bones.map(func(q): return absf(b.at[q[0]].distance_to(b.at[q[1]]) - q[2]) / q[2]).max()
			var high: float = b.at.values().map(func(p): return -p.y).max()
			var low: float = b.at.values().map(func(p): return p.y).max()
			check(b.asleep and torn < 0.15 and high < 26.0 and low <= 0.0, "%s falls limp and rests: %d frames, torn %.2f, high %.0f, low %.1f" % [only, frames, torn, high, low])
	var held = Doll.new("arm_l", stand, 1.0, {}, false, Vector2(0, -80), Vector2.ZERO, 0.0)
	for i in 120:
		held.step(Vector2(0, -80), Vector2.ZERO, false, true, t.global.gravity, [[0.0, 0.0, 600.0]])
	check(held.at.Al.distance_to(Vector2(0, -80)) < 1.0 and held.at.N.y > -62.0, "an arm carried by the wrist hangs from it")
	for side in [1.0, -1.0]:  # legs astride, nothing to tip them
		var legs = Doll.new("bottom", stand.merged({"lean": 0.0, "tr": -35.0, "sr": -50.0, "tl": 45.0, "sl": 20.0}, true), side, {}, false, Vector2(0, -24), Vector2.ZERO, 0.0)
		for i in 200:
			legs.step(Vector2.ZERO, Vector2.ZERO, i > 30, false, t.global.gravity, [[0.0, 0.0, 600.0]])
		check(absf(legs.at.N.y - legs.at.H.y) < 7.0, "two legs do not stay standing: %.0f high" % (legs.at.H.y - legs.at.N.y))
	for spin in [0.03, -0.06]:  # it lies with its head left, then right
		var b = Doll.new("body", stand, 1.0, {}, true, Vector2(0, -30), Vector2(2, -3), spin)
		for i in 150:
			b.step(Vector2.ZERO if i < 90 else Vector2(10, -58), Vector2.ZERO, i > 40 and i < 90, i >= 90, t.global.gravity, [[0.0, 0.0, 600.0]], false, i >= 90)
		check(b.at.D.y > -50.0 and b.at.Fl.y > -50.0 and b.at.Fr.y > -50.0, "whichever way it lay, both ends hang: %s %s" % [b.at.D.round(), b.at.Fl.round()])
	for only in ["body", "top", "bottom", "head", "arm_r", "leg_l"]:  # lifted off the floor, carried, thrown, struck
		var b = Doll.new(only, stand, 1.0, {}, true, Vector2(0, -30), Vector2(2, -3), 0.03)
		var floors := [[0.0, 0.0, 600.0]]
		for i in 90:
			b.step(Vector2.ZERO, Vector2.ZERO, i > 40, false, t.global.gravity, floors)
		var hand := Vector2(10, -58 if only == "body" else -44)
		var jump := 0.0
		var before: Dictionary = b.at.duplicate()
		var moved := func() -> float:
			var most := 0.0
			for j in b.at:
				most = maxf(most, b.at[j].distance_to(before[j]))
			before.merge(b.at, true)
			return most
		for i in 60:
			b.step(hand, Vector2.ZERO, false, true, t.global.gravity, floors, false, only == "body")
			jump = maxf(jump, moved.call())
		check(b.at[b.grip].distance_to(hand) < 1.0 and b.center().y > hand.y, "%s hangs from the hand: %.0f below" % [only, b.center().y - hand.y])
		if only == "body":
			check(b.at.D.y > hand.y + 8.0 and b.at.Fl.y > hand.y + 8.0, "a body folds over the shoulder, head %.0f and feet %.0f below it" % [b.at.D.y - hand.y, b.at.Fl.y - hand.y])
		var p := hand + Vector2(0, -8)
		var bent := []
		for i in 30:
			p.x += 11.0
			b.step(p, Vector2(11, 0), false, false, t.global.gravity, floors, true)
			jump = maxf(jump, moved.call())
			bent.append((b.at[b.bones[0][1]] - b.at[b.bones[0][0]]).angle())
		check(b.center().distance_to(p) < 2.0 and absf(angle_difference(bent[0], bent[12])) > 0.4, "%s tumbles along its path" % only)
		var v := Vector2(-1.5, -3.0)
		for i in 20:
			v.y += t.global.gravity
			p += v
			b.step(p, v, false, false, t.global.gravity, floors)
			jump = maxf(jump, moved.call())
		check(jump < 34.0, "%s never jumps from one frame to the next: %.0f px at most" % [only, jump])


## A worn-out torso or head is a life, whatever the limbs are like.
func _destroyed() -> void:
	for c in [["torso", "warrior", "j1", "cleave"], ["torso", "mage", "k", "blast"], ["head", "archer", "ju", "head"], ["head", "warrior", "ju", "head"]]:
		var w = duel()
		var f = w.fighters[1]
		f.wounds[c[0]] = 99.9
		var m: Dictionary = w.fighters[0].cfg.moves[c[2]] if c[1] == "warrior" else t.classes[c[1]].moves[c[2]]
		f.take_hit(m, c[2], 1, 1.0, w)
		var ko: Array = w.events.filter(func(e): return e.kind == "ko")
		check(f.lives == 2 and f.state == "burst" and ko.size() == 1 and ko[0].how == c[3], "%s gone by a %s: %s" % [c[0], c[1], ko])
		check(w.items.size() == ({"cleave": 2, "blast": 5, "head": 1}[c[3]]), "the pieces lie around: %d" % w.items.size())
		check(f.take_hit(m, c[2], 1, 1.0, w) == "none", "nothing left to hit")
		play(w, int(t.global.burst_frames) + 1)
		check(f.state == "free" and f.wounds.torso == 0.0 and f.lives == 2 and f.invuln > 0, "then a whole new body")
	var w = duel()
	w.fighters[1].lives = 1
	w.fighters[1].wounds.torso = 99.9
	w.fighters[1].take_hit(t.classes.mage.moves.k, "k", 1, 1.0, w)
	play(w, 1)
	check(w.over and w.winner == 0 and w.fighters[1].state == "dead", "the last life can go that way too")
	w = duel()
	w.fighters[1].wounds.leg_l = 90.0
	w.fighters[1].wounds.leg_r = 90.0
	play(w, 40, {"grab": true})
	w.fighters[0].wounds.torso = 99.9
	w.fighters[0].take_hit(t.classes.mage.moves.k, "k", 1, 1.0, w)
	play(w, 1)
	check(w.fighters[1].state != "held" and w.fighters[0].holds == -1, "a carrier blown apart drops the carried")
	var need := {}
	for part in ["torso", "arm_l"]:
		w = duel()
		var n := 0
		while w.fighters[1].wounds[part] < 100.0 and n < 500 and w.fighters[1].lives == 3:
			w.fighters[1].take_hit({"dmg": 1.0, "kb": 1.0, "angle": 20, "part": part.get_slice("_", 0)}, "x", 1, 1.0, w)
			w.fighters[1].wounds.arm_r = 0.0
			w.fighters[1].wounds[part] = maxf(w.fighters[1].wounds[part], 0.0)
			n += 1
		need[part] = n
	check(need.torso > need.arm_l * 1.6, "the torso takes far more than an arm: %s" % need)


func _healing() -> void:
	var rates := {}
	for who in t.fighters:
		var w = World.new(t, [who, "warrior"])
		var f = w.fighters[0]
		for l in ["torso", "arm_l", "leg_r"]:
			f.wounds[l] = 80.0
		f.lost.arm_r = true
		play(w, int(f.mender.max) + 5, {"block": true, "down": true})
		rates[who] = f.mender.rate
		check(f.wounds.torso < 80.0 and f.mend_cd > 0 and f.state != "mend", "%s heals with S+H, then has to wait" % who)
		check(f.lost.arm_r == (f.cls != "mage"), "%s grows an arm back: %s" % [who, not f.lost.arm_r])
		var left: float = f.wounds.torso
		play(w, 40)
		play(w, 60, {"block": true, "down": true})
		check(f.wounds.torso == left, "%s cannot heal again at once" % who)
	check(rates.values().all(func(r): return rates.values().count(r) <= 3) and rates.mage == rates.values().max() and rates.warrior == rates.values().min(), "each heals at their own speed: %s" % rates)
	var w = duel()
	play(w, 30, {"block": true, "down": true})
	check(w.fighters[0].state == "block", "with nothing to heal S+H just blocks")
	w = duel()
	w.fighters[0].wounds.torso = 60.0
	play(w, 60, {"block": true, "down": true})
	check(w.fighters[0].state == "mend", "healing takes a while")
	w.fighters[0].take_hit(t.classes.warrior.moves.j1, "j1", 1, 1.0, w)
	play(w, 1, {"block": true, "down": true})
	check(w.fighters[0].state == "hitstun" and w.fighters[0].mend_cd > 0, "a hit breaks it off")
	w = duel()
	w.fighters[0].wounds.torso = 60.0
	play(w, 60, {"block": true, "down": true})
	play(w, 2, {})
	check(w.fighters[0].state == "free", "letting go stops it")


func _upgrades() -> void:
	var w = World.new(t, ["warrior", "mage"])
	var f = w.fighters[0]
	check(f.bare() and not f.can_use("k") and not f.can_use("super") and f.can_use("j1") and f.can_guard(), "a fight starts bare-handed: fists and a weak guard")
	play(w, 420)
	check(w.lights.size() == 2 and w.lights.all(func(l): return l.what == "might" and l.still), "a power light each lands first: %s" % [w.lights])
	w.lights = [{"n": 91, "what": "might", "pos": f.pos + Vector2(30, 0), "age": 0, "still": true}]
	play(w, 40, {"grab": true})
	check(f.might == 1 and w.lights.is_empty() and f.can_use("k"), "the grab key takes the power light")
	w.lights = [{"n": 99, "what": "might", "pos": f.pos, "age": 0, "still": true}]
	play(w, 40, {"grab": true})
	check(w.lights.size() == 1 and f.might == 1, "each kind is taken only once")
	f.gain("armor")
	check(not f.wants("armor") and not f.wants("might"), "one of each and there is nothing left to take")
	var jab: Dictionary = t.classes.mage.moves.j1
	f.take_hit(jab, "j1", 1, 1.0, w)
	check(f.damage == 0.0 and f.shell_cd > 0, "the shell eats one hit")
	f.take_hit(jab, "j1", 1, 1.0, w)
	check(is_equal_approx(f.damage, jab.dmg * t.lights.dmg_taken), "the next lands, softened by the armour: %s" % f.damage)
	f.shell_cd = 1
	play(w, 2)
	check(f.shell_cd == 0, "the shell comes back")
	f.pos = Vector2(3000, 0)
	f.grounded = false
	play(w, 1)
	check(f.lives == 2 and f.might == 0 and f.armor == 0 and f.wants("might"), "a lost life takes both, and they can be taken again")
	for who in t.fighters:
		w = World.new(t, [who, "warrior"])
		w.fighters[0].gain("might")
		w.fighters[1].pos.x = w.fighters[0].pos.x + (70 if who in ["tojill", "saku"] else 130)
		if who == "yunta":  # his K has to be copied first
			w.fighters[0].borrow(World.new(t, ["mage", "mage"]).fighters[0], 900, w)
		play(w, 90, {"k": true})
		check(w.fighters[1].damage > 0.0, who + "'s K lands")


func _gozo(level: int, gap := 260.0):
	var w = World.new(t, ["gozo", "warrior"])
	for i in level:
		w.fighters[0].gain("might")
	w.fighters[0].meter = 100.0
	w.fighters[0].pos.x = -gap / 2
	w.fighters[1].pos.x = gap / 2
	return w


func _gozo_melee() -> void:
	var j := {"j": true}
	var k := {"k": true}
	var down := {"k": true, "down": true}
	for side in [-1, 1]:
		var finish := {"k": true, "x": side}
		for route in [[j, k, down, finish], [{"j": true, "x": side}, j, j, k, down, j, j, j], [k, down, finish]]:
			var w = duel("gozo", "warrior", side * 58.0)
			var f = w.fighters[0]
			f.face = side
			var d = w.fighters[1]
			var next := 0
			var hits := 0
			var colors := []
			var continuous := true
			for frame in 170:
				var before: float = d.damage
				play(w, 1, route[hits] if frame == next else {})
				if d.damage > before:
					hits += 1
					if f.move.has("force_color"):
						colors.append(f.move.force_color)
					next = frame + (3 if side < 0 else 8)
					if hits == route.size():
						break
				if hits > 0 and d.state != "hitstun":
					continuous = false
			check(continuous and hits == route.size() and colors == ["blue", "red", "purple"], "Gozo melee %d: %s in %d hits" % [side, colors, hits])
			check(w.shot_count == 0 and d.vel.x * side > 4 and f.cool.k > 0 and f.cool.kd > 0, "Purple launches without a projectile and respects cooldowns")
		var raw = duel("gozo", "warrior", side * 55.0)
		play(raw, 12, finish)
		check(raw.fighters[0].move.name == "RED PALM" and raw.shot_count == 0 and raw.fighters[1].damage == 10, "raw close side K is Red")
	var guard = _gozo(1, 50.0)
	play(guard, 15, k, {"block": true})
	check(not guard.fighters[0].flow_hit and guard.fighters[1].damage == 0, "guard denies the fusion starter")
	var reset = _gozo(1, 50.0)
	play(reset, 10, k)
	play(reset, 50, down)
	reset.fighters[1].pos.x = reset.fighters[0].pos.x + 50
	play(reset, 1, {"k": true, "x": 1})
	check(reset.fighters[0].move.name == "RED PALM", "letting the string end loses Purple")


func _horizon() -> void:
	var w = _gozo(0, 56.0)
	var f = w.fighters[0]
	var jab: Dictionary = w.fighters[1].cfg.moves.j1
	check(not f.barrier() and f.cfg.moves.j1.name == "JAB", "no focus or special punches before the light")
	f.gain("might")
	for i in 2:
		check(f.take_hit(jab, "j1", -1, 1.0, w) == "block", "automatic interception %d" % i)
	check(f.focus == 20 and f.take_hit(jab, "j1", -1, 1.0, w) == "hit", "the third blow gets through")
	play(w, 100)
	check(f.focus > 20 and f.focus < 40, "focus recovers after a pause")
	f.heal()
	check(f.barrier() and f.focus == 100, "new life restores focus")
	check(f.take_hit(w.fighters[1].cfg.moves.throw, "throw", -1, 1.0, w) == "hit", "throws beat the passive")
	w = _versus("sylos", "gozo", 1, 1, 180.0)
	w.fighters[0].meter = 100.0
	play(w, 55, {"l": true})
	check(w.fighters[0].stolen.is_empty() and w.fighters[1].focus == 60, "the barrier spends one charge stopping a chain")
	w = _gozo(1, 65.0)
	f = w.fighters[0]
	f.focus = 0
	play(w, 7, {"j": true})
	check(f.focus >= 9 and w.fighters[1].vel.x < 0, "the first hit pulls in and refills focus")
	w = _gozo(1, 520.0)
	play(w, 20, {"k": true})
	var pin: Vector2 = w.anchor(0).pos
	play(w, 20, {"k": true})
	check(w.shots.size() == 1 and w.anchor(0).pos == pin and w.fighters[0].cool.k > 0, "second K pins the orb without a new cast")
	w = _gozo(1, 340.0)
	f = w.fighters[0]
	play(w, 42, {"k": true})
	play(w, 15, {"k": true, "down": true})
	check(w.anchor(0).is_empty() and f.pos.x > 200 and f.face == -1, "shift consumes blue and turns back")
	check(w.fighters[1].damage > 4, "strike catches the trapped target")
	w = _gozo(1, 170.0)
	play(w, 18, {"k": true, "down": true})
	check(w.fighters[0].pos.x > 10 and w.fighters[1].damage > 0, "no anchor: short shift and strike")
	w = _gozo(1)
	play(w, 8, {"k": true, "up": true})
	check(w.fighters[0].pos.y < -48, "sky fold blinks up")
	w = _gozo(1, 200.0)
	play(w, 95, {"l": true, "l_held": true})
	play(w, 23)
	check(w.fighters[1].damage > 40 and w.shots.size() == 1 and w.shots[0].pierce, "late release pierces the target")
	var damage: float = w.fighters[1].damage
	play(w, 60)
	check(w.fighters[1].damage == damage, "end blast cannot double hit")
	w = _gozo(1, 220.0)
	f = w.fighters[0]
	f.meter = 100
	play(w, 505, {"l": true})
	check(f.state == "free" and w.fighters[1].state == "daze", "a completed domain leaves a follow-up window")
	check(f.focus == 0 and not f.ready("k") and f.ready("ku"), "burnout leaves sky recovery available")
	f.wounds.torso = 42
	play(w, 12, {"block": true, "down": true})
	check(f.focus >= 60 and f.wounds.torso == 2 and not f.ready("k"), "reverse flow restores focus without resetting cooldowns")


func _return_red() -> void:
	var side := {"k": true, "x": 1}
	for direction in [-1, 1]:
		var w = _gozo(1, 150.0 * direction)
		var f = w.fighters[0]
		var d = w.fighters[1]
		side.x = direction
		play(w, 34, side)
		check(not w.red_carry(f).is_empty(), "side K offers recall when it carries someone")
		var before: float = d.damage
		var cd: int = f.cool.kf
		play(w, 1, side)
		play(w, 10)
		check(w.shots.size() == 1 and w.shots[0].pos.y < -125 and d.damage == before and f.cool.kf == cd - 11, "Red loops overhead without damage or a second cooldown")
		play(w, 34)
		check(not w.red_carry(f).is_empty() and absf(d.pos.x - f.pos.x) < 60 and d.damage == before + f.me.return_red.dmg * f.power(), "the return carries the target back into reach, one hit only")
		check(w.pulse_ready(f, w.red_carry(f)), "the jab prompt appears at close range")
		play(w, 7, {"j": true})
		check(w.shots.is_empty() and w.events.any(func(e): return e.kind == "pulse") and d.vel.x * direction > 8, "a timed jab ends the ride and launches away")
		check(f.cfg.moves.j1.dmg == 3 and f.cfg.moves.kf.has("sever"), "both ordinary moves survive the variation")
	var held = _gozo(1, 150.0)
	play(held, 34, side)
	var damage: float = held.fighters[1].damage
	play(held, 65, side, {"block": true})
	check(held.shots.is_empty() and held.fighters[1].damage == damage, "the released rival has time to guard the return")
	var parried = _gozo(1, 150.0)
	play(parried, 34, side)
	play(parried, 24, side)
	play(parried, 6, {}, {"block": true})
	check(parried.shots.size() == 1 and parried.shots[0].owner == 1 and not parried.shots[0].has("loop") and parried.shots[0].vel.x > 0, "a parry sends a straight Red back out")
	var cpu = _gozo(1, 150.0)
	var brain = Cpu.new(0, t.cpu.hard, 21)
	brain.smart = true
	play(cpu, 32, side)
	for i in 60:
		cpu.step([brain.think(cpu), Cpu.blank()])
	check(cpu.events.any(func(e): return e.kind == "pulse"), "Gozo's CPU can time the return")


func _pincer() -> void:
	var call_pair := func():
		var w = _versus("saku", "warrior", 1, 1, 420.0)
		play(w, 39, {"l": true, "down": true})
		w.fighters[1].pos = w.fighters[0].pos + Vector2(46, 0)
		return w
	var web := {"down": true, "k": true}
	var w = call_pair.call()
	var d = w.fighters[1]
	play(w, 12, web)
	check(w.beasts.all(func(b): return b.act == "flank" and (d.pos.x - b.pos.x) * b.face > 0) and w.beasts[0].face != w.beasts[1].face, "Fault Web calls both idle beasts to opposite sides")
	var damage: float = d.damage
	play(w, 20)
	check(d.damage == damage and w.beasts[0].act == "claw" and w.beasts[1].act == "raise", "the shadows warn before either strike")
	play(w, 28)
	check(d.damage > damage and w.events.any(func(e): return e.kind == "beast_slam"), "claws followed by Maho's blow")
	w = call_pair.call()
	play(w, 18, web, {"block": true})
	check(not w.events.any(func(e): return e.kind == "pincer"), "a blocked web calls nobody")
	w = call_pair.call()
	play(w, 12, web)
	var after_web: float = w.fighters[1].damage
	play(w, 40, {}, {"block": true})
	check(w.fighters[1].damage == after_web, "the web leaves time to guard the pincer")
	w = call_pair.call()
	for b in w.beasts:
		b.act = "run"
	w.fighters[1].pos.x = t.stage.half_width - 20
	w._pincer(w.fighters[0], w.fighters[1], 1)
	check(w.beasts[1].act == "run" and w.beasts[0].act == "flank", "only the side with room opens at the ledge")
	w.beasts[0].act = "run"
	w.fighters[1].pos.x = 0
	w.realms.append({"pos": Vector2(0, -40), "r": {"radius": 70}, "side": {1: true, -w.beasts[1].n: false}})
	w._pincer(w.fighters[0], w.fighters[1], 1)
	check(w.beasts.all(func(b): return b.act == "run"), "neither a beast outside nor a shadow beyond the wall can cross it")
	w = call_pair.call()
	w._hurt_beast(w.beasts[0], 999, 1)
	w.beasts[0].act = "raise"
	w.beasts[0].st = 0
	play(w, 12, web)
	check(w.beasts.size() == 1 and w.beasts[0].act == "raise" and w.beasts[0].st == 12, "no revival and no interrupting a busy beast")


func _orbs() -> void:
	var w = _gozo(1)
	check(w.fighters[0].bare() and w.fighters[0].can_use("k") and w.fighters[0].can_use("kp"), "Gozo stays bare-handed; one light gives him purple too")
	var x: float = w.fighters[1].pos.x
	play(w, 19, {"k": true})
	check(w.fighters[1].damage == 0.0 and w.fighters[1].pos.x < x - 8.0, "the blue orb draws a fighter in before it touches: %.0f px" % (x - w.fighters[1].pos.x))
	var held = _gozo(1)
	play(held, 19, {"k": true}, {"block": true})
	check(x - held.fighters[1].pos.x < (x - w.fighters[1].pos.x) * 0.6, "blocking holds against it")
	w = _gozo(1, 120.0)
	x = w.fighters[1].pos.x
	play(w, 60, {"k": true, "x": 1})
	check(w.fighters[0].move_id != "k" and w.fighters[1].pos.x > x + 250.0, "the red orb drives them away: %.0f px" % (w.fighters[1].pos.x - x))
	w = _gozo(1, 120.0)
	var red_dmg := []
	var apart := 0.0
	for i in 90:
		play(w, 1, {"k": true, "x": 1} if i == 0 else {})
		if not w.shots.is_empty() and w.shots[0].has("caught"):
			red_dmg.append(w.fighters[1].damage)
			apart = maxf(apart, absf(w.fighters[1].pos.x - w.shots[0].pos.x))
	check(red_dmg.size() > 25 and red_dmg[-1] > red_dmg[0] and apart < 60.0, "it carries them all the way, hurting as it goes: %d frames, %s to %s" % [red_dmg.size(), red_dmg[0], red_dmg[-1]])
	check(w.fighters[1].damage > red_dmg[-1] and not w.events.any(func(e): return e.kind == "boom"), "one last blow at the end, no explosion")
	w = _gozo(1, 120.0)
	play(w, 60, {"k": true, "x": 1}, {"block": true})
	check(w.fighters[1].damage == 0.0 and w.shots.is_empty(), "a block stops it")
	var ends := []
	for hurt in [false, true]:
		w = _gozo(1)
		var f = w.fighters[1]
		f.pos.x = t.stage.half_width - 6
		if hurt:
			f.wounds.leg_l = 90.0
		for i in 30:
			f.shove = Vector2(5, 0)
			play(w, 1)
		ends.append(f.pos.x > t.stage.half_width)
	check(ends == [false, true], "at the edge sound legs hold against a push, a broken one does not: %s" % [ends])
	w = _gozo(1)
	play(w, 35, {"k": true, "k_held": true})
	check(w.shots.size() == 1 and w.shots[0].kind == "blue", "K kept down is only the blue orb now")
	w = _gozo(1)
	play(w, 60, {"l": true, "l_held": true})
	check(w.fighters[0].move_id == "kp" and w.shots.is_empty(), "L held joins red and blue")
	play(w, 6)
	check(w.shots.size() == 1 and w.shots[0].kind == "purple" and w.fighters[0].damage == 0.0, "let go: the purple orb flies")
	check(w.shots[0].size.x < 80.0, "no bigger than it was in the hands")
	play(w, 120)
	check(w.fighters[1].damage >= t.fighters.gozo.own.kp.dmg * 0.8 and w.fighters[0].cool.get("kp", 0) == 0, "and hits hard, once: %.0f" % w.fighters[1].damage)
	check(w.events.filter(func(e): return e.kind == "boom").size() == 1 and w.fighters[0].damage == 0.0, "it blows up on touch; far away Gozo is safe")
	for gap in [110.0, 900.0]:
		w = _gozo(1, gap)
		w.fighters[1].armor = 0
		play(w, 60, {"l": true, "l_held": true})
		play(w, 20 if gap < 200.0 else 85)
		var burst: bool = w.events.any(func(e): return e.kind == "boom")
		if gap < 200.0:
			check(burst and w.fighters[0].damage > 10.0 and w.fighters[1].damage > w.fighters[0].damage and w.fighters[0].stats.dealt <= w.fighters[1].damage + 0.1, "too close and it takes Gozo too: %.0f and %.0f" % [w.fighters[0].damage, w.fighters[1].damage])
		else:
			check(burst and w.fighters[1].damage == 0.0, "nobody there: it goes off where it ends")
	w = _gozo(1, 500.0)
	play(w, 160, {"l": true, "l_held": true})
	check(w.shots.is_empty() and w.fighters[0].damage > 0.0 and w.fighters[0].wounds.arm_r > 40.0, "held too long it goes off in Gozo's hands")
	for gap in [170.0, 330.0]:  # as big as when it is let go, and no bigger
		w = _gozo(1, gap)
		w.fighters[1].armor = 0
		play(w, 122, {"l": true, "l_held": true})
		check((w.fighters[1].damage >= t.fighters.gozo.own.kp.boom.dmg) == (gap < 200.0), "a backfire at %.0f px does %.0f" % [gap, w.fighters[1].damage])
	w = _gozo(1)
	w.fighters[0].lost.arm_l = true
	play(w, 60, {"l": true, "l_held": true})
	check(w.fighters[0].move_id != "kp", "one arm cannot join them")
	w = _gozo(1, 500.0)
	w.fighters[0].wounds.torso = 70.0
	w.fighters[0].lost.arm_l = true
	w.fighters[0].lost.leg_r = true
	play(w, 12, {"block": true, "down": true})
	play(w, 1)  # lets go
	check(w.fighters[0].wounds.torso <= 70.0 - t.fighters.gozo.mend_up.surge and not w.fighters[0].lost.arm_l and not w.fighters[0].lost.leg_r and w.fighters[0].mend_cd > 1000, "S+H heals and regrows at once, then a long wait")
	_whole()


## Limbs back at the press of a button, paid for by a head that never heals.
func _whole() -> void:
	for who in ["gozo", "saku"]:
		var back: float = {"gozo": 50.0, "saku": 75.0}[who]
		var w = _versus(who, "warrior", 0, 1, 500.0)
		var f = w.fighters[0]
		f.lost.arm_l = true
		f.lost.leg_r = true
		f.wounds.head = 20.0
		play(w, 2, {"block": true, "down": true})
		check(not f.lost.arm_l and not f.lost.leg_r and absf(f.wounds.arm_l - back) < 1.0 and absf(f.wounds.leg_r - back) < 1.0, "%s: both limbs back at once, worn to %.0f" % [who, back])
		check(f.wounds.head == 44.0, "%s: the head pays for each" % who)
		check(f.revel > 0 and f.fresh == ["arm_l", "leg_r"], "%s: and shows it off" % who)
		play(w, 340, {"block": true, "down": true})
		check(f.wounds.head == 44.0 and f.wounds.arm_l < back, "%s: the arm heals on, the head does not" % who)
		w = _versus(who, "warrior", 0, 1, 500.0)
		f = w.fighters[0]
		f.wounds.head = 60.0
		check(not f.can_mend(), "%s: a head alone cannot be healed" % who)
		f.wounds.head = 95.0
		f.lost.arm_l = true
		play(w, 2, {"block": true, "down": true})
		check(f.lost.arm_l and f.lives == 3, "%s: it never costs the last of the head" % who)
	var g = _gozo(1, 500.0)
	g.fighters[0].lost.arm_l = true
	g.fighters[0].wounds.torso = 90.0
	play(g, 40, {"block": true, "down": true})
	check(g.fighters[0].state == "mend" and g.fighters[0].wounds.torso == 50.0, "at full power he heals once, and may go on showing off: %s, %.0f" % [g.fighters[0].state, g.fighters[0].wounds.torso])
	play(g, 80, {"block": true, "down": true})
	check(g.fighters[0].state != "mend", "but not for ever")
	# the way a body ends
	for who in ["gozo", "saku", "sylos"]:
		var w = _versus(who, "warrior", 0, 1, 300.0)
		w.events.clear()
		w.lose_life(w.fighters[0], "blast")
		var bits: Array = w.items.map(func(i): return i.limb)
		if who == "gozo":
			play(w, 90)
			var gap: float = (w.items[1].pos.x - w.items[0].pos.x) * w.items[1].way
			check(w.items[0].way == w.items[1].way and gap > 15.0 and w.items.all(func(i): return i.still and i.turn == 0.0), "his halves lie in one line, head at one end, feet at the other: %.0f" % gap)
		check((bits == ["bottom", "top"]) == (who == "gozo") and w.events.any(func(e): return e.kind == "ko" and e.how == ("halves" if who == "gozo" else "blast")), "%s ends as %s" % [who, bits])



func _versus(a: String, b: String, la: int, lb: int, gap := 300.0):
	var w = World.new(t, [a, b])
	for i in 2:
		w.fighters[i].pos.x = [-gap / 2, gap / 2][i]
		for n in [la, lb][i]:
			w.fighters[i].gain("might")
	w.fighters[0].meter = 100.0  # every move on L is paid from it
	return w


func _clash() -> void:
	var w = _versus("mage", "mage", 1, 1)
	play(w, 60, {"k": true}, {"k": true})
	check(w.shots.is_empty() and w.fighters[0].damage == 0.0 and w.fighters[1].damage == 0.0, "two equal shots cancel out")
	check(w.events.filter(func(e): return e.kind == "clash" and e.even).size() == 1, "once")
	w = _versus("archer", "mage", 1, 1)
	play(w, 70, {"k": true, "x": 1}, {"k": true})
	var full: float = w.fighters[0].cfg.moves.kf.dmg
	check(w.fighters[0].damage == 0.0 and is_equal_approx(w.fighters[1].damage, full * t.clash.keep), "the higher one goes through, weaker: %s of %s" % [w.fighters[1].damage, full])
	w = _versus("warrior", "mage", 1, 1, 230.0)
	play(w, 12, {"k": false}, {"k": true})
	play(w, 40, {"k": true, "x": 1})
	check(w.events.any(func(e): return e.kind == "clash") and w.fighters[0].damage == 0.0 and w.shots.is_empty(), "a strong blade special cuts a plain fireball down")
	w = _versus("gozo", "mage", 1, 1, 420.0)
	play(w, 45, {"l": true, "l_held": true})
	play(w, 90, {}, {"k": true})
	check(w.fighters[0].damage == 0.0 and w.fighters[1].damage > 0.0, "purple swallows a fireball")


## Gozo's guard: nothing arrives, not even a throw, until the guard runs out.
func _untouched() -> void:
	var w = _versus("gozo", "archer", 1, 1, 260.0)
	play(w, 10, {"block": true})
	var closest := 999.0
	w.fighters[1].buf.k = 5
	for i in 70:
		play(w, 1, {"block": true})
		for s in w.shots:
			closest = minf(closest, absf(s.pos.x - w.fighters[0].pos.x))
	check(w.fighters[0].damage == 0.0 and closest > 40.0 and w.shots.is_empty() and w.fighters[0].state == "block", "an arrow slows and stops short: %.0f px" % closest)
	w = _versus("gozo", "warrior", 1, 1, 40.0)
	play(w, 10, {"block": true})
	var x: float = w.fighters[0].pos.x
	w.fighters[0].take_hit(w.fighters[1].cfg.moves.throw, "throw", -1, 1.0, w)
	check(w.fighters[0].damage == 0.0 and w.fighters[0].state == "block", "a throw does not reach either")
	play(w, 3, {"block": true})
	check(w.fighters[0].pos.x == x, "and nothing moves him")
	var broke := false
	for i in 40:
		broke = broke or w.fighters[0].take_hit(w.fighters[1].cfg.moves.kf, "kf", -1, 1.0, w) == "break"
	check(broke, "but the guard does run out")


## A blow that lands on the head hurts the head, whatever part the move aims at.
func _head_blows() -> void:
	var w = duel()
	w.fighters[0].pos.y = -34.0
	w.fighters[0].grounded = false
	play(w, 14, {"j": true})
	check(w.fighters[1].wounds.head > 0.0 and w.fighters[1].wounds.torso == 0.0, "a jumping slash into the face wounds the head: %s" % w.fighters[1].wounds)
	w = duel()
	play(w, 14, {"j": true})
	check(w.fighters[1].wounds.head == 0.0 and w.fighters[1].wounds.torso > 0.0, "the same slash from the floor still hits the body")
	w = duel("mage", "warrior", 200.0)
	w.fighters[0].pos.y = -20.0
	w.fighters[0].plat = [0.0, -20.0, 400.0]
	w.fighters[0].start("k", Cpu.blank(), w)
	w.fighters[0].st = int(w.fighters[0].move.windup) - 1
	play(w, 40)
	check(w.fighters[1].wounds.head > 0.0, "so does a fireball at head height: %s" % w.fighters[1].wounds)


## Two round spaces: how far one reaches, and what happens when they meet.
func _circles() -> void:
	for who in ["gozo", "saku"]:
		var alone := 0.0
		for late in [-1, 0, 6, 20, 34]:  # frames the rival answers after; -1 = never
			var w = _versus(who, "saku" if who == "gozo" else "gozo", 1, 1, 260.0)
			var a = w.fighters[0]
			var d = w.fighters[1]
			a.meter = 100.0
			d.meter = 100.0 if late >= 0 else 0.0
			var both := 0
			for i in 540:
				var press := {"l": true}
				play(w, 1, press if i == 0 else {}, press if late >= 0 and i >= late and i < late + (3 if late > 0 else 1) else {})
				both += int(w.realms.size() == 2)
			var broke: int = w.events.filter(func(e): return e.kind == "shatter").size()
			if late < 0:
				alone = d.damage
				check(broke == 0 and alone > 20.0, "%s alone: the whole of it, %.1f" % [who, alone])
			elif late == 0:
				check(broke == 1 and a.damage == 0.0 and d.damage == 0.0, "%s: opened together, nobody is hurt and both break" % who)
			else:
				check(broke == 1 and both > 10 and w.realms.is_empty() and a.damage == 0.0 and d.damage > 0.0 and d.damage < alone * 0.3, "%s: the slower by %d is struck until both break: %.2f, %d frames" % [who, late, d.damage / alone, both])
	var w = _versus("gozo", "saku", 1, 1, 800.0)
	w.fighters[0].meter = 100.0
	play(w, 40, {"l": true})
	check(w.fighters[1].damage == 0.0 and w.fighters[1].state == "free", "outside the circle nothing happens")
	w = _versus("gozo", "saku", 1, 1, 300.0)
	w.fighters[0].meter = 100.0
	var reached := []  # its edge takes time to get there
	for i in 45:
		play(w, 1, {"l": true} if i == 0 else {})
		if w.fighters[1].state == "daze":
			reached.append(i)
	check(reached[0] > 28 and reached[0] < 42, "it spreads from the caster: reaches the far side after %d frames" % reached[0])
	w = _versus("gozo", "saku", 1, 1, 800.0)
	w.fighters[0].meter = 100.0
	play(w, 32, {"l": true})
	w.fighters[1].pos.x = w.fighters[0].pos.x + 280.0
	play(w, 70)
	check(w.fighters[1].damage > 0.0, "whoever gets in before the wall closes is struck")


func _realm() -> void:
	var cast := func(gap: float, ready: Callable):
		var w = _gozo(1, gap)
		w.fighters[0].meter = 100.0
		ready.call(w)
		play(w, 530, {"l": true})
		return w
	var w = cast.call(300.0, func(_w): pass)
	var d = w.fighters[1]
	check(d.lives == 3 and d.wounds.head > 20.0 and d.wounds.head < 60.0 and d.wounds.torso == 0.0, "the hollow sky wounds only the head: %s" % d.wounds)
	check(w.realms.is_empty() and w.fighters[0].state == "free" and d.state == "free", "after 8 seconds it is over")
	w = cast.call(300.0, func(x): x.fighters[1].wounds.head = t.fighters.gozo.own.super.realm.weak_head)
	var ko: Array = w.events.filter(func(e): return e.kind == "ko")
	check(w.fighters[1].lives == 2 and ko.size() == 1 and ko[0].how == "head" and w.items.any(func(i): return i.limb == "body" and i.gone.head), "a head already hurt bursts, the body stays")
	check(not w.fighters[1].lost.head, "and is back on the next life")
	w = cast.call(300.0, func(x):
		for l in ["torso", "arm_l", "arm_r", "leg_l", "leg_r"]:
			x.fighters[1].wounds[l] = 65.0)
	check(w.fighters[1].lives == 2, "so does the head of a worn-out body")
	w = cast.call(1000.0, func(_w): pass)
	check(w.fighters[1].damage == 0.0, "out of reach, nothing happens")
	w = cast.call(300.0, func(x):
		x.fighters[1].wounds.head = 80.0
		x.fighters[1].armor = 1
		x.fighters[1].wounds.head = 52.0)
	check(w.fighters[1].lives == 3 and w.fighters[1].shell_cd > 0, "a full armour shell takes it instead")
	w = _gozo(1, 300.0)
	w.fighters[0].meter = 100.0
	play(w, 60, {"l": true}, {"block": true})
	play(w, 60, {}, {"block": true})
	check(w.fighters[1].wounds.head > 0.0, "a block does not help")
	w = _gozo(1, 300.0)
	w.fighters[0].meter = 100.0
	play(w, 8, {"l": true})
	w.fighters[0].take_hit(w.fighters[1].cfg.moves.j3, "j3", -1, 1.0, w)
	play(w, 60)
	check(w.realms.is_empty() and w.fighters[1].damage == 0.0, "hit during the sign, it never opens")
	_circles()
	_walls()
	w = _gozo(1, 300.0)
	w.fighters[0].meter = 100.0
	w.fighters[0].pos.y = -90.0
	w.fighters[0].grounded = false
	play(w, 60, {"l": true})
	var y: float = w.fighters[0].pos.y
	w = _gozo(1, 300.0)
	w.fighters[1].lives = 1
	w.fighters[1].wounds.head = 90.0
	w.fighters[0].meter = 100.0
	play(w, 190, {"l": true})
	check(w.over and w.winner == 0 and y <= 0.0, "it can take the last life")


## The black wall: who it stops, who it does not, and what breaks it.
func _walls() -> void:
	for who in ["gozo", "saku", "yunta"]:
		var row: Dictionary = t.fighters[who].own.super.realm
		var w = _versus(who, "warrior", 1, 1, 200.0)
		var f = w.fighters[0]
		var d = w.fighters[1]
		f.meter = 100.0
		play(w, 17 + int(row.hold), {"l": true})
		check(d.state == "daze" and f.state != "daze", who + ": held while it opens")
		play(w, 6)
		check(d.state == "free", who + ": then free to fight")
		var mid: Vector2 = w.realms[0].pos
		play(w, 110, {}, {"x": 1})
		check(d.pos.x < mid.x + row.radius and d.pos.x > mid.x + row.radius - 40.0, "%s: nobody walks out: %.0f" % [who, d.pos.x - mid.x])
		play(w, 130, {"x": -1})
		check(f.pos.x > mid.x - row.radius, who + ": not even its owner")
		d.pos = mid + Vector2(0, -260)
		d.grounded = false
		play(w, 3, {}, {"jump": true})
		check(d.pos.y > mid.y - row.radius, who + ": nor over the top")
		w = _versus(who, "warrior", 1, 1, 800.0)
		d = w.fighters[1]
		w.fighters[0].meter = 100.0
		play(w, 60, {"l": true})
		play(w, 80, {}, {"x": -1})
		check(d.pos.x > w.realms[0].pos.x + row.radius and d.damage == 0.0, "%s: nobody walks in: %.0f" % [who, d.pos.x - w.realms[0].pos.x])
		w.fighters[0].pos.x = d.pos.x - 60.0
		var hp: float = w.realms[0].hp
		play(w, 20, {"j": true, "x": 1})
		check(d.damage == 0.0 and w.realms[0].hp == hp, who + ": its owner neither hits through it nor breaks it")
		for i in 40:
			if w.realms.is_empty():
				break
			play(w, 30, {}, {"j": true, "x": -1})
		check(w.events.any(func(e): return e.kind == "shatter") and w.realms.is_empty(), who + ": blows from outside break it")
		w = _versus(who, "warrior", 1, 1, 200.0)
		w.fighters[0].meter = 100.0
		play(w, 80, {"l": true})
		w._wear(w.realms[0], row.wall, w.realms[0].pos)
		check(w.realms.is_empty() and w.fighters[0].state == "daze", who + ": a broken space throws its owner off")
		w = _versus(who, "tojill", 1, 1, 200.0)
		f = w.fighters[0]
		d = w.fighters[1]
		f.meter = 100.0
		play(w, 50, {"l": true})
		check(d.state == "free", who + ": Tojill is not held")
		play(w, 110, {}, {"x": 1})
		check(d.damage == 0.0 and d.pos.x > w.realms[0].pos.x + row.radius + 20.0, who + ": walks out unhurt")
		play(w, 90, {}, {"x": -1})
		check(d.pos.x < w.realms[0].pos.x + row.radius and d.slowed == 0, who + ": and in again")
		play(w, 400)
		check(d.damage == 0.0, "%s: no blow of it ever touches him: %.1f" % [who, d.damage])
	var w = _versus("gozo", "mage", 1, 1, 800.0)
	w.fighters[0].meter = 100.0
	play(w, 60, {"l": true})
	var hp: float = w.realms[0].hp
	w.fighters[1].face = -1
	play(w, 70, {}, {"k": true})
	check(w.fighters[0].damage == 0.0 and w.realms[0].hp < hp and w.shots.is_empty(), "a shot ends at the wall and wears it down")
	w = _versus("yunta", "warrior", 1, 1, 200.0)
	w.fighters[0].meter = 100.0
	play(w, 90, {"l": true})
	w.lose_life(w.fighters[0], "fall")
	check(w.realms.is_empty(), "it falls with its owner")
	w = _versus("gozo", "warrior", 1, 1, 200.0)
	w.fighters[0].pos.x = 500.0
	w.fighters[1].pos.x = 420.0
	w.fighters[0].meter = 100.0
	play(w, 60, {"l": true})
	w.fighters[1].pos = Vector2(700, 120)
	w.fighters[1].grounded = false
	play(w, 90)
	check(w.fighters[1].pos.y > 300.0 or w.fighters[1].lives == 2, "whoever falls off the stage inside it still falls")


## One helper per life: its own health, a blow after each of his, a beam at his word.
func _phantom() -> void:
	var w = _versus("yunta", "warrior", 1, 1, 60.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	var row: Dictionary = f.cfg.moves.ld.phantom
	play(w, 32, {"l": true, "down": true})
	check(w.beasts.size() == 1 and f.phantom.hp == row.hp and f.meter == 70.0 and f.umbra == 150.0, "S+L calls the Phantom, for 30% super")
	f.phantom.cd = 9999
	play(w, 26, {"j": true})
	check(d.damage == f.cfg.moves.j1.dmg + row.row.dmg, "it strikes after his J: %.1f" % d.damage)
	play(w, 14)  # its blow has to end first
	f.phantom.cd = 0
	d.set_state("free")
	d.vel = Vector2.ZERO
	d.pos.x = f.pos.x + 120.0
	var before: float = d.damage
	play(w, 60)
	check(d.damage == before + row.claw.dmg, "and goes for a rival by itself: %.1f" % (d.damage - before))
	w = _versus("yunta", "warrior", 1, 1, 900.0)
	f = w.fighters[0]
	d = w.fighters[1]
	play(w, 32, {"l": true, "down": true})
	play(w, 1500)
	check(not f.phantom.is_empty(), "it stays for good")
	f.pos.x += 500.0
	play(w, 2)
	check(f.phantom.pos.distance_to(f.pos) < 80.0, "too far away, it is back at once: %.0f" % f.phantom.pos.distance_to(f.pos))
	f.face = 1
	d.pos.x = f.pos.x + 220.0
	f.pos.x -= 200.0
	d.pos.x -= 200.0
	play(w, 90)
	before = d.damage
	f.phantom.cd = 9999
	hold_l(w, 24)
	play(w, 70)
	check(d.damage - before > 15.0 and not f.phantom.is_empty() and f.cool.get("kp", 0) == 0, "L held: the Phantom fires, and stays: %.1f" % (d.damage - before))
	f.meter = f.toll("kp") - 1.0
	hold_l(w, 24)
	check(f.state == "free" and f.phantom.act != "charge", "too little in the bar: no beam")
	f.umbra = 100.0
	w._hurt_beast(f.phantom, 9999.0, 1)
	check(f.phantom.is_empty() and w.beasts.is_empty() and f.state == "daze" and is_equal_approx(f.umbra, 60.0), "its death stuns him and takes energy: %s %.0f" % [f.state, f.umbra])
	play(w, int(row.stun) + 2)
	check(f.state == "free", "only for a moment")
	f.cool.clear()
	f.umbra = 150.0
	play(w, 20, {"l": true, "down": true})
	check(f.state == "free" and w.beasts.is_empty() and not f.can_use("ld"), "never again in this life")
	w.lose_life(f, "fall")
	play(w, 200)
	f.gain("might")
	check(f.can_use("ld"), "a new life may call again")
	play(w, 32, {"l": true, "down": true})
	check(w.beasts.size() == 1, "and does")
	w.lose_life(f, "fall")
	check(w.beasts.is_empty() and f.phantom.is_empty(), "it dies with him")
	w = _versus("yunta", "warrior", 1, 1, 60.0)
	play(w, 32, {"l": true, "down": true})
	w.fighters[0].phantom.cd = 9999
	w.fighters[0].phantom.pos = w.fighters[1].pos + Vector2(-30, 0)
	w.fighters[0].pos.x -= 60.0
	before = w.fighters[0].phantom.hp
	play(w, 14, {}, {"j": true, "x": -1})
	check(w.fighters[0].phantom.hp < before, "a rival can beat it down")


## L kept down for n frames, then let go.
func hold_l(w, n: int) -> void:
	for i in n:
		play(w, 1, {"l": i == 0, "l_held": true})


func _haunted(foe := "warrior", gap := 200.0):
	var w = _versus("yunta", foe, 1, 1, gap)
	w.call_phantom(w.fighters[0])
	play(w, 26)
	w.fighters[0].phantom.cd = 9999
	return w


## WASD+L: claws the nearest rival, or a bite that brings back the rival's K.
func _borrowed() -> void:
	var w = _haunted("warrior", 300.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	check(f.can_use("k") and f.cfg.moves.k.name == "RESONANT EDGE", "Yunta has a native K before a bite")
	f.borrow(d, 60, w)
	check(f.role_links.k == {"kd": "kd"}, "copied K keeps its original follow-up")
	f.give_back()
	check(f.role_links.k == t.classes.warrior.links.k, "returning a copy restores warrior K branches")
	for way in [{"x": 1}, {"x": -1}, {"up": true}]:
		f.cool.clear()
		f.phantom.pos = f.pos
		f.phantom.hug_cd = 999
		var from: Vector2 = f.phantom.pos
		play(w, 24, way.merged({"l": true}))
		var gone: Vector2 = f.phantom.pos - from
		check(gone.x > 90.0, "it goes for the rival, wherever he points: %s %s" % [way, gone])
		f.set_state("free")
		play(w, 40)
	check(w.realms.is_empty(), "and it is not the super")
	w = _haunted("warrior", 200.0)
	f = w.fighters[0]
	d = w.fighters[1]
	play(w, 30, {"l": true, "x": 1})
	check(is_equal_approx(d.damage, f.cfg.moves.lf.sic.claw.dmg) and f.loan.is_empty(), "far away it claws: %.1f" % d.damage)
	for side in [-1, 1]:  # past its tether, on either side, with the key held the other way
		w = _haunted("warrior", 480.0)
		f = w.fighters[0]
		d = w.fighters[1]
		f.pos.x = -240.0 * side
		d.pos.x = 240.0 * side
		f.phantom.pos = f.pos + Vector2(0, -12)
		play(w, 50, {"l": true, "x": -side})
		check(is_equal_approx(d.damage, f.cfg.moves.lf.sic.claw.dmg), "it reaches a far rival: %d %.1f" % [side, d.damage])
		play(w, 60)
		check(f.phantom.pos.distance_to(f.pos) < f.phantom.row.tether, "and comes back")
	w = _haunted("warrior", 480.0)  # aimed once
	f = w.fighters[0]
	d = w.fighters[1]
	play(w, 16, {"l": true, "x": 1})
	d.pos.y -= 220.0
	d.vel.y = -8.0
	play(w, 34)
	check(d.damage == 0.0, "who leaves in time is missed")
	w = _haunted("warrior", 200.0)  # nobody left: where he points
	f = w.fighters[0]
	w.fighters[1].set_state("dead")
	var stood: Vector2 = f.phantom.pos
	play(w, 24, {"l": true, "up": true})
	check(w.rival(f.id, f.pos) == null and f.phantom.pos.y < stood.y - 90.0, "alone, it goes where he points")
	for foe in ["gozo", "saku", "tojill", "sylos", "warrior", "mage", "archer"]:
		w = _haunted(foe, 60.0)
		f = w.fighters[0]
		d = w.fighters[1]
		f.phantom.pos = d.pos + Vector2(-40, -10)
		f.phantom.hug_cd = 0
		f.cool.kd = 700
		var own: String = f.cfg.moves.kd.name
		play(w, 22, {"l": true, "x": 1})
		check(d.state == "held" and d.hug == f.phantom, foe + " is seized: " + d.state)
		play(w, 24)
		check(not f.loan.is_empty() and d.state != "held" and d.damage > 0.0, foe + " is bitten")
		for m in ["k", "kf", "ku", "kd"]:
			check(f.cfg.moves[m].name == d.me.get("own", {}).get(m, d.cfg.moves[m]).name, "%s's %s" % [foe, m])
		check(d.can_use("k"), "the rival keeps it")
		for keys in [{}, {"x": 1}, {"up": true}, {"down": true}]:  # each one goes off
			f.set_state("free")
			f.cool.clear()
			f.used_up = false
			f.used_side = false
			f.umbra = 150.0
			play(w, 1, keys.merged({"k": true}))
			check(f.state == "attack" and f.move_id.begins_with("k") and f.move_id != "kp", "%s %s: %s" % [foe, keys, f.move_id])
			play(w, 50)
			play(w, 30, keys.merged({"k": true}))
		f.loan.left = 1
		f.set_state("free")
		f.cool.clear()
		play(w, 3)
		check(f.loan.is_empty() and f.cfg.moves.kd.name == own and f.can_use("k") and f.cfg.moves.k.name == "RESONANT EDGE" and f.cool.kd > 300, "%s: it fades, and his own moves come back, still resting" % foe)
		play(w, 200, {"j": true})
	# what belongs together comes together: blue, pinned, then red into it
	w = _versus("yunta", "gozo", 1, 1, 500.0)
	f = w.fighters[0]
	f.borrow(w.fighters[1], 900, w)
	play(w, 16, {"k": true})
	play(w, 1, {"k": true})
	check(w.anchor(f.id).get("vel", Vector2.ONE) == Vector2.ZERO, "K again pins the blue orb")
	play(w, 20)
	w.events.clear()
	play(w, 40, {"k": true, "x": 1})
	check(w.events.any(func(e): return e.kind == "boom" and e.purple), "red into blue is purple")
	# a copied move in progress ends as it began
	w = _versus("yunta", "tojill", 1, 1, 60.0)
	f = w.fighters[0]
	f.borrow(w.fighters[1], 6, w)
	play(w, 10, {"k": true})
	check(f.move.name == "NULL FANG" and f.state == "attack", "time runs out, the blow does not")
	play(w, 60)
	check(f.loan.is_empty(), "then it is gone")
	w = _haunted("warrior", 60.0)  # a jump away in time
	f = w.fighters[0]
	d = w.fighters[1]
	f.phantom.pos = d.pos + Vector2(-40, -10)
	play(w, 8, {"l": true, "x": 1})
	d.invuln = 30
	play(w, 40)
	check(f.loan.is_empty() and d.damage == 0.0 and f.phantom.hug_cd > 0, "who slips away keeps it to themselves")
	w = _versus("yunta", "yunta", 1, 1, 60.0)
	w.fighters[0].borrow(w.fighters[1], 900, w)
	check(w.fighters[0].loan.is_empty(), "two of him have nothing to copy")
	w = _versus("yunta", "gozo", 1, 1, 60.0)
	w.fighters[0].borrow(w.fighters[1], 900, w)
	w.lose_life(w.fighters[0], "fall")
	check(w.fighters[0].loan.is_empty(), "a lost life loses it")


func _yunta() -> void:
	var w = _versus("yunta", "warrior", 1, 1, 60.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	check(f.umbra == 150.0, "more energy than anyone")
	var used := []
	for i in 70:
		play(w, 1, {"j": i % 8 == 0})
		if f.state == "attack" and not f.move_id in used:
			used.append(f.move_id)
	check(used == ["j1", "j2", "j3"] and d.damage >= 16.0, "level, slant, thrust: %s %.1f" % [used, d.damage])
	w = _versus("yunta", "warrior", 1, 1, 60.0)
	f = w.fighters[0]
	f.umbra = 50.0
	play(w, 60)
	var slow: float = f.umbra - 50.0
	f.umbra = 50.0
	play(w, 60, {"j": true})
	check(slow > 3.0 and f.umbra - 50.0 > slow + 3.0, "energy comes back, faster with a hit")
	for side in [-1, 1]:  # through them, and a second cut later
		w = _versus("yunta", "warrior", 1, 1, 110.0 * side)
		f = w.fighters[0]
		d = w.fighters[1]
		play(w, 22, {"k": true, "x": side})
		var first: float = d.damage
		play(w, 30)
		check((f.pos.x - d.pos.x) * side > 0.0 or d.damage > first, "he ends behind them")
		check(first == f.cfg.moves.kf.dmg and is_equal_approx(d.damage, first + f.cfg.moves.kf.after.dmg), "the dash cuts, and cuts again: %.1f %.1f" % [first, d.damage])
	w = _versus("yunta", "warrior", 1, 1, 900.0)
	play(w, 80, {"k": true, "x": 1})
	check(w.late.is_empty() and w.fighters[1].damage == 0.0, "no second cut without a first")
	# Native S+K sweeps both sides, with no healing or cleanse.
	for side in [-1, 1]:
		w = _versus("yunta", "warrior", 1, 1, 112.0 * side)
		f = w.fighters[0]
		d = w.fighters[1]
		f.face = 1
		f.wounds.leg_r = 40.0
		f.slowed = 200
		f.slow_share = 0.5
		f.rooted = 100
		play(w, 12, {"k": true, "down": true})
		check(d.damage == 9 and f.umbra < 135 and f.cool.kd > 0, "Crescent Tide sweeps either side and spends energy")
		check(f.wounds.leg_r == 40 and f.slowed > 0 and f.rooted > 0, "S+K no longer heals or cleanses")
		play(w, 16, {"j": true})
		check(f.face == side and d.damage > 9, "pull into a jab from either side")
	w = _versus("yunta", "warrior", 1, 1, 180.0)
	f = w.fighters[0]
	play(w, 35, {"k": true, "down": true})
	check(w.fighters[1].damage == 0, "Crescent Tide has finite reach")
	f.umbra = 10.0
	f.cool.clear()
	play(w, 3, {"k": true, "down": true})
	check(f.state == "free", "not without energy")
	# the swords
	w = _versus("yunta", "warrior", 1, 1, 560.0)
	f = w.fighters[0]
	f.meter = 100.0
	play(w, 62, {"l": true})
	check(w.realms.size() == 1 and w.realms[0].blades.size() == 6 and f.state == "free", "six swords in the ground")
	var spent: float = f.umbra
	f.pos.x = w.realms[0].blades[0].x
	play(w, 1)
	check(f.state == "attack" and f.move_id == "blade" and w.realms[0].blades.size() == 5 and f.umbra >= spent, "walking into one: %s, for nothing" % f.move.name)
	play(w, 60)
	f.pos.x = w.realms[0].blades[0].x + 25.0
	f.set_state("free")
	play(w, 1, {"l": true})
	check(f.move_id == "blade" and w.realms[0].blades.size() == 4, "or L beside one")
	play(w, 520)
	check(w.realms.is_empty(), "all gone in the end")
	# what they hold: the K moves of everyone in the match, his own too
	for foe in ["gozo", "saku", "tojill", "sylos", "warrior", "yunta"]:
		var seen := {}
		w = _versus("yunta", foe, 1, 1, 80.0)
		f = w.fighters[0]
		d = w.fighters[1]
		var pool: Array = f.sword_moves() + d.sword_moves()
		check(pool.any(func(m): return m.name == "CURSED DASH SLASH") and (foe == "yunta" or pool.size() > 4), "%s: %s" % [foe, pool.map(func(m): return m.name)])
		for m in pool:
			w = _versus("yunta", foe, 1, 1, 80.0)
			f = w.fighters[0]
			f.umbra = 0.0
			f.cfg.moves.blade = m
			w.fighters[1].exhaust()  # Gozo's ward would stop them all
			check(f.start("blade", Cpu.blank(), w) and f.move.name == m.name, "%s goes off without energy" % m.name)
			play(w, 70)
			seen[m.name] = w.fighters[1].damage
		check((seen.values().max() > 0.0) == (foe != "tojill"), "they hurt all but Tojill: %s %s" % [foe, seen])
	for foe in t.fighters:
		w = World.new(t, ["yunta", foe], 5)
		for x in w.fighters:
			x.gain("might")
		w.fighters[0].meter = 100.0
		var brains := [Cpu.new(0, t.cpu.hard, 1), Cpu.new(1, t.cpu.hard, 2)]
		var moves := {}
		for i in 2400:
			w.step([brains[0].think(w), brains[1].think(w)])
			moves[w.fighters[0].move_id] = true
			w.events.clear()
			if not w.fighters[0].pos.is_finite() or not w.fighters[1].pos.is_finite():
				check(false, "lost in space against " + foe)
				break
		check(moves.size() > 7, "the CPU plays him against %s: %s" % [foe, moves.keys()])


func _kiln() -> void:
	for seal in [0, 1, 2]:
		var far = duel("saku", "warrior", 150.0)
		var cpu = Cpu.new(0, t.cpu.hard, 1)
		cpu.smart = true
		far.fighters[0].brands = seal
		cpu.wait = 0
		cpu.think(far)
		check(cpu.queue.all(func(q): return q.press != "k"), "Sukana CPU closes before using K")
	var bout = duel("saku", "warrior", 55.0)
	var brain = Cpu.new(0, t.cpu.hard, 1)
	play(bout, 1, {"j": true, "x": 1})
	var chain := []
	for frame in 130:
		var f0 = bout.fighters[0]
		if f0.flow_hit and (chain.is_empty() or chain.back() != f0.move_id):
			chain.append(f0.move_id)
		if f0.move_id == "j3" and f0.flow_hit:
			break
		bout.step([brain.think(bout), Cpu.blank()])
	check(chain == ["jf", "j1", "j2", "k", "kd", "j1", "j2", "j3"] and bout.fighters[0].brands == 3, "Sukana CPU confirms both seals in melee: %s" % [chain])
	var w = _versus("saku", "warrior", 1, 1, 55.0)
	var f = w.fighters[0]
	play(w, 36, {"k": true})
	check(f.brands == 1, "the elbow lights Split")
	play(w, 44, {"k": true, "x": 1})
	check(f.brands == 3, "a second kind of cut opens white fire")
	play(w, 20, {"l": true, "l_held": true})
	play(w, 45)
	check(f.brands == 3 and f.meter == 100.0, "cancelled fire preserves both seals and costs nothing")
	var target = w.fighters[1]
	target.pos = f.pos + Vector2(435, 0)
	target.vel = Vector2.ZERO
	target.set_state("free")
	var before: float = target.damage
	play(w, 70, {"l": true, "l_held": true})
	check(is_equal_approx(target.damage - before, f.cfg.moves.kp.kindled.dmg), "white fire reaches beyond ordinary fire")
	check(f.brands == 0 and f.cfg.moves.kp.dmg == 21, "only that cast spends both seals")
	w = _versus("saku", "warrior", 1, 1, 55.0)
	f = w.fighters[0]
	play(w, 45, {"k": true}, {"block": true})
	check(f.brands == 0, "blocked cuts cannot light the kiln")
	f.kindle(2, w)
	play(w, int(f.me.kiln.window))
	check(f.brands == 0, "unused seals expire")
	f.meter = 100
	play(w, 160, {"l": true})
	check(f.brands == 3, "the fourth domain cut opens the kiln")
	f.heal()
	check(f.brands == 0 and f.heat_left == 0, "a fresh life clears both seals")
	var wheel := {"seen": {}, "adapt": 6, "memory": 2, "turn": 0}
	for key in ["j1", "k", "j2", "kf"]:
		w.adapt(wheel, key, Vector2.ZERO)
	check(wheel.seen == {"j": 2, "kf": 1}, "the inherited wheel forgets the least recent family")


func _links() -> void:
	var w = _versus("sylos", "warrior", 1, 1, 150.0)
	var f = w.fighters[0]
	f.charges = 3
	play(w, 2, {"j": true, "x": 1})
	check(f.move_id == "jf" and f.charges == 3 and f.move.windup < f.cfg.moves.jf.windup, "directional attacks save marks and gain haste")
	for side in [-1, 1]:
		w = _versus("sylos", "warrior", 1, 1, 150.0)
		f = w.fighters[0]
		var d = w.fighters[1]
		f.face = side
		f.charges = 3
		play(w, 22, {"j": true, "down": true})
		check(f.charges == 0 and d.damage == 11 and absf(f.pos.x - d.pos.x) < 90, "three marks reel from either side")
	w = _versus("sylos", "warrior", 1, 1, 180.0)
	f = w.fighters[0]
	play(w, 14, {"k": true})
	check(w.shots.size() == 1 and is_equal_approx(w.shots[0].pos.x, 90.0), "chains cross at the rival's position")
	w.fighters[1].pos.x += 125
	play(w, 3)
	check(w.shots[0].pos.x == 90.0, "the blast stays where the chains crossed")
	w = _versus("sylos", "warrior", 1, 1, 65.0)
	f = w.fighters[0]
	f.steal(w.fighters[1], 100, w)
	f.charges = 1
	play(w, 12, {"j": true})
	check(f.charges == 0 and f.stolen_left > 170, "a whirl buys time for a stolen super")
	var restored := []
	for bind in [0, 100]:
		w = _versus("sylos", "warrior", 1, 1, 90.0)
		f = w.fighters[0]
		f.wounds.torso = 50
		w.fighters[1].rooted = bind
		play(w, 24, {"k": true, "x": 1})
		restored.append(50.0 - f.wounds.torso)
	check(is_equal_approx(restored[1] - restored[0], f.cfg.moves.kf.drain.bound), "life debt rewards binding first")


func _pact_moves() -> void:
	var w = _versus("saku", "warrior", 1, 1, 140.0)
	var f = w.fighters[0]
	f.meter = 100
	play(w, 50, {"l": true, "down": true, "l_held": true})
	check(f.pair_called and f.meter == 40.0 and w.beasts.size() == 2, "S+L calls once, for 60%")
	w.lose_life(f, "fall")
	f.gain("might")
	f.cool.clear()
	play(w, 70, {"l": true, "down": true})
	check(not f.can_use("ld") and w.beasts.is_empty(), "pact stays spent after respawn and refill")
	w = _versus("saku", "warrior", 1, 1, 55.0)
	f = w.fighters[0]
	check(f.can_use("ld"), "a new match restores the pact")
	play(w, 22, {"k": true, "down": true})
	check(w.beasts.is_empty() and w.fighters[1].rooted > 0 and f.brands == 2, "the web binds a grounded rival")
	for side in [-1, 1]:
		for bar in [25.0, 80.0, 99.9]:
			w = duel("saku", "warrior", 440.0 * side)
			f = w.fighters[0]
			f.meter = bar
			f.lost.arm_l = bar == 25.0
			play(w, 1, {"l": true, "x": side})
			check(f.move_id == "lf" and f.move.has("shot") and is_equal_approx(f.meter, bar - 25.0), "below full, one arm casts Scarlet Cross for 25")
			f.meter = 100
			play(w, 25)  # missing an arm slows the windup
			check(w.shots.size() == 1 and w.shots[0].size == Vector2(84, 118) and w.shots[0].pierce, "wide cross stays selected through windup")
			play(w, 42)
			check(is_equal_approx(w.fighters[1].damage, 20.0 * f.power()) and w.fighters[1].lives == 3 and f.brands == 2, "one ranged Rend hit in direction %d" % side)
	w = duel("saku", "warrior", 260.0)
	f = w.fighters[0]
	f.meter = 24
	play(w, 50, {"l": true, "x": 1})
	check(f.meter == 24 and w.fighters[1].damage == 0, "not enough meter for Scarlet Cross")
	f.meter = 50
	play(w, 50, {"l": true, "x": 1}, {"block": true})
	check(f.brands == 0 and w.fighters[1].lives == 3 and f.meter == 25, "guard stops Scarlet Cross")
	f.meter = 100
	f.lost.arm_l = true
	check(not f.can_use("lf"), "World Split still needs both arms at full meter")
	for side in [-1, 1]:
		w = _versus("saku", "gozo", 1, 1, 360.0)
		f = w.fighters[0]
		f.pos.x *= side
		w.fighters[1].pos.x *= side
		f.meter = 100
		play(w, 1, {"l": true, "l_held": true, "x": side})
		play(w, 55, {}, {"block": true})
		check(f.meter == 20.0 and w.fighters[1].lives == 2 and w.items.any(func(i): return i.limb == "top"), "split bypasses guard and cuts once in direction %d" % side)
	w = _versus("saku", "warrior", 1, 1, 200.0)
	play(w, 30, {"l": true, "x": 1})
	play(w, 20, {}, {"jump": true})
	check(w.fighters[1].lives == 3, "jumping over the cut saves a life")
	w = _versus("saku", "warrior", 1, 1, 55.0)
	play(w, 7, {"j": true})
	play(w, 15, {"j": true, "up": true})
	check(w.fighters[0].move_id == "ju" and w.fighters[0].brands == 2, "jab cancels into the launcher")
	w = _versus("saku", "warrior", 1, 1, 55.0)
	play(w, 10, {"j": true, "down": true})
	play(w, 22, {"j": true})
	check(w.fighters[0].brands == 3, "heel cut into split palm lights both seals")
	w = _versus("saku", "warrior", 1, 1, 400.0)
	play(w, 60, {"l": true, "down": true})
	var spirit: Dictionary = w.beasts[0]
	spirit.hp -= 6
	spirit.age = 119
	spirit.act = "run"
	spirit.pos = w.fighters[1].pos - Vector2(130, 0)
	spirit.grounded = true
	spirit.storm_at = 120
	play(w, 22)
	check(spirit.hp == spirit.full - 4 and w.events.any(func(e): return e.kind == "bolt"), "Arito heals and calls a delayed bolt")
	if not t.fighters.has("jino"):
		return
	w = _versus("jino", "warrior", 1, 1, 110.0)
	f = w.fighters[0]
	w.lose_life(w.fighters[1], "cleave")
	f.meter = 0
	play(w, 32, {"l": true, "down": true})
	check(w.echoes.is_empty() and w.beasts.size() == 1 and f.meter == 0, "a defeated enemy supplies one free extraction")
	w = _versus("jino", "warrior", 1, 1, 530.0)
	f = w.fighters[0]
	f.umbra = 40
	for offset in [130, 440]:
		w.Army.raise(w, f, "iris", f.pos + Vector2(offset,0), false)
		w.beasts.back().act = "run"
	play(w, 9, {"k": true, "x": 1})
	check(f.pos.x > 100, "exchange reaches the farthest soldier ahead")
	var soldier: Dictionary = w.beasts[0]
	f.reign = 120
	f.boon = f.cfg.moves.super.night
	soldier.pos = f.pos
	var d = w.fighters[1]
	w.Army._hit(w, soldier, d, d.hurtbox(), "cut")
	check(d.damage == soldier.row.cut.dmg * 1.5, "domain strengthens soldiers in range")


func _saku() -> void:
	# blue now flies as red does
	var ends := {}
	for m in [{"k": true}, {"k": true, "x": 1}]:
		var w = _gozo(1, 1000.0)
		w.fighters[1].invuln = 999
		play(w, 1, m)
		for i in 80:
			play(w, 1)
			for s in w.shots:
				ends[s.kind] = s.pos.x - w.fighters[0].pos.x
	check(absf(ends.blue - ends.red) < 25.0, "blue and red reach equally far: %s" % ends)

	var fusion = _gozo(1, 740.0)
	play(fusion, 32, {"k": true})
	play(fusion, 55, {"k": true, "x": 1})
	check(fusion.events.any(func(e): return e.kind == "boom" and e.purple), "red ignites blue on the field")
	check(fusion.fighters[1].damage >= 22, "the fusion catches a fighter already hit by blue")

	for shell in [0, 90]:
		var armored = _versus("saku", "warrior", 1, 1, 70.0)
		var target = armored.fighters[1]
		target.gain("armor")
		target.shell_cd = shell
		play(armored, 40, {"k": true, "x": 1})
		check(is_equal_approx(target.damage, 0.0 if shell == 0 else 18.0 * t.lights.dmg_taken), "close cut respects shell and armour")

	for gap in [70.0, 240.0]:
		var cuts = _versus("saku", "warrior", 1, 1, gap)
		play(cuts, 40, {"k": true, "x": 1})
		check(cuts.fighters[1].damage == (15.0 if gap < 100 else 0.0), "cross cut at distance %d" % gap)

	for keys in [{"k": true}, {"k": true, "x": 1}, {"k": true, "down": true}]:
		var far = duel("saku", "warrior", 125.0)
		play(far, 1, keys)
		check(far.fighters[0].move.has("box") and not far.fighters[0].move.has("shot"), "Sukana K moves use melee boxes")
		play(far, 40)
		check(far.fighters[1].damage == 0 and far.fighters[0].brands == 0, "no distant hits or seals")
	var w = _versus("saku", "warrior", 1, 1, 200.0)
	play(w, 40, {"l": true, "l_held": true})
	play(w, 60)
	check(w.fighters[1].damage == 0.0 and w.fighters[0].meter == 100.0, "L let go too soon: no fire, and nothing paid")
	w = _versus("saku", "warrior", 1, 1, 200.0)
	play(w, 110, {"l": true, "l_held": true})
	check(w.fighters[1].damage == t.fighters.saku.own.kp.dmg and w.fighters[0].cool.get("kp", 0) == 0, "held long enough the fire comes, in one blow: %.0f" % w.fighters[1].damage)
	var struck := []
	for gap in [60.0, 270.0]:
		w = _versus("saku", "warrior", 1, 1, gap)
		play(w, 1, {"l": true, "l_held": true})
		for i in 110:
			play(w, 1, {"l_held": true})
			if w.fighters[1].damage > 0.0:
				struck.append(i)
				break
	check(struck.size() == 2 and struck[1] > struck[0] + 3, "it runs out from the hand, the far one is burnt later: %s" % [struck])
	for spot in [[-260.0, 0.0, "behind"], [230.0, -230.0, "high above"], [420.0, 0.0, "too far"]]:
		w = _versus("saku", "warrior", 1, 1, 200.0)
		w.fighters[1].pos = w.fighters[0].pos + Vector2(spot[0], spot[1])
		w.fighters[1].grounded = spot[1] == 0.0
		for i in 110:
			w.fighters[1].vel = Vector2.ZERO
			w.fighters[1].pos = w.fighters[0].pos + Vector2(spot[0], spot[1])
			play(w, 1, {"l": i == 0, "l_held": true})
		check(w.fighters[1].damage == 0.0, "the cone misses someone " + spot[2])

	w = _versus("saku", "warrior", 1, 1, 420.0)
	play(w, 30, {"l": true, "down": true})
	check(w.beasts.map(func(b): return b.kind) == ["arito", "maho"], "S+L calls the pair")
	play(w, 200)
	check(w.fighters[1].damage > 0.0 and w.fighters[0].stats.dealt > 0.0, "Arito attacks on its own")
	var guard: Dictionary = w.beasts[1]
	check(absf(guard.pos.x - w.fighters[1].pos.x) < 120.0, "Maho goes after them by himself, %.0f px from his master" % absf(guard.pos.x - w.fighters[0].pos.x))
	w.beasts = [guard]
	guard.pos = w.fighters[0].pos + Vector2(46, 0)  # between the two
	guard.act = "run"
	guard.cd = 9999
	w.shots.clear()
	var hp: float = guard.hp
	w.fighters[1].pos = Vector2(w.fighters[0].pos.x + 260.0, 0)
	w.fighters[1].set_state("free")
	w.fighters[1].face = -1
	play(w, 90, {}, {"k": true})
	check(guard.hp < hp and w.fighters[0].damage == 0.0, "and takes a shot for its master")
	hp = guard.hp
	w.fighters[1].pos = Vector2(guard.pos.x + 30.0, 0)
	w.fighters[1].set_state("free")
	w.fighters[1].face = -1
	play(w, 14, {}, {"j": true})
	check(guard.hp < hp, "and a blow")
	w._hurt_beast(guard, 99.0, 1)
	check(w.beasts.is_empty(), "until it is beaten")
	w = _versus("saku", "warrior", 1, 1, 600.0)
	play(w, 30, {"l": true, "down": true})
	w.fighters[1].lives = 99
	for b in w.beasts:
		b.hp = 9999.0
	play(w, 2400, {}, {"block": true})
	check(w.beasts.size() == 2, "they stay for as long as they live")
	w = _versus("saku", "warrior", 1, 1, 420.0)
	play(w, 30, {"l": true, "down": true})
	w.lose_life(w.fighters[0], "fall")
	check(w.beasts.is_empty(), "or with their master")

	w = _versus("saku", "warrior", 1, 1, 300.0)
	w.fighters[0].meter = 100.0
	w.fighters[1].wounds.arm_l = 75.0
	w.fighters[1].wounds.leg_l = 75.0
	play(w, 520, {"l": true}, {"block": true})
	var d = w.fighters[1]
	check(w.fighters[0].stats.cut == 1 and d.lives == 3 and d.wounds.torso > 0.0 and d.wounds.head > 0.0 and d.damage > 25.0, "the shrine cuts everywhere, through a block, and takes one broken limb: %.0f" % d.damage)
	w = _versus("saku", "warrior", 1, 1, 300.0)
	w.fighters[0].meter = 100.0
	w.fighters[1].wounds.torso = 97.0
	play(w, 520, {"l": true})
	check(w.fighters[1].lives == 2, "it can finish a body that is nearly gone")


## The pair are things of flesh: each its own life, thrown about, pulled, in the way.
func _beasts() -> void:
	var called := func():
		var w = _versus("saku", "warrior", 1, 1, 420.0)
		play(w, 60, {"l": true, "down": true})
		return w
	var w = called.call()
	var hound: Dictionary = w.beasts[0]
	var guard: Dictionary = w.beasts[1]
	w._hurt_beast(hound, hound.full + 1.0, 1)
	check(w.beasts == [guard] and guard.hp == guard.full, "each has its own life: the hound falls, the guard stays")
	var x: float = guard.pos.x
	w._hurt_beast(guard, 1.0, 1, 2.0)
	check(guard.act != "reel", "a light blow does not move the guard")
	w._hurt_beast(guard, 1.0, 1, 9.0)
	play(w, 10)
	check(guard.pos.x > x + 10.0, "a heavy one does")
	w = called.call()
	guard = w.beasts[1]
	w.beasts = [guard]
	guard.cd = 9999
	var d = w.fighters[1]
	d.pos = Vector2(guard.pos.x + 60.0, 0)
	play(w, 60, {}, {"x": -1})
	check(d.pos.x > guard.pos.x + 15.0, "nobody walks through the guard: %.0f px apart" % (d.pos.x - guard.pos.x))
	w = called.call()
	guard = w.beasts[1]
	w.beasts = [guard]
	d = w.fighters[1]
	d.pos = Vector2(guard.pos.x + 55.0, 0)
	guard.cd = 0
	play(w, 34)
	check(d.rooted > 0 and d.damage > 0.0, "the guard slams the floor and pins them: %d frames" % d.rooted)
	var stuck: float = d.pos.x
	play(w, 12)
	stuck = d.pos.x
	play(w, 8, {}, {"x": 1})
	check(absf(d.pos.x - stuck) < 3.0, "pinned, they cannot walk away")
	w = called.call()
	guard = w.beasts[1]
	w.beasts = [guard]
	d = w.fighters[1]
	d.pos = Vector2(guard.pos.x + 55.0, 0)
	guard.cd = 0
	play(w, 34, {}, {"block": true})
	check(d.rooted == 0, "a block holds against the slam")
	w = _versus("saku", "gozo", 1, 1, 420.0)
	play(w, 60, {"l": true, "down": true})
	w.beasts = [w.beasts[1]]
	w.beasts[0].cd = 9999
	x = w.beasts[0].pos.x
	play(w, 26, {}, {"k": true})
	check(w.beasts.is_empty() or w.beasts[0].pos.x > x + 10.0 or w.beasts[0].hp < w.beasts[0].full, "Gozo's blue orb works on it too")

	# beaten, his wheel flies to Sukana, who goes on from what it has learnt
	w = called.call()
	var f = w.fighters[0]
	guard = w.beasts[1]
	for i in 3:
		w._hurt_beast(guard, 1.0, 1, 1.0, "k")
	w._hurt_beast(guard, 999.0, 1)
	check(w.crowns.size() == 1 and f.wheel.is_empty(), "a fallen Maho leaves his wheel")
	w.beasts.clear()
	w.fighters[1].invuln = 9999
	play(w, 150)
	check(w.crowns.is_empty() and f.wheel.get("seen", {}).get("k", 0) == 3, "it flies to Sukana with what it knows")
	var bites := []
	for i in 5:
		var had: float = f.damage
		f.take_hit({"dmg": 6.0, "kb": 0.0, "angle": 0, "part": "torso"}, "k", 1, 1.0, w)
		bites.append(snappedf(f.damage - had, 0.01))
	check(bites == [3.0, 2.0, 1.0, 0.0, 0.0], "and the same move fades to nothing on him too: %s" % [bites])
	play(w, 60)
	f.cool.clear()
	f.set_state("free")
	play(w, 40, {"l": true, "down": true})
	check(not f.wheel.is_empty() and w.beasts.is_empty(), "the wheel stays and the pact cannot be repeated")
	w.beasts.clear()
	w.lose_life(f, "fall")
	check(w.crowns.is_empty() and f.wheel.is_empty(), "it is lost with his life")

	# Maho learns: the same blow does less each time, nothing after six
	w = called.call()
	guard = w.beasts[1]
	guard.hp = 500.0
	var took := []
	for i in 8:
		var was: float = guard.hp
		w._hurt_beast(guard, 6.0, 1, 2.0, ["j1", "j2", "j3"][i % 3])
		took.append(snappedf(was - guard.hp, 0.01))
	check(took == [6.0, 5.0, 4.0, 3.0, 2.0, 1.0, 0.0, 0.0], "the same blow on Maho fades to nothing: %s" % [took])
	check(guard.turn == 7, "and every repeat turns the wheel")
	var was: float = guard.hp
	w._hurt_beast(guard, 6.0, 1, 2.0, "kf")
	check(was - guard.hp == 6.0, "another blow lands in full")
	hound = w.beasts[0]
	hound.hp = 500.0
	for i in 8:
		w._hurt_beast(hound, 6.0, 1, 2.0, "j1")
	check(hound.hp == 500.0 - 48.0, "Arito learns nothing")
	# with real blows and shots
	w = _versus("saku", "gozo", 1, 1, 420.0)
	play(w, 60, {"l": true, "down": true})
	guard = w.beasts[1]
	w.beasts = [guard]
	guard.cd = 99999
	guard.hp = 500.0
	w.fighters[1].pos.x = guard.pos.x + 45.0
	for i in 5:
		w.fighters[1].face = -1
		play(w, 40, {}, {"j": true})
	check(guard.seen.get("j", 0) == 5, "real blows teach him: %s" % [guard.seen])
	w.fighters[1].pos.x = guard.pos.x + 200.0
	w.fighters[1].face = -1
	play(w, 60, {}, {"k": true})
	check(guard.seen.get("k", 0) >= 1, "and shots: %s" % [guard.seen])
	# the pair cannot be replaced
	w = called.call()
	guard = w.beasts[1]
	guard.hp = 11.0
	guard.seen = {"k": 3}
	w._hurt_beast(w.beasts[0], 999.0, 1)
	w.fighters[0].cool.clear()
	play(w, 60, {"l": true, "down": true})
	check(w.beasts == [guard] and guard.seen.k == 3, "S+L does not replace Arito")
	# claws up close
	w = called.call()
	hound = w.beasts[0]
	w.beasts = [hound]
	hound.cd = 0
	d = w.fighters[1]
	d.pos = Vector2(hound.pos.x + 45.0, 0)
	w.fighters[0].pos.x = -500.0
	var clawed := false
	for i in 30:
		play(w, 1)
		clawed = clawed or hound.act == "claw"
	check(clawed and d.wounds.torso > 0.0, "Arito claws whoever stands close")
	# Arito's hug: past a block, until he is struck, killed, or they fight free
	var times := []
	for how in ["wait", "mash", "block", "kill", "jump"]:
		w = called.call()
		hound = w.beasts[0]
		w.beasts = [hound]
		hound.hp = 999.0
		hound.cd = 0
		hound.hug_cd = 0
		w.fighters[0].pos.x = -500.0
		d = w.fighters[1]
		d.pos = Vector2(hound.pos.x + 45.0, 0)
		var held := 0
		for i in 200:
			play(w, 1, {}, {"block": how == "block" and d.state != "held", "jump": how == "jump" and i == 8, "j": how == "mash" and d.state == "held" and i % 6 == 0})
			held += int(d.state == "held")
			if how == "kill" and held == 10:
				w._hurt_beast(hound, 9999.0, 1)
			if held > 0 and d.state != "held":
				break
		times.append(held)
		check(d.state != "held" and d.hug.is_empty(), "nobody stays in the hug for ever (%s)" % how)
	check(times[0] > 80 and times[1] < times[0] * 0.7 and times[1] > 0 and times[2] > 80 and times[3] == 10 and times[4] == 0, "Arito holds on; mashing, his death or a jump ends it: %s" % [times])
	w = called.call()
	hound = w.beasts[0]
	guard = w.beasts[1]
	hound.merge({"cd": 0, "hug_cd": 0, "hp": 999.0, "pos": Vector2(guard.pos.x + 10.0, 0)}, true)
	guard.cd = 12
	w.fighters[1].pos = Vector2(hound.pos.x + 45.0, 0)
	var longest := 0
	for i in 120:
		play(w, 1)
		longest += int(w.fighters[1].state == "held")
	check(longest > 80, "Maho does not strike whoever Arito is holding: %d" % longest)
	# it does not leap to its own death
	w = called.call()
	hound = w.beasts[0]
	w.beasts = [hound]
	hound.hp = 9999.0
	hound.pos = Vector2(w.t.stage.half_width - 60.0, 0)
	hound.act = "run"
	for i in 400:
		w.fighters[1].pos = Vector2(w.t.stage.half_width + 45.0, -10.0)
		w.fighters[1].vel = Vector2.ZERO
		hound.cd = mini(hound.cd, 5)
		play(w, 1)
	check(w.beasts.has(hound) and hound.pos.y <= 0.5, "Arito stays on the stage when his prey hangs over the edge")


func _jino() -> void:
	# energy: won by fighting, spent on soldiers
	var w = _versus("jino", "warrior", 1, 1, 60.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	var a: Dictionary = t.army
	play(w, 12, {"j": true})
	check(d.damage > 0.0 and f.umbra == f.me.shade.hit, "a hit wins shadow energy: %.0f" % f.umbra)
	d.wounds.arm_r = 95.0
	d.lost.arm_r = false
	var before: float = f.umbra
	d.cut_now = true
	w._landed(f, d, f.cfg.moves.j1, 1.0, "hit")
	check(f.umbra == before + f.me.shade.hit + f.me.shade.cut, "cutting a limb wins more")
	f.umbra = 95.0
	w.lose_life(d, "blast", 1)
	check(f.umbra == 100.0, "never more than 100")
	w = _versus("jino", "warrior", 0, 1, 60.0)
	play(w, 20, {"j": true})
	check(w.fighters[0].umbra == 0.0 and not w.fighters[0].can_use("k") and not w.fighters[0].can_use("ld"), "bare hands win no energy")

	# soldiers: one press, one soldier, three at most
	w = _versus("jino", "warrior", 1, 1, 700.0)
	f = w.fighters[0]
	d = w.fighters[1]
	for i in 5:
		d.invuln = 9999
		f.meter = 100.0
		f.cool.clear()
		play(w, 60, {"l": true, "down": true})
		f.set_state("free")
	check(w.beasts.map(func(b): return b.kind) == ["iris", "ant", "lion"], "each of the three once")
	w._hurt_beast(w.beasts[2], 999.0, 1)
	check(w.beasts.size() == 2 and w.echoes.size() == 1, "one can be killed, and leaves an echo")
	f.meter = 100.0
	f.cool.clear()
	f.pos = w.echoes[0].pos
	play(w, 45, {"l": true, "down": true})
	check(w.beasts.size() == 3 and w.echoes.is_empty() and absf(100.0 - f.meter - f.cfg.moves.ld.bar * a.echo_share) < 0.1, "raised from an echo for half: %.1f" % f.meter)
	w.lose_life(f, "blast", 1)
	check(w.beasts.is_empty(), "they go when he does")
	w = _versus("jino", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 0.0
	play(w, 60, {"l": true, "down": true})
	check(w.beasts.is_empty() and w.fighters[0].meter == 0.0, "no super, no soldier")
	w = _versus("jino", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 100.0
	play(w, 90, {"l": true, "down": true, "l_held": true})
	check(w.beasts.size() == 3 and is_equal_approx(w.fighters[0].meter, 10.0), "keys kept down raise one after another, each for its share: %d, %.0f" % [w.beasts.size(), w.fighters[0].meter])

	# they fight, each in its way, and never without a pause
	for kind in ["iris", "ant", "lion"]:
		w = _versus("jino", "warrior", 1, 1, 200.0)
		f = w.fighters[0]
		d = w.fighters[1]
		f.pos.x = -420.0
		w.Army.raise(w, f, kind, Vector2(20, -2), false)
		var reeling := 0
		var longest := 0
		for i in 500:
			play(w, 1)
			reeling = reeling + 1 if d.state in ["hitstun", "daze"] else 0
			longest = maxi(longest, reeling)
		check(d.damage > 0.0, "%s does harm: %.1f" % [kind, d.damage])
		check(longest < 90, "%s leaves a way out: %d frames" % [kind, longest])
		check(w.beasts.size() == 1 and w.beasts[0].pos.is_finite() and absf(w.beasts[0].pos.x) < 700.0 and w.beasts[0].pos.y < 5.0, "%s stays on the stage" % kind)
	w = _versus("jino", "warrior", 1, 1, 400.0)
	w.Army.raise(w, w.fighters[0], "iris", Vector2(0, -2), false)
	var b: Dictionary = w.beasts[0]
	b.act = "guard"
	b.face = 1
	w._hurt_beast(b, 10.0, -1)
	check(b.hp == b.full and b.act == "counter", "a guarding Iris answers a blow from the front")
	b.act = "guard"
	w._hurt_beast(b, 10.0, 1)
	check(b.hp < b.full, "but not one from behind")

	w = _versus("jino", "warrior", 1, 1, 600.0)
	f = w.fighters[0]
	d = w.fighters[1]
	w.Army.raise(w, f, "lion", Vector2(d.pos.x - 170.0, -2), false)
	b = w.beasts[0]
	b.act = "run"
	b.cd = 0
	var far: float = d.pos.x - b.pos.x
	var pinned := 0
	for i in 70:
		play(w, 1)
		pinned = maxi(pinned, d.rooted)
	check(pinned > 20 and d.slowed > 0 and d.pos.x - b.pos.x < far - 40.0, "Big Lion's whip hauls them in and pins them: %.0f to %.0f" % [far, d.pos.x - b.pos.x])

	# K: through them, two cuts, and one from the other side
	for gap in [150.0, 420.0]:
		w = _versus("jino", "warrior", 1, 1, gap)
		f = w.fighters[0]
		d = w.fighters[1]
		play(w, 12, {"k": true})
		var side: float = f.pos.x
		play(w, 34 if gap < 200.0 else 20)
		if gap < 200.0:
			check(f.pos.x > d.pos.x - 200.0 and w.events.filter(func(e): return e.kind == "gash").size() == 2 and w.events.any(func(e): return e.kind == "gash" and e.last), "K: a hit and two more cuts")
			check(d.damage > 10.0 and f.flurry.is_empty(), "K adds up: %.1f" % d.damage)
		else:
			check(d.damage == 0.0 and f.pos.x - side > 100.0, "K out of reach: all the way, for nothing")
			check(f.state == "attack", "and he is open for a moment after")
	# hold L: nine cuts, only for energy, only if the first one lands
	w = _versus("jino", "warrior", 1, 1, 200.0)
	f = w.fighters[0]
	d = w.fighters[1]
	f.umbra = 50.0
	play(w, 40, {"l": true, "l_held": true})
	check(d.damage == 0.0 and f.move_id == "kp", "the dance waits for L to come up")
	play(w, 110)
	check(w.events.filter(func(e): return e.kind == "gash").size() == 8, "one and eight more cuts: %d" % w.events.filter(func(e): return e.kind == "gash").size())
	check(d.damage > 22.0 and f.umbra >= 50.0 and f.meter < 100.0, "the dance hurts, %.1f, and costs super, not shadow" % d.damage)
	w = _versus("jino", "warrior", 1, 1, 200.0)
	w.fighters[0].meter = 49.0
	play(w, 40, {"l": true, "l_held": true})
	play(w, 60, {}, {"block": true})
	check(w.fighters[0].move_id != "kp", "no super, no dance")
	w = _versus("jino", "warrior", 1, 1, 160.0)
	w.fighters[0].umbra = 50.0
	w.fighters[1].face = -1
	play(w, 40, {"l": true, "l_held": true}, {"block": true})
	play(w, 60, {}, {"block": true})
	check(w.events.filter(func(e): return e.kind == "gash").is_empty(), "blocked at the start, the dance is off")

	# A/D+K: a step, or a soldier's place
	w = _versus("jino", "warrior", 1, 1, 600.0)
	f = w.fighters[0]
	var from: Vector2 = f.pos
	play(w, 14, {"k": true, "x": 1})
	check(f.veil == 0, "a step alone gives no stealth")
	check(absf(f.pos.x - from.x - 150.0) < 40.0, "alone: a short step, %.0f" % (f.pos.x - from.x))
	w = _versus("jino", "warrior", 1, 1, 600.0)
	f = w.fighters[0]
	f.umbra = 30.0
	from = f.pos
	w.Army.raise(w, f, "lion", from + Vector2(260, 0), false)
	w.beasts[0].act = "run"
	play(w, 9, {"k": true, "x": 1})
	check(f.veil > 0, "a soldier swap opens an ambush")
	check(f.pos.x - from.x > 200.0 and w.beasts[0].pos.x < f.pos.x - 200.0 and f.umbra == 20.0, "changes places with a soldier for 10")

	# W+K: draws them in, throws a limb, lifts him in the air
	w = _versus("jino", "warrior", 1, 1, 260.0)
	f = w.fighters[0]
	d = w.fighters[1]
	play(w, 34, {"k": true, "up": true})
	check(d.pos.x - f.pos.x < 90.0 and d.pos.x > f.pos.x, "pulled within reach: %.0f" % (d.pos.x - f.pos.x))
	w = _versus("jino", "warrior", 1, 1, 520.0)
	f = w.fighters[0]
	d = w.fighters[1]
	d.lost.arm_l = true
	w.shed(d, "arm_l", -1)
	w.items[0].pos = f.pos + Vector2(140, -10)
	play(w, 90, {"k": true, "up": true})
	check(d.damage > 0.0, "a limb on the floor is thrown at them")
	w = _versus("jino", "warrior", 1, 1, 520.0)
	f = w.fighters[0]
	f.pos = Vector2(-w.t.stage.half_width - 80.0, 60.0)
	f.grounded = false
	f.vel = Vector2(0, 5)
	play(w, 12, {"k": true, "up": true})
	check(f.vel.y < -6.0 and f.umbra == 0.0, "in the air it lifts him, for nothing")

	# down from the air
	w = _versus("jino", "warrior", 1, 1, 400.0)
	f = w.fighters[0]
	d = w.fighters[1]
	f.pos = Vector2(d.pos.x - 50.0, -260.0)
	f.grounded = false
	play(w, 40, {"j": true, "down": true})
	check(f.grounded and d.damage > 0.0 and w.events.any(func(e): return e.kind == "crash"), "the dive ends in a shock on the floor")
	w = _versus("jino", "warrior", 1, 1, 400.0)
	f = w.fighters[0]
	f.pos = Vector2(-w.t.stage.half_width - 120.0, -200.0)
	f.grounded = false
	play(w, 90, {"j": true, "down": true})
	check(f.state != "attack" or f.lives < 3 or f.gone(), "off the stage the dive ends too")

	# legs
	var hurt := []
	for part in ["jd", "jf"]:
		w = _versus("jino", "warrior", 1, 1, 400.0)
		d = w.fighters[1]
		var m: Dictionary = w.fighters[0].cfg.moves.jd.duplicate()
		if part == "jf":
			m.erase("keen")
		d.take_hit(m, "jd", 1, 1.0, w, d.pos.y - 8.0)
		hurt.append(d.wounds.leg_l + d.wounds.leg_r)
	check(absf(hurt[0] / hurt[1] - 1.5) < 0.05, "legs take half as much again: %s" % [hurt])

	hurt.clear()
	for who in ["jino", "gozo"]:
		w = _versus("warrior", who, 1, 1, 400.0)
		w.fighters[1].focus = 0 # compare damage after the barrier runs out
		w.fighters[1].take_hit(w.fighters[0].cfg.moves.j1, "j1", 1, 1.0, w)
		hurt.append(w.fighters[1].damage)
	check(absf(hurt[0] / hurt[1] - t.fighters.jino.tender) < 0.01, "blows hurt him more: %s" % [hurt])

	# unseen
	w = _versus("jino", "warrior", 1, 1, 400.0)
	f = w.fighters[0]
	play(w, 4, {"dash": true, "x": 1})
	check(f.veil > 0 and f.invuln > 0, "a dash hides him and is safe")
	play(w, 30)
	check(f.veil > 0, "for a moment after it too")
	play(w, 3, {"j": true})
	check(f.veil == 0 and f.edge > 1.0, "the first blow out of it is stronger")

	# S+H grows limbs back only for energy
	for much in [0.0, 80.0]:
		w = _versus("jino", "warrior", 1, 1, 700.0)
		f = w.fighters[0]
		f.umbra = much
		f.lost.arm_l = true
		f.lost.leg_r = true
		play(w, 240, {"block": true, "down": true})
		check(f.lost.arm_l == (much == 0.0) and f.lost.leg_r == (much == 0.0), "limbs grow back with %d energy: %s" % [much, f.lost])
	check(f.umbra < 20.0, "and it is paid for each")

	# the great night
	w = _versus("jino", "warrior", 1, 1, 500.0)
	f = w.fighters[0]
	d = w.fighters[1]
	f.meter = 100.0
	w.Army.raise(w, f, "iris", Vector2(-200, -2), false)
	play(w, 45, {"l": true})
	check(w.nights.size() == 1 and f.reign > 0 and f.umbra >= 30.0, "the night begins")
	var most := 0
	for i in 700:
		play(w, 1)
		most = maxi(most, w.beasts.filter(func(x): return x.temp).size())
	check(most >= 5, "an army of lent soldiers: %d" % most)
	check(w.nights.is_empty() and w.beasts.all(func(x): return not x.temp), "morning takes them away")
	w = _versus("jino", "warrior", 1, 1, 300.0)
	f = w.fighters[0]
	d = w.fighters[1]
	f.move = f.cfg.moves.super
	w.open_night(f)
	w.nights[0].age = int(w.nights[0].row["for"]) - 1
	play(w, 2)
	var spot: Vector2 = w.nights[0].mark
	d.invuln = 0
	d.pos.x = spot.x + 200.0
	play(w, 60)
	check(d.damage == 0.0, "whoever leaves the mark is not hit")


func _sylos() -> void:
	# passive: specials leave marks, a J spends one
	var w = _versus("sylos", "warrior", 1, 1, 400.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	play(w, 10, {"j": true})
	check(f.move_id == "j1" and f.charges == 0, "without a mark J is a plain lash")
	play(w, 40)
	for i in 5:
		f.cool.clear()
		play(w, 60, {"k": true, "down": true})
	check(f.charges == 3, "specials leave marks, three at most: %d" % f.charges)
	f.pos.x = 0.0
	d.pos.x = -70.0
	f.face = 1
	d.damage = 0.0
	f.cool.kf = 100
	play(w, 6, {"j": true})
	check(f.move_id == "jp" and f.charges == 2, "the next J spends a mark on the whirl")
	play(w, 8)
	check(d.damage > 0.0, "the whirl hits behind him too")
	check(f.cool.kf <= 55 and f.cool.kf > 0, "whirl hit shortens the dive cooldown")
	play(w, 30)
	f.charges = 0
	play(w, 1, {"j": true})
	check(f.move.windup < f.cfg.moves.j1.windup, "after it J is quicker: %d frames" % f.move.windup)
	w = _versus("sylos", "warrior", 0, 1, 400.0)
	play(w, 60, {"k": true, "up": true})
	check(w.fighters[0].charges == 0 and w.fighters[0].again == 0, "bare hands have no marks and no second half")

	# K: the lash slows, the crossing blows up later and harder
	w = _versus("sylos", "warrior", 1, 1, 110.0)
	d = w.fighters[1]
	play(w, 20, {"k": true})
	var first: float = d.damage
	check(first > 0.0 and d.slowed > 0 and is_equal_approx(d.speed_mult(), w.fighters[0].cfg.moves.k.slow.share), "K lashes and slows: %.1f" % first)
	play(w, 35)
	check(d.damage - first > first, "then the crossing blows up, harder: %.1f after %.1f" % [d.damage - first, first])
	play(w, 90)
	check(d.slowed == 0 and d.speed_mult() == 1.0, "the slowness passes")
	w = _versus("sylos", "warrior", 1, 1, 110.0)
	play(w, 60, {"k": true}, {"block": true})
	check(w.fighters[1].slowed == 0 and w.fighters[1].damage == 0.0, "a block holds against both")

	# A/D+K: dives in, heals more the more worn he is
	var healed := []
	for hurt in [30.0, 65.0]:
		w = _versus("sylos", "warrior", 1, 1, 220.0)
		f = w.fighters[0]
		for l in f.LIMBS:
			f.wounds[l] = hurt
		play(w, 1, {"k": true, "x": 1})
		play(w, 30)
		check(is_equal_approx(w.fighters[1].damage, f.cfg.moves.kf.dmg * f.power()), "Kingslayer reaches from 220 px: %.1f" % w.fighters[1].damage)
		healed.append(hurt * 6.0 - f.LIMBS.reduce(func(sum, l): return sum + f.wounds[l], 0.0))
	check(healed[0] > 5.0 and healed[1] > healed[0] * 1.3, "it heals, and more when badly hurt: %s" % [healed])
	w = _versus("sylos", "warrior", 1, 1, 220.0)
	w.fighters[0].wounds.torso = 60.0
	play(w, 1, {"k": true, "x": 1}, {"block": true})
	play(w, 30, {}, {"block": true})
	check(w.fighters[0].wounds.torso == 60.0, "blocked, it heals nothing")

	# W+K: a dash that cannot be hit, then a chain that pulls him in
	w = _versus("sylos", "warrior", 1, 1, 400.0)
	f = w.fighters[0]
	d = w.fighters[1]
	var x: float = f.pos.x
	play(w, 6, {"k": true, "up": true, "x": 1})
	check(f.invuln > 0 and f.again > 0, "Abscond cannot be hit and opens the second half")
	play(w, 24, {"up": true})
	check(f.pos.x - x > 50.0 and f.grounded, "a short dash along the floor: %.0f px" % (f.pos.x - x))
	play(w, 1, {"k": true, "up": true})
	check(f.move_id == "ku2" and f.again == 0, "the same keys again throw the chain")
	x = d.pos.x
	var high := 0.0
	for i in 45:
		play(w, 1)
		high = minf(high, d.pos.y)
	check(absf(f.pos.x - x) < 60.0 and d.damage > 10.0 and high < -20.0, "it pulls him to them and throws them up: %.0f px away, %.0f high" % [absf(f.pos.x - x), -high])
	# in the air both chains go any of 8 ways, at whoever is within 45 degrees of it. Neither follows
	for keys in [{"k": true}, {"l": true}]:
		var what: String = "Grapnel" if keys.has("k") else "Usurp"
		for way in [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]:
			for how in ["near", "wide", "gone"]:  # 30 degrees off the way held, 70 off it, or there no longer
				w = _versus("sylos", "warrior", 1, 1, 400.0)
				f = w.fighters[0]
				d = w.fighters[1]
				f.pos = Vector2(0, -600)
				f.grounded = false
				f.again = 100 if keys.has("k") else 0
				f.meter = 100.0
				d.grounded = false
				var spot: Vector2 = f.pos + way.normalized().rotated(deg_to_rad(70.0 if how == "wide" else 30.0)) * 190.0
				var inp: Dictionary = keys.merged({"x": int(way.x), "up": way.y < 0.0, "down": way.y > 0.0})
				for i in 34:
					if d.damage == 0.0:
						f.vel = Vector2.ZERO
						d.vel = Vector2.ZERO
						d.pos = spot + (way.normalized().orthogonal() * 130.0 if how == "gone" and not w.shots.is_empty() else Vector2.ZERO)
					# Tap neutral L, then steer during startup. Side/down on press are separate moves.
					var initial_keys: Dictionary = keys if keys.has("l") else inp
					play(w, 1, initial_keys if i == 0 else {"x": inp.x, "up": inp.up, "down": inp.down})
				if (d.damage > 0.0) != (how == "near"):
					check(false, "%s %s, rival %s: %.0f" % [what, way, how, d.damage])
		check(true, what + " tried in 8 directions")
	w = _versus("sylos", "warrior", 1, 1, 400.0)
	play(w, 30, {"k": true, "up": true})
	play(w, 160)
	play(w, 2, {"k": true, "up": true})
	check(w.fighters[0].move_id != "ku2", "the second half is only open for a while")
	w = _versus("sylos", "warrior", 1, 1, 400.0)
	f = w.fighters[0]
	f.pos = Vector2(-w.t.stage.half_width - 60.0, 10.0)
	f.grounded = false
	f.cool.ku = 200
	play(w, 6, {"k": true, "up": true, "x": 1})
	check(f.vel.y < -5.0, "off the stage the way back works even while it cools")

	# L takes the super, the next L lets it go once, tapped or held
	for who in t.fighters:
		w = _versus("sylos", who, 1, 1, 180.0)
		f = w.fighters[0]
		d = w.fighters[1]
		d.focus = 0 # test theft after stripping any automatic defence
		f.meter = 100.0
		play(w, 45, {"l": true})
		var mirror: bool = who == "sylos"
		check(not f.stolen.is_empty() and (f.stolen.from == "super") != mirror and not f.stolen.has("steal"), "L takes from %s: %s" % [who, f.stolen.get("name", "nothing")])
		check(d.cool.get(f.stolen.from, 0) > 60, "%s has to wait for it" % who)
		play(w, 60)
		d.heal()
		d.invuln = 0
		d.set_state("free")
		f.pos = Vector2(-55, 0)
		d.pos = Vector2(55, 0)
		f.face = 1
		f.cool.clear()
		play(w, 200, {"l": true, "l_held": who != "gozo"})
		check(d.damage > 10.0 or d.lives < 3 or d.state == "burst", "L again lets %s's go: %.1f" % [who, d.damage])
		check(f.stolen.is_empty() and f.loot.is_empty(), "%s: one use, and the theft is spent" % who)
	# a theft is all he has on L: no key without one gives anything else
	for keys in [{"l": true}, {"l": true, "l_held": true}, {"l": true, "x": 1}, {"l": true, "down": true}]:
		w = _versus("sylos", "warrior", 1, 1, 700.0)
		f = w.fighters[0]
		f.meter = f.toll("super") - 1.0
		play(w, 40, keys)
		check(f.state == "free" and f.meter == f.toll("super") - 1.0 and w.events.any(func(e): return e.kind == "unpaid"), "too little to steal: nothing, whatever is held: %s" % keys)
		f.meter = f.toll("super")
		play(w, 2, keys)
		check(f.move_id == "super" and f.meter == 0.0, "enough: the theft, whatever is held: %s" % keys)
	# what he stole lands harder than its owner's
	var blows := []
	for who in ["gozo", "sylos"]:
		w = _versus(who, "gozo", 1, 1, 100.0)
		f = w.fighters[0]
		w.fighters[1].focus = 0
		if who == "sylos":
			f.steal(w.fighters[1], 960, w)
		f.meter = 100.0
		play(w, 40, {"l": true, "x": 1})
		blows.append(w.fighters[1].damage)
	check(is_equal_approx(blows[1], blows[0] * t.fighters.sylos.own.super.echo), "a stolen move hits harder than its owner's: %s" % [blows])
	_loot()
	w = _versus("sylos", "warrior", 1, 1, 180.0)
	f = w.fighters[0]
	f.steal(w.fighters[1], 90, w)
	play(w, 95)
	check(f.stolen.is_empty(), "unused, it fades")
	w = _versus("sylos", "warrior", 1, 1, 180.0)
	f = w.fighters[0]
	f.meter = 100.0
	play(w, 45, {"l": true}, {"block": true})
	check(f.stolen.is_empty() and w.fighters[1].stolen.is_empty(), "a block or a parry keeps the super where it was")


## Every L move of everyone works in Sylos's hands.
func _loot() -> void:
	for who in ["gozo", "saku", "tojill", "yunta"]:
		for m in ["ld", "kp", "lf"]:
			if who == "yunta" and m != "ld":  # orders for a Phantom he has not called
				continue
			var w = _versus("sylos", who, 1, 1, 100.0)
			var f = w.fighters[0]
			var d = w.fighters[1]
			d.focus = 0
			f.steal(d, 960, w)
			var before: float = d.damage
			play(w, 1, {"l": true, "l_held": true, "up": m == "kp", "down": m == "ld", "x": 1 if m == "lf" else 0})
			check(f.move_id == "kp" and f.move.get("from", "") == m, "%s: the key of %s gives %s" % [who, m, f.move.get("from", "nothing")])
			var there := false
			for i in 170:
				play(w, 1, {"l_held": true})
				there = there or d.damage > before + 1.0 or d.lives < 3 or f.reign > 0 or not f.phantom.is_empty() and m == "ld" or w.beasts.size() == 2
			check(there, "%s %s does something for him" % [who, m])
			check(f.stolen.is_empty() and f.loot.is_empty(), "%s %s: the others are gone with it" % [who, m])
	var w = _versus("sylos", "saku", 1, 1, 500.0)
	w.fighters[0].steal(w.fighters[1], 960, w)
	play(w, 1, {"l": true, "down": true})
	play(w, 60)
	for b in w.beasts.duplicate():
		w._end_beast(b)
	play(w, 120)
	check(w.beasts.is_empty() and w.crowns.is_empty() and w.fighters[0].wheel.is_empty(), "the wheel of a stolen Maho goes to nobody")
	w = _versus("sylos", "yunta", 1, 1, 500.0)
	var f = w.fighters[0]
	f.steal(w.fighters[1], 200, w)
	check(([f.stolen] + f.loot).map(func(r): return r.from) == ["super", "ld"], "of Yunta's, his field or his Phantom")
	play(w, 1, {"l": true, "down": true})
	play(w, 60)
	check(not f.phantom.is_empty(), "the Phantom came")
	play(w, 200)
	check(f.phantom.is_empty() and f.loot.is_empty() and f.stolen.is_empty() and not f.phantom_called, "and leaves when the theft fades")


## Up to four, everyone for themselves.
func _crowd() -> void:
	var w = World.new(t, ["gozo", "saku", "yunta", "tojill"], 3)
	var spots: Array = w.fighters.map(func(f): return f.pos.x)
	check(spots == [-200.0, 200.0, -390.0, 390.0], "four places to start: %s" % [spots])
	for i in 3:  # three circles pressing on each other
		var f = w.fighters[i]
		f.gain("might")
		f.pos.x = i * 200.0 - 200.0
		f.meter = 100.0
		f.start("super", Cpu.blank(), w)
	var most := 0
	for i in 200:
		w.step([Cpu.blank(), Cpu.blank(), Cpu.blank(), Cpu.blank()])
		most = maxi(most, w.realms.size())
	check(most == 3 and w.realms.size() <= 1, "of three spaces in one place the first two break: %d, then %d" % [most, w.realms.size()])
	for i in [3, 1, 2]:
		check(not w.over, "it goes on while two are left")
		w.fighters[i].lives = 1
		w.lose_life(w.fighters[i], "blast")
		for k in 200:
			w.step([Cpu.blank(), Cpu.blank(), Cpu.blank(), Cpu.blank()])
	check(w.over and w.winner == 0, "the last one standing wins")


## J beside a light takes it, unless there is someone to hit. And both keys are quick about it.
func _tojill() -> void:
	var bare = _versus("tojill", "warrior", 0, 1, 60.0)
	play(bare, 2, {"k": true})
	check(bare.fighters[0].state != "attack", "bare-handed he has no specials")
	check(bare.fighters[0].dash_time() > int(t.global.dash_frames), "but always the longer dash")
	# the three hits, bare chain of weapons
	var w = _versus("tojill", "warrior", 1, 1, 52.0)
	var f = w.fighters[0]
	var d = w.fighters[1]
	var used := []
	for i in 70:
		play(w, 1, {"j": i % 8 == 0})
		if f.state == "attack" and not f.move_id in used:
			used.append(f.move_id)
	check(used == ["j1", "j2", "j3"] and d.damage > 14.0, "elbow, dagger, kick: %s %.1f" % [used, d.damage])
	for m in [["jf", {"j": true, "x": 1}], ["ju", {"j": true, "up": true}], ["jd", {"j": true, "down": true}], ["ku", {"k": true, "up": true}]]:
		w = _versus("tojill", "warrior", 1, 1, 48.0)
		play(w, 1, m[1])
		check(w.fighters[0].move_id == m[0], m[0] + " starts")
		play(w, 30)
		check(w.fighters[1].damage > 0.0, m[0] + " lands")
	for m in [["ja", {"j": true}, -40.0], ["jad", {"j": true, "down": true}, -110.0]]:
		w = _versus("tojill", "warrior", 1, 1, 24.0)
		w.fighters[0].pos.y = m[2]
		w.fighters[0].grounded = false
		play(w, 40, m[1])
		check(w.fighters[1].damage > 0.0, m[0] + " lands from the air")
	# hurt limbs hurt more
	var worn := []
	for before in [0.0, 50.0]:
		w = _versus("tojill", "warrior", 1, 1, 60.0)
		w.fighters[1].wounds.arm_l = before
		w.fighters[1].wounds.arm_r = before
		play(w, 26, {"j": true, "x": 1})
		worn.append(w.fighters[1].damage)
	check(is_equal_approx(worn[1], worn[0] * t.fighters.tojill.instinct.prey), "a hurt limb takes more: %s" % [worn])
	check(not _versus("tojill", "warrior", 1, 1).fighters[0].regrows(), "his own never come back")
	# Null Fang
	for foe in ["gozo", "saku"]:
		w = _versus("tojill", foe, 1, 1, 60.0)
		d = w.fighters[1]
		play(w, 10, {}, {"block": true})
		play(w, 20, {"k": true}, {"block": true})
		check(d.damage > 0.0 and d.cool.kf > 0 and not d.ready("k"), foe + ": the fang goes through a ward and stops specials")
		play(w, int(f.cfg.moves.k.mute) + 5)
		check(d.ready("k") and d.ready("kf"), foe + ": they come back")
	w = _versus("tojill", "gozo", 1, 1, 60.0)
	check(w.fighters[1].barrier(), "Gozo's barrier is up")
	play(w, 20, {"k": true})
	check(w.fighters[1].damage > 0.0, "and the fang pierces it")
	w = _versus("tojill", "warrior", 1, 1, 60.0)
	play(w, 10, {}, {"block": true})
	play(w, 20, {"k": true}, {"block": true})
	check(w.fighters[1].damage == 0.0, "a plain shield still stops it")
	# Blind Spot
	for side in [-1, 1]:
		w = _versus("tojill", "warrior", 1, 1, 180.0 * side)
		f = w.fighters[0]
		d = w.fighters[1]
		var far := 0.0
		var was: float = f.pos.x
		play(w, 1, {"k": true, "x": side})
		for i in 34:
			play(w, 1)
			far = maxf(far, absf(f.pos.x - was))
			was = f.pos.x
		check(d.damage > 0.0 and (f.pos.x - d.pos.x) * side > 0.0 or d.vel.x * side < 0.0, "side %d: cut from behind" % side)
		check(far <= f.cfg.moves.kf["pass"].speed + 0.1, "on foot, never by a jump in place: %.1f" % far)
	w = _versus("tojill", "warrior", 1, 1, 700.0)
	play(w, 60, {"k": true, "x": 1})
	check(w.fighters[0].state == "free" and w.fighters[1].damage == 0.0, "with nobody there it only leaves him open")
	w = _versus("tojill", "warrior", 1, 1, 60.0)
	w.fighters[1].pos.x = t.stage.half_width - 4.0
	w.fighters[0].pos.x = w.fighters[1].pos.x - 120.0
	play(w, 50, {"k": true, "x": 1})
	check(w.fighters[0].grounded and w.fighters[0].pos.y == 0.0, "at the edge he stays on the stage")
	# Iron Leash
	w = _versus("tojill", "warrior", 1, 1, 190.0)
	d = w.fighters[1]
	play(w, 18, {"k": true, "down": true})
	check(d.damage == f.cfg.moves.kd.dmg, "the hook lands first: %.1f" % d.damage)
	play(w, 26)
	check(d.damage == f.cfg.moves.kd.dmg + f.cfg.moves.kd.twice.dmg, "then the knee: %.1f" % d.damage)
	w = _versus("tojill", "warrior", 1, 1, 500.0)
	play(w, 23, {"k": true, "down": true})
	check(w.fighters[0].st >= w.fighters[0].move.windup + w.fighters[0].move.active, "a missed hook goes straight to the recovery")
	# one special into another, only if it landed
	w = _versus("tojill", "warrior", 1, 1, 60.0)
	f = w.fighters[0]
	play(w, 18, {"k": true})
	play(w, 10, {"k": true, "x": 1})
	check(f.move_id == "kf", "a special that lands runs into the next: " + f.move_id)
	w = _versus("tojill", "warrior", 1, 1, 500.0)
	f = w.fighters[0]
	play(w, 18, {"k": true})
	play(w, 6, {"k": true, "x": 1})
	check(f.move_id == "k", "a missed one does not")
	# Execution Hunt
	w = _versus("tojill", "warrior", 1, 1, 150.0)
	f = w.fighters[0]
	d = w.fighters[1]
	f.meter = 100.0
	play(w, 130, {"l": true})
	var hit := 0
	for l in d.LIMBS:
		hit += int(d.wounds[l] > 0.0 or d.lost[l])
	check(hit >= 4 and d.damage > 37.0 and d.damage < 60.0 and w.events.any(func(e): return e.kind == "gash" and e.get("stab", false)) and f.flurry.is_empty() and d.wounds.head >= 23.0 * t.wounds.wound_per_damage / t.wounds.toughness.head, "the hunt: %d parts, %.1f" % [hit, d.damage])
	w = _versus("tojill", "warrior", 1, 1, 150.0)
	w.fighters[0].meter = 100.0
	play(w, 10, {}, {"block": true})
	play(w, 60, {"l": true}, {"block": true})
	check(w.fighters[1].damage == 0.0 and w.fighters[0].meter < 100.0, "a block stops all of it")
	# Apex Predator
	w = _versus("tojill", "warrior", 1, 1, 500.0)
	f = w.fighters[0]
	f.meter = 100.0
	var calm: int = f.dash_time()
	play(w, 45, {"l": true, "l_held": true})
	check(f.reign > 0 and f.meter == 50.0 and f.dash_time() > calm and f.speed_mult() > 1.0 and w.nights.is_empty(), "held L: faster, for half the bar")
	play(w, 9, {"j": true})
	check(f.state == "attack", "a blow at the air")
	play(w, 2, {"dash": true, "x": 1})
	check(f.state == "dash", "is broken off into a dash")
	play(w, 400)
	check(f.reign == 0 and f.dash_time() == calm and f.speed_mult() == 1.0, "it wears off")
	w = _versus("tojill", "warrior", 1, 1, 500.0)
	f = w.fighters[0]
	play(w, 9, {"j": true})
	play(w, 2, {"dash": true, "x": 1})
	check(f.state == "attack", "without it a missed blow is not")
	# every copy and every rival's CPU copes with him
	for foe in t.fighters:
		w = World.new(t, ["tojill", foe], 5)
		for x in w.fighters:
			x.gain("might")
		var brains := [Cpu.new(0, t.cpu.hard, 1), Cpu.new(1, t.cpu.hard, 2)]
		var moves := {}
		for i in 2400:
			w.step([brains[0].think(w), brains[1].think(w)])
			moves[w.fighters[0].move_id] = true
			w.events.clear()
			if not w.fighters[0].pos.is_finite():
				check(false, "lost in space against " + foe)
				break
		check(moves.size() > 6, "the CPU plays him against %s: %s" % [foe, moves.keys()])


func _taking() -> void:
	for near in [false, true]:
		var w = duel("warrior", "warrior", 60.0 if near else 400.0)
		w.lights = [{"n": 91, "what": "armor", "pos": w.fighters[0].pos + Vector2(20, 0), "age": 0, "still": true}]
		play(w, 24, {"j": true})
		check(w.fighters[0].armor == (0 if near else 1), "J with a rival %s: armour %d" % ["near" if near else "far away", w.fighters[0].armor])
	var w = duel("warrior", "warrior", 400.0)
	w.lights = [{"n": 91, "what": "armor", "pos": w.fighters[0].pos + Vector2(20, 0), "age": 0, "still": true}]
	play(w, 15, {"x": 1})
	w.lights[0].pos = w.fighters[0].pos + Vector2(40, 0)
	play(w, 1, {"grab": true, "x": 1})
	var slowest := 99.0
	var states := {}
	for i in 12:
		play(w, 1, {"x": 1})
		slowest = minf(slowest, w.fighters[0].vel.x)
		states[w.fighters[0].state] = true
	check(w.fighters[0].armor == 1 and states.keys() == ["free"] and slowest > w.fighters[0].me.run * 0.95, "a light is taken on the run, at full speed: %.1f" % slowest)
	for key in ["grab", "j"]:
		w = duel("warrior", "warrior", 400.0)
		var f = w.fighters[0]
		play(w, 16, {"jump": true})
		w.lights = [{"n": 91, "what": "armor", "pos": f.pos + Vector2(40, -60), "age": 0, "still": true}]
		play(w, 11, {key: true})
		check(f.armor == 1 and not f.grounded and f.state == "free", "%s takes a light in mid-air" % key)
	w = duel("warrior", "warrior", 400.0)
	w.fighters[0].armor = 1
	for x in [-20, 20]:
		w.lights.append({"n": 91 + x, "what": "armor", "pos": w.fighters[0].pos + Vector2(x, 0), "age": 0, "still": true})
	play(w, 1, {"grab": true})
	w.lose_life(w.fighters[0], "blast")
	play(w, 60)
	check(w.lights.filter(func(l): return l.what == "armor").size() == 2 and w.lights.all(func(l): return not l.has("to")), "a light on its way to someone who falls stays in the fight")
	_the_l_key()
	_one_bar()


## Everything on L is paid from the one bar and may be used again at once.
func _one_bar() -> void:
	for who in t.fighters:
		var shares := []
		for m in ["super", "kp", "ld", "lf"]:
			var row: Dictionary = t.fighters[who].get("own", {}).get(m, {})
			if row.is_empty() or row.has("echo"):
				continue
			check(row.get("bar", 0) > 0 and not row.has("cooldown") and not row.has("cost"), "%s %s: a share of the bar, no wait, no other price" % [who, m])
			check(not row.bar in shares, "%s %s: a share of its own, %d" % [who, m, row.bar])
			shares.append(row.bar)
	var w = _gozo(1, 900.0)
	var f = w.fighters[0]
	for left in [55.0, 10.0]:
		f.set_state("free")
		play(w, 14, {"l": true, "l_held": true})
		check(f.move_id == "kp" and f.meter == left, "purple twice in a row: %.0f left" % f.meter)
	f.set_state("free")
	play(w, 14, {"l": true, "l_held": true})
	check(f.state == "free", "a third time the bar is too low")
	f.meter = 100.0
	f.focus = 60.0
	f.exhaust()
	check(f.ready("kp") and not f.ready("k"), "his space tires K, not L")


## One key, three uses: the super at a tap, the held move, and what Sylos took.
func _the_l_key() -> void:
	var tap: int = int(t.global.tap_frames)
	for held in [1, tap - 1, tap + 6]:
		var w = _versus("gozo", "warrior", 1, 1, 700.0)
		w.fighters[0].meter = 100.0
		play(w, held, {"l": true, "l_held": true})
		play(w, 2)
		check(w.fighters[0].move_id == ("kp" if held > tap else "super"), "L down for %d frames: %s" % [held, w.fighters[0].move_id])
		check(w.fighters[0].meter == (55.0 if held > tap else 0.0), "each takes its own share: %.0f left" % w.fighters[0].meter)
	var w = _versus("gozo", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 99.0
	play(w, 20, {"l": true})
	check(w.fighters[0].state == "free" and w.events.any(func(e): return e.kind == "unpaid"), "a tap without the energy says so")
	w = _versus("gozo", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 44.0
	play(w, 60, {"l": true, "l_held": true})
	check(w.fighters[0].state == "free" and w.fighters[0].meter == 44.0 and w.events.filter(func(e): return e.kind == "unpaid").size() == 1, "held with too little for purple: told once, and nothing is spent")
	w = _versus("gozo", "warrior", 1, 1, 700.0)
	w.fighters[0].cool.k = 100
	play(w, 45, {"l": true, "l_held": true})
	check(w.fighters[0].move_id == "kp" and w.fighters[0].cool.k > 0, "purple does not wait for K")
	w = _versus("gozo", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 100.0
	play(w, 20, {"j": true, "k": true})
	check(w.fighters[0].move_id != "super" and w.fighters[0].meter == 100.0, "J and K together are no super any more")
	for who in ["warrior", "sylos"]:  # only a fighter with a held move waits for release
		w = _versus(who, "warrior", 1, 1, 700.0)
		w.fighters[0].meter = 100.0
		play(w, 1, {"l": true, "l_held": true})
		check(w.fighters[0].move_id == "super", who + ": the super goes off at the press")
	w = _versus("sylos", "warrior", 1, 1, 700.0)
	w.fighters[0].meter = 100.0
	w.fighters[0].steal(w.fighters[1], 600, w)
	play(w, 1, {"l": true, "l_held": true})
	check(w.fighters[0].move_id == "kp" and w.fighters[0].stolen.is_empty() and w.fighters[0].meter == 100.0, "a stolen super goes off at the press, for nothing")
	w = duel("warrior", "warrior", 40.0)
	w.fighters[0].meter = 100.0
	play(w, 8, {"j": true})
	play(w, 12, {"l": true})
	check(w.fighters[0].move_id == "super", "a blow that lands leads into the super")


func _practice() -> void:
	var w = _versus("saku", "warrior", 1, 1, 200.0)
	w.practice = true
	for i in 5:
		w.lose_life(w.fighters[0], "fall")
		play(w, 2)
	check(w.fighters[0].lives == 3 and w.fighters[0].might == 1 and not w.over, "practice costs neither lives nor upgrades")


func _straying() -> void:
	var seen := {}
	for i in 400:
		var w = World.new(t, ["warrior", "warrior"], i)
		w.fighters[1].take_hit(t.classes.warrior.moves.jd, "jd", 1, 1.0, w)
		for l in w.fighters[1].LIMBS:
			if w.fighters[1].wounds[l] > 0.0:
				var part: String = l.get_slice("_", 0)
				seen[part] = seen.get(part, 0) + 1
	var off: float = 1.0 - seen.leg / 400.0
	check(absf(off - t.global.stray) < 0.07 and seen.size() == 3, "a low blow sometimes lands elsewhere: %s" % seen)
	for i in 60:
		var w = World.new(t, ["warrior", "warrior"], i)
		w.fighters[1].wounds.arm_l = 90.0
		w.fighters[1].take_hit(t.classes.warrior.moves.kf, "kf", 1, 1.0, w)
		if not w.fighters[1].lost.arm_l:
			check(false, "a cut on a broken arm never strays, seed %d" % i)


func _second_class() -> void:
	for p in t.fighters:
		var row: Dictionary = t.fighters[p]
		check(t.classes.has(row.main) and row.sub != row.main and (row.sub == "" or t.classes.has(row.sub)), p + " has a main class and at most one other")
	var classes := func(who: String) -> Array: return [t.fighters[who].main, t.fighters[who].sub]
	check(classes.call("tojill") == ["assassin", "warrior"], "an assassin")
	check(classes.call("sylos") == ["special", ""] and duel("sylos").fighters[0].role_links.is_empty(), "Sylos is special: no class, no class strings")
	var w = World.new(t, ["archer", "mage"])
	for f in w.fighters:
		f.gain("might")
	var kit: Dictionary = w.fighters[0].cfg.moves
	check(kit.j1.name == t.classes.archer.moves.j1.name and kit.kd.name == t.classes.mage.moves.kd.name, "a second class lends its moves to one move set")
	check(w.fighters[1].cfg.moves.values().all(func(m): return m.cls == "mage"), "a fighter with one class has only that class's moves")
	check(t.classes.mage.moves.j1.name == "STAFF POKE", "building a move set leaves the class itself alone")


## What each lost or hurt part takes away.
func _missing() -> void:
	for gone in [["arm_r", false, true], ["arm_l", true, false]]:
		var w = duel()
		var f = w.fighters[0]
		f.lost[gone[0]] = true
		play(w, 2, {"j": true})
		check((f.state == "attack") == gone[1], "warrior without %s: normal attack %s" % [gone[0], gone[1]])
		play(w, 60)
		play(w, 3, {"block": true})
		check((f.state == "block") == gone[2], "warrior without %s: block %s" % [gone[0], gone[2]])
	var w = duel()
	w.fighters[0].lost.arm_r = true
	play(w, 2, {"j": true, "down": true})
	check(w.fighters[0].move_id == "kick", "without the weapon arm S+J is a kick")
	play(w, 30)
	check(w.fighters[1].damage > 0.0, "and it lands")
	w = duel("archer", "warrior", 200.0)
	w.fighters[0].lost.arm_l = true
	play(w, 2, {"k": true})
	check(w.fighters[0].state == "free" and w.shots.is_empty(), "a bow needs both arms")
	w = duel("mage", "warrior", 200.0)
	w.fighters[0].lost.arm_r = true
	play(w, 2, {"k": true})
	check(w.fighters[0].move_id == "k", "a mage still casts with the other hand")
	w = duel("mage")
	w.fighters[0].lost.arm_r = true
	w.fighters[0].lost.arm_l = true
	w.fighters[0].meter = 100.0
	play(w, 2, {"l": true})
	check(w.fighters[0].meter == 100.0 and w.fighters[0].state == "free", "a super that cannot be done costs nothing")
	var slow := []
	for hurt in [0.0, 80.0]:
		w = duel("warrior", "warrior", 600.0)
		w.fighters[0].wounds.head = hurt
		play(w, 2, {"j": true})
		var n := 0
		while w.fighters[0].state == "attack":
			play(w, 1)
			n += 1
		slow.append(n)
	check(slow[1] > slow[0] * 1.15, "a broken head slows attacks: %s frames" % [slow])
	var fall := []
	for down in [false, true]:
		w = duel()
		w.fighters[0].pos.y = -700.0
		w.fighters[0].grounded = false
		play(w, 40, {"down": down})
		fall.append(w.fighters[0].pos.y)
	check(fall[0] == fall[1], "S does not speed up a fall")
	w.fighters[0].me.fast_fall = true
	w.fighters[0].pos.y = -700.0
	w.fighters[0].grounded = false
	w.fighters[0].vel.y = 0.0
	play(w, 40, {"down": true})
	w.fighters[0].me.fast_fall = false
	check(w.fighters[0].pos.y > fall[0], "unless that fighter has fast_fall")
	var kb := []
	for hurt in [false, true]:
		w = duel()
		if hurt:
			w.fighters[1].damage = 200.0
			for l in w.fighters[1].LIMBS:
				w.fighters[1].wounds[l] = 60.0
		w.fighters[1].take_hit(t.classes.warrior.moves.j3, "j3", 1, 1.0, w)
		kb.append(w.fighters[1].vel.length())
	check(is_equal_approx(kb[0], kb[1]), "a battered fighter flies no further: %s" % [kb])


func _lifting() -> void:
	var w = duel()
	var f = w.fighters[0]
	var d = w.fighters[1]
	play(w, 30, {"grab": true})
	check(f.holds == -1, "a sound rival cannot be lifted")
	d.wounds.leg_l = 90.0
	d.wounds.leg_r = 90.0
	play(w, 32, {"grab": true})
	check(d.state == "held" and d.pos.y < f.pos.y - 25 and absf(d.pos.x - f.pos.x) < 10.0 and d.slung == 1.0, "a rival with two broken legs is slung over the shoulder")
	play(w, 20, {"x": -1})
	check(f.face == -1 and d.face == 1 and absf(d.pos.x - f.pos.x) < 10.0, "and turns with whoever carries him")
	play(w, 6, {"x": 1})
	play(w, f.HURL_AT - 2, {"grab": true, "x": 1})
	check(d.state == "held" and d.pos.y < f.pos.y - 50 and d.slung == 0.0, "a throw first swings him overhead, at %.0f" % (d.pos.y - f.pos.y))
	w = duel()
	f = w.fighters[0]
	d = w.fighters[1]
	d.wounds.leg_l = 90.0
	d.wounds.leg_r = 90.0
	play(w, 32, {"grab": true})
	f.pos.x = t.stage.half_width - 40
	play(w, 60, {"grab": true, "x": 1})
	check(d.held_by == -1 and f.holds == -1 and d.pos.x > t.stage.half_width, "and thrown off the stage, at %s" % d.pos)
	for mash in [false, true]:
		w = duel()
		w.fighters[1].wounds.leg_l = 90.0
		w.fighters[1].wounds.leg_r = 90.0
		play(w, 32, {"grab": true})
		var n := 0
		while w.fighters[1].state == "held" and n < 400:
			play(w, 1, {}, {"j": mash and n % 8 == 0})
			n += 1
		check(n < (90 if mash else 200) and (mash or n > 120), "held for %d frames, mashing %s" % [n, mash])
	w = duel()
	w.fighters[1].wounds.leg_l = 90.0
	w.fighters[1].wounds.leg_r = 90.0
	play(w, 32, {"grab": true})
	w.fighters[0].take_hit(t.classes.warrior.moves.j3, "j3", 1, 1.0, w)
	play(w, 1)
	check(w.fighters[1].state != "held" and w.fighters[0].holds == -1, "a hit on the carrier frees the carried")
	w = duel("warrior", "warrior", 300.0)
	w.fighters[1].wounds.arm_l = 90.0
	w.fighters[1].take_hit(t.classes.warrior.moves.kf, "kf", 1, 1.0, w)
	check(w.items.size() == 1, "a cut arm falls to the stage")
	play(w, 200)
	check(w.items.size() == 1 and w.items[0].still, "and stays there")
	w.fighters[0].pos = w.items[0].pos
	w.fighters[1].pos = w.items[0].pos + Vector2(120, 0)
	w.fighters[1].vel = Vector2.ZERO
	w.fighters[0].grounded = true
	play(w, 32, {"grab": true})
	check(not w.fighters[0].item.is_empty() and w.items.is_empty(), "the grab key picks it up")
	var before: float = w.fighters[1].damage
	play(w, 60, {"grab": true, "x": 1})
	check(w.fighters[1].damage > before and w.items.size() == 1, "and throws it: it hits and drops back to the stage")


## The heart of it: the same light hit, on a sound and on a broken fighter, at the edge.
func _footing() -> void:
	var edge: float = t.stage.half_width
	var ends := []
	for broken in [false, true]:
		var w = duel("archer", "archer")
		var f = w.fighters[1]
		f.pos.x = edge - 12
		w.fighters[0].pos.x = edge - 52
		if broken:
			f.wounds.leg_l = 90.0
			f.wounds.leg_r = 90.0
		play(w, 1, {"j": true})
		var fell := false
		for i in 60:
			play(w, 1)
			fell = fell or not f.grounded
		ends.append(fell)
	check(ends == [false, true], "one jab at the edge: a sound fighter holds, a broken one goes over: %s" % [ends])
	var far := []
	for wound in [0.0, 80.0]:
		var w = duel("warrior", "warrior", 700.0)
		var f = w.fighters[0]
		for l in f.LIMBS:
			f.wounds[l] = wound
		var x: float = f.pos.x
		play(w, 40, {"x": 1})
		far.append(f.pos.x - x)
	check(far[1] < far[0] * 0.65, "a broken body walks much slower: %d then %d px" % far)
	var w2 = duel("warrior", "warrior", 700.0)
	var g = w2.fighters[0]
	g.wounds.leg_l = 80.0
	g.pos.x = -edge + 40
	play(w2, 18, {"x": -1})
	play(w2, 60)
	check(g.pos.y > 0 or g.state == "ledge", "running at the edge on a broken leg skids off, at %s" % g.pos)
	var w3 = duel("warrior", "warrior")
	var h = w3.fighters[0]
	h.pos = Vector2(-edge - 14, 30)
	h.grounded = false
	play(w3, 12)
	check(h.state == "ledge", "falling past the edge catches the ledge, got " + h.state)
	play(w3, 30, {"x": 1})
	check(h.grounded and h.pos.x > -edge, "toward the stage climbs up")
	h.pos = Vector2(-edge - 14, 30)
	h.grounded = false
	h.lost.arm_l = true
	h.lost.arm_r = true
	h.ledge_cd = 0
	play(w3, 20)
	check(h.state != "ledge", "no arms, no ledge")


func _fights(a: String) -> void:
	var wins := {}
	var frames := []
	var cuts := 0
	var falls := 0
	for b in CLASSES:
		for s in 2:
			var r := _fight(a, b, "normal", "normal", s * 7 + 1)
			frames.append(r.frames)
			cuts += r.cuts
			falls += r.falls
			check(r.over, "%s v %s seed %d ends" % [a, b, s])
			if a != b and r.winner >= 0:
				var k: String = [a, b][r.winner]
				wins[k] = wins.get(k, 0) + 1
	frames.sort()
	print(a, " in 6 CPU fights: %d s shortest, %d s middle, %d s longest; %d limbs cut, %d lives lost; wins %s" % [frames[0] / 60, frames[3] / 60, frames[-1] / 60, cuts, falls, wins])


func _levels() -> void:
	var hard := 0
	var normal := 0
	for s in 12:
		hard += int(_fight(CLASSES[s % 3], CLASSES[(s + 1) % 3], "hard", "normal", s + 50).winner == 0)
		normal += int(_fight(CLASSES[s % 3], CLASSES[(s + 1) % 3], "normal", "easy", s + 90).winner == 0)
	print("hard beats normal %d/12, normal beats easy %d/12" % [hard, normal])
	check(hard >= 7 and normal >= 7, "each difficulty is stronger than the one below")


func _fight(a: String, b: String, da: String, db: String, s: int) -> Dictionary:
	var w = World.new(t, [a, b], s)
	var ca = Cpu.new(0, t.cpu[da], s)
	var cb = Cpu.new(1, t.cpu[db], s + 1000)
	while not w.over and w.frame < 60 * 400:
		w.step([ca.think(w), cb.think(w)])
	return {"frames": w.frame, "over": w.over, "winner": w.winner, "cuts": w.fighters[0].stats.cut + w.fighters[1].stats.cut, "falls": 6 - w.fighters[0].lives - w.fighters[1].lives}

## Standard J/K inputs are independent of the fighter's L moves.
func _input_contract() -> void:
	var slots := ["j1", "j2", "j3", "jf", "ju", "jd", "ja", "jad", "k", "kf", "ku", "kd"]
	for who in ["gozo", "saku"]:
		var row: Dictionary = t.fighters[who]
		check(row.main == "warrior" and row.sub == "mage", who + " is a warrior / mage")
	for who in t.fighters:
		if who in CLASSES or t.fighters[who].main == "special":  # a special fighter owes no class its strings
			continue
		var row: Dictionary = t.fighters[who]
		var moves: Dictionary = row.get("own", {})
		check(moves.has_all(slots + ["super", "kp", "ld", "lf"]), who + " has all 16 standard moves")
		var fighter = duel(who).fighters[0]
		check(fighter.cfg.moves.has("jaf") == (who in ["gozo", "saku"]), who + " air finisher scope")
		var links: Dictionary = fighter.role_links
		var role: Dictionary = t.classes[row.main].links
		check(links == role if not row.has("links") and not row.get("air_combo", false) else role.keys().all(func(m): return links[m].merged(role[m], true) == links[m]), who + " keeps every link of the main role")
		for side in [-1, 1]:
			for foe in CLASSES:
				var j := {"j": true}
				var up := {"j": true, "up": true, "jump": true}
				_string(foe, side, 50, [j, j, j], ["j1", "j2", "j3"], who)
				_string(foe, side, 50, [j, j, up, j, j], ["j1", "j2", "ju", "ja", "jad"], who)
				_string(foe, side, 50, [{"j": true, "down": true}, up, j, j], ["jd", "ju", "ja", "jad"], who)
				var keys := [{"j": true, "x": side}, j, j, {"k": true}]
				var expected := ["jf", "j1", "j2", "k"]
				if row.main == "warrior":
					var k := {"k": true}
					var down := {"k": true, "down": true}
					var finish := {"k": true, "x": side}
					var lift := {"k": true, "up": true}
					var dive := {"j": true, "down": true}
					if who in ["gozo", "saku"]:
						for direction in [side, -side]:
							var send := {"j": true, "x": direction}
							_string(foe, side, 65, [dive, lift, j, send], ["jd", "ku", "ja", "jaf"], who)
							_string(foe, side, 50, [j, up, send], ["j1", "ju", "jaf"], who)
							_string(foe, side, 50, [j, k, lift, send], ["j1", "k", "ku", "jaf"], who)
					_string(foe, side, 55, [j, k, j, j], ["j1", "k", "j2", "j3"], who)
					_string(foe, side, 55, [j, k, finish], ["j1", "k", "kf"], who)
					_string(foe, side, 55, [j, k, lift, j, dive], ["j1", "k", "ku", "ja", "jad"], who)
					_string(foe, side, 55, [j, k, down, finish], ["j1", "k", "kd", "kf"], who)
					_string(foe, side, 55, [j, k, down, lift, j, dive], ["j1", "k", "kd", "ku", "ja", "jad"], who)
					_string(foe, side, 55, [j, j, k, down, up, j, dive], ["j1", "j2", "k", "kd", "ju", "ja", "jad"], who)
					var box: Array = row.own.k.get("box", t.classes.warrior.strikes.k.box)
					var reach: float = row.get("melee", {}).get("range", box[0] + box[2] + fighter.HALF_W - 1)
					_string(foe, side, reach, [k, j, j], ["k", "j2", "j3"], who)
					_string(foe, side, reach, [k, finish], ["k", "kf"], who)
					_string(foe, side, reach, [k, lift, j, dive], ["k", "ku", "ja", "jad"], who)
					_string(foe, side, reach, [k, down, finish], ["k", "kd", "kf"], who)
					keys.append_array([{"k": true, "down": true}, j, j, j])
					expected.append_array(["kd", "j1", "j2", "j3"])
				_string(foe, side, 120 if row.main == "warrior" else 90, keys, expected, who)
		if who == "tojill":
			_extra_skills(who)
	check(_gozo(0).fighters[0].role_links.is_empty(), "no role cancels before power")
	for who in t.fighters:
		if t.fighters[who].get("role_combo", false) and t.fighters[who].main == "warrior":
			_long_string(who)
	for side in [-1, 1]:
		var w = _gozo(1, 240.0 * side)
		var f = w.fighters[0]
		play(w, 1, {"x": side, "l": true})
		play(w, 25, {"x": -side})
		check(f.face == side and w.fighters[1].damage == 21, "drive keeps the pressed direction")
		w = _gozo(1, 145.0 * side)
		play(w, 22, {"down": true, "x": 1, "l": true})
		check(w.fighters[0].move_id == "ld" and w.fighters[1].damage == 6, "down wins diagonals and pulls either side")
		for foe in CLASSES:
			var j := {"j": true}
			var up := {"j": true, "up": true, "jump": true}
			var orb := [{"k": true}, {"k": true, "down": true}]
			_string(foe, side, 120, [{"j": true, "x": side}, j, j] + orb + [j, j, j], ["jf", "j1", "j2", "k", "kd", "j1", "j2", "j3"])
			_string(foe, side, 55, [j, j, up, j, j], ["j1", "j2", "ju", "ja", "jad"])
			_string(foe, side, 55, [j, j] + orb + [up, j, {"j": true, "down": true}], ["j1", "j2", "k", "kd", "ju", "ja", "jad"])
			_string(foe, side, 55, [{"j": true, "down": true}, up, j, j], ["jd", "ju", "ja", "jad"])


## What to press for each move of a route. toward = the side the rival is on.
func _press_for(m: String, toward: int) -> Dictionary:
	var out := {"k" if m.begins_with("k") else "j": true}
	if m in ["ju", "ku"]:
		out.up = true
	elif m in ["jd", "jad", "kd", "kad"]:
		out.down = true
	elif m in ["jf", "jaf", "kf"]:
		out.x = toward
	return out


## Play a route, each press a few frames after the last blow lands. Returns the blows that landed without a gap.
func _route(w, route: Array, late: int, send := 0) -> Array:
	var f = w.fighters[0]
	var d = w.fighters[1]
	var hits := []
	var i := 0
	var press := 0
	var seen := 0
	for frame in 420:
		var keys := {}
		if frame == press and i < route.size():
			keys = _press_for(route[i], send if send != 0 and i == route.size() - 1 else 1 if d.pos.x >= f.pos.x else -1)
			i += 1
		play(w, 1, keys)
		if d.strung > seen:
			seen = d.strung
			hits.append(f.move_id)
			press = frame + late
		elif seen > 0 and d.strung < seen:
			break
		if hits.size() == route.size():
			break
	return hits


## K inside a string: it lifts, holds and slams, and only Gozo and Sukana have it.
func _heavy_strings() -> void:
	for who in t.fighters:
		var kit: Dictionary = duel(who).fighters[0].cfg.moves
		check(kit.has_all(["k2", "kan", "kad"]) == (who in ["gozo", "saku"]), who + " string heavies scope")
	for who in ["gozo", "saku"]:
		var loops := [["k", "k2", "kan", "kad", "k2", "kan", "kad", "k2", "kan", "kad", "jd", "ju", "kan", "ku", "kan", "ja", "kad", "j1"]]
		for foe in ["yunta", "tojill", "sylos"] + CLASSES:
			for side in [-1, 1]:
				for route in t.fighters[who].routes + loops:
					for late in [3, 8]:
						var w = duel(who, foe, 50.0 * side)
						w.fighters[0].face = side
						var hits := _route(w, route, late)
						check(hits == route, "%s on %s %d, %d late: %s stops at %s" % [who, foe, side, late, route, hits])
						var d = w.fighters[1]
						check(d.lives == 3 and d.damage < 100.0, "%s takes no life of %s from full health: %.0f" % [who, foe, d.damage])
				for send in [-1, 1]:  # the last blow goes whichever way is held
					var w = duel(who, foe, 50.0 * side)
					w.fighters[0].face = side
					var hits := _route(w, ["j1", "k", "k2", "kan", "kf"], 5, send)
					var d = w.fighters[1]
					check(hits.back() == "kf" and d.vel.x * send > 6.0, "%s sends %s toward %d: %s %.1f" % [who, foe, send, hits, d.vel.x])
		# A spent elbow does not end a string, but it is not there to start one.
		var w = duel(who, "warrior", 50.0)
		w.fighters[0].cool.k = 100
		check(_route(w, ["j1", "j2", "k2"], 5) == ["j1", "j2", "k2"], who + " K goes on while the elbow cools")
		w = duel(who, "warrior", 50.0)
		w.fighters[0].cool.k = 100
		play(w, 20, {"k": true})
		check(w.fighters[1].damage == 0, who + " cannot open with a spent elbow")
		# The slam cracks the floor and brings them back up.
		w = duel(who, "warrior", 50.0)
		_route(w, ["j1", "k", "k2", "kad"], 5)
		var up := false
		for i in 40:
			w.step([Cpu.blank(), Cpu.blank()])
			up = up or w.fighters[1].vel.y < -3.0 and w.fighters[1].state == "hitstun"
		check(up, who + " slam bounces them")
		# Someone on a ledge is driven through it, not thrown up from it.
		w = duel(who, "warrior", 50.0)
		var ledge: Array = t.stage.platforms.back()
		for f in w.fighters:
			f.pos += Vector2(ledge[0], ledge[1])
			f.plat = ledge
		_route(w, ["j1", "k", "k2"], 5)
		w.fighters[1].pos.y = ledge[1]
		w.fighters[1].vel = Vector2.ZERO
		w.fighters[1].plat = ledge
		w.fighters[1].grounded = true
		var low := false
		for i in 70:
			play(w, 1, {"k": true, "down": true} if i == 5 else {})
			low = low or w.fighters[1].pos.y > -5.0 and w.fighters[1].strung == 4
		check(low, "%s slams through a ledge" % who)
		# Off the edge it spikes, and W+K is there to come back with.
		w = duel(who, "warrior", 50.0)
		for f in w.fighters:
			f.pos += Vector2(t.stage.half_width + 160.0, -200.0)
			f.grounded = false
		play(w, 1, {"j": true})
		var over := _route(w, ["ku", "kad"], 3)
		check(w.fighters[1].vel.y > 7.0 and not w.fighters[0].used_up, "%s spikes past the edge and can return: %s" % [who, over])
		# Blocked, there is no string.
		w = duel(who, "warrior", 50.0)
		play(w, 14, {"k": true}, {"block": true})
		play(w, 14, {"k": true}, {"block": true})
		check(w.fighters[0].move_id != "k2", who + " blocked K does not go on")


## Every warrior gets the same extended route and release at the hit limit.
func _long_string(who: String) -> void:
	var j := {"j": true}
	var up := {"j": true, "up": true}
	var low := {"j": true, "down": true}
	var most := int(t.classes.warrior.string.hits)
	for foe in t.fighters:
		if foe == "gozo":  # test the string, not the automatic barrier
			continue
		for side in [-1, 1]:
			var on := {"j": true, "x": side}
			for route in [[low, up, j, up, j, low, j, j, j, on, j, j, up, j, up, j, low, on], [j, up, low, j, up, low, j, up, low, j, up, low, j, up, low, j, up, low, j, up]]:
				var w = duel(who, foe, 50.0 * side)
				var f = w.fighters[0]
				var d = w.fighters[1]
				f.face = side
				var i := 0
				var press := 0
				var seen := 0
				var held := true
				for frame in 600:
					var keys := {}
					if frame == press and i < route.size():
						keys = route[i].duplicate()
						if keys.has("x"):
							keys.x = 1 if d.pos.x >= f.pos.x else -1
						i += 1
					play(w, 1, keys)
					if d.strung > seen:
						seen = d.strung
						press = frame + (3 if side < 0 else 8)
						if seen == most:
							break
					elif seen > 0 and d.state != "hitstun":
						held = false
						break
				check(held and seen == most, "%s long string on %s %d: %d blows" % [who, foe, side, seen])
				check(d.lives == 3 and d.damage < 100.0, "from full health it takes no life of %s: %.0f" % [foe, d.damage])
				check(d.invuln > 0 and absf(d.vel.x) > 3.0, "the last blow throws them clear")
				var hurt: float = d.damage
				for frame in 40:
					play(w, 1, {"j": true, "x": 1 if d.pos.x >= f.pos.x else -1})
				check(d.damage == hurt, "and nothing follows it")


func _string(foe: String, side: int, distance: float, keys: Array, expected: Array, who := "gozo") -> void:
	var w = duel(who, foe, distance * side)
	var launch: int = keys.back().get("x", 0) if expected.back() == "jaf" else 0
	if w.fighters[0].vigorous():
		w.fighters[0].umbra = 150
	w.fighters[0].face = side
	var d = w.fighters[1]
	var hits := []
	var next := 0
	var gap := false
	for frame in 155:
		var before: float = d.damage
		play(w, 1, keys.pop_front() if frame == next and not keys.is_empty() else {})
		if d.damage > before and (hits.is_empty() or hits.back() != w.fighters[0].move_id):
			hits.append(w.fighters[0].move_id)
			if hits == ["jd", "ku"] and who in ["gozo", "saku"]:
				check(d.vel.y < -8.0 / d.me.weight, who + " sweep into W+K gives extra height")
			next = frame + (3 if side < 0 else 8)
		if hits.size() == expected.size():
			break
		if hits.size() > 0 and d.state != "hitstun":
			gap = true
	if launch:
		check(d.vel.x * launch > 5 and (d.pos.x - w.fighters[0].pos.x) * launch > 0, "%s sends %s toward %d after %s" % [who, foe, launch, expected])
	check(not gap and hits == expected, "%s continuous string %s %d: %s" % [who, foe, side, hits])
	play(w, 60)
	check(d.state == "free", "the finisher releases control")


func _extra_skills(who: String) -> void:
	for side in [-1, 1]:
		for key in (["kd", "lf"] if who == "jino" else ["ld", "lf"]):
			var w = _versus(who, "warrior", 1, 1, side * (200.0 if key == "lf" else 90.0))
			var f = w.fighters[0]
			var d = w.fighters[1]
			var cost: float = f.toll(key)
			var keys := {"k" if key == "kd" else "l": true, "x": side if key == "lf" else 0, "down": key in ["ld", "kd"]}
			if cost > 0.0:  # a K move waits instead
				f.meter = cost - 1
				play(w, 20, keys)
				check(d.damage == 0 and f.meter == cost - 1, who + " cannot overspend on " + key)
			f.meter = cost
			play(w, 1, keys)
			check(f.move_id == key and f.meter == 0, who + " pays exactly once for " + key)
			play(w, 55)
			check(d.damage >= f.cfg.moves[key].dmg, who + " hits with " + key)
			if who == "jino":
				check(d.damage > f.cfg.moves[key].dmg, who + " follow-up lands on " + key)
