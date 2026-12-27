# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Cost of one picture, over the same CPU fight each time. It judges nothing.
## Run (needs a window): godot --path . -s tests/bench.gd [-- <fighter> <fighter> [low]]

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var who := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if who.has("low"):
		main.set("fine", false)
	for i in 5:  # the menu comes first, as in a real game
		await process_frame
	main.picks = Array(who).filter(func(a): return main.tuning.fighters.has(a)) if who.size() > 1 else ["saku", "gozo"]
	main.map = "shinjuku" if who.has("shinjuku") else "ruins"
	main.start_fight()
	main.world = World.new(main.on_map(), main.picks, 7)
	main.view.reset(main.world, main.world.fighters.map(func(_f): return 0), main.world.fighters.map(func(f): return f.me.look))
	main.brains = main.world.fighters.map(func(f): return Cpu.new(f.id, main.tuning.cpu.normal if f.id % 2 else main.tuning.cpu.hard, 5 + 4 * f.id))
	for f in main.world.fighters:
		f.gain("might")
	main.set_physics_process(false)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var all := []
	var cpu := 0.0
	var gpu := 0.0
	var calls := 0.0
	var step := 0
	var last := Time.get_ticks_usec()
	for i in 1500:
		main.screen = "fight"
		var t := Time.get_ticks_usec()
		main._physics_process(0.016)
		step += Time.get_ticks_usec() - t
		await process_frame
		var now := Time.get_ticks_usec()
		if i > 60:
			all.append((now - last) / 1000.0)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		last = now
	all.sort()
	var n: int = all.size()
	var sum := 0.0
	for x in all:
		sum += x
	print("ms per frame: mean %.2f, middle %.2f, 99%% %.2f, worst %.2f | rules and events %.2f | draw calls %d" % [sum / n, all[n / 2], all[n * 99 / 100], all[-1], step / 1500000.0, calls / n])
	main.queue_free()
	await create_timer(0.35, true, false, true).timeout  # let the audio thread release its players
	quit()
