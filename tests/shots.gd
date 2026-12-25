# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Pictures of every screen. Run (needs a window):
## godot --path . -s tests/shots.gd -- <folder> [select|limbs|guards|moves|menus|play|fps]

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
	for i in frames:
		if main.brains[0] != null:
			main._physics_process(0.016)
			continue
		var ins := []
		for src in [p, q]:
			var inp: Dictionary = Cpu.blank()
			for k in src:
				if i == 0 or k in ["x", "up", "down", "block"]:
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
	for pair in [["bram", false], ["valen", false], ["wren", false], ["torv", true], ["orrin", true], ["valen", true]]:
		begin(pair[0], "bram")
		run(140)
		var w = main.world
		if pair[1]:
			run(3, {"swap": true})
		w.fighters[0].pos.x = -30
		w.fighters[1].pos.x = 62
		run(30, {"block": true})
		await snap("%s-%s" % [pair[0], w.fighters[0].cls])
		w.fighters[0].shield *= 0.5
		run(10, {"block": true}, {"j": true})
		w.fighters[1].pos.x = 150
		main.view.pose[0].kick = 0.7
		await snap("%s-%s-hit" % [pair[0], w.fighters[0].cls])


func _moves() -> void:
	var keys := {"j1": {"j": true}, "jf": {"j": true, "x": 1}, "k": {"k": true}, "kf": {"k": true, "x": 1}}
	for who in ["valen", "torv", "wren", "bram", "orrin"]:
		for second in [false, true]:
			for m in keys:
				begin(who, "wren")
				run(140)
				if second:
					run(3, {"swap": true})
				var f = main.world.fighters[0]
				f.pos.x = -60
				main.world.fighters[1].pos.x = 60
				run(20)
				run(1, keys[m])
				run(int(f.move.windup) + 2, {"x": keys[m].get("x", 0)})
				await snap("%s-%s-%s" % [who, f.cls, m])


func _menus() -> void:
	begin("valen", "bram")
	run(150)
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


## Real speed on this machine: 6 seconds of CPU against CPU.
func _fps() -> void:
	begin("orrin", "bram", true)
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
