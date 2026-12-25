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
const BASE := Color("12141d")
const CARD := Color("1d2130")
const LIFT := Color("2b3147")
const DIM := Color("9aa3bd")
const GOLD := Color("ffcf4a")
const LEVEL_COLOR := [Color("4fd08a"), Color("ffc83c"), Color("ff5548"), Color("5a6078")]
const PART := {"head": "HEAD", "torso": "BODY", "arm_l": "ARM", "arm_r": "ARM", "leg_l": "LEG", "leg_r": "LEG"}
const NEEDS := {"weapon": "needs the weapon arm", "off": "needs the other arm", "both": "needs both arms", "arm": "needs an arm", "legs": "needs both legs", "none": ""}
const MOVE_ROWS := [
	["J J J", "j3"], ["A/D+J", "jf"], ["W+J", "ju"], ["S+J", "jd"], ["AIR S+J", "jad"],
	["K", "k"], ["A/D+K", "kf"], ["W+K", "ku"], ["S+K", "kd"], ["L+J", "throw"], ["J+K", "super"],
]

var main
var buttons: Array = []    ## [Rect2, action] of what is on screen now
var _people := {}          ## a standing body for each person and colour, made when first shown
var _box := StyleBoxFlat.new()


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
	_card(r, c, 12, GOLD if on else Color.TRANSPARENT, 3)
	Text.put(self, s, r.get_center() - Vector2(0, size * 0.62), size, BASE if strong else Color.WHITE, 0.5, true)


func _key(s: String, at: Vector2) -> float:
	var w := maxf(26.0, Text.width(s, 15, true) + 14)
	_card(Rect2(at + Vector2(0, 3), Vector2(w, 25)), Color("8790aa"), 6)
	_card(Rect2(at, Vector2(w, 25)), Color("f0f3fa"), 6)
	Text.put(self, s, at + Vector2(w / 2, 3), 15, BASE, 0.5, true)
	return w


func _bar(r: Rect2, u: float, c: Color) -> void:
	_card(r, Color(0, 0, 0, 0.45), int(r.size.y / 2))
	if u > 0.02:
		_card(Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * minf(u, 1.0)), r.size.y)), c, int(r.size.y / 2))


## A class name with its sign. The main class (on) stands out in its colour, the other stays grey.
func _chip(cls: String, at: Vector2, on: bool) -> float:
	var cfg: Dictionary = main.tuning.classes[cls]
	var c := Color(cfg.color)
	var w := 40 + Text.width(cfg.name, 15, true)
	_card(Rect2(at, Vector2(w, 28)), c.darkened(0.25) if on else Color(1, 1, 1, 0.08), 14, c.lightened(0.45) if on else Color.TRANSPARENT)
	var ink := Color.WHITE if on else DIM
	Gear.icon(self, cls, at + Vector2(16, 14), 9, ink)
	Text.put(self, cfg.name, at + Vector2(30, 5), 15, ink, 0.0, true)
	return w


## The live picture of someone standing there.
func _body(who: String, skin: int, side: float) -> Texture2D:
	var key := "%s%d%d" % [who, skin, int(side)]
	if not _people.has(key):
		var row: Dictionary = main.tuning.fighters[who]
		var c := Color(row.color)
		_people[key] = Rig.new(row.look, View.other(c) if skin == 1 else c, "", {}, row.get("fists", false))
		add_child(_people[key])
	_people[key].render_target_update_mode = SubViewport.UPDATE_ONCE  # only while someone looks at it
	_people[key].stand(main.view.clock, side)
	return _people[key].get_texture()


func _face(who: String, r: Rect2, skin: int, look_right: bool) -> void:
	var c := Color(main.tuning.fighters[who].color)
	_card(r, (View.other(c) if skin == 1 else c).darkened(0.5), 10)
	var part := (r.size - Vector2(4, 4)) / 2.0
	draw_texture_rect_region(_body(who, skin, 1.0 if look_right else -1.0), r.grow(-2), Rect2(Rig.FEET + Vector2(0, -62) - part / 2.0, part))


# ---- fight ----------------------------------------------------------------
func _fight() -> void:
	var w = main.world
	for f in w.fighters:
		_plate(f, f.id == 1)
	if w.frame < 130:
		Text.put(self, "PRACTICE" if w.practice else "READY" if w.frame < 70 else "FIGHT!", Vector2(640, 215), 64, GOLD, 0.5, true, 14)
	if w.practice:
		_drill()
	elif w.frame < 600 and main.rounds == 0 and main.screen == "fight":
		var row := [["A", "D"], "Move", ["SPACE"], "Jump", ["J"], "Attack", ["K"], "Special", ["L"], "Block", ["U"], "Take, throw", ["S", "L"], "Heal", ["SHIFT"], "Dash", ["ESC"], "All moves"]
		_card(Rect2(48, 662, 1184, 42), Color(BASE, 0.82), 21)
		var x := 66.0
		for part in row:
			if part is Array:
				for k in part:
					x += _key(k, Vector2(x, 669)) + 4
			else:
				Text.put(self, part, Vector2(x + 2, 672), 16)
				x += Text.width(part, 16) + 22


## Training: what the keys 1 to 5 change, and what the blows add up to.
func _drill() -> void:
	var d: Dictionary = main.drill
	var x := 48.0
	for b in [["1", "Power %d" % main.world.fighters[0].might, "power"], ["2", "Rival " + main.RIVALS[d.rival], "rival"], ["3", "No waiting: %s" % ("on" if d.free else "off"), "free"], ["4", "Break their limbs", "break"], ["5", "Reset", "reset"]]:
		var r := Rect2(x, 662, 60 + Text.width(b[1], 16), 42)
		buttons.append([r, "drill:" + b[2]])
		_card(r, LIFT if _over(r) else Color(BASE, 0.86), 21)
		_key(b[0], Vector2(x + 12, 669))
		Text.put(self, b[1], Vector2(x + 46, 672), 16)
		x += r.size.x + 10
	_card(Rect2(x, 662, 1232 - x, 42), Color(BASE, 0.86), 21)
	Text.put(self, "Hit %.1f   ·   Combo %d, %.1f   ·   Best %.1f" % [d.last, d.hits, d.sum, d.best], Vector2((x + 1232) / 2.0, 672), 16, GOLD, 0.5)


func _plate(f, right: bool) -> void:
	var col: Color = main.view.tint(f.id)
	var x := 1280.0 - 20 - 430 if right else 20.0
	_card(Rect2(x, 16, 430, 112), Color(BASE, 0.86), 16)
	_card(Rect2(x + (424.0 if right else 0.0), 34, 6, 76), col, 3)
	_face(f.who, Rect2(x + 330 if right else x + 16, 28, 84, 88), main.view.skins[f.id], not right)
	for k in 2:  # power and armour levels, on the portrait
		var have: int = [f.might, f.armor][k]
		for i in 2:
			var c := Vector2((x + 330 if right else x + 16) + 12 + k * 46 + i * 15, 107)
			var pal: Color = [Color("ffd850"), Color("60f0d0")][k]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(7, 0), c + Vector2(0, 8), c + Vector2(-7, 0)]), BASE)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5.5), c + Vector2(4.8, 0), c + Vector2(0, 5.5), c + Vector2(-4.8, 0)]), pal if i < have else Color(pal, 0.18))
	var tx := x + 88 if right else x + 114
	Text.put(self, f.me.name, Vector2(tx, 24), 25, Color.WHITE, 0.0, true)
	var lives := int(main.tuning.global.lives)
	for i in lives:
		var c := Vector2(tx + 226 - i * 22, 41)
		draw_circle(c, 8, Color(1, 1, 1, 0.12), true, -1.0, true)
		if i < f.lives:
			draw_circle(c, 7, col, true, -1.0, true)
	var cx := tx
	cx += _chip(f.me.main, Vector2(cx, 58), true) + 6
	if f.me.sub != "":
		_chip(f.me.sub, Vector2(cx, 58), false)
	var full: bool = f.meter >= 100.0
	_bar(Rect2(tx, 98, 236, 14), f.meter / 100.0, Color.WHITE if full and main.view.clock / 8 % 2 == 0 else GOLD if full else Color("6f8cff"))
	Text.put(self, "SUPER READY  J+K" if full else "ENERGY", Vector2(tx + 118, 98), 11, BASE if full else Color(1, 1, 1, 0.75), 0.5, true)
	_doll(f, Vector2(x + 46 if right else x + 390, 24), 1.0)

	# what the wounds do, in numbers
	var stats := [["SPEED", f.speed_mult()], ["POWER", f.power()], ["BALANCE", 1.0 - f.frail()]]
	for i in 3:
		var r := Rect2(x + i * 145, 134, 140, 26)
		var u: float = stats[i][1]
		var c := Color("ff5548").lerp(Color("ffc83c"), clampf((u - 0.4) / 0.3, 0, 1)).lerp(Color("4fd08a"), clampf((u - 0.7) / 0.25, 0, 1))
		_card(r, Color(BASE, 0.82), 13)
		_card(Rect2(r.position, Vector2(maxf(26, 140 * u), 26)), Color(c, 0.32), 13)
		Text.put(self, stats[i][0], r.position + Vector2(12, 6), 12, Color.WHITE, 0.0, true)
		Text.put(self, "%d%%" % roundi(u * 100), r.position + Vector2(128, 4), 16, c, 1.0, true)
	var said := {}
	for l in f.LIMBS:
		var lv: int = f.level(l)
		if lv >= 2:
			var key: String = PART[l] + (" LOST" if lv == 3 else " BROKEN")
			said[key] = said.get(key, 0) + 1
	for no in [["NO ATTACK", f.can_use("j1")], ["NO SPECIAL", f.able(f.cfg.moves.k.needs)], ["NO BLOCK", f.can_guard()], ["CAN'T WALK", not f.downed()]]:
		if not no[1]:
			said[no[0]] = 1
	_cooling(f, x)
	var y := 198.0
	var px := x + 430 if right else x
	for key in said:
		var s: String = key + (" x2" if said[key] == 2 else "")
		var w := Text.width(s, 13, true) + 20
		if (px - w < x) if right else (px + w > x + 430):
			px = x + 430 if right else x
			y += 27
		_card(Rect2(px - w if right else px, y, w, 23), Color("7c2430") if not key.ends_with("BROKEN") else Color("a4521c"), 11)
		Text.put(self, s, Vector2(px - w / 2 if right else px + w / 2, y + 4), 13, Color.WHITE, 0.5, true)
		px += -w - 5 if right else w + 5


## Moves that take time to come back, and healing. A full chip is ready.
func _cooling(f, x: float) -> void:
	var all := []
	for k in [["K", "k"], ["SIDE K", "kf"], ["W+K", "ku"], ["S+K", "kd"], ["HOLD K" if f.stolen.is_empty() else "%s %d" % [f.stolen.name, ceili(f.stolen_left / 60.0)], "kp"]]:
		if not f.cfg.moves.has(k[1]):
			continue
		var wait: float = f.cfg.moves[k[1]].get("cooldown", 0)
		if wait > 0:
			if k[1] == "ku" and f.again > 0:  # the second half waits for nothing
				all.append(["W+K AGAIN", 0, wait, Color("38c8a0"), true])
				continue
			all.append([k[0], f.cool.get(k[1], 0), wait, Color("6f8cff"), f.can_use(k[1])])
	all.append(["S+L HEAL", f.mend_cd, f.mender.cooldown, LEVEL_COLOR[0], f.able(f.mender.needs)])
	var w: float = (430.0 - 5.0 * (all.size() - 1)) / all.size()
	for i in all.size():
		var a: Array = all[i]
		var r := Rect2(x + i * (w + 5), 166, w, 24)
		var ok: bool = a[1] == 0 and a[4]
		_card(r, Color(BASE, 0.82), 12)
		if a[4]:
			_card(Rect2(r.position, Vector2(maxf(24, w * (1.0 - a[1] / a[2])), 24)), Color(a[3], 0.75 if ok else 0.25), 12)
		var s: String = a[0] if a[1] == 0 else "%s  %.1f" % [a[0], a[1] / 60.0]
		var big := 13
		while big > 8 and Text.width(s, big, true) > w - 10.0:  # the name of a copied move can be long
			big -= 1
		Text.put(self, s, r.get_center() - Vector2(0, big * 0.62), big, Color.WHITE if ok else DIM, 0.5, true)


## The body, seen from the front: green, yellow, red, outline only when gone. It empties as it is worn down.
func _doll(f, p: Vector2, k: float) -> void:
	var parts := {"head": Rect2(-9, 0, 18, 18), "torso": Rect2(-12, 21, 24, 32), "arm_l": Rect2(-22, 21, 8, 31), "arm_r": Rect2(14, 21, 8, 31), "leg_l": Rect2(-12, 56, 11, 36), "leg_r": Rect2(1, 56, 11, 36)}
	for l in parts:
		var r := Rect2(p + parts[l].position * k, parts[l].size * k)
		var lv: int = f.level(l)
		var c: Color = LEVEL_COLOR[lv]
		if lv == 2 and main.view.clock / 12 % 2 == 0:
			c = c.lightened(0.3)
		if lv == 3:
			_card(r, Color(0, 0, 0, 0.3), 4, LEVEL_COLOR[3], 1)
			draw_line(r.position + Vector2(1, 4), r.end - Vector2(1, 4), LEVEL_COLOR[2], 2, true)
		else:
			_card(r, c.darkened(0.65), 8 if l == "head" else 4)
			var left: float = r.size.y * (1.0 - f.wounds[l] / 100.0)
			if left > 1.0:
				_card(Rect2(r.position + Vector2(0, r.size.y - left), Vector2(r.size.x, left)), c, 8 if l == "head" and left > 12 else 4)


# ---- select ---------------------------------------------------------------
func _backdrop(dark: float) -> void:
	main.view.arena.backdrop(self, Vector2(sin(main.view.clock * 0.002) * 120.0, 0), 0.9, main.view.clock)
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, dark))


func _select() -> void:
	_backdrop(0.72)
	Text.put(self, "LIMBFALL", Vector2(40, 18), 42, Color.WHITE, 0.0, true)
	Text.put(self, "Break them. Then knock them off.", Vector2(262, 37), 19, DIM)
	_button(Rect2(1160, 24, 80, 38), "quit", "Quit", false, 17)
	for side in 2:
		_person(side, Rect2(40 + side * 610, 82, 590, 330))
	var people: Array = main.tuning.fighters.keys()
	Text.put(self, "Choose %s fighter" % ("your" if main.row != 1 else "the rival's"), Vector2(640, 424), 17, DIM, 0.5)
	var w := minf(176.0, 1212.0 / people.size() - 12.0)
	var x0 := 640 - (people.size() * (w + 12) - 12) / 2.0
	for i in people.size():
		_tile(people[i], Rect2(x0 + i * (w + 12), 452, w, 146))
	Text.put(self, "CPU level", Vector2(40, 636), 18, DIM)
	for i in main.LEVELS.size():
		var l: String = main.LEVELS[i]
		var r := Rect2(136 + i * 102, 624, 96, 46)
		buttons.append([r, "level:" + l])
		var on: bool = main.level == l
		_card(r, Color("5470e8") if on else LIFT.lightened(0.15) if _over(r) else LIFT, 12, GOLD if on and main.row == 2 else Color.TRANSPARENT, 3)
		Text.put(self, l.capitalize(), r.get_center() - Vector2(0, 12), 19, Color.WHITE if on else DIM, 0.5, true)
	var hx := 568.0
	for part in [["A", "D"], "Change", ["W", "S"], "Next row", ["J"], "Fight"]:
		if part is Array:
			for k in part:
				hx += _key(k, Vector2(hx, 634)) + 4
		else:
			Text.put(self, part, Vector2(hx + 2, 637), 16, DIM)
			hx += Text.width(part, 16) + 20
	_button(Rect2(980, 616, 260, 62), "fight", "FIGHT", true, 28, main.row == 3)


func _person(side: int, r: Rect2) -> void:
	var who: String = main.picks[side]
	var row: Dictionary = main.tuning.fighters[who]
	var skin := 1 if side == 1 and main.picks[0] == who else 0
	var col := View.other(Color(row.color)) if skin == 1 else Color(row.color)
	var on: bool = main.row == side
	buttons.append([r, "side:%d" % side])
	_card(r, Color(CARD, 0.94), 20, GOLD if on else Color(1, 1, 1, 0.07), 3 if on else 1)
	_card(Rect2(r.position + Vector2(14, 14), Vector2(262, r.size.y - 28)), col.darkened(0.45), 14)
	_card(Rect2(r.position + Vector2(24, 24), Vector2(62, 26)), GOLD if side == 0 else LIFT, 13)
	Text.put(self, "YOU" if side == 0 else "CPU", r.position + Vector2(55, 27), 15, BASE if side == 0 else Color.WHITE, 0.5, true)
	draw_colored_polygon(main.view._oval(r.position + Vector2(145, 286), Vector2(76, 13)), Color(0, 0, 0, 0.3))
	draw_texture_rect_region(_body(who, skin, 1.0 if side == 0 else -1.0), Rect2(r.position + Vector2(15, 30), Vector2(260, 264)), Rect2(Rig.FEET - Vector2(47.3, 93), Vector2(94.5, 96)))
	var p := r.position + Vector2(298, 16)
	Text.put(self, row.name, p, 36, Color.WHITE, 0.0, true)
	Text.put(self, row.title, p + Vector2(0, 44), 17, col.lightened(0.35))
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
		Text.put(self, cfg.note, p + Vector2(54, y + 30), 13, Color(1, 1, 1, 0.8) if i == 0 else Color(DIM, 0.8))
	var bars := [["Speed", row.run / 5.6], ["Weight", (row.weight - 0.6) / 0.68], ["Jump", (row.jump - 8.0) / 3.0]]
	for i in 3:
		Text.put(self, bars[i][0], p + Vector2(0, 220 + i * 26), 15, DIM)
		_bar(Rect2(p + Vector2(66, 225 + i * 26), Vector2(210, 9)), bars[i][1], col)


func _tile(who: String, r: Rect2) -> void:
	var row: Dictionary = main.tuning.fighters[who]
	buttons.append([r, "pick:" + who])
	var side: int = 1 if main.row == 1 else 0
	var mine: bool = main.picks[side] == who
	_card(r, LIFT.lightened(0.12) if _over(r) else Color(CARD, 0.94), 14, GOLD if mine else Color(1, 1, 1, 0.07), 3 if mine else 1)
	_face(who, Rect2(r.position + Vector2(12, 12), Vector2(88, 88)), 0, true)
	for i in 2:
		var cls: String = row.main if i == 0 else row.sub
		if cls == "":
			continue
		var at := r.position + Vector2(r.size.x - 32, 34 + i * 44)
		_card(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color(main.tuning.classes[cls].color).darkened(0.2 if i == 0 else 0.5), 10)
		Gear.icon(self, cls, at, 12 if i == 0 else 10, Color.WHITE)
	Text.put(self, row.name, r.position + Vector2(14, 108), 20, Color.WHITE, 0.0, true)
	var tag := ""
	if main.picks[0] == who:
		tag = "YOU"
	if main.picks[1] == who:
		tag = "BOTH" if tag != "" else "CPU"
	Text.put(self, tag, r.position + Vector2(r.size.x - 14, 113), 13, GOLD, 1.0, true)


# ---- pause and result -----------------------------------------------------
func _pause() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, 0.72))
	var f = main.world.fighters[0]
	_card(Rect2(60, 56, 1160, 608), Color(CARD, 0.98), 22)
	Text.put(self, "Paused", Vector2(92, 78), 34, Color.WHITE, 0.0, true)
	var y := 130.0
	for b in [["resume", "Resume"], ["restart", "Restart"], ["select", "Change fighters"], ["full", "Full screen"], ["sound", "Sound: %d%%" % roundi(main.volume * 100) if main.volume > 0 else "Sound: off"], ["fine", "Graphics: high" if main.fine else "Graphics: low"]]:
		_button(Rect2(92, y, 220, 43), b[0], b[1], b[0] == "resume", 18)
		y += 49
	var tips := [["L"], "Block. In time: parry", ["L", "A/D"], "Roll", ["SPACE"], "Again in the air", ["S", "SPACE"], "Drop down", ["U"], "Take, lift, throw", ["M"], "Sound on or off"]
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
	Text.put(self, f.me.name + "'s moves", r.position + Vector2(18, 18), 24, Color.WHITE, 0.0, true)
	var rows := MOVE_ROWS.duplicate()
	if f.cfg.moves.has("kp"):
		rows.insert(6, ["HOLD K", "kp"])
	if f.cfg.moves.ku.has("again"):
		rows.insert(rows.find(["W+K", "ku"]) + 1, ["W+K AGAIN", f.cfg.moves.ku.again])
	if f.me.has("passive"):
		rows.push_front(["J, MARKED", f.me.passive.move])
	var gap := 466.0 / rows.size()
	for i in rows.size():
		var y := r.position.y + 58 + i * gap
		var m: Dictionary = f.cfg.moves[rows[i][1]]
		var ok: bool = f.can_use(rows[i][1])
		var locked: bool = f.might < m.get("level", 0)
		_key(rows[i][0], Vector2(r.position.x + 16, y))
		Gear.icon(self, m.cls, Vector2(r.position.x + 134, y + 13), 9, Color(main.tuning.classes[m.cls].color))
		Text.put(self, m.name.capitalize(), Vector2(r.position.x + 156, y - 1), 18, Color.WHITE if ok else LEVEL_COLOR[3])
		Text.put(self, "needs power light %d" % m.level if locked else "nothing taken yet" if m.has("echo") and f.stolen.is_empty() else NEEDS[m.needs], Vector2(r.position.x + 370, y + 3), 14, DIM if ok else LEVEL_COLOR[2])
		var info: String = "beats block" if rows[i][1] == "throw" else "hits the " + {"torso": "body"}.get(m.part, m.part)
		var c := DIM
		if m.has("realm"):
			info = "bursts a weak head" if m.realm.has("weak_head") else "cuts every part"
		elif m.has("cone"):
			info = "hold K until it comes" if m.has("charge") else "a beam right across the stage"
		elif m.has("beasts"):
			info = "a hound and a guard"
		elif m.has("steal"):
			info = "takes their super for %d s" % (m.steal / 60)
		elif m.has("echo"):
			info = "lets go of what was taken"
		elif m.has("whirl"):
			info = "a special leaves a mark, %d at most" % f.me.passive.max
		elif m.has("drain"):
			info = "dives in, heals you, cuts an arm"
		elif m.has("slip"):
			info = "a dash nothing can hit"
		elif m.has("zip"):
			info = "pulls you to them"
		elif m.has("slow"):
			info = "slows, then blows up"
		elif m.has("boom") and m.boom.has("self"):
			info = "blast hits you too"
		elif m.has("sever"):
			info = "cuts a broken " + ("limb" if m.sever == "any" else m.sever)
			c = LEVEL_COLOR[2].lightened(0.25)
		if m.has("cooldown"):
			info += "  ·  %.1f s" % (m.cooldown / 60.0)
		Text.put(self, info, Vector2(r.end.x - 18, y + 3), 14, c, 1.0)
	var heal: Dictionary = f.mender
	var hy := r.position.y + 58 + rows.size() * gap
	var can: bool = f.able(heal.needs)
	_key("S+L", Vector2(r.position.x + 16, hy))
	Gear.icon(self, f.cls, Vector2(r.position.x + 134, hy + 13), 9, LEVEL_COLOR[0])
	Text.put(self, heal.name.capitalize(), Vector2(r.position.x + 156, hy - 1), 18, Color.WHITE if can else LEVEL_COLOR[3])
	Text.put(self, NEEDS[heal.needs], Vector2(r.position.x + 370, hy + 3), 14, DIM if can else LEVEL_COLOR[2])
	Text.put(self, "hold to heal%s  ·  %.1f s" % [", grows limbs back" if heal.regrow > 0 else "", heal.cooldown / 60.0], Vector2(r.end.x - 18, hy + 3), 14, LEVEL_COLOR[0], 1.0)


func _result() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(BASE, 0.6))
	var w = main.world
	var won: bool = w.winner == 0
	_card(Rect2(320, 150, 640, 420), Color(CARD, 0.98), 24)
	Text.put(self, "You win!" if won else "Draw" if w.winner < 0 else "You lose", Vector2(640, 170), 48, GOLD if won else Color.WHITE, 0.5, true)
	Text.put(self, "%s   ·   %d:%02d" % [main.level.capitalize() + " CPU", main.length / 3600, main.length / 60 % 60], Vector2(640, 230), 17, DIM, 0.5)
	for k in 2:
		Text.put(self, w.fighters[k].me.name, Vector2(700 + k * 170, 270), 20, main.view.tint(k).lightened(0.25), 0.5, true)
	var rows := [["Lives left", "lives"], ["Damage dealt", "dealt"], ["Bones broken", "broken"], ["Limbs cut off", "cut"]]
	for i in 4:
		var y := 304 + i * 38
		if i % 2 == 0:
			_card(Rect2(344, y - 5, 592, 36), Color(1, 1, 1, 0.05), 10)
		Text.put(self, rows[i][0], Vector2(364, y), 19, DIM)
		for k in 2:
			var f = w.fighters[k]
			Text.put(self, str(int(f.lives if i == 0 else f.stats[rows[i][1]])), Vector2(700 + k * 170, y - 1), 21, Color.WHITE, 0.5, true)
	_button(Rect2(344, 488, 330, 58), "restart", "Rematch  (J)", true, 22)
	_button(Rect2(686, 488, 250, 58), "select", "Change fighters")
