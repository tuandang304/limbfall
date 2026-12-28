# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Cost of one picture, over the same CPU fight each time. It judges nothing.
## Run (needs a window): godot --path . -s tests/bench.gd [-- <fighter> <fighter> ... [shinjuku] [super] [low] [seed:<n>] [look:<folder>]]
## super: every bar is always full, so moves on L never stop. look: exact frames, a picture of every 100th, no timing.
## The number after "fight" is the same as long as the rules are.

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const FRAMES := 900


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var who := OS.get_cmdline_user_args()
	var opt := {"seed": "7", "look": ""}
	for x in who:
		if ":" in x:
			opt[x.get_slice(":", 0)] = x.substr(x.find(":") + 1)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set("fine", not who.has("low"))
	for i in 5:  # the menu comes first, as in a real game
		await process_frame
	main.picks = Array(who).filter(func(x): return main.tuning.fighters.has(x)) if who.size() > 1 else ["saku", "gozo"]
	main.map = "shinjuku" if who.has("shinjuku") else "ruins"
	main.level = "normal"
	main.start_fight()
	main.world = World.new(main.on_map(), main.picks, int(opt.seed))
	main.view.reset(main.world, main.world.fighters.map(func(_f): return 0), main.world.fighters.map(func(f): return f.me.look))
	main.brains = main.world.fighters.map(func(f): return Cpu.new(f.id, main.tuning.cpu.normal if f.id % 2 else main.tuning.cpu.hard, 5 + 4 * f.id))
	for f in main.world.fighters:
		f.gain("might")
		f.lives = 99  # everyone stays to the end
	main.set_physics_process(false)
	main.view.clock = 0  # the menu ran on real time
	main.view.still = opt.look != ""
	var port := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(port, true)
	var mark := {"pre": 0, "post": 0}
	RenderingServer.frame_pre_draw.connect(func(): mark.pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): mark.post = Time.get_ticks_usec())
	var cost := {"frame": [], "rules": [], "drawing scripts": [], "engine": [], "gpu": []}
	var calls := 0.0
	var crowded := 0
	var fight := 0
	for i in FRAMES:
		main.screen = "fight"
		if who.has("super"):
			for f in main.world.fighters:
				f.meter = 100.0
		var t := Time.get_ticks_usec()
		main._physics_process(0.016)
		var ruled := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i > 60:
			cost.frame.append((mark.post - t) / 1000.0)
			cost.rules.append((ruled - t) / 1000.0)
			cost["drawing scripts"].append((mark.pre - ruled) / 1000.0)
			cost.engine.append((mark.post - mark.pre) / 1000.0)
			cost.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(port))
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			crowded += 1 if not main.world.realms.is_empty() or main.world.shots.size() + main.world.beasts.size() > 3 else 0
		for f in main.world.fighters:
			fight = hash([fight, f.pos, f.vel, f.state, f.meter, f.wounds, f.lives])
		if opt.look != "" and i % 100 == 99:
			root.get_texture().get_image().save_png("%s/%04d.png" % [opt.look, i + 1])
	print("fight %d, crowded %d%%, draw calls %d" % [fight, crowded * 100 / (FRAMES - 61), calls / (FRAMES - 61)])
	for k in cost:
		var all: Array = cost[k]
		var sum := 0.0
		for x in all:
			sum += x
		all.sort()
		print("%-16s mean %6.2f  middle %6.2f  99%% %6.2f  worst %6.2f ms" % [k, sum / all.size(), all[all.size() / 2], all[all.size() * 99 / 100], all[-1]])
	main.queue_free()
	await create_timer(0.35, true, false, true).timeout  # let the audio thread release its players
	quit()
