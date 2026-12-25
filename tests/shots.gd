# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Pictures of every screen. Run (needs a window):
## godot --path . -s tests/shots.gd -- <folder> [select|limbs|guards|moves|states|menus|gozo|saku|play|fps|demo|reel|sylos|take|varro]
## demo plays Saku's moves one after another ("demo gozo": Gozo's, "demo sylos": Sylos, "demo varro": the steel man); record it with --write-movie <file.avi> --fixed-fps 60 before -s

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
	quit()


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
				if i == 0 or k in ["x", "up", "down", "block", "k_held"]:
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
	begin("saku", "gozo")
	run(150)
	main.world.fighters[0].gain("might")
	main.screen = "pause"
	await snap("pause-saku")


func _limbs() -> void:
	for pair in [["valen", "sylos"], ["gozo", "saku"]]:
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
	for who in ["valen", "gozo", "saku", "sylos"]:
		begin(who, "valen")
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
	for who in ["valen", "gozo", "saku", "sylos"]:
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
func _gozo() -> void:
	for what in ["bare", "lights", "take", "blue-charge", "blue", "blue-pull", "red", "red-push", "merge1", "merge2", "charged", "purple", "purple-burst", "purple-burst2", "backfire", "seal1", "seal2", "realm1", "realm2", "realm3", "realm-head", "realm-body", "surge", "aura", "guard", "guard-hit", "clash", "armor"]:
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
			"blue-charge": run(11, {"k": true})
			"blue": run(24, {"k": true})
			"blue-pull": run(36, {"k": true})
			"red": run(24, {"k": true, "x": 1})
			"red-push":
				d.pos.x = 20
				run(36, {"k": true, "x": 1})
			"merge1": run(27, {"k": true, "k_held": true})
			"merge2": run(36, {"k": true, "k_held": true})
			"charged": run(100, {"k": true, "k_held": true})
			"purple":
				run(70, {"k": true, "k_held": true})
				run(24)
			"backfire": run(128, {"k": true, "k_held": true})
			"purple-burst", "purple-burst2":
				d.pos.x = 170
				run(70, {"k": true, "k_held": true})
				for i in 60:
					run(1)
					if w.shots.any(func(s): return s.kind == "boom"):
						break
				run(3 if what == "purple-burst" else 14)
			"seal1", "seal2", "realm1", "realm2", "realm3", "realm-head", "realm-body":
				f.meter = 100.0
				if what in ["realm-head", "realm-body"]:
					d.wounds.head = 80.0
				run({"seal1": 20, "seal2": 41, "realm1": 48, "realm2": 58, "realm3": 110, "realm-head": 78, "realm-body": 150}[what], {"j": true, "k": true})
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
				f.gain("armor")
				d.gain("armor")
				run(10)
			_: run(30, {"k": true})
		if not what.begins_with("seal") and not what.begins_with("realm"):
			main.view.zoom = 1.1
			main.view.cam = Vector2(0, -60)
		main.view.zoom_was = main.view.zoom
		main.view.cam_was = main.view.cam
		await snap("gozo-" + what)


## Taking an upgrade, and everything Saku does.
func _saku() -> void:
	for what in ["take1", "take2", "take3", "armor", "stand", "cut", "cross", "charge", "fire1", "fire2", "call", "pair", "leap", "guard", "seal", "shrine1", "shrine2", "shrine3", "three"]:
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
			"cut": run(17, {"k": true})
			"cross": run(24, {"k": true, "x": 1})
			"three":
				f.gain("might")
				run(18, {"k": true})
			"charge": run(48, {"k": true, "k_held": true})
			"fire1": run(72, {"k": true, "k_held": true})
			"fire2": run(88, {"k": true, "k_held": true})
			"call": run(32, {"k": true, "down": true})
			"pair": run(62, {"k": true, "down": true})
			"leap", "guard":
				run(32, {"k": true, "down": true})
				for i in 300:
					run(1)
					if w.beasts.size() == 2 and w.beasts[0].act == "leap" and w.beasts[0].st == 5:
						break
				if what == "guard":
					d.pos.x = f.pos.x + 105
					d.face = -1
					run(8, {}, {"j": true})
			_:
				f.meter = 100.0
				run({"seal": 40, "shrine1": 48, "shrine2": 62, "shrine3": 120}[what], {"j": true, "k": true})
		if not what in ["seal", "shrine1", "shrine2", "shrine3"]:
			main.view.zoom = 1.3
			main.view.cam = Vector2(-160 if taking else 0, -60)
		main.view.cam_was = main.view.cam
		main.view.zoom_was = main.view.zoom
		await snap("saku-" + what)


## Sylos, the flight poses, the pair with their own lives, and practice.
func _sylos() -> void:
	main.picks = ["sylos", "valen"]
	main.row = 0
	await snap("select")
	var list := [["idle", {}, 5, 170.0], ["whirl", {"j": true}, 7, 90.0], ["whirl2", {"j": true}, 11, 90.0], ["x1", {"k": true}, 13, 150.0], ["x2", {"k": true}, 30, 150.0], ["x3", {"k": true}, 42, 150.0],
		["dive", {"k": true, "x": 1}, 12, 230.0], ["diveHit", {"k": true, "x": 1}, 26, 230.0], ["slip", {"k": true, "up": true, "x": 1}, 7, 330.0], ["abduct", {"k": true, "up": true}, 18, 260.0], ["zip", {"k": true, "up": true}, 27, 260.0], ["zipHit", {"k": true, "up": true}, 38, 260.0],
		["hijack", {"j": true, "k": true}, 21, 230.0], ["took", {"j": true, "k": true}, 44, 230.0], ["copy", {"k": true, "k_held": true}, 60, 190.0], ["floor", {"k": true, "down": true}, 21, 110.0]]
	for i in [4, 12, 18, 24, 30, 38]:
		list.append(["fly%02d" % i, {"jump": true, "x": 1}, i, 420.0])
	for i in [3, 7, 11, 15, 19]:
		list.append(["flip%02d" % i, {"jump": true, "x": 1}, i, 420.0])
	for i in [3, 9, 15]:
		list.append(["flung%02d" % i, {}, i, 60.0])
	for part in list:
		begin("sylos", "valen")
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
	begin("saku", "valen")
	run(140)
	for x in main.world.fighters:
		x.gain("might")
	run(70, {"k": true, "down": true})
	main.world.beasts[1].hp *= 0.5
	main.world.fighters[1].pos.x = main.world.beasts[1].pos.x + 58
	main.world.beasts[1].cd = 0
	run(27)
	await snap("slam")
	main.level = "practice"
	begin("sylos", "valen")
	main.brains[0] = null
	run(200)
	main.world.fighters[1].pos.x = -50
	run(14, {"j": true})
	main._drill_step()
	await snap("practice")
	main.screen = "pause"
	await snap("pause")
	main.level = "normal"


## The steel man: every move, his flight, his wounds.
func _varro() -> void:
	main.picks = ["varro", "valen"]
	main.row = 0
	await snap("select")
	var list := [["idle", {}, 5, 150.0], ["jab", {"j": true}, 7, 80.0], ["punch", {"j": true, "x": 1}, 11, 120.0], ["upper", {"j": true, "up": true}, 10, 90.0], ["pulse", {"k": true}, 15, 300.0], ["pulse2", {"k": true}, 20, 300.0],
		["pods", {"k": true, "x": 1}, 13, 360.0], ["rockets", {"k": true, "x": 1}, 27, 360.0], ["rockets2", {"k": true, "x": 1}, 38, 360.0], ["blast", {"k": true, "x": 1}, 50, 360.0],
		["lift1", {"k": true, "up": true}, 10, 200.0], ["lift2", {"k": true, "up": true, "x": 1}, 18, 200.0], ["pound1", {"k": true, "down": true}, 12, 110.0], ["pound2", {"k": true, "down": true}, 20, 110.0],
		["charge", {"k": true, "k_held": true}, 40, 260.0], ["ray1", {"k": true, "k_held": true}, 58, 260.0], ["ray2", {"k": true, "k_held": true}, 70, 260.0], ["super0", {"j": true, "k": true}, 25, 260.0], ["super1", {"j": true, "k": true}, 45, 260.0], ["super2", {"j": true, "k": true}, 75, 260.0],
		["guard", {"block": true}, 20, 90.0], ["mend", {"block": true, "down": true}, 60, 260.0], ["dash", {"dash": true, "x": 1}, 7, 300.0], ["fly1", {"jump": true, "x": 1}, 12, 400.0], ["fly2", {"jump": true, "x": 1}, 30, 400.0],
		["broken", {}, 5, 150.0], ["severed", {}, 40, 150.0], ["armor", {}, 5, 150.0], ["run", {"x": 1}, 20, 400.0], ["wide", {"j": true, "k": true}, 60, 700.0]]
	for part in list:
		begin("varro", "valen")
		run(140)
		var w = main.world
		var f = w.fighters[0]
		for x in w.fighters:
			x.gain("might")
		w.next_light = 99999
		f.pos.x = -part[3] / 2
		w.fighters[1].pos.x = part[3] / 2
		if part[0].begins_with("super") or part[0] == "wide":
			f.meter = 100.0
		if part[0] == "mend":
			f.wounds.torso = 60.0
		if part[0] == "armor":
			f.gain("armor")
		if part[0] == "broken":
			f.wounds.arm_r = 80.0
			f.wounds.leg_l = 80.0
			f.wounds.head = 80.0
		if part[0] == "severed":
			for l in ["arm_r", "leg_l"]:
				f.lost[l] = true
				w.shed(f, l, 1)
		run(part[2], part[1])
		if part[0] != "wide":
			main.view.zoom = 1.3
			main.view.zoom_was = 1.3
			main.view.cam = f.pos + Vector2(60, -50)
			main.view.cam_was = main.view.cam
		await snap(part[0])


## A light taken on the run and in the air, frame by frame.
func _take() -> void:
	for how in ["run", "air", "high"]:
		for i in [2, 5, 8, 11, 16, 26]:
			begin("sylos", "valen")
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
	begin("valen", "gozo", true)
	for i in 24000:
		if main.screen == "result":
			break
		main._physics_process(0.016)
	await snap("result")


func _play() -> void:
	begin("valen", "sylos", true)
	for i in 12:
		run(110)
		await snap("play")


## One picture for each body state, zoomed in.
func _states() -> void:
	var list := ["idle", "run", "turn1", "turn2", "turn3", "jump", "fall", "arm-broken", "leg-broken-run", "arm-lost", "arms-lost", "leg-lost", "crawl", "dash", "stumble", "lift", "hurl", "limb-held", "ledge", "reach", "grip", "heave", "limb-throw", "mend", "mend-late", "blast1", "blast2", "cleave1", "cleave2"]
	for who in ["valen", "gozo", "saku", "sylos"]:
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
					f.lost.arm_r = who == "valen"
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
	var fused := {"k": true, "k_held": true}
	var sky := {"j": true, "k": true}
	var call_pair := {"k": true, "down": true}
	var saku := [
		["Nhặt ánh sáng nâng cấp: hiệu ứng mới", 500.0, 130, [[20, {"grab": true}]], "light"],
		["Nhặt nâng cấp phòng thủ", 500.0, 120, [[20, {"grab": true}]], "shield"],
		["K: nhát chém không khí", 330.0, 90, [[15, blue]], "one"],
		["K ở nâng cấp 2: ba nhát một lúc", 330.0, 90, [[15, blue]], ""],
		["A/D+K: chém chéo, cắt tay đã gãy", 330.0, 100, [[15, red]], "one"],
		["Giữ K đủ lâu: lửa hình nón", 230.0, 160, [[15, fused]], "let go"],
		["S+K: gọi chó săn và vệ binh", 420.0, 330, [[15, call_pair]], "shoots"],
		["J+K khi đủ nộ: ngàn nhát chém", 320.0, 260, [[25, sky]], "limb"],
		["Gozo: cầu xanh bay xa như cầu đỏ", 520.0, 120, [[20, blue]], "gozo"],
		["Gozo: cầu tím bay nhanh hơn", 460.0, 170, [[20, fused]], "gozo let go"]]
	var gozo := [
		["K: cầu xanh hút mạnh và nhanh", 460.0, 150, [[20, blue]], ""],
		["A/D+K: cầu đỏ đẩy đối thủ tới điểm cuối", 150.0, 150, [[20, red]], ""],
		["Giữ K rồi thả: cầu tím nhỏ, chạm là nổ to", 420.0, 190, [[20, fused]], "let go"],
		["Không trúng ai thì nổ ở điểm cuối", 1000.0, 200, [[20, fused]], "let go"],
		["Đứng quá gần: Gozo cũng dính nổ", 130.0, 170, [[20, fused]], "let go"],
		["Đòn trúng mặt giờ làm đầu bị thương", 58.0, 110, [[10, {"jump": true}], [47, {"j": true}]], "face"],
		["J+K khi đủ nộ: đánh thẳng vào đầu", 320.0, 260, [[25, sky]], ""],
		["Mục tiêu đã yếu: đầu nổ ngay, mất mạng", 320.0, 270, [[25, sky]], "weak"]]
	var walk := range(20, 95).map(func(i): return [i, {"x": 1, "jump": i in [20, 44]}])
	var sylos := [
		["Sylos  J J J: quất xích", 90.0, 110, [[15, {"j": true}], [30, {"j": true}], [46, {"j": true}]], "sylos"],
		["Nội tại: sau mỗi chiêu, J vung xích quanh người", 80.0, 130, [[15, call_pair], [62, {"j": true}], [82, {"j": true}]], "sylos"],
		["K: hai xích chéo chữ X, làm chậm rồi nổ", 120.0, 110, [[15, blue]], "sylos"],
		["A/D+K: Đồ Vương, lao tới và hồi máu", 230.0, 100, [[15, red]], "sylos hurt"],
		["W+K: Trốn. W+K lần nữa: Bắt", 420.0, 130, [[15, {"k": true, "up": true, "x": 1}], [50, {"k": true, "up": true}]], "sylos"],
		["J+K khi đủ nộ: cướp chiêu cuối của Gozo", 230.0, 110, [[20, sky]], "sylos vsgozo"],
		["Giữ K: tung chiêu vừa cướp", 230.0, 300, [[15, fused]], "sylos vsgozo copy let go"],
		["Cướp chiêu cuối của Valen rồi tung lại", 160.0, 260, [[15, sky], [100, fused]], "sylos valen again"],
		["S+K: xích đất, ghim chân hai bên", 110.0, 110, [[15, call_pair]], "sylos"],
		["Saku: quái vật có máu, vệ binh ghim chân địch", 150.0, 230, [[15, call_pair]], "saku near"],
		["Quái vật bị đánh chết", 260.0, 380, [[15, call_pair]], "saku beaten"],
		["Gozo: K đang hồi vẫn giữ K ra cầu tím", 460.0, 150, [[10, blue], [60, fused]], "gozo again"],
		["J cũng nhặt được nâng cấp", 500.0, 80, [[20, {"j": true}]], "light"],
		["Hoạt ảnh bay và nhào lộn", 900.0, 130, walk, "sylos"]]
	var varro := [
		["Varro  J J J: đấm rồi đẩy phản lực", 80.0, 110, [[15, {"j": true}], [28, {"j": true}], [42, {"j": true}]], "varro"],
		["K: tia lòng bàn tay", 420.0, 90, [[15, blue]], "varro"],
		["A/D+K: loạt tên lửa tự bám", 420.0, 130, [[15, red]], "varro"],
		["W+K: phóng lên, giữ A/D để lao chéo", 700.0, 110, range(15, 70).map(func(i): return [i, {"k": i == 15, "up": i == 15, "x": 1}]), "varro"],
		["S+K: đập đất, sóng hất hai bên", 100.0, 110, [[15, call_pair]], "varro"],
		["Nhảy rồi S+K: lao xuống đập đất", 130.0, 120, [[10, {"jump": true}], [30, call_pair]], "varro"],
		["Giữ K: tia lõi ngực", 420.0, 150, [[15, fused]], "varro let go"],
		["J+K khi đủ nộ: tia cực đại ngang màn hình", 420.0, 170, [[20, sky]], "varro"],
		["S+L: khép giáp, hồi máu", 420.0, 130, range(15, 120).map(func(i): return [i, {"block": true, "down": true}]), "varro hurt"],
		["Bay và lướt", 900.0, 120, range(15, 100).map(func(i): return [i, {"x": 1, "jump": i in [15, 38], "dash": i == 62}]), "varro"]]
	var steel: bool = OS.get_cmdline_user_args().has("varro")
	var old: bool = OS.get_cmdline_user_args().has("gozo")
	var new: bool = OS.get_cmdline_user_args().has("sylos")
	for part in (gozo if old else sylos if new else varro if steel else saku):
		var hero: String = "gozo" if old else part[4].get_slice(" ", 0) if part[4].get_slice(" ", 0) in ["gozo", "sylos", "varro"] else "saku"
		begin(hero, "gozo" if part[4] == "shoots" or part[4].contains("vsgozo") else "valen" if part[4].contains("valen") else "valen")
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
		for i in 60:
			run(1)
		if part[4].contains("copy"):
			w.fighters[0].steal(w.fighters[1], 900, w)
		if part[4].contains("hurt"):
			for l in w.fighters[0].LIMBS:
				w.fighters[0].wounds[l] = 60.0
		for i in part[2]:
			var p := {}
			if part[4] == "saku near" and i > 60 or part[4] == "saku beaten" and i > 50:  # the rival walks up to the guard
				for b in w.beasts:
					if b.kind == "guard" and w.fighters[1].state == "free" and absf(w.fighters[1].pos.x - b.pos.x) > 58.0:
						w.fighters[1].pos.x = move_toward(w.fighters[1].pos.x, b.pos.x + 55.0, 4.0)
			if part[4] == "gozo again" and i > 60 and i < 112:
				p = {"k_held": true}
			if part[4] == "sylos valen again" and i > 100 and i < 125:
				p = {"k_held": true}
			for at in part[3]:
				if i == at[0]:
					p = at[1]
			if part[4].ends_with("let go") and i > part[3][0][0] and i < 85:
				p = {"k_held": true}
			run(1, p, blue if part[4] == "shoots" and i in [80, 200] else {"j": true, "x": -1} if part[4] == "saku beaten" and i > 70 and i % 14 == 0 else {})
			await process_frame
		if part[4] == "saku beaten":
			print("beasts left: ", w.beasts.map(func(b): return [b.kind, b.hp]))
		if part[4] == "face":
			print("face: ", w.fighters[1].wounds)


## A real fight between two rivals, with its sound, for a video.
func _reel() -> void:
	for i in 80:
		await physics_frame
	begin("saku", "gozo", true)
	var w = main.world
	for f in w.fighters:
		f.gain("might")
		f.gain("might")
	w._light("armor", -60.0)
	main.view.still = false
	main.brains[1] = Cpu.new(1, main.tuning.cpu.hard, 9)
	main.set_physics_process(true)
	for i in 1500:
		main.screen = "fight"
		if i == 420:
			w.fighters[0].meter = 100.0
		if i == 950:
			w.fighters[1].meter = 100.0
		await physics_frame
	print(main.sound.played)


## Real speed on this machine: 6 seconds of CPU against CPU.
func _fps() -> void:
	begin("gozo", "gozo", true)
	for f in main.world.fighters:
		f.gain("might")
		f.gain("might")
	main.view.still = false
	main.set_physics_process(true)
	if OS.get_cmdline_user_args().has("sky"):  # the dearest picture: the hollow sky, open all the time
		main.set_physics_process(false)
		main.view.sky_t = 60
		main.view.sky_left = 1.0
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
