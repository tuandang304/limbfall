# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Keys, screens and the 60 Hz loop.

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const View := preload("res://scripts/view.gd")
const Hud := preload("res://scripts/hud.gd")
const Sound := preload("res://scripts/sound.gd")
const LEVELS := ["easy", "normal", "hard", "practice"]
const MAPS := ["ruins", "shinjuku"]
const RIVALS := ["stands", "blocks", "jumps", "fights"]  ## what the partner does in practice

var tuning_path := "res://tuning.json"
var tuning: Dictionary
var world
var view: Node2D
var hud: Node2D
var sound: Node2D
var volume := 0.8          ## 0..1
var unmuted := 0.8         ## what M goes back to
var fine := true:          ## high graphics
	set(on):
		fine = on
		if view != null:
			view.fine = on
var settings_path := "user://settings.cfg"
var drawn := -1            ## the clock the display was last drawn at
var screen := "select"
var row := 0               ## select screen: 0 you, 1 to 3 rivals, 4 level, 5 fight
var slot := 1               ## the rival whose card is shown
var picks := ["saku", "gozo", "", ""]  ## me and up to three rivals; "" = nobody
var second := [false, false, false, false]  ## wears the second outfit, for those who have one
var mouse_on := false      ## the mouse was used last, so show what it points at
var level := "normal"
var map := "ruins"
var brains := [null, null]  ## null = the player at the keyboard
var pressed := {}
## Practice: what the rival does, whether specials and energy are free, my power, and the damage counted.
var drill := {"rival": 0, "free": true, "power": 1, "last": 0.0, "sum": 0.0, "hits": 0, "best": 0.0, "seen": 0.0, "calm": 0, "broken": false}
var over_for := 0
var length := 0
var rounds := 0
var note := ""
var note_time := 0


func _ready() -> void:
	view = View.new()
	view.fine = fine
	hud = Hud.new()
	hud.main = self
	add_child(view)
	add_child(hud)
	sound = Sound.new()
	add_child(sound)
	var kept := ConfigFile.new()
	if kept.load(settings_path) == OK:  # no file yet, or a broken one: the usual settings
		var loud: Variant = kept.get_value("game", "volume", volume)
		if (loud is float or loud is int) and is_finite(loud):
			volume = clampf(loud, 0.0, 1.0)
		var high: Variant = kept.get_value("game", "fine", fine)
		if high is bool:
			fine = high
		var place: Variant = kept.get_value("game", "map", map)
		if place is String and place in MAPS:
			map = place
	unmuted = volume if volume > 0.0 else 0.8
	sound.loudness(volume)
	reload_tuning()
	note_time = 0
	if tuning.is_empty():
		push_error(note)
		get_tree().quit(1)


## Read tuning.json again. A broken file is reported and the old numbers stay.
func reload_tuning() -> void:
	var j := JSON.new()
	note_time = 300
	if j.parse(FileAccess.get_file_as_string(tuning_path)) != OK:
		note = "Tuning error, line %d: %s" % [j.get_error_line() + 1, j.get_error_message()]
		return
	var bad := _differs(tuning, j.data, "")
	if bad != "":
		note = "Tuning error: " + bad
		return
	tuning = j.data
	if world != null:
		world.use_tuning(on_map())
	note = "Tuning reloaded"


## Every value of the old file must still be there with the same type.
static func _differs(old: Variant, new: Variant, at: String) -> String:
	if typeof(old) != typeof(new):
		return at + " has the wrong type"
	if old is Dictionary:
		for k in old:
			if not new.has(k):
				return at + "/" + k + " is missing"
			var d := _differs(old[k], new[k], at + "/" + k)
			if d != "":
				return d
	elif old is Array and old.size() != new.size():
		return at + " needs %d numbers" % old.size()
	return ""


## What the fighter on this side wears.
func look(side: int) -> String:
	var person: Dictionary = tuning.fighters[picks[side]]
	return person.alt if second[side] and person.has("alt") else person.look


## Everyone who can be chosen. Those in development wait outside.
func people() -> Array:
	return tuning.fighters.keys().filter(func(p): return not tuning.fighters[p].has("dev"))


func pick(side: int) -> String:
	return picks[side] if side < picks.size() else ""


## The sides that take part. Practice is for two.
func roster() -> Array:
	return range(2 if level == "practice" else picks.size()).filter(func(i): return picks[i] != "")


## Same person, same outfit as someone before them: recoloured, each time differently.
func skin(side: int) -> int:
	return range(side).filter(func(i): return picks[i] == picks[side] and look(i) == look(side)).size()


func _seat(side: int, who: String) -> void:
	while picks.size() < 4:
		picks.append("")
	picks[side] = who


## The numbers with the chosen place in them.
func on_map() -> Dictionary:
	return tuning.merged({"stage": tuning.maps[map]}, true) if tuning.maps.has(map) else tuning


func start_fight() -> void:
	var sides := roster()
	world = World.new(on_map(), sides.map(pick), randi())
	brains = [null]
	for i in range(1, sides.size()):
		brains.append(Cpu.new(i, tuning.cpu["normal" if level == "practice" else level], randi()))
	if level == "practice":
		world.practice = true
		_drill_reset()
	sound.reset()
	view.reset(world, sides.map(skin), sides.map(look))
	screen = "fight"
	over_for = 0
	pressed.clear()


## Everyone back in place and whole, me with or without the power light.
func _drill_reset() -> void:
	for f in world.fighters:
		if f.held_by >= 0:
			world.let_go(f, false)
		f.might = drill.power if f.id == 0 else 1
		f.item = {}
		f._build()
		f.phantom = {}  # its list is cleared below
		f.heal()
		f.pos = Vector2((-1 if f.id == 0 else 1) * 130.0, 0)
		f.vel = Vector2.ZERO
		f.face = 1 if f.id == 0 else -1
		f.set_state("free")
	for list in [world.shots, world.beasts, world.crowns, world.items, world.echoes, world.nights]:
		list.clear()
	World.Street.build(world)
	drill.merge({"last": 0.0, "sum": 0.0, "hits": 0, "best": 0.0, "seen": 0.0, "calm": 0, "broken": false}, true)


func _drill_set(what: String) -> void:
	var foe = world.fighters[1]
	match what:
		"power":
			drill.power = 1 - world.fighters[0].might
			world.fighters[0].might = drill.power
			world.fighters[0]._build()
		"rival": drill.rival = (drill.rival + 1) % RIVALS.size()
		"free": drill.free = not drill.free
		"break":
			drill.broken = true
			drill.calm = 0
			for l in ["arm_l", "arm_r", "leg_l", "leg_r"]:
				foe.wounds[l] = maxf(foe.wounds[l], 80.0)
		"reset": _drill_reset()


## One frame of practice: refill, count, and what the partner does.
func _drill_step() -> Dictionary:
	var f = world.fighters[0]
	var foe = world.fighters[1]
	if drill.free:
		f.cool.clear()
		f.mend_cd = 0
		f.meter = 100.0
		f.umbra = f.me.get("energy", {"max": 100.0}).max
		f.focus = 100.0
	var more: float = foe.damage - drill.seen
	if more > 0.0:
		if drill.calm > 45:  # they had come to rest: a new combo
			drill.sum = 0.0
			drill.hits = 0
		drill.last = more
		drill.sum += more
		drill.hits += 1
		drill.best = maxf(drill.best, drill.sum)
	drill.seen = foe.damage
	drill.calm = 0 if more > 0.0 or foe.state in ["hitstun", "daze", "held"] else drill.calm + 1
	if drill.calm > (900 if drill.broken else 180) and foe.state in ["free", "block"] and foe._hurt():  # whole again, unless the limbs were broken to be cut
		foe.heal()
		drill.broken = false
		drill.seen = 0.0
	if drill.rival == 3:
		return brains[1].think(world)
	var inp: Dictionary = Cpu.blank()
	if drill.rival == 1:
		foe.shield = foe.cfg.guard_max
		inp.block = true
	elif drill.rival == 2:
		inp.jump = foe.grounded and foe.state == "free" and world.frame % 20 == 0
	if absf(foe.pos.x) > world.t.stage.half_width - 30.0 or not foe.grounded and absf(foe.pos.x) > 300.0:  # comes back
		brains[1]._recover(foe, inp, world.t.stage.half_width)
	return inp


func _keep() -> void:
	var c := ConfigFile.new()
	c.set_value("game", "volume", volume)
	c.set_value("game", "fine", fine)
	c.set_value("game", "map", map)
	if c.save(settings_path) != OK:
		note = "Settings could not be saved"
		note_time = 180


func _volume(u: float) -> void:
	volume = u
	if u > 0.0:
		unmuted = u
	sound.loudness(u)
	note = "Sound %d%%" % roundi(u * 100) if u > 0.0 else "Sound off"
	note_time = 70
	_keep()


## Buttons, whether clicked or reached by key.
func act(what: String) -> void:
	sound.ui("ui_ok")
	match what.get_slice(":", 0):
		"fight", "restart": start_fight()
		"resume":
			screen = "fight"
			pressed.clear()
		"select": screen = "select"
		"quit": get_tree().quit()
		"drill": _drill_set(what.get_slice(":", 1))
		"skin": second[int(what.get_slice(":", 1))] = not second[int(what.get_slice(":", 1))]
		"side":
			row = int(what.get_slice(":", 1))
			slot = maxi(1, row)
			if pick(row) == "":  # someone who is not in it yet
				_seat(row, people().filter(func(p): return not p in picks)[0])
		"drop":
			_seat(int(what.get_slice(":", 1)), "")
			row = 1
			slot = 1
		"map":
			map = MAPS[(MAPS.find(map) + 1) % MAPS.size()]
			_keep()
		"level": level = what.get_slice(":", 1)
		"pick":
			_seat(row if row < 4 else 0, what.get_slice(":", 1))
		"sound": _volume(1.0 if volume < 0.1 else maxf(0.0, snappedf(volume - 0.2, 0.2)))
		"fine":
			fine = not fine
			_keep()
		"full":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse_on = true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var at := hud.get_canvas_transform().affine_inverse() * (e as InputEventMouseButton).position
		for i in range(hud.buttons.size() - 1, -1, -1):  # the last drawn is on top
			if hud.buttons[i][0].has_point(at):
				act(hud.buttons[i][1])
				return
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
	if k == KEY_F5:
		reload_tuning()
		return
	if k == KEY_F11:
		act("full")
		return
	if k == KEY_M:
		_volume(0.0 if volume > 0.0 else unmuted)
		return
	mouse_on = false
	if screen == "select" and k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		sound.ui("ui_move")
	var go: bool = k in [KEY_J, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	match screen:
		"select":
			if go:
				start_fight()
			elif k == KEY_ESCAPE:
				get_tree().quit()
			elif k == KEY_L:
				act("map")
			elif k == KEY_K and row < 4 and pick(row) != "" and tuning.fighters[picks[row]].has("alt"):
				act("skin:%d" % row)
			elif k in [KEY_W, KEY_UP]:
				row = (row + 5) % 6
				slot = row if row in [1, 2, 3] else slot
			elif k in [KEY_S, KEY_DOWN]:
				row = (row + 1) % 6
				slot = row if row in [1, 2, 3] else slot
			elif k in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
				var by := 1 if k in [KEY_D, KEY_RIGHT] else -1
				if row == 4:
					level = LEVELS[posmod(LEVELS.find(level) + by, LEVELS.size())]
				elif row < 4:
					var choice: Array = ([] if row < 2 else [""]) + people()  # the third and fourth may stay away
					_seat(row, choice[posmod(choice.find(pick(row)) + by, choice.size())])
		"fight":
			if k == KEY_ESCAPE:
				screen = "pause"
			if world.practice and k >= KEY_1 and k <= KEY_5:
				act("drill:" + ["power", "rival", "free", "break", "reset"][k - KEY_1])
			pressed[k] = true
		"pause":
			if k == KEY_ESCAPE:
				screen = "fight"
				pressed.clear()
			elif k == KEY_R:
				start_fight()
			elif k == KEY_Q:
				screen = "select"
		"result":
			if go:
				start_fight()
			elif k in [KEY_ESCAPE, KEY_Q]:
				screen = "select"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "fight" and brains[0] == null:
		screen = "pause"


func _keys() -> Dictionary:
	var held := func(k: int) -> bool: return Input.is_physical_key_pressed(k)
	var inp: Dictionary = Cpu.blank()
	inp.x = int(held.call(KEY_D)) - int(held.call(KEY_A))
	inp.up = held.call(KEY_W)
	inp.down = held.call(KEY_S)
	inp.block = held.call(KEY_H)
	inp.jump_held = inp.up or held.call(KEY_SPACE)
	inp.j = pressed.has(KEY_J)
	inp.k = pressed.has(KEY_K)
	inp.k_held = held.call(KEY_K)
	inp.l = pressed.has(KEY_L)
	inp.l_held = held.call(KEY_L)
	inp.jump = pressed.has(KEY_W) or pressed.has(KEY_SPACE)
	inp.dash = pressed.has(KEY_SHIFT)
	inp.grab = pressed.has(KEY_U)
	pressed.clear()
	return inp


func _process(_delta: float) -> void:
	# in a fight 20 times a second is enough for bars and numbers; drawing them is dear
	if screen != "fight" or view.clock / 3 != drawn or note_time > 0:
		drawn = view.clock / 3
		hud.queue_redraw()


func _physics_process(_delta: float) -> void:
	note_time = maxi(0, note_time - 1)
	view.visible = screen != "select"
	sound.hum(world, screen)
	if screen == "select" or screen == "pause":
		view.clock += 1
		if world != null:
			view.remember()  # nothing moves, so nothing is drawn in between
		return
	var inputs := []
	for i in world.fighters.size():
		var ready: bool = world.frame >= 60 and not world.over
		var inp: Dictionary = _keys() if brains[i] == null else _drill_step() if world.practice else brains[i].think(world)
		inputs.append(inp if ready else Cpu.blank())
	view.remember()
	world.step(inputs)
	sound.tick(world, view._screen())
	view.tick()
	if world.over and screen == "fight":
		if over_for == 0:
			length = world.frame
		over_for += 1
		if over_for > 75:
			screen = "result"
			rounds += 1
