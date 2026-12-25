# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Pictures of every screen. Run (needs a window):
## godot --path . -s tests/shots.gd -- <folder> [select|limbs|guards|moves|states|menus|gozo|play|fps]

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
	main.picks = ["torv", "torv"]
	main.row = 1
	await snap("select-mirror")


func _limbs() -> void:
	for pair in [["bram", "wren"], ["valen", "torv"], ["wren", "orrin"]]:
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
	for who in ["bram", "valen", "wren", "torv", "orrin"]:
		begin(who, "bram")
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
	for who in ["valen", "torv", "wren", "bram", "orrin"]:
		for m in keys:
			begin(who, "wren")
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
	for what in ["bare", "lights", "take", "blue-charge", "blue", "blue-pull", "red", "red-push", "merge1", "merge2", "charged", "purple", "backfire", "twin", "surge", "aura", "guard", "guard-hit", "clash", "armor", "peak-bram", "peak-wren"]:
		begin(what.get_slice("-", 1) if what.begins_with("peak") else "gozo", "torv")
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
			"twin":
				f.meter = 100.0
				run(46, {"j": true, "k": true})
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
		main.view.zoom = 1.1
		main.view.zoom_was = 1.1
		main.view.cam = Vector2(0, -60)
		main.view.cam_was = main.view.cam
		await snap("gozo-" + what)


func _menus() -> void:
	begin("gozo", "gozo")
	run(150)
	main.world.fighters[0].gain("might")
	main.screen = "pause"
	await snap("pause")
	begin("bram", "wren", true)
	for i in 24000:
		if main.screen == "result":
			break
		main._physics_process(0.016)
	await snap("result")


func _play() -> void:
	begin("valen", "torv", true)
	for i in 12:
		run(110)
		await snap("play")


## One picture for each body state, zoomed in.
func _states() -> void:
	var list := ["idle", "run", "turn1", "turn2", "turn3", "jump", "fall", "arm-broken", "leg-broken-run", "arm-lost", "arms-lost", "leg-lost", "crawl", "dash", "stumble", "lift", "hurl", "limb-held", "ledge", "reach", "grip", "heave", "limb-throw", "mend", "mend-late", "blast1", "blast2", "cleave1", "cleave2"]
	for who in ["bram", "valen", "wren", "torv", "orrin"]:
		for what in list:
			begin(who, "orrin")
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


## Real speed on this machine: 6 seconds of CPU against CPU.
func _fps() -> void:
	begin("gozo", "gozo", true)
	for f in main.world.fighters:
		f.gain("might")
		f.gain("might")
	main.view.still = false
	main.set_physics_process(true)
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
