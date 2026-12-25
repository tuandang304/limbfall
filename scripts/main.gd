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
const LEVELS := ["easy", "normal", "hard"]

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
var row := 0               ## select screen: 0 you, 1 rival, 2 level, 3 fight
var picks := ["valen", "bram"]
var mouse_on := false      ## the mouse was used last, so show what it points at
var level := "normal"
var brains := [null, null]  ## null = the player at the keyboard
var pressed := {}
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
		volume = clampf(float(kept.get_value("game", "volume", volume)), 0.0, 1.0)
		fine = bool(kept.get_value("game", "fine", fine))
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
		world.use_tuning(tuning)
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


func start_fight() -> void:
	world = World.new(tuning, picks, randi())
	brains = [null, Cpu.new(1, tuning.cpu[level], randi())]
	sound.reset()
	view.reset(world, [0, 1 if picks[0] == picks[1] else 0])
	screen = "fight"
	over_for = 0
	pressed.clear()


func _keep() -> void:
	var c := ConfigFile.new()
	c.set_value("game", "volume", volume)
	c.set_value("game", "fine", fine)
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
		"side": row = int(what.get_slice(":", 1))
		"level": level = what.get_slice(":", 1)
		"pick":
			picks[1 if row == 1 else 0] = what.get_slice(":", 1)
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
			elif k in [KEY_W, KEY_UP]:
				row = (row + 3) % 4
			elif k in [KEY_S, KEY_DOWN]:
				row = (row + 1) % 4
			elif k in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
				var by := 1 if k in [KEY_D, KEY_RIGHT] else 2
				if row == 2:
					level = LEVELS[(LEVELS.find(level) + by) % 3]
				elif row < 2:
					var people: Array = tuning.fighters.keys()
					picks[row] = people[(people.find(picks[row]) + (1 if by == 1 else people.size() - 1)) % people.size()]
		"fight":
			if k == KEY_ESCAPE:
				screen = "pause"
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
	inp.block = held.call(KEY_L)
	inp.jump_held = inp.up or held.call(KEY_SPACE)
	inp.j = pressed.has(KEY_J)
	inp.k = pressed.has(KEY_K)
	inp.k_held = held.call(KEY_K)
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
	for i in 2:
		var ready: bool = world.frame >= 60 and not world.over
		var inp: Dictionary = _keys() if brains[i] == null else brains[i].think(world)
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
