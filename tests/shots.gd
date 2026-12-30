# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Pictures of every screen. Run (needs a window):
## godot --path . -s tests/shots.gd -- <folder> [air_combo|strings|select|feedback|limbs|guards|moves|states|menus|gozo|gozo_melee|counterplay|saku|duo|pact_moves|play|fps|demo|reel|theft|sylos|jino|tojill|grip|dead|carry <first case>|yunta|take|angle <fighter>]
## demo plays Saku's moves one after another ("demo gozo": Gozo's, "demo sylos": Sylos); record it with --write-movie <file.avi> --fixed-fps 60 before -s

const Cpu := preload("res://scripts/cpu.gd")
var main
var dir := ""
var n := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Engine.time_scale = 1.0
	await call("_" + a[1])
	main.queue_free()
	await create_timer(0.35, true, false, true).timeout  # let the audio thread release its players
	quit()


## Four at once: the menu, both maps, a mirror match and the result.
func _four() -> void:
	main.map = "ruins"
	main.picks = ["gozo", "saku", "", ""]
	await snap("two")
	main.act("side:2")
	await snap("three")
	main.picks = ["tojill", "saku", "yunta", "sylos"]
	main.row = 3
	main.slot = 3
	await snap("menu")
	for place in ["ruins", "shinjuku"]:
		main.map = place
		main.start_fight()
		main.set_physics_process(false)
		main.view.still = true
		main.brains = range(4).map(func(i): return Cpu.new(i, main.tuning.cpu.hard, 5 + i))
		for i in 4:
			for k in 160:
				main.screen = "fight"
				main._physics_process(0.016)
			await snap("%s-%d" % [place, i])
	main.picks = ["saku", "saku", "saku", "saku"]
	main.screen = "select"
	await snap("same-menu")
	main.start_fight()
	main.world.frame = 200
	for k in 3:
		main._physics_process(0.016)
	await snap("same")
	main.world.winner = 0
	main.screen = "result"
	await snap("result")


## Shinjuku: the menu, the street, each kind of wreckage in the hand and every fighter's own blow with it.
func _street() -> void:
	main.act("map") if main.map == "ruins" else null
	await snap("select")
	begin("gozo", "tojill")
	run(90)
	await snap("street")
	var w = main.world
	for x in [-560.0, 560.0]:
		w.fighters[0].pos.x = x
		w.fighters[1].pos.x = x - signf(x) * 160.0
		run(80)
		await snap("end")
	for p in w.props:
		w.Street.hurt(w, p, p.full * 0.7, Vector2(p.x, -40))
	w.fighters[0].pos.x = -200.0
	w.fighters[1].pos.x = 200.0
	run(60)
	await snap("cracked")
	for p in w.props.duplicate():
		w.Street.hurt(w, p, 999.0, Vector2(p.x, -40))
	run(6)
	await snap("wreck")
	run(60)
	await snap("lying")
	var kinds: Array = w.t.scrap.kinds.keys()
	var people := ["gozo", "saku", "tojill", "yunta", "sylos", "jino"]
	for i in people.size():
		begin(people[i], "tojill" if people[i] != "tojill" else "gozo")
		w = main.world
		w.props.clear()
		var f = w.fighters[0]
		f.pos.x = -40.0
		w.fighters[1].pos.x = 50.0 if i else 170.0
		f.item = {"n": 9999, "scrap": kinds[i % kinds.size()], "uses": 9, "limb": "", "id": -1, "turn": 0.0, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "still": true}
		run(20)
		await _near_snap(people[i] + "-hold")
		f.start("js1", Cpu.blank(), w)
		run(10)
		await _near_snap(people[i] + "-one")
		f.set_state("free")
		w.fighters[1].pos.x = 50.0 if i else 170.0
		w.fighters[1].invuln = 0
		f.start("js2", Cpu.blank(), w)
		for k in 3:
			run([12, 9, 16][k])
			await _near_snap("%s-two%d" % [people[i], k])


func _near_snap(what: String) -> void:
	var mid: Vector2 = (main.world.fighters[0].pos + main.world.fighters[1].pos) / 2.0 + Vector2(0, -50)
	main.view.cam = mid
	main.view.cam_was = mid
	main.view.zoom = 1.3
	main.view.zoom_was = 1.3
	await snap(what)


func snap(what: String) -> void:
	await process_frame  # the space inside the hollow sky is drawn a frame behind
	main.hud.queue_redraw()
	main.view.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d-%s.png" % [dir, n, what])


func begin(a: String, b: String, both := false) -> void:
	main.picks = [a, b]
	main.start_fight()
	main.set_physics_process(false)
	main.view.visible = true
	main.view.still = true
	if both:
		main.brains[0] = Cpu.new(0, main.tuning.cpu.hard, 5)
		main.brains[1] = Cpu.new(1, main.tuning.cpu.normal, 9)


func run(frames: int, p := {}, q := {}) -> void:
	main.screen = "fight"  # losing the window focus pauses
	main.hud.queue_redraw()
	for i in frames:
		if main.brains[0] != null:
			main._physics_process(0.016)
			continue
		var ins := []
		for src in [p, q]:
			var inp: Dictionary = Cpu.blank()
			for k in src:
				if i == 0 or k in ["x", "up", "down", "block", "k_held", "l_held"]:
					inp[k] = src[k]
			ins.append(inp)
		main.view.remember()
		main.world.step(ins)
		main.view.tick()


func _select() -> void:
	await snap("select")
	main.picks = ["sylos", "sylos"]
	main.row = 1
	await snap("select-mirror")
	main.picks = ["saku", "gozo"]
	main.row = 0
	await snap("select-saku")
	main.picks = ["gozo", "gozo"]
	main.second = [false, true]
	await snap("select-second")
	main.second = [false, false]
	begin("saku", "gozo")
	run(150)
	main.world.fighters[0].gain("might")
	main.screen = "pause"
	await snap("pause-saku")


## Exercise HUD transitions on the same actors before casting Sukana's Super.
func _feedback() -> void:
	begin("saku", "gozo")
	run(140)
	var f = main.world.fighters[0]
	var other = main.world.fighters[1]
	f.gain("might")
	other.gain("might")
	f.pos.x = -65
	other.pos.x = 65
	run(20)
	f.meter = 99.0
	for key in ["k", "kf", "ku", "kd", "kp"]:
		other.cool[key] = 6
	await snap("cooling")
	run(6)
	f.meter = 100.0
	other.lost.leg_l = true
	await snap("ready")
	run(12)
	await snap("fade")
	run(47, {"l": true})
	await snap("saku-super")


func _limbs() -> void:
	for pair in [["jino", "sylos"], ["gozo", "saku"]]:
		begin(pair[0], pair[1])
		run(140)
		var w = main.world
		w.fighters[0].pos.x = -70
		w.fighters[1].pos.x = 70
		w.fighters[0].lost.leg_l = true
		w.fighters[0].wounds.arm_r = 80.0
		w.fighters[1].lost.arm_l = true
		w.fighters[1].lost.leg_r = true
		w.fighters[1].wounds.head = 50.0
		w.fighters[0].meter = 100.0
		run(50)
		await snap("limbs-" + pair[0])


## Every class's block, on a body drawn for it and on one that is not.
func _guards() -> void:
	for who in ["gozo", "saku", "tojill", "yunta", "sylos", "jino"]:
		begin(who, "saku")
		run(140)
		var w = main.world
		w.fighters[0].pos.x = -30
		w.fighters[1].pos.x = 62
		run(30, {"block": true})
		await snap("%s-%s" % [who, w.fighters[0].cls])
		w.fighters[0].shield *= 0.5
		run(10, {"block": true}, {"j": true})
		w.fighters[1].pos.x = 150
		main.view.kick[0] = 0.7
		await snap("%s-%s-hit" % [who, w.fighters[0].cls])


func _moves() -> void:
	var keys := {"j1": {"j": true}, "jf": {"j": true, "x": 1}, "k": {"k": true}, "kf": {"k": true, "x": 1}}
	for who in ["gozo", "saku", "tojill", "yunta", "sylos", "jino"]:
		for m in keys:
			begin(who, "gozo")
			run(140)
			var f = main.world.fighters[0]
			f.pos.x = -60
			main.world.fighters[1].pos.x = 60
			run(20)
			run(1, keys[m])
			run(int(f.move.windup) + 2, {"x": keys[m].get("x", 0)})
			await snap("%s-%s-%s" % [who, f.cls, m])


## Upgrades and Gozo: lights, orbs, the pull, the push, purple and the backfire.
## One fighter close up in every kind of pose.
func _angle() -> void:
	var who: String = OS.get_cmdline_user_args()[-1]
	main.picks = [who, who]
	main.row = 0
	await snap("select")
	var list := [["idle", {}, 5], ["run", {"x": 1}, 20], ["back", {"x": -1}, 12], ["jab", {"j": true}, 7], ["blue", {"k": true}, 14], ["jump", {"jump": true}, 14], ["guard", {"block": true}, 20], ["aura", {"block": true, "down": true}, 50],
		["seal", {"l": true}, 15], ["crouch", {"j": true, "down": true}, 10], ["broken", {}, 5], ["severed", {}, 40], ["mirror", {}, 5], ["high", {"j": true, "up": true}, 9], ["side", {"k": true, "x": 1}, 18], ["fall", {"jump": true}, 40], ["hit", {}, 6], ["dash", {"dash": true, "x": 1}, 7], ["turn", {"x": -1}, 3]]
	for part in list:
		begin(who, who if part[0] == "mirror" else "saku" if who != "saku" else "sylos")
		run(140)
		var w = main.world
		w.next_light = 100000
		var f = w.fighters[0]
		for x in w.fighters:
			x.gain("might")
		f.pos.x = -60
		w.fighters[1].pos.x = 60 if part[0] in ["mirror", "idle"] else 330
		if part[0] == "seal":
			f.meter = 100.0
		if part[0] == "aura":
			f.wounds.torso = 60.0
		if part[0] == "broken":
			for l in ["arm_r", "leg_l", "head", "torso"]:
				f.wounds[l] = 80.0
		if part[0] == "severed":
			for l in ["arm_r", "leg_l"]:
				f.lost[l] = true
				w.shed(f, l, 1)
		if part[0] == "hit":
			w.fighters[1].pos.x = f.pos.x + 60
			run(12, {}, {"j": true})
		run(part[2], part[1])
		main.view.zoom = 2.4
		main.view.zoom_was = 2.4
		main.view.cam = f.pos + Vector2(40, -45)
		main.view.cam_was = main.view.cam
		await snap(part[0])


## Side K twice and a neutral jab, then the pact into Fault Web.
func _counterplay() -> void:
	main.map = "shinjuku"
	main.second = [true, true]
	for gozo in [true, false]:
		begin("gozo" if gozo else "saku", "saku" if gozo else "gozo")
		run(140)
		var w = main.world
		var f = w.fighters[0]
		f.gain("might")
		f.meter = 100
		f.pos.x = -130 if gozo else -30
		w.fighters[1].pos.x = 20 if gozo else 24
		for i in 118:
			var keys := {}
			if gozo:
				if i in [0, 34]:
					keys = {"k": true, "x": 1}
				elif i == 79:
					keys = {"j": true}
			elif i == 0:
				keys = {"l": true, "down": true}
			elif i == 39:
				keys = {"k": true, "down": true}
			elif i >= 70 and i < 93:
				keys = {"x": -1}
			run(1, keys)
			main.view.cam = Vector2(lerpf(46, -60, smoothstep(59, 87, i)) if gozo else -25, -98)
			main.view.cam_was = main.view.cam
			main.view.zoom = 1.16 if gozo else 1.28
			main.view.zoom_was = main.view.zoom
			if OS.get_cmdline_user_args().has("frames") or i in ([32, 47, 77, 87] if gozo else [54, 78, 94]):
				await snap(("red" if gozo else "pair") + str(i))


func _gozo_melee() -> void:
	begin("gozo", "saku")
	run(140)
	var f = main.world.fighters[0]
	f.gain("might")
	f.pos.x = -30
	main.world.fighters[1].pos.x = 30
	for keys in [{"j": true}, {"k": true}, {"k": true, "down": true}, {"k": true, "x": 1}]:
		run(1, keys)
		for frame in 30:
			run(1)
			if f.flow_hit and f.freeze > 0 and f.buf.j == 0 and f.buf.k == 0:
				break
		main.view.zoom = 2.4
		main.view.zoom_was = 2.4
		main.view.cam = Vector2(0, -48)
		main.view.cam_was = main.view.cam
		await snap("gozo-" + f.move_id)


func _gozo() -> void:
	for what in ["bare", "lights", "take", "blue-charge", "blue", "blue-pull", "shift", "intercept", "palm", "red", "red-push", "merge1", "merge2", "charged", "purple", "purple-burst", "purple-burst2", "backfire", "seal1", "seal2", "realm1", "realm2", "realm3", "realm-head", "realm-body", "surge", "aura", "guard", "guard-hit", "clash", "armor"]:
		begin("gozo", "sylos")
		var w = main.world
		w.next_light = 100000
		run(140)
		var f = w.fighters[0]
		var d = w.fighters[1]
		f.pos.x = -110
		d.pos.x = 90
		if not what in ["bare", "lights", "take"]:
			for x in w.fighters:
				x.gain("might")
		match what:
			"bare": run(10)
			"lights":
				f.pos.x = -200
				w._light("might", -170.0)
				w._light("armor", 190.0)
				run(170)
			"take":
				w._light("might", -190.0)
				f.pos.x = -220
				run(170)
				run(16, {"grab": true})
			"shift":
				d.pos.x = 230
				run(42, {"k": true})
				run(14, {"k": true, "down": true})
			"intercept":
				d.pos.x = -60
				run(9, {}, {"j": true})
			"palm":
				d.pos.x = -55
				run(6, {"j": true})
			"blue-charge": run(11, {"k": true})
			"blue": run(24, {"k": true})
			"blue-pull": run(36, {"k": true})
			"red": run(24, {"k": true, "x": 1})
			"red-push":
				d.pos.x = 20
				run(36, {"k": true, "x": 1})
			"merge1": run(27, {"l": true, "l_held": true})
			"merge2": run(36, {"l": true, "l_held": true})
			"charged": run(100, {"l": true, "l_held": true})
			"purple":
				run(70, {"l": true, "l_held": true})
				run(24)
			"backfire": run(128, {"l": true, "l_held": true})
			"purple-burst", "purple-burst2":
				d.pos.x = 170
				run(70, {"l": true, "l_held": true})
				for i in 60:
					run(1)
					if w.shots.any(func(s): return s.kind == "boom"):
						break
				run(3 if what == "purple-burst" else 14)
			"seal1", "seal2", "realm1", "realm2", "realm3", "realm-head", "realm-body":
				f.meter = 100.0
				if what in ["realm-head", "realm-body"]:
					d.wounds.head = 80.0
				run({"seal1": 8, "seal2": 15, "realm1": 24, "realm2": 45, "realm3": 80, "realm-head": 36, "realm-body": 60}[what], {"l": true})
			"surge":
				f.wounds.torso = 60.0
				f.lost.arm_l = true
				run(12, {"block": true, "down": true})
			"aura":
				f.wounds.torso = 60.0
				run(12, {"block": true, "down": true})
				run(40)
			"guard": run(30, {"block": true})
			"guard-hit":
				run(12, {"block": true})
				d.pos.x = f.pos.x + 60
				run(13, {"block": true}, {"j": true})
			"clash":
				d.pos.x = 190
				run(24, {"k": true}, {"k": true})
				for i in 20:
					if w.shots.size() < 2:
						break
					run(1)
				run(3)
			"armor":
				f.gain("armor")
				d.gain("armor")
				run(10)
			_: run(30, {"k": true})
		if what != "shift" and not what.begins_with("seal") and not what.begins_with("realm"):
			main.view.zoom = 1.1
			main.view.cam = Vector2(0, -60)
		main.view.zoom_was = main.view.zoom
		main.view.cam_was = main.view.cam
		await snap("gozo-" + what)


## Gozo's eighteen blows, a picture as each third one lands, then his combos on the pause screen.
func _string() -> void:
	begin("gozo", "yunta")
	main.brains[1] = null
	var f = main.world.fighters[0]
	var d = main.world.fighters[1]
	f.gain("might")
	d.gain("might")
	run(60)
	f.pos.x = -25
	d.pos.x = 25
	var seen := 0
	for key in ["s", "w", "j", "w", "j", "s", "j", "j", "j", "d", "j", "j", "w", "j", "w", "j", "s", "d"]:
		run(1, {"j": true, "up": key == "w", "down": key == "s", "x": (1 if d.pos.x >= f.pos.x else -1) if key == "d" else 0})
		for i in 40:
			if d.strung > seen:
				break
			run(1)
		seen = d.strung
		if seen % 3 == 0:
			await snap("blow-%d" % seen)
		run(5)
	run(12)
	await snap("thrown")
	main.screen = "pause"
	await snap("pause")


## Go through both new routes with a stationary partner.
func _duo() -> void:
	for who in ["saku", "sylos"]:
		begin(who, "gozo")
		run(140)
		var w = main.world
		w.next_light = 99999
		var f = w.fighters[0]
		var d = w.fighters[1]
		f.gain("might")
		f.pos.x = -95
		d.pos.x = 70
		if who == "saku":
			d.pos.x = f.pos.x + 55
			run(36, {"k": true})
			run(44, {"k": true, "x": 1})
			await snap("seals")
			run(44, {"l": true, "l_held": true})
			await snap("charge")
			run(14, {"l_held": true})
			await snap("white-fire")
		else:
			run(16, {"k": true})
			await snap("crossbind")
			run(60)
			d.pos.x = f.pos.x + 150
			f.charges = 3
			run(4)
			await snap("marks")
			run(13, {"j": true, "down": true})
			await snap("reel")
		main.screen = "pause"
		await snap(who + "-moves")


## Taking an upgrade, and everything Saku does.
func _saku() -> void:
	main.second = [false, OS.get_cmdline_user_args().has("second")]
	for what in ["take1", "take2", "take3", "armor", "stand", "cut", "cross", "charge", "fire1", "fire2", "call", "pair", "leap", "guard", "claw", "raise", "slam", "learn", "learnt", "grasp", "hug", "halves1", "halves2", "halves3", "duel1", "duel2", "duel3", "duel4", "duel5", "glee1", "glee2", "scorn1", "scorn2", "seal", "shrine1", "shrine2", "shrine3", "three"]:
		begin("saku", "gozo")
		var w = main.world
		w.next_light = 100000
		run(140)
		var f = w.fighters[0]
		var d = w.fighters[1]
		f.pos.x = -110
		d.pos.x = 110
		var taking: bool = what.begins_with("take") or what == "armor"
		if not taking:
			f.gain("might")
			d.gain("might")
		match what:
			"take1", "take2", "take3", "armor":
				f.pos.x = -200
				w._light("armor" if what == "armor" else "might", -190.0)
				run(170)
				run(1, {"grab": true})
				run({"take1": 18, "take2": 30, "take3": 48, "armor": 34}[what])
			"stand": run(20)
			"cut", "cross":
				d.pos.x = f.pos.x + 55
				d.exhaust()
				run(13 if what == "cross" else 10, {"k": true, "x": 1 if what == "cross" else 0})
			"three":
				d.pos.x = f.pos.x + 55
				d.exhaust()
				run(12, {"k": true, "down": true})
			"charge": run(56, {"l": true, "l_held": true})
			"fire1": run(74, {"l": true, "l_held": true})
			"fire2": run(90, {"l": true, "l_held": true})
			"call": run(32, {"l": true, "down": true})
			"pair": run(62, {"l": true, "down": true})
			"leap", "guard":
				run(32, {"l": true, "down": true})
				for i in 300:
					run(1)
					if w.beasts.size() == 2 and w.beasts[0].act == "leap" and w.beasts[0].st == 5:
						break
				if what == "guard":
					d.pos.x = f.pos.x + 105
					d.face = -1
					run(8, {}, {"j": true})
			"glee1", "glee2", "scorn1", "scorn2":
				var hero = d if what.begins_with("glee") else f
				for l in ["arm_l", "leg_r"]:
					hero.lost[l] = true
				var up := {"block": true, "down": true}
				hero.gain("might")
				run(8 if what.ends_with("1") else 40, up if hero == f else {}, up if hero == d else {})
			"duel1", "duel2", "duel3", "duel4", "duel5":
				f.meter = 100.0
				d.meter = 100.0
				run(12, {"l": true})
				run({"duel1": 40, "duel2": 60, "duel3": 74, "duel4": 88, "duel5": 95}[what], {}, {"l": true})
			"halves1", "halves2", "halves3":
				d.pos.x = 40
				run(1)
				w.lose_life(d, "blast", 1)
				run({"halves1": 6, "halves2": 16, "halves3": 60}[what])
			"grasp", "hug":
				run(70, {"l": true, "down": true})
				w.beasts = [w.beasts[0]]
				w.beasts[0].cd = 0
				w.beasts[0].hug_cd = 0
				d.pos.x = w.beasts[0].pos.x + 46
				run(14 if what == "grasp" else 50)
			"claw", "raise", "slam", "learn", "learnt":
				run(70, {"l": true, "down": true})
				var pair: Array = w.beasts.duplicate()
				w.beasts = [pair[0 if what == "claw" else 1]]
				w.beasts[0].cd = 0 if what in ["claw", "raise", "slam"] else 9999
				w.beasts[0].hp = 40.0
				d.pos.x = w.beasts[0].pos.x + 50
				if what.begins_with("learn"):
					for i in 3 if what == "learn" else 7:
						d.face = -1
						d.set_state("free")
						d.pos.x = w.beasts[0].pos.x + 50
						run(12 if i == (2 if what == "learn" else 6) else 40, {}, {"j": true})
				else:
					run({"claw": 13, "raise": 20, "slam": 28}[what])
			_:
				f.meter = 100.0
				run({"seal": 15, "shrine1": 24, "shrine2": 48, "shrine3": 90}[what], {"l": true})
		if not what in ["seal", "shrine1", "shrine2", "shrine3"] and not what.begins_with("duel"):
			main.view.zoom = 1.3
			main.view.cam = Vector2(-160 if taking else 0, -60)
		main.view.cam_was = main.view.cam
		main.view.zoom_was = main.view.zoom
		await snap("saku-" + what)


## The menu with its groups, then a theft: before it, with the copies in hand, and one of them let go.
func _theft() -> void:
	main.picks = ["sylos", "gozo", "", ""]
	await snap("groups")
	begin("sylos", "gozo")
	run(140)
	var f = main.world.fighters[0]
	for x in main.world.fighters:
		x.gain("might")
	main.world.fighters[1].focus = 0
	main.screen = "pause"
	await snap("moves-before")
	main.screen = "fight"
	f.pos.x = -90.0
	main.world.fighters[1].pos.x = 90.0
	f.face = 1
	f.meter = 60.0
	run(1, {"l": true})
	run(14)
	await snap("chain")
	run(30)
	await snap("copies")
	main.screen = "pause"
	await snap("moves-after")
	main.screen = "fight"
	run(1, {"l": true, "x": 1})
	run(18)
	await snap("let-go")
	run(40)
	await snap("spent")


## Sylos, the flight poses, the pair with their own lives, and practice.
func _sylos() -> void:
	main.picks = ["sylos", "saku"]
	main.row = 0
	await snap("select")
	var list := [["idle", {}, 5, 170.0], ["whirl", {"j": true}, 7, 90.0], ["whirl2", {"j": true}, 11, 90.0], ["x1", {"k": true}, 13, 150.0], ["x2", {"k": true}, 30, 150.0], ["x3", {"k": true}, 42, 150.0],
		["dive", {"k": true, "x": 1}, 12, 230.0], ["diveHit", {"k": true, "x": 1}, 26, 230.0], ["slip", {"k": true, "up": true, "x": 1}, 7, 330.0], ["abduct", {"k": true, "up": true}, 18, 260.0], ["zip", {"k": true, "up": true}, 27, 260.0], ["zipHit", {"k": true, "up": true}, 38, 260.0],
		["hijack", {"l": true}, 21, 230.0], ["took", {"l": true}, 44, 230.0], ["copy", {"l": true, "l_held": true}, 60, 190.0], ["floor", {"k": true, "down": true}, 21, 110.0]]
	for i in [4, 12, 18, 24, 30, 38]:
		list.append(["fly%02d" % i, {"jump": true, "x": 1}, i, 420.0])
	for i in [3, 7, 11, 15, 19]:
		list.append(["flip%02d" % i, {"jump": true, "x": 1}, i, 420.0])
	for i in [3, 9, 15]:
		list.append(["flung%02d" % i, {}, i, 60.0])
	for part in list:
		begin("sylos", "saku")
		run(140)
		var w = main.world
		var f = w.fighters[0]
		for x in w.fighters:
			x.gain("might")
		w.next_light = 99999
		f.pos.x = -part[3] / 2
		w.fighters[1].pos.x = part[3] / 2
		if part[0].begins_with("whirl"):
			f.charges = 3
		if part[0] in ["abduct", "zip", "zipHit"]:
			f.again = 99
		if part[0] == "copy":
			f.steal(w.fighters[1], 600, w)
			run(60)
		if part[0] in ["hijack", "took"]:
			f.meter = 100.0
		if part[0] == "mend":
			f.wounds.torso = 80.0
		if part[0].begins_with("flip"):
			run(16, {"jump": true, "x": 1})
		if part[0].begins_with("flung"):
			w.fighters[1].take_hit(w.t.classes.warrior.moves.j3, "j3", 1, 1.3, w)
		run(part[2], part[1])
		var on = w.fighters[1 if part[0].begins_with("flung") else 0]
		main.view.zoom = 1.3
		main.view.zoom_was = 1.3
		main.view.cam = on.pos + Vector2(0 if part[0].begins_with("fl") else 60, -50)
		main.view.cam_was = main.view.cam
		await snap(part[0])
	begin("saku", "sylos")
	run(140)
	for x in main.world.fighters:
		x.gain("might")
	run(70, {"l": true, "down": true})
	main.world.beasts[1].hp *= 0.5
	main.world.fighters[1].pos.x = main.world.beasts[1].pos.x + 58
	main.world.beasts[1].cd = 0
	run(27)
	await snap("slam")
	main.level = "practice"
	begin("sylos", "saku")
	main.brains[0] = null
	run(200)
	main.world.fighters[1].pos.x = -50
	run(14, {"j": true})
	main._drill_step()
	await snap("practice")
	main.screen = "pause"
	await snap("pause")
	main.level = "normal"


## A light taken on the run and in the air, frame by frame.
func _take() -> void:
	for how in ["run", "air", "high"]:
		for i in [2, 5, 8, 11, 16, 26]:
			begin("sylos", "saku")
			run(140)
			var w = main.world
			w.next_light = 100000
			w.fighters[0].pos.x = -200.0
			if how == "run":
				run(20, {"x": 1})
			else:
				run(16 if how == "air" else 10, {"jump": true, "x": 1})
			var f = w.fighters[0]
			w.lights = [{"n": 9, "what": "might" if how != "high" else "armor", "pos": f.pos + (Vector2(55, 0) if how == "run" else Vector2(50, -20) if how == "air" else Vector2(30, -90)), "age": 0, "still": true}]
			run(i, {"grab": true, "x": 1})
			main.view.zoom = 1.3
			main.view.zoom_was = 1.3
			main.view.cam = f.pos + Vector2(20, -60)
			main.view.cam_was = main.view.cam
			await snap("%s%02d" % [how, i])


func _menus() -> void:
	begin("gozo", "gozo")
	run(150)
	main.world.fighters[0].gain("might")
	main.screen = "pause"
	await snap("pause")
	begin("saku", "gozo", true)
	for i in 24000:
		if main.screen == "result":
			break
		main._physics_process(0.016)
	await snap("result")


func _play() -> void:
	begin("saku", "sylos", true)
	for i in 12:
		run(110)
		await snap("play")


## One picture for each body state, zoomed in.
func _states() -> void:
	var list := ["idle", "run", "turn1", "turn2", "turn3", "jump", "fall", "arm-broken", "leg-broken-run", "arm-lost", "arms-lost", "leg-lost", "crawl", "dash", "stumble", "lift", "hurl", "limb-held", "ledge", "reach", "grip", "heave", "limb-throw", "mend", "mend-late", "blast1", "blast2", "cleave1", "cleave2"]
	for who in ["gozo", "saku", "tojill", "yunta", "sylos", "jino"]:
		for what in list:
			begin(who, "gozo")
			run(70)
			var w = main.world
			var f = w.fighters[0]
			var d = w.fighters[1]
			f.pos.x = -40
			d.pos.x = 90
			var p := {}
			var n := 12
			f.t.global.stray = 0.0
			match what:
				"run": p = {"x": 1}
				"turn1", "turn2", "turn3":
					run(20, {"x": 1})
					main.view.still = false
					p = {"x": -1}
					n = 2 + 3 * int(what[-1])
				"jump":
					p = {"jump": true}
				"fall":
					p = {"jump": true}
					n = 44
				"arm-broken": f.wounds.arm_r = 80.0
				"leg-broken-run":
					f.wounds.leg_r = 80.0
					p = {"x": 1}
				"arm-lost", "arms-lost", "limb-held":
					f.lost.arm_r = true
					w.shed(f, "arm_r", -1)
					if what == "arms-lost":
						f.lost.arm_l = true
						w.shed(f, "arm_l", 1)
					run(80)
					if what == "limb-held":
						f.pos.x = w.items[0].pos.x
						p = {"grab": true}
						n = 40
				"leg-lost":
					f.lost.leg_r = true
					w.shed(f, "leg_r", -1)
					run(80)
				"crawl":
					f.wounds.leg_l = 80.0
					f.wounds.leg_r = 80.0
					p = {"x": 1}
				"dash": p = {"dash": true, "x": 1}
				"stumble":
					f.wounds.leg_l = 80.0
					f._stumble(1, w)
				"lift", "hurl":
					d.pos.x = f.pos.x + 40
					d.wounds.leg_l = 80.0
					d.wounds.leg_r = 80.0
					run(34, {"grab": true})
					if what == "hurl":
						p = {"grab": true, "x": 1}
				"reach", "grip", "heave":
					d.pos.x = f.pos.x + 40
					d.wounds.leg_l = 80.0
					d.wounds.leg_r = 80.0
					p = {"grab": true}
					n = {"reach": 10, "grip": 17, "heave": 23}[what]
				"limb-throw":
					w.shed(d, "arm_r", -1)
					run(90)
					f.pos.x = w.items[0].pos.x - 40
					run(40, {"grab": true})
					p = {"grab": true, "x": 1}
					n = 12
				"mend", "mend-late":
					f.wounds.arm_l = 80.0
					f.wounds.torso = 60.0
					f.lost.arm_r = who == "sylos"
					p = {"block": true, "down": true}
					n = 60 if what == "mend" else 100
				"blast1", "blast2", "cleave1", "cleave2":
					f.wounds.torso = 99.9
					var m: Dictionary = (w.fighters[1].cfg.moves.k if what.begins_with("blast") else w.t.classes.warrior.moves.j1.merged({"cls": "warrior"}))
					f.take_hit(m, "k", -1, 1.0, w)
					n = 7 if what.ends_with("1") else 60
				"ledge":
					f.pos = Vector2(-w.t.stage.half_width - 14, 30)
					f.grounded = false
					n = 20
			if what.begins_with("turn"):
				for i in n:
					run(1, p)
					main.view.rigs[0].follow(f, main.view.clock, 1.0 / 60.0, 0.0, 0.0)
				main.view.set_process(false)
			else:
				run(n, p)
			main.view.zoom = 1.5
			main.view.zoom_was = 1.5
			main.view.cam = f.pos + Vector2(0, -40)
			main.view.cam_was = main.view.cam
			await snap("%s-%s" % [who, what])
			main.view.set_process(true)


## Gozo's moves in turn, with a caption, for a video.
func _demo() -> void:
	var note := Label.new()
	var font: FontFile = load("res://assets/Lato-Black.ttf")
	note.add_theme_font_override("font", font)
	note.add_theme_font_size_override("font_size", 34)
	note.add_theme_color_override("font_outline_color", Color("20141c"))
	note.add_theme_constant_override("outline_size", 12)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(0, 596)
	note.size = Vector2(1280, 50)
	var top := CanvasLayer.new()
	top.layer = 50
	top.add_child(note)
	root.add_child(top)
	# [caption, gap, frames, [[at frame, input], ...], what to prepare]
	main.sound.loudness(0.8)  # whatever the player chose for himself
	var blue := {"k": true}
	var red := {"k": true, "x": 1}
	var fused := {"l": true, "l_held": true}
	var sky := {"l": true}
	var call_pair := {"l": true, "down": true}
	var ground_chain := {"k": true, "down": true}
	var saku := [
		["Nhặt ánh sáng nâng cấp: hiệu ứng mới", 500.0, 130, [[20, {"grab": true}]], "light"],
		["Nhặt nâng cấp phòng thủ", 500.0, 120, [[20, {"grab": true}]], "shield"],
		["K: thúc chỏ tích ấn Split", 55.0, 90, [[15, blue]], "one"],
		["S+K: giăng lưới sát chân", 55.0, 90, [[15, ground_chain]], ""],
		["A/D+K: chém chéo, cắt tay đã gãy", 55.0, 100, [[15, red]], "one"],
		["Giữ L đủ lâu: lửa hình nón", 230.0, 160, [[15, fused]], "let go"],
		["S+L: gọi chó săn và vệ binh", 420.0, 330, [[15, call_pair]], "shoots"],
		["J+K khi đủ nộ: ngàn nhát chém", 320.0, 260, [[25, sky]], "limb"],
		["Gozo: cầu xanh bay xa như cầu đỏ", 520.0, 120, [[20, blue]], "gozo"],
		["Gozo: cầu tím bay nhanh hơn", 460.0, 170, [[20, fused]], "gozo let go"]]
	var gozo := [
		["K: cầu xanh hút mạnh và nhanh", 460.0, 150, [[20, blue]], ""],
		["A/D+K: cầu đỏ đẩy đối thủ tới điểm cuối", 150.0, 150, [[20, red]], ""],
		["Giữ L rồi thả: cầu tím nhỏ, chạm là nổ to", 420.0, 190, [[20, fused]], "let go"],
		["Không trúng ai thì nổ ở điểm cuối", 1000.0, 200, [[20, fused]], "let go"],
		["Đứng quá gần: Gozo cũng dính nổ", 130.0, 170, [[20, fused]], "let go"],
		["Đòn trúng mặt giờ làm đầu bị thương", 58.0, 110, [[10, {"jump": true}], [47, {"j": true}]], "face"],
		["J+K khi đủ nộ: đánh thẳng vào đầu", 320.0, 260, [[25, sky]], ""],
		["Mục tiêu đã yếu: đầu nổ ngay, mất mạng", 320.0, 270, [[25, sky]], "weak"]]
	var walk := range(20, 95).map(func(i): return [i, {"x": 1, "jump": i in [20, 44]}])
	var sylos := [
		["Sylos  J J J: quất xích", 90.0, 110, [[15, {"j": true}], [30, {"j": true}], [46, {"j": true}]], "sylos"],
		["Nội tại: sau mỗi chiêu, J vung xích quanh người", 80.0, 130, [[15, ground_chain], [62, {"j": true}], [82, {"j": true}]], "sylos"],
		["K: hai xích chéo chữ X, làm chậm rồi nổ", 120.0, 110, [[15, blue]], "sylos"],
		["A/D+K: Đồ Vương, lao tới và hồi máu", 230.0, 100, [[15, red]], "sylos hurt"],
		["W+K: Trốn. W+K lần nữa: Bắt", 420.0, 130, [[15, {"k": true, "up": true, "x": 1}], [50, {"k": true, "up": true}]], "sylos"],
		["J+K khi đủ nộ: cướp chiêu cuối của Gozo", 230.0, 110, [[20, sky]], "sylos vsgozo"],
		["Bấm L lần nữa: tung chiêu vừa cướp", 230.0, 300, [[15, fused]], "sylos vsgozo copy let go"],
		["Cướp chiêu cuối của Sukana rồi tung lại", 160.0, 260, [[15, sky], [100, fused]], "sylos shrine again"],
		["S+K: xích đất, ghim chân hai bên", 110.0, 110, [[15, ground_chain]], "sylos"],
		["Sukana: quái vật có máu, vệ binh ghim chân địch", 150.0, 230, [[15, call_pair]], "saku near"],
		["Quái vật bị đánh chết", 260.0, 380, [[15, call_pair]], "saku beaten"],
		["Gozo: K đang hồi, giữ L vẫn ra cầu tím", 460.0, 150, [[10, blue], [60, fused]], "gozo again"],
		["J cũng nhặt được nâng cấp", 500.0, 80, [[20, {"j": true}]], "light"],
		["Hoạt ảnh bay và nhào lộn", 900.0, 130, walk, "sylos"]]
	var mend := {"block": true, "down": true}
	var pact := [
		["Sukana J+K: thế tay mới, vòng tròn mở ngay", 300.0, 170, [[20, sky]], "saku"],
		["Gozo J+K: vòng tròn mở ngay", 300.0, 170, [[20, sky]], "gozo"],
		["Cả hai cùng J+K: hai vòng ép nhau rồi vỡ", 300.0, 170, [[20, sky]], "saku vsgozo duel"],
		["Arito ôm chặt đối thủ", 180.0, 230, [[15, call_pair]], "saku hug"],
		["Gozo S+L: tay chân đứt mọc lại ngay, đầu trả giá", 420.0, 110, [[50, mend]], "gozo torn"],
		["Sukana S+H: cũng mọc lại, nhưng chỉ còn 25% máu", 420.0, 110, [[50, mend]], "saku torn"],
		["Thân Gozo bị phá hủy: chia đôi, không nổ", 300.0, 150, [[1, {}]], "gozo ends"]]
	var twenty := [
		["Sukana giữ L: một phát lửa, sát thương lớn", 250.0, 190, [[15, fused]], "saku hold on"],
		["Maho tự đi săn", 420.0, 200, [[15, call_pair]], "saku"],
		["Maho chết: vòng tròn bay về Sukana", 330.0, 330, [[15, call_pair]], "saku crown"],
		["Sylos trên không: hướng + K quăng xích", 230.0, 110, [[12, {"k": true, "x": 1, "down": true}]], "sylos sky"],
		["Quăng chéo lên", 230.0, 110, [[12, {"k": true, "x": 1, "up": true}]], "sylos sky high"],
		["Đối thủ né kịp: trượt", 230.0, 80, [[12, {"k": true, "x": 1, "down": true}]], "sylos sky dodge"],
		["L cướp chiêu, cũng chọn hướng", 230.0, 100, [[12, {"l": true, "x": 1, "down": true}]], "sylos sky super vsgozo"]]
	var old: bool = OS.get_cmdline_user_args().has("gozo")
	var new: bool = OS.get_cmdline_user_args().has("sylos")
	for part in (twenty if OS.get_cmdline_user_args().has("twenty") else pact if OS.get_cmdline_user_args().has("pact") else gozo if old else sylos if new else saku):
		var hero: String = "gozo" if old else part[4].get_slice(" ", 0) if part[4].get_slice(" ", 0) in ["gozo", "sylos"] else "saku"
		begin(hero, "gozo" if part[4] == "shoots" or part[4].contains("vsgozo") else "saku" if hero == "sylos" else "sylos")
		note.text = part[0]
		for c in part[0]:
			if not font.has_char(c.unicode_at(0)):
				print("no letter ", c)
		var w = main.world
		w.next_light = 100000
		for i in 140:
			run(1)
		for x in w.fighters:
			if not part[4] in ["light", "shield"]:
				x.gain("might")
				if part[4] != "one":
					x.gain("might")
		w.fighters[0].pos.x = -part[1] / 2
		w.fighters[1].pos.x = part[1] / 2
		if part[4] == "weak":
			w.fighters[1].wounds.head = 62.0
		w.t.global.stray = 0.0
		if part[4] == "face":
			w.fighters[1].wounds.head = 30.0
		if part[4] in ["light", "shield"]:
			w._light("might" if part[4] == "light" else "armor", w.fighters[0].pos.x + 10.0)
			for i in 120:
				run(1)
		if part[4] == "limb":
			w.fighters[1].wounds.arm_l = 75.0
		if part[3][0][1] == sky:
			w.fighters[0].meter = 100.0
			if part[4].contains("duel"):
				w.fighters[1].meter = 100.0
		for i in 60:
			run(1)
		if part[4].contains("copy"):
			w.fighters[0].steal(w.fighters[1], 900, w)
		if part[4].contains("hurt"):
			for l in w.fighters[0].LIMBS:
				w.fighters[0].wounds[l] = 60.0
		if part[4].contains("torn"):
			w.fighters[0].lost.arm_l = true
			w.fighters[0].lost.leg_r = true
		if part[4].contains("sky"):
			w.fighters[0].pos = Vector2(-100, -235 if not part[4].contains("high") else -40)
			w.fighters[1].pos = Vector2(80, -20 if not part[4].contains("high") else -210)
			for f in w.fighters:
				f.grounded = false
				f.vel = Vector2(0, -5)
			w.fighters[0].again = 0 if part[4].contains("super") else 150
			w.fighters[0].meter = 100.0 if part[4].contains("super") else 0.0
		if part[4].contains("hug"):
			w.next_light = 100000
		for i in part[2]:
			var p := {}
			if part[4] == "gozo ends" and i == 50:
				w.lose_life(w.fighters[0], "blast", 1)
			if part[4] == "saku hug" and i in [50, 51]:  # face to face, or it would leap
				w.beasts[0].hug_cd = 0
				w.beasts[0].cd = 0
				w.beasts[0].act = "run"
				w.fighters[1].pos.x = w.beasts[0].pos.x + 45.0
			if part[4] == "saku near" and i > 60 or part[4] == "saku beaten" and i > 50:  # the rival walks up to the guard
				for b in w.beasts:
					if b.kind == "maho" and w.fighters[1].state == "free" and absf(w.fighters[1].pos.x - b.pos.x) > 58.0:
						w.fighters[1].pos.x = move_toward(w.fighters[1].pos.x, b.pos.x + 55.0, 4.0)
			if part[4] == "gozo again" and i > 60 and i < 112:
				p = {"l_held": true}
			if part[4] == "sylos shrine again" and i > 100 and i < 125:
				p = {"l_held": true}
			for at in part[3]:
				if i == at[0]:
					p = at[1]
			if part[4] == "sylos sky dodge" and i == 22:
				w.fighters[1].vel = Vector2(9, -9)
			if part[4] == "saku crown" and i == 120:
				w._hurt_beast(w.beasts[1], 999.0, 1)
				w.beasts.clear()
			if part[4] == "saku crown" and i > 210 and i % 14 == 0:
				w.fighters[0].take_hit(w.fighters[1].cfg.moves.j1, "k", -1, 1.0, w)
			if part[4].ends_with("hold on") and i > part[3][0][0]:
				p = {"l_held": true}
			if part[4].ends_with("let go") and i > part[3][0][0] and i < 85:
				p = {"l_held": true}
			run(1, p, sky if part[4].contains("duel") and i in range(32, 36) else blue if part[4] == "shoots" and i in [80, 200] else {"j": true, "x": -1} if part[4] == "saku beaten" and i > 70 and i % 14 == 0 else {})
			await process_frame
		if part[4] == "saku beaten":
			print("beasts left: ", w.beasts.map(func(b): return [b.kind, b.hp]))
		if part[4] == "face":
			print("face: ", w.fighters[1].wounds)


## A real fight between two rivals, with its sound, for a video.
func _reel() -> void:
	for i in 80:
		await physics_frame
	main.second = [false, true]
	begin("saku", "gozo", true)
	var w = main.world
	for f in w.fighters:
		f.gain("might")
	w._light("armor", -60.0)
	main.view.still = false
	main.brains[1] = Cpu.new(1, main.tuning.cpu.hard, 9)
	main.set_physics_process(true)
	var duel := -1
	for i in 1700:
		main.screen = "fight"
		# the rivals fight for themselves; these only see to it that everything worth filming comes up
		if i in [240, 1000]:
			w.fighters[1].lost.arm_l = true
			w.fighters[1].wounds.head = minf(w.fighters[1].wounds.head, 40.0)
		if i in [420, 1130]:
			w.fighters[0].lost.arm_l = true
			w.fighters[0].wounds.head = minf(w.fighters[0].wounds.head, 40.0)
		var apart: float = absf(w.fighters[0].pos.x - w.fighters[1].pos.x)
		if duel < 0 and i > 560 and apart > 150.0 and apart < 420.0 and w.fighters.all(func(f): return f.grounded and f.state == "free"):
			duel = i
		if duel > 0 and i - duel in [0, 7]:  # both supers, one just ahead of the other
			var f = w.fighters[0 if i == duel else 1]
			f.meter = 100.0
			f.lost.arm_l = false
			f.lost.arm_r = false
			f.set_state("free")
			f.start("super", Cpu.blank(), w)
			print("super ", f.id, " at ", i, " ", f.state)
		if i == 830:
			w.fighters[0].cool["kd"] = 0
		if i == 1380:
			w.fighters[1].wounds.torso = maxf(97.0, w.fighters[1].wounds.torso)
		if i == 1560 and w.fighters[1].lives == 3:
			w.lose_life(w.fighters[1], "blast", 1)
		await physics_frame
	print(main.sound.played)


## Real speed on this machine: 6 seconds of CPU against CPU.
func _fps() -> void:
	begin("gozo", "gozo", true)
	for f in main.world.fighters:
		f.gain("might")
	main.view.still = false
	main.set_physics_process(true)
	if OS.get_cmdline_user_args().has("sky"):  # the dearest picture: the hollow sky, open all the time
		main.set_physics_process(false)
		for i in 2:  # two at once is the dearest there is
			main.view.spaces[i].merge({"t": 60, "left": 1.0, "pos": Vector2(i * 300 - 150, -56), "radius": 320.0, "grow": 24, "style": ["sky", "shrine"][i]}, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var worst := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	var frames := 0
	while Time.get_ticks_usec() - start < 6000000:
		await process_frame
		var now := Time.get_ticks_usec()
		if frames > 30:
			worst = maxf(worst, (now - last) / 1000.0)
		last = now
		frames += 1
	print("frames per second without vsync: %d, slowest frame %.1f ms" % [frames / 6, worst])


## Every move of Sun Jino, one picture or a few along the way.
func _jino() -> void:
	var up := {"k": true, "up": true}
	var call_one := {"l": true, "down": true}
	# [name, gap, [frames to look at], input, what to prepare]
	for part in [["j3", 60.0, [30], {"j": true}, "combo"], ["thrust", 130.0, [12], {"j": true, "x": 1}, ""], ["rise", 40.0, [9], {"j": true, "up": true}, ""], ["sever", 90.0, [10], {"j": true, "down": true}, ""],
			["air", 60.0, [8], {"j": true}, "sky"], ["dive", 70.0, [16, 26], {"j": true, "down": true}, "sky"], ["assault", 180.0, [13, 19, 25], {"k": true}, ""], ["dance", 200.0, [30, 58, 80, 116], {"l": true, "l_held": true}, "hold"],
			["step", 400.0, [14], {"k": true, "x": 1}, ""], ["swap", 500.0, [14], {"k": true, "x": 1}, "soldier"], ["pull", 260.0, [14], up, ""], ["push", 70.0, [13], up, "sky"], ["limb", 420.0, [16], up, "limb"],
			["call", 500.0, [32], call_one, "echo"], ["army", 260.0, [70, 130, 190, 250], {}, "army"], ["veil", 500.0, [6, 22], {"dash": true, "x": 1}, ""], ["regrow", 260.0, [70], {"block": true, "down": true}, "torn"],
			["night", 420.0, [30, 75, 215, 385, 640, 676, 690], {"l": true}, "night"]]:
		begin("jino", "saku")
		run(140)
		var w = main.world
		w.next_light = 100000
		var f = w.fighters[0]
		for x in w.fighters:
			x.gain("might")
		run(70)
		f.pos.x = -part[1] / 2
		w.fighters[1].pos.x = part[1] / 2
		f.umbra = 100.0
		f.meter = 100.0
		main.view.fx.clear()
		match part[4]:
			"sky":
				f.pos.y = -150.0
				f.grounded = false
			"soldier": w.Army.raise(w, f, "iris", Vector2(120, -2), false)
			"limb":
				w.fighters[1].lost.arm_l = true
				w.shed(w.fighters[1], "arm_l", -1)
				w.items[0].pos = f.pos + Vector2(150, -8)
			"echo": w.echo(f.pos + Vector2(110, 0))
			"army":
				for k in ["iris", "ant", "lion"]:
					w.Army.raise(w, f, k, f.pos + Vector2(w.beasts.size() * 60.0, -2), false)
			"torn":
				f.lost.arm_l = true
				f.lost.leg_r = true
		for i in 700:
			main.view.zoom = lerpf(main.view.zoom, 0.9 if part[4] == "night" else 1.5, 0.3)
			var p: Dictionary = part[3] if i == 0 else {"l_held": true} if part[4] == "hold" and i < 42 else {"j": i % 6 == 0} if part[4] == "combo" else {"block": true, "down": true} if part[4] == "torn" else {}
			run(1, p)
			if i in part[2]:
				main.view.zoom = 1.8
				main.view.zoom_was = 1.8
				await snap("%s-%d" % [part[0], i])
			if i >= part[2][-1]:
				break


func _pact_moves() -> void:
	main.picks = ["saku", "gozo"]
	await snap("roster")
	for entry in [["scarlet-cross", 25, {"l":true, "x":1}], ["split", 49, {"l":true, "x":1}], ["web", 24, {"k":true,"down":true}], ["pact",65, {"l":true,"down":true}], ["night",110,{"l":true}]]:
		var who: String = "jino" if entry[0] == "night" else "saku"
		begin(who, "gozo")
		run(140)
		var w = main.world
		w.next_light = 99999
		var f = w.fighters[0]
		f.pos.x = -80
		f.gain("might")
		f.meter = 50 if entry[0] == "scarlet-cross" else 100
		w.fighters[1].pos.x = 270 if entry[0] == "scarlet-cross" else 80
		run(entry[1], entry[2])
		await snap(entry[0])
		if entry[0] == "pact":
			main.screen = "pause"
			await snap("commands")


## Every blow of Tojill's at the frame it is out.
func _tojill() -> void:
	main.picks = ["tojill", "gozo"]
	await snap("select")
	var side := {"k": true, "x": 1}
	for part in [["idle", 90.0, [5], {}], ["run", 500.0, [22, 27], {"x": 1}], ["j1", 60.0, [5], {"j": true}], ["j2", 60.0, [19], {"j": true}], ["j3", 60.0, [36], {"j": true}], ["jf", 110.0, [12], {"j": true, "x": 1}], ["ju", 50.0, [9], {"j": true, "up": true}],
			["jd", 80.0, [10], {"j": true, "down": true}], ["ja", 60.0, [9], {"j": true}], ["jad", 30.0, [11, 18], {"j": true, "down": true}], ["k", 80.0, [13], {"k": true}], ["kf", 170.0, [13, 24], side], ["ku", 50.0, [13], {"k": true, "up": true}],
			["kd", 190.0, [17, 24, 36], {"k": true, "down": true}], ["kp", 110.0, [28, 34], {"l": true, "l_held": true}], ["super", 170.0, [20, 34, 48, 62, 76, 84, 90, 96, 100, 108, 116, 124], {"l": true}], ["torn", 110.0, [5], {}]]:
		begin("tojill", "gozo")
		run(140)
		var w = main.world
		w.next_light = 100000
		var f = w.fighters[0]
		var d = w.fighters[1]
		for x in w.fighters:
			x.gain("might")
		d.focus = 0.0
		d.focus_delay = 9999
		f.pos.x = -part[1] / 2.0
		d.pos.x = part[1] / 2.0
		if part[0] in ["ja", "jad"]:
			f.pos.y = -60.0 if part[0] == "ja" else -130.0
			f.grounded = false
		if part[0] == "torn":
			w.lose_life(f, "cleave", 1)
		if part[0] == "super":
			f.meter = 100.0
		run(2)
		for i in range(1, part[2][-1] + 1):
			var again: bool = part[0] in ["j2", "j3"] and i in [10, 24]
			run(1, part[3] if i == 1 or again or not part[3].has("l_held") and part[3].has("x") and part[0] == "run" else {"l_held": true} if part[0] == "kp" and i < 30 else {})
			main.view.cam = (f.pos if part[0] == "run" else (f.pos + d.pos) / 2.0) + Vector2(0, -50)
			main.view.cam_was = main.view.cam
			if i in part[2]:
				main.view.zoom = 1.8
				main.view.zoom_was = 1.8
				await snap("%s-%d" % [part[0], i])


## How each of them falls: the head gone, cut in two, blown apart.
func _dead() -> void:
	for who in ["gozo", "tojill", "yunta", "saku", "sylos", "jino"]:
		for how in ["head", "cleave", "blast"]:
			begin("saku" if who == "gozo" else "gozo", who)
			run(140)
			var w = main.world
			w.next_light = 100000
			var d = w.fighters[1]
			d.gain("might")
			w.fighters[0].pos.x = -300.0
			d.pos.x = 0.0
			d.face = -1
			main.screen = "fight"
			await process_frame
			d.lost.head = how == "head"
			w.lose_life(d, how, 1)
			await process_frame
			var was := 0
			for i in [5, 14, 24, 34, 50, 90]:
				run(i - was)
				was = i
				main.view.cam = Vector2(20, -40)
				main.view.zoom = 1.6
				main.view.remember()
				await snap("%s-%s-%d" % [who, how, i])


## Pieces are picked up, carried left and right, and thrown at a rival. Record it with --write-movie.
func _carry() -> void:
	for c in [["tojill", "gozo", "body"], ["gozo", "tojill", "arm_r"], ["tojill", "yunta", "top"], ["saku", "sylos", "body"], ["yunta", "saku", "leg_l"], ["jino", "gozo", "head"]].slice(int(OS.get_cmdline_user_args()[2])).slice(0, 1 if OS.get_cmdline_user_args().size() < 4 else 6):
		begin(c[0], c[1])
		main.view.still = false
		run(140)
		var w = main.world
		w.next_light = 100000
		var f = w.fighters[0]
		var d = w.fighters[1]
		f.pos.x = -60.0
		d.pos.x = 0.0
		await process_frame
		w.shed(d, c[2], 1, Vector2(1.0, -4.0))
		await process_frame
		d.pos.x = 330.0
		print(c, " at ", Engine.get_process_frames())
		for i in 250:
			var p := {}
			if i == 60:
				f.pos.x = w.items[0].pos.x - 34.0 if not w.items.is_empty() else f.pos.x
				p = {"grab": true}
			elif i >= 90 and i < 108:
				p = {"x": -1}
			elif i >= 114 and i < 132:
				p = {"x": 1}
			elif i == 160:
				p = {"grab": true, "x": 1}
			run(1, p)
			d.lives = 3
			main.view.cam = Vector2(110, -50)
			main.view.zoom = 1.7
			main.view.remember()
			await process_frame


## Tojill in every state and blow, facing both ways: is the sword ever held backwards?
func _grip() -> void:
	const FREE := ["rise", "top", "drop", "run", "brake", "idle", "crouch"]
	for part in FREE + ["block", "squat", "dash", "roll", "stumble", "daze", "ledge", "climb", "hitstun", "j2", "jf", "jd", "ja", "k", "kf", "ku", "super"]:
		for face in [1, -1]:
			begin("tojill", "gozo")
			run(140)
			var w = main.world
			var f = w.fighters[0]
			w.fighters[1].pos.x = 900.0
			f.gain("might")
			f.pos.x = 0.0
			f.face = face
			if part in ["rise", "top", "drop", "ja"]:
				f.grounded = false
				f.vel.y = {"rise": -8.0, "drop": 8.0}.get(part, 0.0)
			if part in ["run", "brake"]:
				f.vel.x = face * (5.0 if part == "run" else -5.0)
			f.crouch = part == "crouch"
			if f.me.own.has(part):
				f.meter = 100.0
				f.start(part, Cpu.blank(), w)
				f.st = int(f.move.windup) + 1
			elif not part in FREE:
				f.set_state(part)
			main.view.cam = f.pos + Vector2(0, -50)
			main.view.zoom = 2.4
			main.screen = "fight"
			main.view.remember()
			await snap("%s%s" % [part, "" if face > 0 else "-left"])
			var rig = main.view.rigs[0]
			var bend: float = absf(wrapf(rig.now.wp - rig.now.fr, -180.0, 180.0))
			if bend > 76.0 and rig.wield != "none":
				print("BACKWARDS ", part, " ", roundi(bend))


## Yunta's blows, the Phantom, the beam, and the wall round each space from both sides.
func _yunta() -> void:
	main.picks = ["yunta", "gozo"]
	await snap("select")
	for part in [["idle", 90.0, [5], {}], ["j1", 60.0, [5], {"j": true}], ["j2", 60.0, [19], {"j": true}], ["j3", 60.0, [36], {"j": true}], ["call", 150.0, [30], {"l": true, "down": true}], ["follow", 60.0, [18], {"j": true}], ["beam", 260.0, [32, 46, 60], {}], ["rake", 290.0, [10, 20, 30], {"l": true, "x": -1}], ["bite", 90.0, [11, 24, 38, 45, 62], {"l": true, "x": 1}], ["copy", 160.0, [16], {"k": true}], ["claw", 170.0, [22, 30], {}],
			["kf", 110.0, [14, 48], {"k": true, "x": 1}], ["ku", 50.0, [14], {"k": true, "up": true}], ["kd", 105.0, [13, 24], {"k": true, "down": true}], ["super", 220.0, [14, 34, 60, 130], {"l": true}], ["sword", 120.0, [14, 24], {}]]:
		begin("yunta", "saku")
		run(140)
		var w = main.world
		w.next_light = 100000
		var f = w.fighters[0]
		var d = w.fighters[1]
		for x in w.fighters:
			x.gain("might")
		f.pos.x = -part[1] / 2.0
		d.pos.x = part[1] / 2.0
		f.meter = 100.0
		if part[0] in ["follow", "beam", "claw", "rake", "bite", "copy"]:
			w.call_phantom(f)
			run(24)
			f.phantom.cd = 0 if part[0] == "claw" else 999
		if part[0] == "copy":
			f.borrow(d, 900, w)
		run(2)
		if part[0] == "beam":
			f.start("kp", Cpu.blank(), w)
		elif part[0] == "sword":
			f.cfg.moves.blade = d.sword_moves()[1]
			f.start("blade", Cpu.blank(), w)
		for i in range(1, part[2][-1] + 1):
			run(1, part[3] if i == 1 or part[0] in ["j2", "j3"] and i in [10, 24] else {})
			if i in part[2]:
				if part[0] != "super":
					main.view.cam = (f.pos + d.pos) / 2.0 + Vector2(0, -50)
					main.view.cam_was = main.view.cam
					main.view.zoom = 1.6
					main.view.zoom_was = 1.6
				await snap("%s-%d" % [part[0], i])
	for part in [["gozo", 700.0, "outside"], ["saku", 200.0, "inside"], ["yunta", 700.0, "tojill"]]:
		begin(part[0], "tojill" if part[2] == "tojill" else "yunta")
		run(140)
		var w = main.world
		w.next_light = 100000
		for x in w.fighters:
			x.gain("might")
		w.fighters[0].pos.x = -part[1] / 2.0
		w.fighters[1].pos.x = part[1] / 2.0
		w.fighters[0].meter = 100.0
		run(1, {"l": true})
		run(60)  # let the wall close first
		run(110, {}, {"x": -1 if part[2] != "inside" else 1})
		run(20, {}, {"j": true, "x": -1 if part[2] != "inside" else 1})
		await snap("wall-" + part[2])


## One frame per simulation tick. Play at 30 fps for a half-speed input guide.
func _air_combo() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var guide := Label.new()
	layer.add_child(guide)
	guide.position = Vector2(320, 622)
	guide.size = Vector2(640, 54)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide.add_theme_font_size_override("font_size", 24)
	guide.add_theme_constant_override("outline_size", 8)
	for who in ["gozo", "saku"]:
		begin(who, "yunta")
		main.brains[1] = null
		var f = main.world.fighters[0]
		var d = main.world.fighters[1]
		f.gain("might")
		d.gain("might")
		f.pos.x = -32
		d.pos.x = 32
		run(150)
		var side := 1 if who == "gozo" else -1
		var keys := [{"j": true, "down": true}, {"k": true, "up": true}, {"j": true}, {"j": true, "x": side}]
		var names := ["S+J", "W+K", "J", "D+J" if side > 0 else "A+J"]
		var step := 0
		var press := 12
		for tick in 108:
			var inp := {}
			if tick == press and step < keys.size():
				inp = keys[step]
				step += 1
			var before: float = d.damage
			run(1, inp)
			if d.damage > before:
				press = tick + 6
			guide.text = f.me.name + "     " + "    >    ".join(names.slice(0, step))
			await snap(who)
	layer.queue_free()


## Every route Gozo and Sukana have on the pause screen, a picture as each blow lands, then that screen.
func _strings() -> void:
	for who in ["gozo", "saku"]:
		for r in main.tuning.fighters[who].routes.size():
			var route: Array = main.tuning.fighters[who].routes[r]
			begin(who, "yunta")
			main.brains[1] = null
			var f = main.world.fighters[0]
			var d = main.world.fighters[1]
			main.world.next_light = 100000
			f.gain("might")
			d.gain("might")
			f.pos.x = -30
			d.pos.x = 30
			run(150)
			for i in route.size():
				var m: String = route[i]
				var before: float = d.damage
				run(1, {"k" if m.begins_with("k") else "j": true, "up": m in ["ju", "ku"], "down": m in ["jd", "jad", "kd", "kad"], "x": (1 if d.pos.x >= f.pos.x else -1) if m in ["jf", "jaf", "kf"] else 0})
				for tick in 50:
					if d.damage > before:
						break
					run(1)
				await snap("%s-%d-%s" % [who, r, m])
				run(4)
			run(8)
			await snap("%s-%d-end" % [who, r])
		main.screen = "pause"
		await snap(who + "-pause")
