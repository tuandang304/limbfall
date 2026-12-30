# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Everything flat on a 1280x720 screen: fight panels and the select, pause and result screens.
## Every button is drawn by _button(), which also makes it clickable.

const Text := preload("res://scripts/text.gd")
const Rig := preload("res://scripts/rig.gd")
const Gear := preload("res://scripts/gear.gd")
const View := preload("res://scripts/view.gd")
const Shade := preload("res://scripts/shade.gd")
const Orbs := preload("res://scripts/orbs.gd")
const BASE := Color("090f20")
const CARD := Color("141e34")
const LIFT := Color("283957")
const DIM := Color("b7c6df")
const GOLD := Color("ffd165")
const LEVEL_COLOR := [Color("4fd08a"), Color("ffc83c"), Color("ff5548"), Color("5a6078")]
const PART := {"head": "HEAD", "torso": "BODY", "arm_l": "ARM", "arm_r": "ARM", "leg_l": "LEG", "leg_r": "LEG"}
const NEEDS := {"weapon": "needs the weapon arm", "off": "needs the other arm", "both": "needs both arms", "arm": "needs an arm", "legs": "needs both legs", "none": ""}
const MOVE_ROWS := [
	["J J J", "j3"], ["A/D+J", "jf"], ["W+J", "ju"], ["S+J", "jd"], ["AIR S+J", "jad"],
	["K", "k"], ["A/D+K", "kf"], ["W+K", "ku"], ["S+K", "kd"], ["H+J", "throw"], ["L", "super"],
]

var main
var buttons: Array = []    ## [Rect2, action] of what is on screen now
var _people := {}          ## a standing body for each person and colour, made when first shown
var _box := StyleBoxFlat.new()


# Slots 0 to 3 hold the plates, 4 to 7 the ticking timers.
var _signals := [{}, {}, {}, {}, {}, {}, {}, {}]
var _panels: Array[Node2D] = []
var _shown := [[], [], [], [], [], [], [], []]
var _tips := Node2D.new()
var _last_screen := ""
var _callout := ""
var _tuning: Dictionary


func _ready() -> void:
	for i in 8:
		var panel := Node2D.new()
		panel.visible = false
		panel.show_behind_parent = true
		var paint := _plate if i < 4 else _cooling
		panel.draw.connect(paint.bind(panel, i % 4))
		add_child(panel)
		_panels.append(panel)
	_tips.visible = false
	_tips.show_behind_parent = true
	_tips.draw.connect(_controls)
	add_child(_tips)


## Keep the draw lists across parent redraws. Sample after the rules step.
func _process(_delta: float) -> void:
	if main.screen != _last_screen:
		_last_screen = main.screen
		queue_redraw()
	var w = main.world
	var live: bool = main.screen != "select" and w != null
	_tips.visible = live and main.screen == "fight" and not w.practice and w.frame < 600 and main.rounds == 0
	var callout := ""
	if live and w.frame < 130:
		callout = "PRACTICE" if w.practice else "READY" if w.frame < 70 else "FIGHT!"
	if callout != _callout:
		_callout = callout
		queue_redraw()
	var many: int = w.fighters.size() if live else 0
	for i in 8:
		_panels[i].visible = i % 4 < many and (i < 5 or many == 2)  # in a crowd only my timers fit
	if not live:
		return
	if not is_same(main.tuning, _tuning):
		_tuning = main.tuning
		_shown = [[], [], [], [], [], [], [], []]
	for i in many:
		var f = w.fighters[i]
		var owner: int = f.get_instance_id()
		var lost: Dictionary = f.lost.duplicate()
		_refresh(i, [owner, main.view.looks[i], main.view.skins[i], main.view.tint(i),
			f.lives, f.might, f.armor, f.charges, int(f.umbra), int(f.focus), f.brands, f.heat_left, f.meter, f.speed_mult(), f.power(),
			f.stolen.get("name"), f.loot.size(), f.stolen.get("cls"), ceili(f.stolen_left / 60.0),
			f.cool.get("super", 0) == 0, f.wounds.duplicate(), lost])
		_refresh(i + 4, [owner, lost, int(f.meter), f.might, f.pair_called, f.cool.get("lf"), f.brands, f.can_pin(w), _combo_hint(f), f.again > 0, f.stolen.is_empty(), f.loot.size(),
			f.mend_cd, f.cool.get("k"), f.cool.get("ku"), f.cool.get("kf"), f.cool.get("kd"), f.cool.get("kp"), int(f.umbra) if f.shady() or f.vigorous() else 0, f.phantom.is_empty(), f.phantom_called, f.cool.get("lf"), f.cool.get("ld"), f.loan.get("name"), ceili(f.loan.get("left", 0) / 60.0), f.phantom.get("act", "") in ["run", "claw", "strike"], f.recruit.get("kind"), f.recruit.get("price")])


func _refresh(slot: int, state: Array) -> void:
	var pulses: Dictionary = _signals[slot]
	if state == _shown[slot] and not pulses.has("until"):
		return
	if main.view.clock >= pulses.get("until", -1):
		pulses.erase("until")
	_shown[slot] = state
	_panels[slot].queue_redraw()


func _pulse(f, key: String, active: bool, timer := false) -> float:
	var state: Dictionary = _signals[f.id + (4 if timer else 0)]
	if state.get("owner") != f.get_instance_id():
		state.clear()
		state.owner = f.get_instance_id()
	var now: int = main.view.clock
	if not active:
		state[key] = -1
		return 0.0
	if state.get(key, -2) == -1:
		state[key] = now
		state.until = now + 24
	return maxf(0.0, 1.0 - (now - state.get(key, -100)) / 24.0)


func _draw() -> void:
	buttons.clear()
	match main.screen:
		"select": _select()
		"fight": _fight()
		"pause":
			_fight()
			buttons.clear()
			_pause()
		"result":
			_fight()
			buttons.clear()
			_result()
	if main.note_time > 0:
		var bad: bool = main.note.begins_with("Tuning error")
		var w := Text.width(main.note, 18) + 40
		_card(Rect2(640 - w / 2, 664, w, 38), LEVEL_COLOR[2].darkened(0.45) if bad else LEVEL_COLOR[0].darkened(0.55), 19)
		Text.put(self, main.note, Vector2(640, 672), 18, Color.WHITE, 0.5)


# ---- parts ----------------------------------------------------------------
func _card(r: Rect2, c: Color, round_by := 14, line := Color.TRANSPARENT, line_w := 2) -> void:
	_box.bg_color = c
	_box.set_corner_radius_all(round_by)
	_box.set_border_width_all(line_w if line.a > 0 else 0)
	_box.border_color = line
	draw_style_box(_box, r)


func _over(r: Rect2) -> bool:
	return main.mouse_on and r.has_point(get_local_mouse_position())


func _button(r: Rect2, action: String, s: String, strong := false, size := 20, on := false) -> void:
	buttons.append([r, action])
	var c := GOLD if strong else LIFT
	if _over(r):
		c = c.lightened(0.18)
	_card(r, c, 7, Color.WHITE if _over(r) else GOLD if on else Color.TRANSPARENT, 2)
	if on or _over(r):
		draw_rect(Rect2(r.position + Vector2(5, 8), Vector2(4, r.size.y - 16)), BASE if strong else GOLD)
	Text.put(self, s, r.get_center() - Vector2(0, size * 0.62), size, BASE if strong else Color.WHITE, 0.5, true)


func _key(s: String, at: Vector2) -> float:
	var w := maxf(26.0, Text.width(s, 15, true) + 14)
	_card(Rect2(at + Vector2(0, 3), Vector2(w, 25)), Color("8790aa"), 6)
	_card(Rect2(at, Vector2(w, 25)), Color("f0f3fa"), 6)
	Text.put(self, s, at + Vector2(w / 2, 3), 15, BASE, 0.5, true)
	return w


## The live picture of someone standing there.
func _body(who: String, look: String, skin: int, side: float) -> Texture2D:
	var key := "%s/%s/%d/%d" % [who, look, skin, int(side)]
	if not _people.has(key):
		var row: Dictionary = main.tuning.fighters[who]
		var c := Color(row.color)
		_people[key] = Rig.new(look, View.other(c, skin), "", {}, row.get("fists", false))
		add_child(_people[key])
	var actor: SubViewport = _people[key]
	if main.screen != "select" and actor.has_meta("pose_frame"):
		return actor.get_texture()
	var frame: int = main.view.clock / 3
	if actor.get_meta("pose_frame", -1) == frame:
		return actor.get_texture()
	actor.set_meta("pose_frame", frame)
	actor.render_target_update_mode = SubViewport.UPDATE_ONCE  # only while someone looks at it
	actor.stand(main.view.clock, side)
	return actor.get_texture()


func _face(who: String, look: String, r: Rect2, skin: int, look_right: bool) -> void:
	var c := Color(main.tuning.fighters[who].color)
	_card(r, View.other(c, skin).darkened(0.5), 10)
	var part := (r.size - Vector2(4, 4)) / 2.0
	var body := _body(who, look, skin, 1.0 if look_right else -1.0)
	var fine: float = body.get_size().x / Rig.SIZE.x
	draw_texture_rect_region(body, r.grow(-2), Rect2((Rig.FEET + Vector2(0, -62) - part / 2.0) * fine, part * fine))


# ---- fight ----------------------------------------------------------------
func _fight() -> void:
	var w = main.world
	if not _callout.is_empty():
		Text.put(self, _callout, Vector2(640, 215), 64, GOLD, 0.5, true, 14)
	if w.practice:
		_drill()


func _controls() -> void:
	var row := [["A", "D"], "Move", ["SPACE"], "Jump", ["J"], "Attack", ["K"], "Special", ["L"], "Super", ["H"], "Block", ["U"], "Take, throw", ["S", "H"], "Heal", ["SHIFT"], "Dash", ["ESC"], "All moves"]
	_tips.draw_rect(Rect2(48, 662, 1184, 42), Color(BASE, 0.88))
	var x := 66.0
	var labels := []
	for part in row:
		if part is Array:
			for key in part:
				var w := maxf(26, Text.width(key, 15, true) + 14)
				_tips.draw_rect(Rect2(x, 670, w, 26), Color("eef2ff"))
				labels.append([key, x + w / 2])
				x += w + 4
		else:
			labels.append([part, x + 2, true])
			x += Text.width(part, 16) + 22
	for item in labels:
		var keycap: bool = item.size() == 2
		Text.put(_tips, item[0], Vector2(item[1], 673), 15, BASE if keycap else Color.WHITE, 0.5 if keycap else 0.0, true)


## Training: what the keys 1 to 5 change, and what the blows add up to.
func _drill() -> void:
	var d: Dictionary = main.drill
	var x := 48.0
	var labels := []
	for b in [["1", "Upgrade: %s" % ("on" if main.world.fighters[0].might else "off"), "power"], ["2", "Rival " + main.RIVALS[d.rival], "rival"], ["3", "Auto recharge: %s" % ("on" if d.free else "off"), "free"], ["4", "Break their limbs", "break"], ["5", "Reset", "reset"]]:
		var r := Rect2(x, 662, 60 + Text.width(b[1], 16), 42)
		buttons.append([r, "drill:" + b[2]])
		draw_rect(r, LIFT if _over(r) else Color(BASE, 0.9))
		draw_rect(Rect2(x + 12, 670, 26, 26), GOLD if _over(r) else Color.WHITE)
		labels.append([x, b[0], b[1]])
		x += r.size.x + 10
	draw_rect(Rect2(x, 662, 1232 - x, 42), Color(BASE, 0.9))
	for item in labels:
		Text.put(self, item[1], Vector2(item[0] + 25, 673), 16, BASE, 0.5)
		Text.put(self, item[2], Vector2(item[0] + 46, 673), 16)
	Text.put(self, "Hit %.1f   ·   Combo %d, %.1f   ·   Best %.1f" % [d.last, d.hits, d.sum, d.best], Vector2((x + 1232) / 2.0, 672), 16, GOLD, 0.5)


## A rival in a crowd: face, lives, balance, super and limbs, no more.
func _brief(ci: Node2D, side: int) -> void:
	var f = main.world.fighters[side]
	var col: Color = main.view.tint(side)
	var x := 462.0 + (side - 1) * 266.0
	ci.draw_rect(Rect2(x, 12, 258, 92), Color(BASE, 0.96))
	ci.draw_rect(Rect2(x, 12, 258, 4), col)
	var face := Rect2(x + 8, 24, 56, 60)
	ci.draw_rect(face, col.darkened(0.55))
	var body := _body(f.who, main.view.looks[side], main.view.skins[side], 1.0)
	var fine := body.get_width() / float(Rig.SIZE.x)
	ci.draw_texture_rect_region(body, face, Rect2((Rig.FEET - Vector2(20.5, 84)) * fine, Vector2(41, 44) * fine))
	Text.put(ci, f.me.name, Vector2(x + 72, 20), 19, Color.WHITE, 0.0, true)
	for i in int(main.tuning.global.lives):
		ci.draw_rect(Rect2(x + 190 - i * 17, 26, 13, 11), col if i < f.lives else LIFT)
	var balance: float = 1.0 - f.frail()
	ci.draw_rect(Rect2(x + 72, 48, 132, 20), LIFT)
	ci.draw_rect(Rect2(x + 72, 48, 132 * balance, 20), LEVEL_COLOR[2].lerp(LEVEL_COLOR[1], balance * 2.0) if balance < 0.5 else LEVEL_COLOR[1].lerp(LEVEL_COLOR[0], balance * 2.0 - 1.0))
	ci.draw_rect(Rect2(x + 72, 48, 50, 20), Color(BASE, 0.76))
	Text.put(ci, "%d%%" % roundi(balance * 100), Vector2(x + 97, 50), 14, Color.WHITE, 0.5, true)
	ci.draw_rect(Rect2(x + 72, 74, 132, 12), LIFT)
	ci.draw_rect(Rect2(x + 72, 74, 1.32 * minf(f.meter, 100), 12), GOLD if f.meter >= f.toll("super") else Color("425ec3"))
	ci.draw_set_transform(Vector2(x + 231, 22), 0.0, Vector2(0.78, 0.78))
	_doll(ci, f, Vector2.ZERO)
	ci.draw_set_transform(Vector2.ZERO)
	if f.state == "dead":
		ci.draw_rect(Rect2(x, 12, 258, 92), Color(BASE, 0.72))
		Text.put(ci, "OUT", Vector2(x + 129, 40), 26, LEVEL_COLOR[2], 0.5, true)


func _plate(ci: Node2D, side: int) -> void:
	if side > 0 and main.world.fighters.size() > 2:
		_brief(ci, side)
		return
	var f = main.world.fighters[side]
	var right := side == 1
	var col: Color = main.view.tint(side)
	var x := 830.0 if right else 20.0
	var tx := x + (76 if right else 106)
	var face := Rect2(x + (338 if right else 10), 22, 82, 88)
	ci.draw_rect(Rect2(x, 12, 430, 192), Color(BASE, 0.96))
	ci.draw_rect(Rect2(x, 12, 430, 4), col)
	ci.draw_rect(face, col.darkened(0.55))
	var body := _body(f.who, main.view.looks[side], main.view.skins[side], -1.0 if right else 1.0)
	var fine := body.get_width() / float(Rig.SIZE.x)
	ci.draw_texture_rect_region(body, face, Rect2((Rig.FEET - Vector2(20.5, 84)) * fine, Vector2(41, 44) * fine))
	var badge := face.position + Vector2(0, 66)
	ci.draw_rect(Rect2(badge, Vector2(82, 22)), Color(BASE, 0.94))
	for k in 2:
		Orbs.emblem(ci, badge + Vector2(20 + 41 * k, 11), "might" if k == 0 else "armor", 0.7, Color("3d4a66") if (f.might if k == 0 else f.armor) == 0 else GOLD if k == 0 else Color("60f0d0"))
	for i in int(main.tuning.global.lives):
		var pip := Rect2(tx + 232 - i * 23, 30, 17, 14)
		ci.draw_rect(pip, col if i < f.lives else LIFT)
		if i < f.lives:
			ci.draw_rect(pip.grow(-4), Color.WHITE)
	var balance: float = 1.0 - f.frail()
	var life_color := LEVEL_COLOR[2].lerp(LEVEL_COLOR[1], balance * 2.0) if balance < 0.5 else LEVEL_COLOR[1].lerp(LEVEL_COLOR[0], balance * 2.0 - 1.0)
	ci.draw_rect(Rect2(tx, 55, 248, 25), LIFT)
	ci.draw_rect(Rect2(tx, 55, 248 * balance, 25), life_color)
	for i in range(1, 10):
		ci.draw_rect(Rect2(tx + roundf(i * 24.8), 55, 2, 25), Color(BASE, 0.45))
	ci.draw_rect(Rect2(tx, 55, 126, 25), Color(BASE, 0.76))
	var full: bool = f.meter >= f.toll("super") and f.can_use("super") and f.cool.get("super", 0) == 0
	var flash := _pulse(f, "super", full)
	if flash > 0:
		ci.draw_rect(Rect2(tx - 3, 83, 254, 30), Color(GOLD, flash))
	ci.draw_rect(Rect2(tx, 86, 248, 24), LIFT)
	ci.draw_rect(Rect2(tx, 86, 2.48 * minf(f.meter, 100), 24), GOLD.lightened(flash) if full else Color("425ec3"))
	_doll(ci, f, Vector2(x + (38 if right else 392), 21))
	ci.draw_rect(Rect2(x + 5, 116, 420, 34), CARD)
	var marks: bool = f.me.has("passive") and f.might > 0
	var kiln: bool = f.me.has("kiln") and f.might > 0
	var values := [f.speed_mult(), f.power(), f.charges / float(f.me.passive.max) if marks else f.umbra / 100.0 if f.shady() else f.umbra / f.me.energy.max if f.vigorous() else f.focus / 100.0 if f.focused() else float(f.might)]
	if kiln:
		values[2] = f.heat_left / float(f.me.kiln.window)
	for i in 3:
		var value := clampf(values[i], 0, 1)
		var tint: Color = Color("74ddff") if i == 2 and f.focused() else Shade.VIOLET if i == 2 and f.shady() else GOLD if i == 2 else LEVEL_COLOR[0] if value >= 0.95 else LEVEL_COLOR[1] if value >= 0.7 else LEVEL_COLOR[2]
		if i == 2 and (kiln or marks):
			tint = Color("ff834d") if kiln else Color("47efc3")
		ci.draw_rect(Rect2(x + 16 + 140 * i, 146, roundf(118 * value), 2), tint)
	if f.focused():
		for n in [1, 2]:
			ci.draw_rect(Rect2(x + 296 + 1.18 * n * f.me.focus.stop, 143, 2, 6), Color.WHITE)
	for i in [1, 2]:
		ci.draw_rect(Rect2(x + 5 + i * 140, 122, 2, 22), LIFT)
	Text.put(ci, f.me.name, Vector2(tx, 20), 26, Color.WHITE, 0.0, true)
	Text.put(ci, "BALANCE  %d%%" % roundi(balance * 100), Vector2(tx + 63, 58), 15, Color.WHITE, 0.5, true)
	Text.put(ci, ("SUPER   %d%%   L READY" if full else "SUPER   %d%%") % int(f.meter), Vector2(tx + 124, 89), 15, BASE if full else Color.WHITE, 0.5, true)
	var stats := ["SPEED  %d%%" % roundi(values[0] * 100), "POWER  %d%%" % roundi(values[1] * 100),
		"MARKS  %d / %d" % [f.charges, f.me.passive.max] if marks else "SHADOW  %d" % int(f.umbra) if f.shady() else "ENERGY  %d" % int(f.umbra) if f.vigorous() else "FOCUS  %d" % int(f.focus) if f.focused() else "UPGRADED" if f.might else "NO UPGRADE"]
	if kiln:
		stats[2] = ["KILN  0 / 2", "SPLIT   1 / 2", "REND   1 / 2", "WHITE FIRE"][f.brands]
	elif marks and f.charges == f.me.passive.max:
		stats[2] = "3 / 3   S+J"
	for i in 3:
		Text.put(ci, stats[i], Vector2(x + 75 + 140 * i, 124), 15, DIM if i < 2 else Color("9ce8ff") if f.focused() else Shade.PALE if f.shady() else GOLD, 0.5, true)
	var said := {}
	for l in f.LIMBS:
		var lv: int = f.level(l)
		if lv >= 2:
			var key: String = PART[l] + (" LOST" if lv == 3 else " BROKEN")
			said[key] = said.get(key, 0) + 1
	for no in [["NO ATTACK", f.can_use("j1")], ["NO SPECIAL", f.able(f.cfg.moves.k.needs)], ["NO BLOCK", f.can_guard()], ["CAN'T WALK", not f.downed()]]:
		if not no[1]:
			said[no[0]] = 1
	var y := 208.0
	if not f.stolen.is_empty():
		var slot := Rect2(x + (168 if right else 0), y, 262, 26)
		ci.draw_rect(slot, BASE)
		Gear.icon(ci, f.stolen.cls, slot.position + Vector2(16, 13), 9, Color("52e6c1"))
		var copy := "PRESS L   %s   %ds" % [f.stolen.name, ceili(f.stolen_left / 60.0)]
		Text.put(ci, copy, slot.position + Vector2(32, 5), 13, Color.WHITE, 0.0, true)
		y += 30
	if not f.loan.is_empty():
		var slot := Rect2(x + (168 if right else 0), y, 262, 26)
		ci.draw_rect(slot, BASE)
		Gear.icon(ci, f.loan.cls, slot.position + Vector2(16, 13), 9, Color("c4ccff"))
		Text.put(ci, "K MOVES OF %s   %ds" % [f.loan.name.to_upper(), ceili(f.loan.left / 60.0)], slot.position + Vector2(32, 5), 13, Color.WHITE, 0.0, true)
		y += 30
	if f.item.has("scrap"):
		var slot := Rect2(x + (168 if right else 0), y, 262, 26)
		ci.draw_rect(slot, BASE)
		var kind: Dictionary = main.world.t.scrap.kinds[f.item.scrap]
		Text.put(ci, "%s   %s" % ["J J  " + f.cfg.moves.js2.name if f.wielding() else "U  THROW IT", "%s x%d" % [kind.name, f.item.uses]], slot.position + Vector2(10, 6), 12, GOLD if f.wielding() else Color.WHITE, 0.0, true)
		y += 30
	var px := x + 430 if right else x
	for key in said:
		var s: String = key + (" x2" if said[key] == 2 else "")
		var w := Text.width(s, 13, true) + 20
		if (px - w < x) if right else (px + w > x + 430):
			px = x + 430 if right else x
			y += 27
		ci.draw_rect(Rect2(px - w if right else px, y, w, 23), Color("7c2430") if not key.ends_with("BROKEN") else Color("a4521c"))
		Text.put(ci, s, Vector2(px - w / 2 if right else px + w / 2, y + 4), 13, Color.WHITE, 0.5, true)
		px += -w - 5 if right else w + 5


const COMBO_KEYS := {"jf": "A/D+J", "j1": "J", "j2": "J", "j3": "J", "jd": "S+J", "ju": "W+J", "ja": "J", "jaf": "A/D+J", "jad": "S+J", "k": "K", "kd": "S+K", "kf": "A/D+K", "ku": "W+K", "k2": "K", "kan": "K", "kad": "S+K"}
const FOLLOW := {"k": ["LINK", "235de5"], "kd": ["HOLD", "bb364c"], "kf": ["FINISH", "9326cf"], "ku": ["LIFT", "107e84"]}

const HEAVY := {"k2": "LIFT", "kan": "HOLD", "kad": "SLAM"}


func _combo_hint(f) -> String:
	if not f.melee_link(main.world) or not f.loan.is_empty():
		return ""
	return "purple" if f.move.get("primed", false) else f.move_id


## Keep the key visible even when a move is locked or cooling.
func _cooling(ci: Node2D, side: int) -> void:
	var f = main.world.fighters[side]
	var x := 835.0 if side == 1 else 25.0
	var all := []
	var hint := _combo_hint(f)
	var links: Dictionary = f.role_links.get(f.move_id, {}) if hint != "" else {}
	if links.get("side") == "jaf" and not f.grounded and f.ready("jaf"):
		ci.draw_rect(Rect2(x, 202, 240, 22), CARD)
		Text.put(ci, ("K HOLD   " if links.has("k") else "") + "S+K SLAM   A/D+J SEND", Vector2(x + 120, 205), 13, GOLD, 0.5, true)
	var red: Dictionary = main.world.red_carry(f)
	for k in [["K", "k"], ["A/D+K", "kf"], ["W+K", "ku"], ["S+K", "kd"], ["S+L", "ld"], ["A/D+L", "lf"], ["HOLD L", "kp"]]:
		if not f.cfg.moves.has(k[1]):
			continue
		var wait: float = f.cfg.moves[k[1]].get("cooldown", 0)
		if k[1] == "kf" and not red.is_empty() and (not red.has("loop") or main.world.pulse_ready(f, red)):
			all.append(["J" if red.has("loop") else k[0], 0, 1.0, Color("c52544"), true, "PULSE" if red.has("loop") else "RECALL"])
			continue
		if k[1] == "kd" and f.me.has("kiln") and f.ready("kd") and main.world.beasts.any(func(b): return b.owner == f.id and b.act == "run"):
			all.append([k[0], 0, 1.0, Color("982842"), true, "FLANK"])
			continue
		var heavy: String = f.string_heavy(k[1], links, main.world) if hint != "" else ""
		if HEAVY.has(heavy):  # works while the button itself still cools
			all.append([k[0], 0, 1.0, Color(FOLLOW[k[1]][1]), true, HEAVY[heavy]])
			continue
		if FOLLOW.has(k[1]) and (links.has(k[1]) or hint == "purple" and k[1] == "kf") and f.ready(k[1]):
			var tone: Array = FOLLOW[k[1]]
			var name_hint: String = tone[0]
			if f.focused():
				name_hint = {"k": "BLUE", "kd": "RED", "kf": "PURPLE" if hint == "purple" else "RED"}.get(k[1], name_hint)
			all.append([k[0], 0, 1.0, Color(tone[1]), true, name_hint])
			continue
		if k[1] == "k" and f.can_pin(main.world):
			all.append(["K", 0, 1.0, Color("328acb"), true, "PIN"])
			continue
		if k[1] == "ku" and f.again > 0 and f.cfg.moves.ku.has("again") and f.can_use(f.cfg.moves.ku.again):
			all.append(["W+K", 0, 1.0, Color("38c8a0"), true, "AGAIN"])
			continue
		if f.cfg.moves[k[1]].has("phantom") and not f.phantom.is_empty():  # called already: the key is the claw's
			continue
		if f.cfg.moves[k[1]].has("sic"):
			k = ["WASD+L", "lf"]
		if f.vigorous() and f.can_use(k[1]) and f.cool.get(k[1], 0) == 0 and f.price(k[1]) > f.umbra:
			all.append([k[0], 0, 1.0, Color("3a3f5c"), true, "NEEDS %d" % f.price(k[1])])
			continue
		if k[1] == "k" and hint == "k" and links.has("j") and f.grounded and f.ready(links.j):
			k = ["K > J", "k"]
		all.append([k[0], f.cool.get(k[1], 0), maxf(wait, 1.0), Color("6f8cff"), f.can_use(k[1])])
		if f.cfg.moves[k[1]].has("phantom") and f.phantom_called:
			all[-1].append("LOST")
		if (f.cfg.moves[k[1]].has("sic") or f.cfg.moves[k[1]].has("order")) and f.might > 0 and f.phantom.is_empty():
			all[-1].append("NONE")
		if f.cfg.moves[k[1]].has("beasts") and f.pair_called:
			all[-1].append("USED")
		if k[1] == "kp" and f.brands == 3 and f.can_use("kp"):
			all[-1][3] = Color("ed6036")
			all[-1].append("BLAZE")
		var toll: float = f.toll(k[1])
		if f.cfg.moves[k[1]].has("muster") and f.can_use(k[1]):  # what it would raise
			all[-1].append("FULL" if f.recruit.is_empty() else "%s %d%%" % [f.recruit.kind.to_upper(), ceili(toll)])
		if toll > 0.0 and f.can_use(k[1]):
			if k[1] == "lf" and f.me.has("kiln"):
				all[-1].append("SPLIT" if f.move_for("lf").has("split") else "%d%%" % toll)
			elif all[-1].size() < 6:
				all[-1].append("%d%%" % toll)
			if toll > f.meter:
				all[-1][3] = Color("3a3f5c")
		if f.shady() and f.can_use(k[1]) and f.price(k[1]) > f.umbra:
			if all[-1].size() < 6:
				all[-1].append("NEEDS %d" % f.price(k[1]))
			all[-1][3] = Color("3a3f5c")
	for copy in ([f.stolen] + f.loot if not f.stolen.is_empty() else []):  # any one of them, and only one
		all.append([{"kp": "W+L", "ld": "S+L", "lf": "A/D+L"}.get(copy.from, "L"), 0, 1.0, Color("328acb"), true, "COPY"])
	all.append(["S+H HEAL", f.mend_cd, f.mender.cooldown, LEVEL_COLOR[0], f.able(f.mender.needs)])
	var w := 420.0 / all.size()
	for i in all.size():
		var a: Array = all[i]
		var r := Rect2(x + i * w + 1, 154, w - 2, 45)
		var ok: bool = a[1] == 0 and a[4]
		var flash := _pulse(f, "ready%d" % i, ok, true)
		ci.draw_rect(r, Color(a[3], 0.52 + flash * 0.35) if ok else CARD)
		var progress := clampf(1.0 - float(a[1]) / a[2], 0, 1)
		ci.draw_rect(Rect2(r.position.x, 196, r.size.x * (progress if a[4] else 1.0), 3), a[3] if a[4] else LEVEL_COLOR[2])
	for i in all.size():
		var a: Array = all[i]
		var mid := x + (i + 0.5) * w
		var status: String = a[5] if a.size() > 5 else "READY"
		if a[1] > 0:
			status = ("%.1f s" if a[4] else "X %.1f s") % (ceilf(a[1] / 6.0) / 10.0)
		elif not a[4]:
			status = a[5] if a.size() > 5 else "LOCKED"
		Text.put(ci, a[0], Vector2(mid, 157), 11 if w < 60 else 13, Color.WHITE, 0.5, true)
		Text.put(ci, status, Vector2(mid, 177), 13 if Text.width(status, 13, true) < w - 6 else 11, Color("ffaf99") if not a[4] else GOLD if a[1] else Color.WHITE, 0.5, true)


const PARTS := {"head": Rect2(-9, 0, 18, 18), "torso": Rect2(-12, 21, 24, 32), "arm_l": Rect2(-22, 21, 8, 31), "arm_r": Rect2(14, 21, 8, 31), "leg_l": Rect2(-12, 56, 11, 36), "leg_r": Rect2(1, 56, 11, 36)}


func _doll(ci: Node2D, f, p: Vector2) -> void:
	for l in PARTS:
		var r: Rect2 = PARTS[l]
		r.position += p
		var lv: int = f.level(l)
		var flash := _pulse(f, l, lv == 3)
		var c: Color = LEVEL_COLOR[lv]
		ci.draw_rect(r, c.darkened(0.6) if lv < 3 else c.lerp(LEVEL_COLOR[2], flash))
		if lv == 3:
			ci.draw_rect(r.grow(-1), BASE)
			ci.draw_line(r.position, r.end, LEVEL_COLOR[2], 2)
		else:
			var left := maxf(2, roundf(r.size.y * (1.0 - f.wounds[l] / 100.0)))
			ci.draw_rect(Rect2(r.position.x, r.end.y - left, r.size.x, left), c)
			if lv == 2:
				ci.draw_rect(Rect2(r.position.x, r.position.y + 4, r.size.x, 3), c)


# ---- select ---------------------------------------------------------------
func _backdrop(dark: float) -> void:
	main.view.arena.look = main.map  # the next fight sets it again
	main.view.arena.backdrop(self, Vector2(sin(main.view.clock * 0.002) * 120.0, 0), 0.9, main.view.clock)
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, dark))


func _select() -> void:
	_backdrop(0.65)
	draw_rect(Rect2(40, 69, 1200, 2), Color(DIM, 0.22))
	draw_rect(Rect2(40, 69, 198, 3), GOLD)
	draw_rect(Rect2(0, 610, 1280, 110), Color(BASE, 0.76))
	Text.put(self, "LIMBFALL", Vector2(40, 18), 42, Color.WHITE, 0.0, true)
	Text.put(self, "Break them. Then knock them off." if main.map == "ruins" else "Wreck the street. Then use what is left of it.", Vector2(262, 37), 19, DIM)
	_button(Rect2(1160, 24, 80, 38), "quit", "Quit", false, 17)
	_button(Rect2(940, 24, 206, 38), "map", "L   Map: %s" % main.map.capitalize(), false, 17)
	_person(0, Rect2(40, 82, 590, 330))
	_person(main.slot, Rect2(650, 82, 590, 330))
	for i in [1, 2, 3]:  # up to three rivals
		var who: String = main.pick(i)
		var tab := Rect2(650 + (i - 1) * 199, 416, 192, 32)
		buttons.append([tab, "side:%d" % i])
		_card(tab, LIFT.lightened(0.12) if _over(tab) else LIFT if main.slot == i else Color(CARD, 0.94), 8, GOLD if main.row == i else Color.TRANSPARENT, 2)
		Text.put(self, "+ Add CPU %d" % i if who == "" else "CPU %d   %s" % [i, main.tuning.fighters[who].name], tab.get_center() - Vector2(0, 10), 16, DIM if who == "" else Color.WHITE, 0.5, true)
	var rival: bool = main.row in [1, 2, 3]
	Text.put(self, "Choose CPU %d" % main.row if rival else "Choose your fighter", Vector2(335, 420), 20, GOLD, 0.5, true)
	var groups := [["FIGHTERS", GOLD], ["SPECIAL", Color(main.tuning.classes.special.color)], ["IN DEVELOPMENT", DIM]]
	for who in main.tuning.fighters:
		var person: Dictionary = main.tuning.fighters[who]
		groups[2 if person.has("dev") else 1 if person.main == "special" else 0].append(who)
	groups = groups.filter(func(g): return g.size() > 2)
	var w := minf(176.0, (1200.0 - 28.0 * (groups.size() - 1)) / main.tuning.fighters.size() - 10.0)
	var at: float = 640 - (main.tuning.fighters.size() * (w + 10) - 10 + 28.0 * (groups.size() - 1)) / 2.0
	for g in groups:
		Text.put(self, g[0], Vector2(at + 2, 450), 13, g[1], 0.0, true)
		draw_rect(Rect2(at, 466, (g.size() - 2) * (w + 10) - 10, 2), Color(g[1], 0.5))
		for who in g.slice(2):
			_tile(who, Rect2(at, 470, w, 138))
			at += w + 10
		at += 28
	Text.put(self, "CPU level", Vector2(40, 636), 18, DIM)
	for i in main.LEVELS.size():
		var l: String = main.LEVELS[i]
		var r := Rect2(136 + i * 102, 624, 96, 46)
		buttons.append([r, "level:" + l])
		var on: bool = main.level == l
		_card(r, Color("5470e8") if on else LIFT.lightened(0.15) if _over(r) else LIFT, 12, GOLD if on and main.row == 4 else Color.WHITE if _over(r) else Color.TRANSPARENT, 3)
		Text.put(self, l.capitalize(), r.get_center() - Vector2(0, 12), 19, Color.WHITE if on else DIM, 0.5, true)
	var hx := 568.0
	for part in [["A", "D"], "Change", ["W", "S"], "Next row", ["J"], "Fight"]:
		if part is Array:
			for k in part:
				hx += _key(k, Vector2(hx, 634)) + 4
		else:
			Text.put(self, part, Vector2(hx + 2, 637), 16, DIM)
			hx += Text.width(part, 16) + 20
	_button(Rect2(980, 616, 260, 62), "fight", "FIGHT", true, 28, main.row == 5)


func _person(side: int, r: Rect2) -> void:
	var who: String = main.pick(side)
	if who == "":
		buttons.append([r, "side:%d" % side])
		_card(r, Color(CARD, 0.94), 20, GOLD if main.row == side else DIM if _over(r) else Color(1, 1, 1, 0.15), 3 if main.row == side else 1)
		Text.put(self, "+ Add CPU %d" % side, r.get_center() - Vector2(0, 34), 34, Color.WHITE, 0.5, true)
		Text.put(self, "A or D, or a click. Up to four fight, everyone for themselves.", r.get_center() + Vector2(0, 14), 17, DIM, 0.5)
		return
	var row: Dictionary = main.tuning.fighters[who]
	var skin: int = main.skin(side)
	var col := View.other(Color(row.color), skin)
	var on: bool = main.row == side
	buttons.append([r, "side:%d" % side])
	_card(r, Color(CARD, 0.94), 20, GOLD if on else DIM if _over(r) else Color(1, 1, 1, 0.15), 3 if on or _over(r) else 1)
	_card(Rect2(r.position + Vector2(14, 14), Vector2(262, r.size.y - 28)), col.darkened(0.68), 10)
	var center := r.position + Vector2(145, 161)
	draw_circle(center, 115, Color(col, 0.24))
	for j in 3:
		var start: float = main.view.clock * 0.008 + j * TAU / 3
		draw_arc(center, 122, start, start + 1.8, 32, Color(col.lightened(0.4), 0.55), 2, true)
	_card(Rect2(r.position + Vector2(24, 24), Vector2(62, 26)), GOLD if side == 0 else LIFT, 13)
	Text.put(self, "YOU" if side == 0 else "CPU" if main.roster().size() <= 2 else "CPU %d" % side, r.position + Vector2(55, 27), 15, BASE if side == 0 else Color.WHITE, 0.5, true)
	draw_colored_polygon(main.view._oval(r.position + Vector2(145, 286), Vector2(76, 13)), Color(0, 0, 0, 0.3))
	var body := _body(who, main.look(side), skin, 1.0 if side == 0 else -1.0)
	var fine: float = body.get_size().x / Rig.SIZE.x
	draw_texture_rect_region(body, Rect2(r.position + Vector2(15, 30), Vector2(260, 264)), Rect2((Rig.FEET - Vector2(47.3, 93)) * fine, Vector2(94.5, 96) * fine))
	if row.has("alt"):
		_button(Rect2(r.position + Vector2(180, 22), Vector2(90, 26)), "skin:%d" % side, "K  Skin %d/2" % (2 if main.second[side] else 1), false, 15)
	if side > 1:
		_button(Rect2(r.end.x - 96, r.position.y + 14, 84, 26), "drop:%d" % side, "Remove", false, 14)
	var p := r.position + Vector2(298, 16)
	Text.put(self, row.name, p, 36, Color.WHITE, 0.0, true)
	Text.put(self, row.title, p + Vector2(0, 44), 17, col.lightened(0.5))
	Text.put(self, row.note, p + Vector2(0, 68), 15, DIM)
	for i in 2:
		var cls: String = row.main if i == 0 else row.sub
		var y := 98 + i * 58
		if cls == "":
			continue
		var cfg: Dictionary = main.tuning.classes[cls]
		var c := Color(cfg.color)
		_card(Rect2(p + Vector2(0, y), Vector2(276, 52)), c.darkened(0.45) if i == 0 else Color(LIFT, 0.45), 12, c if i == 0 else Color.TRANSPARENT)
		_card(Rect2(p + Vector2(8, y + 8), Vector2(36, 36)), c.darkened(0.15 if i == 0 else 0.6), 10)
		Gear.icon(self, cls, p + Vector2(26, y + 26), 13 if i == 0 else 10, Color.WHITE if i == 0 else DIM)
		Text.put(self, cfg.name, p + Vector2(54, y + (5 if i == 0 else 9)), 22 if i == 0 else 15, Color.WHITE if i == 0 else DIM, 0.0, true)
		var role_note: String = "Close combat. Launchers and strings." if i == 0 and row.main == "warrior" else cfg.note
		Text.put(self, role_note, p + Vector2(54, y + 30), 13, Color(1, 1, 1, 0.8) if i == 0 else DIM)
	var index := 0
	for key in ["k", "ku", "super"]:
		var move: Dictionary = row.get("own", {}).get(key, main.tuning.classes[row.sub if key in row.sub_moves else row.get("kit", row.main)].moves[key])
		var line := p + Vector2(0, 216 + 29 * index)
		_card(Rect2(line, Vector2(58, 24)), col.darkened(0.52), 4)
		Text.put(self, ["K", "W+K", "L"][index], line + Vector2(29, 3), 14, Color.WHITE, 0.5, true)
		Text.put(self, move.name.capitalize(), line + Vector2(68, 2), 16, GOLD if index == 2 else Color.WHITE, 0.0, true)
		index += 1


func _tile(who: String, r: Rect2) -> void:
	var row: Dictionary = main.tuning.fighters[who]
	if row.has("dev"):  # to be seen, not chosen
		_card(r, Color(CARD, 0.6), 14, Color(1, 1, 1, 0.08), 1)
		_face(who, row.look, Rect2(r.position + Vector2(12, 12), Vector2(88, 88)), 0, true)
		_card(r, Color(BASE, 0.62), 14)
		Text.put(self, row.name, r.position + Vector2(14, 108), 20, DIM, 0.0, true)
		return
	buttons.append([r, "pick:" + who])
	var side: int = main.row if main.row < 4 else 0
	var mine: bool = main.pick(side) == who
	_card(r, LIFT.lightened(0.12) if _over(r) else Color(CARD, 0.94), 14, GOLD if mine and main.row < 4 else DIM if _over(r) else Color(1, 1, 1, 0.15), 3 if mine or _over(r) else 1)
	if mine and main.row < 4:
		draw_rect(Rect2(r.position + Vector2(12, 103), Vector2(r.size.x - 24, 2)), GOLD)
	_face(who, main.look(side) if mine else row.look, Rect2(r.position + Vector2(12, 12), Vector2(88, 88)), 0, true)
	for i in 2:
		var cls: String = row.main if i == 0 else row.sub
		if cls == "":
			continue
		var at := r.position + Vector2(r.size.x - 32, 34 + i * 44)
		_card(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color(main.tuning.classes[cls].color).darkened(0.2 if i == 0 else 0.5), 10)
		Gear.icon(self, cls, at, 12 if i == 0 else 10, Color.WHITE)
	Text.put(self, row.name, r.position + Vector2(14, 108), 20, Color.WHITE, 0.0, true)
	var tags := []
	for i in main.picks.size():
		if main.picks[i] == who:
			tags.append("YOU" if i == 0 else "CPU" if main.roster().size() <= 2 else str(i))
	Text.put(self, " ".join(tags), r.position + Vector2(r.size.x - 14, 113), 13, GOLD, 1.0, true)


# ---- pause and result -----------------------------------------------------
func _pause() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, 0.72))
	var f = main.world.fighters[0]
	_card(Rect2(60, 56, 1160, 608), Color(CARD, 0.98), 22)
	Text.put(self, "Paused", Vector2(92, 74), 36, GOLD, 0.0, true)
	Text.put(self, "ESC", Vector2(310, 90), 15, DIM, 1.0, true)
	var y := 130.0
	for b in [["resume", "Resume"], ["restart", "Restart"], ["select", "Change fighters"], ["full", "Full screen"], ["sound", "Sound: %d%%" % roundi(main.volume * 100) if main.volume > 0 else "Sound: off"], ["fine", "Graphics: high" if main.fine else "Graphics: low"]]:
		_button(Rect2(92, y, 220, 43), b[0], b[1], b[0] == "resume", 18)
		y += 49
	var tips := [["H"], "Block. In time: parry", ["H", "A/D"], "Roll", ["SPACE"], "Again in the air", ["S", "SPACE"], "Drop down", ["U"], "Take, lift, throw", ["M"], "Sound on or off"]
	if f.me.get("role_combo", false):
		tips = [["H"], "Block or parry", ["H", "A/D"], "Roll", ["U"], "Take, lift, throw"]
		var routes: Array = f.combo_routes()
		var title: String = f.me.main.to_upper() + " COMBOS"
		if not f.loan.is_empty():
			title = "COPIED K  /  J COMBOS"
			routes = []
		Text.put(self, title, Vector2(92, 536), 15, GOLD, 0.0, true)
		var lines := ["J  J  W+J  J  J", "S+J  W+J  J  J", "A/D+J  J  J  K" if f.loan.is_empty() else "J  J  J  A/D+J"]
		if not routes.is_empty():
			lines.clear()
			for route in routes:
				lines.append("  ".join(route.map(func(m): return COMBO_KEYS[m])))
		for i in lines.size():
			Text.put(self, lines[i], Vector2(92, 561 + (18 if lines.size() > 4 else 20 if lines.size() > 3 else 23) * i), 15, Color.WHITE)
	y += 6
	for i in range(0, tips.size(), 2):
		var x := 92.0
		for k in tips[i]:
			x += _key(k, Vector2(x, y)) + 4
		Text.put(self, tips[i + 1], Vector2(x + 6, y + 3), 15, DIM)
		y += 34
	_moves(f, Rect2(344, 80, 846, 560))


## Every move of this fighter. Greyed out = the limb it needs is gone.
func _moves(f, r: Rect2) -> void:
	_card(r, LIFT.darkened(0.2), 16)
	Text.put(self, f.me.name + "'s moves", r.position + Vector2(18, 10), 24, Color.WHITE, 0.0, true)
	Text.put(self, "REQUIRES", r.position + Vector2(370, 20), 13, GOLD, 0.0, true)
	Text.put(self, "EFFECT  /  COOLDOWN", r.position + Vector2(828, 20), 13, GOLD, 1.0, true)
	draw_rect(Rect2(r.position + Vector2(16, 46), Vector2(814, 2)), LIFT)
	var rows := MOVE_ROWS.duplicate()
	if f.cfg.moves.has("kp"):
		rows.push_back(["HOLD L", "kp"])
	if f.cfg.moves.ku.has("again"):
		rows.insert(rows.find(["W+K", "ku"]) + 1, ["W+K AGAIN", f.cfg.moves.ku.again])
	if f.cfg.moves.has("ld"):
		rows.append(["S+L", "ld"])
		rows.append(["WASD+L" if f.cfg.moves.lf.has("sic") else "A/D+L", "lf"])
	for copy in f.loot:
		rows.append([{"kp": "W+L", "ld": "S+L", "lf": "A/D+L"}.get(copy.from, "L"), copy.from])
	if f.me.has("passive"):
		rows.push_front(["S+J, FULL", f.me.passive.finisher])
		rows.push_front(["J, MARKED", f.me.passive.move])
	if main.world.t.stage.has("props"):
		rows.append(["J, WRECK", "js2"])
	var gap := 466.0 / rows.size()
	for i in rows.size():
		var y := r.position.y + 58 + i * gap
		var copy: Dictionary = f.stolen if rows[i][1] == "super" else f.copy_for(rows[i][1]) if rows[i][1] in ["kp", "ld", "lf"] else {}
		var m: Dictionary = f.move_for(rows[i][1]) if copy.is_empty() else copy
		var ok: bool = f.can_use(rows[i][1]) if copy.is_empty() else f.able(copy.needs)
		var locked: bool = f.might < m.get("level", 0)
		var band := Rect2(r.position.x + 8, y - 3, r.size.x - 16, gap - 2)
		if _over(band) or i % 2 == 0:
			_card(band, Color(GOLD, 0.19) if _over(band) else Color(BASE, 0.33), 4)
		_key(rows[i][0], Vector2(r.position.x + 16, y))
		var cls: String = f.me.main if m.cls == f.cls else m.cls  # his own class, not the one his moves are built from
		Gear.icon(self, cls, Vector2(r.position.x + 134, y + 13), 9, Color(main.tuning.classes[cls].color))
		Text.put(self, m.name.capitalize(), Vector2(r.position.x + 156, y - 1), 18, Color.WHITE if ok else Color("a0abc3"))
		Text.put(self, "needs the power light" if locked else NEEDS[m.needs], Vector2(r.position.x + 370, y + 3), 14, DIM if ok else LEVEL_COLOR[2])
		var info: String = "beats block" if rows[i][1] == "throw" else "hits the " + {"torso": "body"}.get(m.part, m.part)
		var c := DIM
		if m.has("info"):
			info = m.info
		elif m.get("realm", {}).get("style") == "shrine":
			info = "8 s of cuts, 4 light both seals"
		elif m.has("split"):
			info = "bisect along the line"
		elif m.has("web"):
			info = "root, gain Rend, call idle beasts" if f.me.has("kiln") else "root both sides, gain rend"
		elif m.has("phantom"):
			info = "once a life: %d life, fights beside him" % m.phantom.hp
		elif m.has("sic"):
			info = "claws the nearest; close by, bites and copies K"
		elif m.has("order"):
			info = "the Phantom fires, throws far"
		elif m.has("after"):
			info = "combo thrust, dash cuts twice" if f.vigorous() and rows[i][1] == "kf" and f.loan.is_empty() else "a second cut 0.4 s later"
		elif m.has("dispel"):
			info = "pierces magic guards, stops specials %.1f s" % (m.mute / 60.0)
		elif m.has("pass"):
			info = "run past, cut from behind"
		elif m.has("frenzy"):
			info = "%d s: faster, dash out of any blow" % (m.frenzy["for"] / 60)
		elif m.has("reel") and not m.has("whirl"):
			info = "hook, pull in, knee"
		elif m.has("reel"):
			info = "spend 3 marks to pull both sides"
		elif m.has("armored_damage"):
			info = "rend, stronger vs armour"
		elif m.has("brand"):
			info = "split seal" if m.brand == 1 else "rend seal"
		elif m.has("kindled"):
			info = "both seals ignite white fire"
		elif m.get("shot", {}).has("snap"):
			info = "bind, then blast at the crossing"
		elif m.has("fold"):
			info = "after Blue Elbow: Red Backfist"
		elif m.has("through"):
			info = "release at white ring to pierce"
		elif f.focused() and rows[i][1] == "j3":
			info = "pull twice, launch, gain focus"
		elif m.get("shot", {}).has("fusion"):
			info = "tap again to recall Red, then J" if f.focused() else "Red Palm or Purple after S+K"
		elif m.get("shot", {}).get("kind") == "blue":
			info = "Blue Elbow up close, orb at range"
		elif m.get("realm", {}).has("aftershock"):
			info = "8 s: slows, wounds the head, drains focus"
		elif m.has("realm"):
			info = "9 s: sure hits; touch a sword, or L near it" if m.realm.has("blades") else "sure hits inside a black wall"
		elif m.has("cone"):
			info = "hold L to draw, one great blast"
		elif m.has("beasts"):
			info = "spent this match" if f.pair_called else "one pact per match"
		elif m.has("steal"):
			info = "take their L moves, use one"
		elif m.has("whirl"):
			info = "spin, recharge dive, extend stolen L"
		elif m.has("drain"):
			info = "heal more vs bound foes"
		elif m.has("slip"):
			info = "a dash nothing can hit"
		elif m.has("zip"):
			info = "in the air: any way + K"
		elif m.has("slow"):
			info = "slows, then blows up"
		elif m.has("boom") and m.boom.has("self"):
			info = "blast hits you too"
		elif m.has("flurry"):
			info = "%d cuts if the first one lands%s" % [m.flurry.spots.size() + 2, ", %d shadow" % m.cost if m.has("cost") else ""]
		elif m.has("swap"):
			info = "swap with farthest ally ahead"
		elif m.has("rule"):
			info = "pulls a rival or a limb; in the air lifts you"
		elif m.has("muster"):
			info = "Iris, Ant, then Big Lion"
		elif m.has("night"):
			info = "nearby shadows deal +50%"
		elif m.has("sever"):
			info = "cuts a broken " + ("limb" if m.sever == "any" else m.sever)
			c = LEVEL_COLOR[2].lightened(0.25)
		if f.vigorous() and m.has("cost"):
			info += "  ·  %d energy" % m.cost
		if not copy.is_empty():
			info = "stolen: pick one, %d%% strength" % roundi(copy.echo * 100)
		elif m.has("bar"):
			info += "  ·  %d%% super" % m.bar
		if m.has("cooldown"):
			info += "  ·  %.1f s" % (m.cooldown / 60.0)
		Text.put(self, info, Vector2(r.end.x - 18, y + 3), 14, c, 1.0)
	var heal: Dictionary = f.mender
	var hy := r.position.y + 58 + rows.size() * gap
	var can: bool = f.able(heal.needs)
	_key("S+H", Vector2(r.position.x + 16, hy))
	Gear.icon(self, f.me.main, Vector2(r.position.x + 134, hy + 13), 9, LEVEL_COLOR[0])
	Text.put(self, heal.name.capitalize(), Vector2(r.position.x + 156, hy - 1), 18, Color.WHITE if can else Color("a0abc3"))
	Text.put(self, NEEDS[heal.needs], Vector2(r.position.x + 370, hy + 3), 14, DIM if can else LEVEL_COLOR[2])
	Text.put(self, "%s  ·  %.1f s" % ["limbs back at once, the head pays" if heal.has("whole") else "hold to heal, grows limbs back" if heal.regrow > 0 else "hold to heal", heal.cooldown / 60.0], Vector2(r.end.x - 18, hy + 3), 14, LEVEL_COLOR[0], 1.0)


func _result() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, 0.6))
	var w = main.world
	var won: bool = w.winner == 0
	_card(Rect2(320, 150, 640, 420), Color(CARD, 0.98), 24, LIFT)
	draw_rect(Rect2(544, 150, 192, 4), GOLD if won else DIM)
	draw_rect(Rect2(344, 256, 592, 2), LIFT)
	Text.put(self, "You win!" if won else "Draw" if w.winner < 0 else "You lose", Vector2(640, 170), 48, GOLD if won else Color.WHITE, 0.5, true)
	Text.put(self, "%s   ·   %d:%02d" % [main.level.capitalize() + " CPU", main.length / 3600, main.length / 60 % 60], Vector2(640, 230), 17, DIM, 0.5)
	var n: int = w.fighters.size()
	var at_x := func(k: int) -> float: return 700.0 + k * 170.0 if n == 2 else 888.0 - (n - 1 - k) * 108.0
	for k in n:
		Text.put(self, w.fighters[k].me.name, Vector2(at_x.call(k), 267), 20, main.view.tint(k).lightened(0.48), 0.5, true)
	var rows := [["Lives left", "lives"], ["Damage dealt", "dealt"], ["Bones broken", "broken"], ["Limbs cut off", "cut"]]
	for i in 4:
		var y := 304 + i * 38
		if i % 2 == 0:
			_card(Rect2(344, y - 5, 592, 36), Color(1, 1, 1, 0.05), 10)
		Text.put(self, rows[i][0], Vector2(364, y), 19, DIM)
		var scores: Array = w.fighters.map(func(f): return int(f.lives if i == 0 else f.stats[rows[i][1]]))
		for k in n:
			var score: int = scores[k]
			Text.put(self, str(score), Vector2(at_x.call(k), y - 1), 21, GOLD if score == scores.max() and scores.count(score) == 1 else Color.WHITE, 0.5, true)
	_button(Rect2(344, 488, 330, 58), "restart", "Rematch  (J)", true, 22)
	_button(Rect2(686, 488, 250, 58), "select", "Change fighters")
