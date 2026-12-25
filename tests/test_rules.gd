# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const CLASSES := ["warrior", "archer", "mage"]
const WHO := {"warrior": "bram", "archer": "wren", "mage": "orrin"}  # someone with that main class
var t: Dictionary
var fails := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", what)


func duel(a := "warrior", b := "warrior", gap := 40.0):
	var w = World.new(t, [WHO[a], WHO[b]])
	w.fighters[0].pos.x = -gap / 2
	w.fighters[1].pos.x = gap / 2
	return w


## Hold and press things for player 0 (p) and 1 (q) for n frames; presses only on the first.
func play(w, n: int, p := {}, q := {}) -> void:
	for i in n:
		var ins := []
		for src in [p, q]:
			var inp: Dictionary = Cpu.blank()
			for k in src:
				if i == 0 or k in ["x", "up", "down", "block"]:
					inp[k] = src[k]
			ins.append(inp)
		w.step(ins)


func _init() -> void:
	t = JSON.parse_string(FileAccess.get_file_as_string("res://tuning.json"))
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
	_footing()
	_lives()
	_fights()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


func _moves(c: String) -> void:
	var keys := {"j1": {"j": true}, "jf": {"j": true, "x": 1}, "ju": {"j": true, "up": true}, "jd": {"j": true, "down": true},
		"k": {"k": true}, "kf": {"k": true, "x": 1}, "ku": {"k": true, "up": true, "jump": true}, "kd": {"k": true, "down": true}}
	for m in keys:
		var w = duel(c, "warrior", 60.0 if m != "ku" and m != "ju" else 26.0)
		if c == "mage" and m == "kd":
			w.fighters[1].pos.x = w.fighters[0].pos.x + 104
		if c == "archer" and m == "ku":  # shoots down and forward from the air
			w.fighters[0].pos = Vector2(-60, -60)
			w.fighters[0].grounded = false
		play(w, 2, keys[m])
		check(w.fighters[0].move_id == m, "%s keys give %s, got '%s'" % [c, m, w.fighters[0].move_id])
		play(w, 58, {})
		check(w.fighters[1].damage > 0 or (c == "mage" and m == "ku"), "%s %s lands" % [c, m])
	var w2 = duel(c)
	w2.fighters[0].meter = 100.0
	play(w2, 2, {"j": true})
	play(w2, 2, {"k": true})
	check(w2.fighters[0].move_id == "super" and w2.fighters[0].meter < 1.0, c + " J then K gives the super")
	var w3 = duel(c)
	play(w3, 1, {"j": true})
	for i in 40:
		play(w3, 1, {"j": true})
	check(w3.fighters[1].damage >= t.classes[c].moves.j1.dmg * 2, c + " J J J chains")


func _recovery(c: String) -> void:
	for side in [-1, 1]:
		var w = duel(c)
		var brain = Cpu.new(0, t.cpu.hard, 1)
		w.fighters[0].pos = Vector2(side * 590.0, 10.0)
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
	check(f.power() >= t.wounds.min_power and f.speed_mult() > 0.3 and f.jump_mult() > 0.5, "a wreck can still fight")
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


func _second_class() -> void:
	for p in t.fighters:
		var row: Dictionary = t.fighters[p]
		check(t.classes.has(row.main) and row.sub != row.main and (row.sub == "" or t.classes.has(row.sub)), p + " has a main class and at most one other")
	var w = World.new(t, ["valen", "bram"])
	var f = w.fighters[0]
	check(f.cls == "mage", "a fighter starts in the main class")
	var full: float = f.power()
	play(w, 2, {"swap": true})
	check(f.cls == "warrior" and f.power() < full, "swap gives the second class, a little softer")
	f.pos.x = w.fighters[1].pos.x - 40
	play(w, 2, {"j": true})
	check(f.move.name == "SLASH", "J is now the second class's move")
	play(w, 60)
	play(w, 2, {"swap": true})
	check(f.cls == "mage", "swap goes back")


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


func _fights() -> void:
	var wins := {}
	var frames := []
	var cuts := 0
	var falls := 0
	for a in CLASSES:
		for b in CLASSES:
			for s in 2:
				var r := _fight(WHO[a], WHO[b], "normal", "normal", s * 7 + 1)
				frames.append(r.frames)
				cuts += r.cuts
				falls += r.falls
				check(r.over, "%s v %s seed %d ends" % [a, b, s])
				if a != b and r.winner >= 0:
					var k: String = [a, b][r.winner]
					wins[k] = wins.get(k, 0) + 1
	frames.sort()
	print("18 CPU fights: %d s shortest, %d s middle, %d s longest; %d limbs cut, %d lives lost; wins %s" % [frames[0] / 60, frames[9] / 60, frames[-1] / 60, cuts, falls, wins])
	var hard := 0
	var normal := 0
	for s in 12:
		hard += int(_fight(WHO[CLASSES[s % 3]], WHO[CLASSES[(s + 1) % 3]], "hard", "normal", s + 50).winner == 0)
		normal += int(_fight(WHO[CLASSES[s % 3]], WHO[CLASSES[(s + 1) % 3]], "normal", "easy", s + 90).winner == 0)
	print("hard beats normal %d/12, normal beats easy %d/12" % [hard, normal])
	check(hard >= 7 and normal >= 7, "each difficulty is stronger than the one below")


func _fight(a: String, b: String, da: String, db: String, s: int) -> Dictionary:
	var w = World.new(t, [a, b])
	var ca = Cpu.new(0, t.cpu[da], s)
	var cb = Cpu.new(1, t.cpu[db], s + 1000)
	while not w.over and w.frame < 60 * 400:
		w.step([ca.think(w), cb.think(w)])
	return {"frames": w.frame, "over": w.over, "winner": w.winner, "cuts": w.fighters[0].stats.cut + w.fighters[1].stats.cut, "falls": 6 - w.fighters[0].lives - w.fighters[1].lives}
