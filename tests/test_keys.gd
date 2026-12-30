# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Plays the whole flow through real key events: select, fight, pause, result, F5.
## Run: godot --headless --path . -s tests/test_keys.gd

var main
var fails := 0


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	fails += int(not ok)


func key(k: int, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(k: int) -> void:
	key(k)
	await wait(2)
	key(k, false)
	await wait(1)


func click(action: String) -> void:
	await process_frame
	await process_frame
	for b in main.hud.buttons:
		if b[1] == action:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = true
			e.position = root.get_final_transform() * b[0].get_center()  # window pixels, as a real mouse sends
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await wait(2)
			return
	check(false, "no button " + action)


func wait(n: int) -> void:
	for i in n:
		await physics_frame


func me():
	return main.world.fighters[0]


func fresh() -> void:
	main.brains[1] = load("res://scripts/cpu.gd").new(1, {"react": 1, "cooldown": 1e6, "block": 0.0, "combo": 0.0, "smart": 0.0}, 1)
	main.brains[1].wait = 1000000
	me().pos = Vector2(-150, 0)
	me().vel = Vector2.ZERO
	main.world.fighters[1].pos = Vector2(200, 0)
	main.world.next_light = 1000000  # no lights to grab by accident
	me().gain("might")


func _initialize() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 600
	Engine.max_physics_steps_per_frame = 40
	var kept := "user://test_settings.cfg"  # never the player's own
	DirAccess.remove_absolute(kept)
	main = load("res://main.tscn").instantiate()
	main.settings_path = kept
	root.add_child(main)
	await wait(3)
	check(main.screen == "select", "starts on the fighter select")
	await tap(KEY_A)
	check(main.picks[0] == "gozo", "A changes my fighter")
	await tap(KEY_K)
	check(main.look(0) == "freed" and main.look(1) == "monk" and main.skin(1) == 0, "K puts on Gozo's second outfit, for my side only")
	await click("skin:0")
	check(main.look(0) == "monk" and main.skin(1) == 1, "a click takes it off again")
	await tap(KEY_D)
	for i in 4:
		await tap(KEY_S)
	await tap(KEY_A)
	main.second[0] = true
	check(main.look(0) == "ronin", "one with a single outfit keeps it")
	main.second[0] = false
	check(main.picks[0] == "saku" and main.level == "easy", "S goes down the rows, A changes the CPU")
	await click("side:2")
	check(main.pick(2) != "" and main.row == 2, "a click adds a third fighter: %s" % main.pick(2))
	await tap(KEY_S)
	await tap(KEY_D)
	await tap(KEY_D)
	check(main.pick(3) == "saku", "D on the empty fourth place brings someone in: %s" % main.pick(3))
	main.start_fight()
	check(main.world.fighters.size() == 4 and main.brains.size() == 4 and main.view.skins[3] == 1, "four fight, the second Sukana in another colour")
	await wait(200)
	check(main.screen == "fight" and main.hud._panels[3].visible and not main.hud._panels[5].visible, "each has a card")
	main.act("select")
	main.level = "practice"
	check(main.roster().size() == 2, "practice stays for two")
	main.level = "easy"
	await click("side:2")
	await click("drop:2")
	await click("side:3")
	await click("drop:3")
	check(main.roster() == [0, 1], "and they can be sent away again")
	await click("side:0")
	await tap(KEY_L)
	check(main.map == "shinjuku", "L changes the map")
	main.start_fight()
	check(main.world.props.size() > 5 and main.world.t.stage.walled, "the fight is in the street")
	main.act("select")
	await click("map")
	check(main.map == "ruins", "so does a click")
	await click("pick:tojill")
	check(main.picks[0] == "tojill", "a click picks my fighter")
	check(main.hud.buttons.all(func(b): return b[1] != "pick:jino") and not main.people().has("jino") and main.people().size() == 5, "nobody in development can be picked")
	for i in 5:  # once round with D
		await tap(KEY_D)
		check(main.picks[0] != "jino", "D passes over them too")
	await click("side:1")
	await click("pick:sylos")
	check(main.picks[1] == "sylos", "after a click on the rival's card, a click picks the rival")
	await click("level:hard")
	check(main.level == "hard", "a click sets the CPU level")
	await click("side:0")
	await click("pick:saku")
	await tap(KEY_J)
	check(main.screen == "fight", "J starts the fight")
	fresh()
	await wait(70)
	var x: float = me().pos.x
	key(KEY_D)
	await wait(12)
	check(me().pos.x > x + 15, "D walks right")
	await tap(KEY_J)
	check(me().move_id == "jf", "side + J lunges")
	key(KEY_D, false)
	await wait(50)
	await tap(KEY_SPACE)
	await wait(6)
	check(not me().grounded, "Space jumps")
	await tap(KEY_W)
	await wait(6)
	check(me().air_jumps == 0, "W jumps again in the air")
	await wait(120)
	key(KEY_W)
	key(KEY_J)
	await wait(3)
	check(me().move_id == "ju", "W + J is the launcher, not a jump")
	key(KEY_W, false)
	key(KEY_J, false)
	await wait(90)
	key(KEY_H)
	await wait(4)
	check(me().state == "block", "H blocks")
	key(KEY_A)
	await wait(3)
	check(me().state == "roll", "H + side rolls")
	key(KEY_A, false)
	key(KEY_H, false)
	await wait(60)
	var foe = main.world.fighters[1]
	foe.pos = me().pos + Vector2(40, 0)
	foe.wounds.leg_l = 90.0
	foe.wounds.leg_r = 90.0
	await tap(KEY_U)
	await wait(30)
	check(foe.state == "held" and me().holds == 1, "U lifts a rival with two broken legs")
	key(KEY_D)
	await tap(KEY_U)
	key(KEY_D, false)
	await wait(12)
	check(foe.state == "hitstun" and foe.vel.x > 5.0, "U again throws them the way I hold")
	await wait(60)
	foe.heal()
	foe.pos = Vector2(200, 0)
	foe.vel = Vector2.ZERO
	me().wounds.torso = 60.0
	key(KEY_S)
	key(KEY_H)
	await wait(70)
	check(me().state == "mend" and me().wounds.torso < 60.0, "S + H heals")
	key(KEY_S, false)
	key(KEY_H, false)
	await wait(20)
	await tap(KEY_SHIFT)
	check(me().state == "dash", "Shift dashes")
	await wait(60)
	me().meter = 100.0
	await tap(KEY_L)
	check(me().move_id == "super", "L is the super")
	await wait(200)
	main.world.lights = [{"n": 999, "what": "armor", "pos": me().pos + Vector2(20, 0), "age": 0, "still": true}]
	await tap(KEY_U)
	await wait(30)
	check(me().armor == 1, "U takes an upgrade light")
	main.world.fighters[1].pos = me().pos + Vector2(300, 0)
	key(KEY_K)
	await wait(4)
	check(main._keys().k_held, "a held K is seen as held")
	key(KEY_L)
	check(main._keys().l_held, "and a held L")
	key(KEY_L, false)
	main.pressed.clear()
	key(KEY_K, false)
	await wait(60)
	await tap(KEY_ESCAPE)
	var f: int = main.world.frame
	await wait(20)
	check(main.screen == "pause" and main.world.frame == f, "Esc stops the fight")

	var tmp := OS.get_temp_dir().path_join("limbfall-tuning-%d.json" % OS.get_process_id())
	var good := FileAccess.get_file_as_string("res://tuning.json")
	main.tuning_path = tmp
	_save(tmp, good.replace("\"gravity\": 0.45", "\"gravity\": 0.5"))
	await tap(KEY_F5)
	check(main.tuning.global.gravity == 0.5 and main.world.t.global.gravity == 0.5 and me().t.global.gravity == 0.5, "F5 changes the running fight")
	for bad in [["a missing comma", good.replace("\"lives\": 3,", "\"lives\": 3")], ["a missing number", good.replace("\"lives\": 3,", "")], ["text for a number", good.replace("\"lives\": 3,", "\"lives\": \"3\",")]]:
		_save(tmp, bad[1])
		await tap(KEY_F5)
		check(main.note.begins_with("Tuning error") and main.tuning.global.lives == 3, "F5 with %s keeps the old numbers: %s" % [bad[0], main.note])
	DirAccess.remove_absolute(tmp)

	# sound and graphics
	check(main.volume > 0.0 and main.fine, "sound and high graphics are on at first")
	await tap(KEY_M)
	check(main.volume == 0.0 and AudioServer.is_bus_mute(0), "M silences the game")
	await tap(KEY_M)
	check(main.volume > 0.0 and not AudioServer.is_bus_mute(0), "M again brings it back")
	await click("sound")
	await click("fine")
	check(is_equal_approx(main.volume, 0.6) and not main.fine and not main.view.fine, "the pause buttons change both: %.1f" % main.volume)
	var c := ConfigFile.new()
	check(c.load(main.settings_path) == OK and is_equal_approx(c.get_value("game", "volume"), 0.6) and c.get_value("game", "fine") == false, "and they are kept for next time")
	DirAccess.remove_absolute(main.settings_path)
	var lost := []
	for list in [main.sound.PLAIN, main.sound.SHOTS]:
		for k in list:
			if not main.sound._files.has(list[k][0]):
				lost.append(k)
	for s in main.sound._files:
		if main.sound._files[s] == null:
			lost.append(s)
	check(lost.is_empty(), "every sound has its file %s" % [lost])

	await click("resume")
	check(main.screen == "fight", "the Resume button resumes, screen " + main.screen)
	for i in 3:
		main.world.realms.clear()  # its wall would hold the rival in
		main.world.fighters[1].pos = Vector2(2000, 0)
		main.world.fighters[1].grounded = false
		await wait(3)
	await wait(100)
	check(main.screen == "result" and main.world.winner == 0, "three falls bring the result screen")
	check(["jump", "swing", "fall", "win", "ui_ok"].all(func(s): return main.sound.played.has(s)), "the fight was heard: %s" % ", ".join(main.sound.played.keys()))
	await tap(KEY_J)
	check(main.screen == "fight" and main.world.fighters[1].lives == 3, "J starts a rematch")
	await tap(KEY_ESCAPE)
	await tap(KEY_Q)
	check(main.screen == "select", "Q goes back to the select")
	await click("level:practice")
	await tap(KEY_J)
	await wait(70)
	check(main.world.practice and me().might == 1 and me().meter == 100.0, "practice starts with the upgrade")
	await tap(KEY_1)
	check(me().might == 0, "1 takes the upgrade away, or gives it back")
	await tap(KEY_1)
	foe = main.world.fighters[1]
	me().pos.x = foe.pos.x - 45.0
	await tap(KEY_J)
	await wait(30)
	check(main.drill.hits > 0 and is_equal_approx(main.drill.sum, foe.damage), "blows are counted: %s" % main.drill)
	await wait(260)
	check(foe.damage == 0.0, "the partner heals after a rest")
	await tap(KEY_3)
	me().cool.clear()
	me().meter = 40.0
	me().start("k", main.Cpu.blank(), main.world)
	await wait(6)
	check(not main.drill.free and me().cool.get("k", 0) > 0 and me().meter < 100.0, "3 stops the recharging: K has to cool down, the super bar stays")
	await tap(KEY_3)
	await wait(3)
	check(me().cool.get("k", 0) == 0 and me().meter == 100.0, "3 again brings it back")
	await tap(KEY_4)
	check(foe.level("arm_l") == 2 and foe.level("leg_r") == 2, "4 breaks their limbs")
	await click("drill:reset")
	check(foe.level("arm_l") == 0 and foe.pos.x == 130.0, "Reset puts everything back")
	for mode in ["blocks", "jumps", "fights"]:
		await tap(KEY_2)
		await wait(40)
		check(main.RIVALS[main.drill.rival] == mode and (mode != "blocks" or foe.state == "block"), "2: the partner " + mode)
	for i in 4:
		foe.pos = Vector2(2000, 0)
		foe.grounded = false
		await wait(3)
	check(main.screen == "fight" and foe.lives == 3, "nobody loses a practice")

	# a body on the shoulder does not catch on a platform its carrier goes through
	main.set_physics_process(false)
	var ways := []
	for from_x in [-385.0, -205.0]:  # through one, and beside it
		var man = me()
		man.pos = Vector2(from_x, 0)
		man.plat = [0.0, 0.0, main.world.t.stage.half_width]
		man.grounded = true
		main.view.clock = 0  # the same breath and sway both times
		man.set_state("free")
		main.world.shed(man, "body", 1)
		man.item = main.world.items.pop_back()
		main.view._limbs()
		for i in 120:
			main.view.tick()
		var trail := []
		for i in 44:  # up and down again
			man.grounded = false
			man.pos.y = -200.0 * sin(PI * (i + 1) / 45.0)
			main.view.tick()
			for j in main.view.loose[man.item.n].doll.at.values():
				trail.append(j - man.pos)
		ways.append(trail)
		man.item = {}
	var off := 0.0
	for i in ways[0].size():
		off = maxf(off, ways[0][i].distance_to(ways[1][i]))
	check(ways[0].size() > 200 and off < 1.0, "a carried body goes through a platform untouched, off by %.1f" % off)
	main.set_physics_process(true)
	for broken in ["volume={}\nfine=[1]", "volume=nan\nfine=\"no\""]:  # a damaged settings file must not stop the game
		_save(kept, "[game]\n" + broken + "\n")
		var other = load("res://main.tscn").instantiate()
		other.settings_path = kept
		root.add_child(other)
		check(not other.tuning.is_empty() and is_equal_approx(other.volume, 0.8) and other.fine, "starts with the usual settings in spite of " + broken.c_escape())
		other.free()
	DirAccess.remove_absolute(kept)
	print("%d failed" % fails)
	main.queue_free()
	await create_timer(0.35, true, false, true).timeout  # let the audio thread release its players
	quit(1 if fails else 0)


func _save(path: String, text: String) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()
