# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Draws the fight: background, stage, fighters, shots, sparks. Reads the world, never changes it.

const Text := preload("res://scripts/text.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Gear := preload("res://scripts/gear.gd")
const BEACH := preload("res://assets/beach.png")
const INK := Color("20141c")
const HOT := [Color("ff5a28"), Color("ffc83c"), Color("fff6d8")]
const COLD := [Color("3878e8"), Color("78d8ff"), Color("f4ffff")]
const MINT := [Color("48d8a0"), Color("98ffd0"), Color("ffffff")]

var world
var skins := [0, 0]
var cam := Vector2(0, -60)
var zoom := 1.0
var shake := 0.0
var clock := 0
var fx: Array = []         ## {kind, pos, vel, age, life, col, ...}
var spin := {}             ## how far each launched fighter has turned
var was := {}              ## positions one game frame ago, to draw between frames
var cam_was := Vector2.ZERO
var zoom_was := 1.0
var a := 1.0               ## how far the screen is between two game frames
var still := false         ## tests draw exact frames
var pose := {}             ## smoothed tilt, squash, lift and facing of each fighter


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/pixel.gdshader")


func reset(p_world, p_skins: Array) -> void:
	world = p_world
	skins = p_skins
	fx.clear()
	spin.clear()
	was.clear()
	pose.clear()
	cam = Vector2(0, -70)
	zoom = 0.8
	for f in world.fighters:
		pose[f.id] = {"turn": 0.0, "sx": 1.0, "sy": 1.0, "ox": 0.0, "oy": 0.0, "flip": float(f.face), "step": 0.0, "kick": 0.0, "swap": 0.0, "spin": 0.0}
	remember()


func tint(id: int) -> Color:
	var c := Color(world.fighters[id].me.color)
	return other(c) if skins[id] == 1 else c


## The second colour in a mirror match.
static func other(c: Color) -> Color:
	return Color.from_hsv(fmod(c.h + 0.45, 1.0), c.s, c.v)


## Before the world moves: keep where everything was.
func remember() -> void:
	for f in world.fighters:
		was[f.id] = f.pos
	cam_was = cam
	zoom_was = zoom


## Where to draw a fighter now, between the last two game frames.
func at(f) -> Vector2:
	var w: Vector2 = was.get(f.id, f.pos)
	return f.pos if w.distance_to(f.pos) > 40.0 else w.lerp(f.pos, a)


func _process(delta: float) -> void:
	if world == null or not visible:
		return
	a = 1.0 if still else Engine.get_physics_interpolation_fraction()
	for f in world.fighters:
		_pose(f, delta)
	queue_redraw()


## Once per game frame, after the world has moved.
func tick() -> void:
	clock += 1
	shake *= 0.86
	for e in world.events:
		_react(e)
	world.events.clear()
	for p in fx:
		p.age += 1
		p.pos += p.vel
		p.vel.y += p.get("g", 0.0)
	fx = fx.filter(func(p): return p.age < p.life)
	for f in world.fighters:
		if f.state == "hitstun" and f.vel.length() > 6.0:
			spin[f.id] = spin.get(f.id, 0.0) + signf(f.vel.x) * 0.22
		else:
			spin[f.id] = 0.0
		if f.state == "dash" and clock % 2 == 0:
			puff(f.pos + Vector2(-f.face * 14, -10 - clock % 7 * 8), Vector2(-f.face, 0), Color(1, 1, 1, 0.8), 10, 4)
		if f.state == "hitstun" and f.vel.length() > 7.0 and clock % 2 == 0:
			puff(f.pos + Vector2(0, -36), Vector2.ZERO, Color(1, 1, 1, 0.8), 16, 9)
		if f.state == "stumble" and clock % 5 == 0:
			puff(f.pos, Vector2(-f.push, -0.6), Color("fff0c0"), 14, 5)
		if f.frail() > 0.45 and f.state == "free" and clock % 34 == f.id * 9:
			fx.append({"kind": "drop", "pos": f.pos + Vector2(-f.face * 16, -76), "vel": Vector2(-f.face * 0.8, -1.4), "g": 0.12, "age": 0, "life": 26, "col": Color("a8e8ff")})
	_follow()


func _follow() -> void:
	var box := Rect2(-60, -120, 120, 110)
	for f in world.fighters:
		if f.state != "dead":
			var ahead: float = clampf(f.vel.x * 14.0, -90, 90)
			box = box.expand(Vector2(clampf(f.pos.x + ahead, -660, 660), clampf(f.pos.y - 36, -430, 190)))
	var want := clampf(minf(640.0 / (box.size.x + 300.0), 360.0 / (box.size.y + 270.0)), 0.42, 0.9)
	zoom = lerpf(zoom, want, 0.05)
	cam = cam.lerp(box.get_center() + Vector2(0, -26.0), 0.08)


func puff(p: Vector2, v: Vector2, c: Color, life := 14, r := 6.0) -> void:
	fx.append({"kind": "puff", "pos": p, "vel": v, "age": 0, "life": life, "col": c, "r": r})


func label(p: Vector2, s: String, c: Color, life := 50) -> void:
	fx.append({"kind": "text", "pos": p, "vel": Vector2(0, -0.7), "age": 0, "life": life, "col": c, "s": s})


func _react(e: Dictionary) -> void:
	match e.kind:
		"dash", "jump", "land":
			for i in 5:
				puff(e.pos + Vector2(i * 8 - 16, -2), Vector2(i * 0.5 - 1.0, -0.4), Color(1, 1, 1, 0.9), 12, 4)
		"blink":
			for i in 14:
				puff(e.pos + Vector2(0, -36), Vector2.from_angle(i * 0.45) * 2.4, HOT[i % 3], 18, 6)
		"hit":
			shake = maxf(shake, minf(e.speed * 0.55, 9.0))
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 9, "col": Color("fff08a"), "r": 13.0 + e.speed * 2.6})
			for i in int(3 + e.speed / 2.0):
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2(e.dir * (2 + i % 4), -3.4 + i * 0.9), "g": 0.25, "age": 0, "life": 18, "col": Color("fff08a")})
		"block":
			pose[e.id].kick = 1.0
		"parry":
			label(e.pos + Vector2(0, -100), "PARRY!", Color("8ce0ff"))
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 16, "col": Color("8ce0ff"), "r": 60.0})
		"break":
			label(e.pos + Vector2(0, -100), "GUARD BREAK", Color("ff8c5a"))
			shake = 6.0
		"daze":
			label(e.pos + Vector2(0, -100), "DIZZY", Color("ffe060"))
		"wound":
			var part: String = {"head": "HEAD", "torso": "BODY"}.get(e.limb, e.limb.get_slice("_", 0).to_upper())
			if e.level == 2:
				label(e.pos + Vector2(0, -124), part + " BROKEN", Color("ff9a3c"), 70)
				shake = maxf(shake, 5.0)
				fx.append({"kind": "crack", "pos": e.pos + Vector2(0, {"head": -78, "torso": -46, "arm_l": -46, "arm_r": -46}.get(e.limb, -14)), "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE})
		"stumble": label(e.pos + Vector2(0, -112), "STUMBLES", Color("ffe060"), 40)
		"topple": label(e.pos + Vector2(0, -112), "LOST FOOTING!", Color("ff7a5a"), 60)
		"slip": label(e.pos + Vector2(0, -112), "GRIP GAVE OUT", Color("ff7a5a"), 50)
		"swap":
			pose[e.id].swap = 1.0
			var c := Color(world.fighters[e.id].cfg.color)
			label(e.pos + Vector2(0, -112), world.fighters[e.id].cfg.name, c.lightened(0.3), 34)
			for i in 10:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(0, -40), "vel": Vector2.from_angle(i * 0.63) * 4.0, "age": 0, "life": 14, "col": c})
		"sever":
			var part: String = e.limb.get_slice("_", 0)
			label(e.pos + Vector2(0, -126), part.to_upper() + " LOST!", Color("ff5a50"), 80)
			shake = 10.0
			fx.append({"kind": "limb", "part": part, "pos": e.pos + Vector2(0, -44), "vel": Vector2(e.dir * 3.6, -8.5), "g": 0.3, "age": 0, "life": 130, "col": tint(e.id)})
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color.WHITE, "r": 80.0})
			for i in 12:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(0, -44), "vel": Vector2.from_angle(i * 0.53) * 5.0, "g": 0.2, "age": 0, "life": 26, "col": Color.WHITE})
		"ko":
			shake = 13.0
			var s: Dictionary = world.t.stage
			var p := Vector2(clampf(e.pos.x, -s.blast_x, s.blast_x), clampf(e.pos.y, s.blast_top, s.blast_bottom))
			fx.append({"kind": "burst", "pos": p, "vel": Vector2.ZERO, "age": 0, "life": 34, "col": tint(e.id)})


# ---- drawing ----------------------------------------------------------------
func _cam(t := Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(_screen() * t)


## World to a 1280x720 screen. The art is drawn at twice its size.
func _screen() -> Transform2D:
	var jolt := Vector2(sin(clock * 2.1), cos(clock * 2.7)) * shake * 2.0
	var z := lerpf(zoom_was, zoom, a) * 2.0
	return Transform2D(0, Vector2(z, z), 0, Vector2(640, 385) + jolt - cam_was.lerp(cam, a) * z)


func _draw() -> void:
	if world == null:
		return
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var k := 2.3 + zoom * 0.3
	var size := Vector2(640, 480) * k
	draw_texture_rect(BEACH, Rect2(Vector2(640, 350) - size / 2.0 - cam_was.lerp(cam, a) * 0.16, size), false)
	_cam()
	_stage()
	for s in world.shots:
		if s.kind in ["trap", "pillar", "sun"]:
			_shot(s)
	for f in world.fighters:
		if f.state != "dead":
			_fighter(f)
	_cam()
	for f in world.fighters:
		_swing(f)
	for s in world.shots:
		if not s.kind in ["trap", "pillar", "sun"]:
			_shot(s)
	for p in fx:
		if p.kind != "text":
			_effect(p)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var to := _screen()
	for f in world.fighters:
		_marker(f, to)
		_offscreen(f, to)
	for p in fx:
		if p.kind == "text":
			var u: float = p.age / float(p.life)
			Text.put(self, p.s, to * p.pos, 22, Color(p.col, minf(1.0, (1.0 - u) * 3.0)), 0.5, true, 7)


func _box(r: Rect2, c: Color, line := 2.0) -> void:
	draw_rect(r.grow(line), INK)
	draw_rect(r, c)


func _stage() -> void:
	var s: Dictionary = world.t.stage
	var h: float = s.half_width
	var deep: float = s.thickness
	var body := PackedVector2Array([Vector2(-h + 6, 12), Vector2(h - 6, 12), Vector2(h - 6, 30), Vector2(h - 110, deep + 30), Vector2(-h + 110, deep + 30), Vector2(-h + 6, 30)])
	draw_colored_polygon(body, Color("c86030"))
	var row := 0
	for y in range(28, int(deep) + 30, 16):
		var cut: float = h - 6 - clampf((y - 30) / deep, 0, 1) * 104
		draw_line(Vector2(-cut, y), Vector2(cut, y), Color("8c3828"), 2)
		for x in range(-int(cut) + 14 + row % 2 * 16, int(cut) - 4, 32):
			draw_line(Vector2(x, y - 16), Vector2(x, y), Color("8c3828"), 2)
		row += 1
	body.append(body[0])
	draw_polyline(body, INK, 3)
	_box(Rect2(-h, 0, h * 2, 11), Color("f8c848"))
	draw_rect(Rect2(-h, 0, h * 2, 3), Color("fff0a0"))
	for x in range(-int(h) + 19, int(h), 38):
		draw_line(Vector2(x, 0), Vector2(x, 11), INK, 2)
	for p in s.platforms:
		var r := Rect2(p[0] - p[2], p[1], p[2] * 2, 8)
		_box(r, Color("f8c848"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color("fff0a0"))


## The look a fighter is moving towards; _process eases into it so nothing snaps.
func _pose(f, delta: float) -> void:
	var p: Dictionary = pose[f.id]
	var turn := 0.0
	var sx := 1.0
	var sy := 1.0
	var ox := 0.0
	var oy := 0.0
	var quick := 20.0
	var weak: float = f.frail()
	var moving: bool = f.grounded and absf(f.vel.x) > 0.6
	p.step += absf(f.vel.x) * delta * 4.4
	p.kick = maxf(0.0, p.kick - delta * 5.0)
	p.swap = maxf(0.0, p.swap - delta * 4.0)
	match f.state:
		"free":
			if f.grounded and f.crouch:
				sx = 1.1
				sy = 0.72
			elif moving:
				turn = f.face * 0.12
				oy = -absf(sin(p.step)) * 6.0
				if f.bad_leg():  # drags the leg: one long step, one short, body dipping
					var limp := sin(p.step * 1.3)
					oy = -maxf(0.0, limp) * 9.0
					turn = f.face * 0.2 + limp * 0.17
					sy = 0.93 + maxf(0.0, limp) * 0.05
			elif not f.grounded:
				turn = clampf(f.vel.x * 0.03, -0.2, 0.2)
				sx = 0.94 if f.vel.y < 0 else 1.02
				sy = 1.08 if f.vel.y < 0 else 0.98
			else:  # tired bodies sag and breathe hard
				sy = 1.0 - weak * 0.07 + sin(clock * (0.06 + weak * 0.09)) * (0.008 + weak * 0.022)
				turn = f.face * weak * 0.13
		"squat":
			sx = 1.14
			sy = 0.8
			quick = 40.0
		"dash":
			turn = f.face * 0.32
			sx = 1.08
			quick = 34.0
		"roll":
			turn = f.face * f.st / float(world.t.global.roll_frames) * TAU
			sx = 0.8
			sy = 0.8
			quick = 90.0
		"attack":
			var u: float = f.st - f.move.windup
			quick = 34.0
			if u < 0:
				turn = -f.face * 0.13
				ox = -f.face * 3.0
			elif u < f.move.active:
				ox = f.face * 7.0
				turn = f.face * (0.16 if f.move.angle > 0 and f.move.angle < 70 else -0.12)
				if f.move_id == "jad":
					sx = 0.92
					sy = 1.12
		"block":
			turn = -f.face * (0.05 + p.kick * 0.12)
			ox = -f.face * p.kick * 7.0
		"hitstun":
			ox = sin(clock * 2.0) * 2.5 if f.freeze > 0 else 0.0
			turn = -f.face * 0.18 if f.grounded else 0.0
			quick = 45.0
		"stumble":  # arms out, nearly over
			turn = f.push * (0.3 + sin(f.st * 0.55) * 0.24)
			oy = -absf(sin(f.st * 0.5)) * 4.0
			quick = 30.0
		"daze": turn = sin(clock * 0.14) * 0.16
		"ledge": turn = f.face * (0.1 + sin(clock * 0.07) * 0.05)
		"climb": turn = f.face * 0.35
	var free_spin: float = spin.get(f.id, 0.0)
	var k := 1.0 if still else 1.0 - exp(-delta * quick)
	p.turn = turn if f.state == "roll" else lerpf(wrapf(p.turn, -PI, PI), turn, k)
	p.sx = lerpf(p.sx, sx, k)
	p.sy = lerpf(p.sy, sy, k)
	p.ox = lerpf(p.ox, ox, k)
	p.oy = lerpf(p.oy, oy, k)
	p.flip = lerpf(p.flip, f.face, 1.0 if still else 1.0 - exp(-delta * 26.0))
	p.spin = free_spin


func _fighter(f) -> void:
	var s: Dictionary = Sprites.of(f)
	var p: Dictionary = pose[f.id]
	var here := at(f)
	var flip: float = p.flip if absf(p.flip) > 0.15 else 0.15 * f.face
	if f.grounded:
		draw_colored_polygon(_oval(here + Vector2(0, 3), Vector2(30, 5)), Color(0, 0, 0, 0.22))
	var mid := Vector2(0, -36)
	var lift := Vector2(p.ox, p.oy)
	var t := Transform2D(p.turn + p.spin, here + lift + Vector2(0, -36 * p.sy)) * Transform2D(0, Vector2(-flip * p.sx, p.sy), 0, Vector2.ZERO) * Transform2D(0, -mid)
	_cam(t)
	var col := Color.WHITE
	if f.state == "hitstun" and f.freeze > 0:
		col = Color(2.4, 2.2, 1.8)
	elif f.invuln > 0 and not f.state in ["roll", "climb", "ledge"] and f.invuln < 9999 and clock / 4 % 2 == 0:
		col = Color(1.5, 1.5, 1.5, 0.5)
	elif p.swap > 0.0:
		col = Color(1.0 + p.swap, 1.0 + p.swap, 1.0 + p.swap)
	body(f, s, Sprites.frame_of(f, clock), skins[f.id], col)
	var native: bool = f.cls in s.native
	_cam(Transform2D(p.turn * 0.5, here + lift) * Transform2D(0, Vector2(flip, 1), 0, Vector2.ZERO))
	if f.state == "block":
		var left: float = clampf(f._guard_left() / f.cfg.guard_max, 0.0, 1.0)
		Gear.guard(self, f.cls, native, left, p.kick, f.st <= world.t.global.parry_frames, clock + a)
	elif not native and not f.state in ["roll", "hitstun", "daze", "ledge", "climb", "stumble"]:
		var swing := 0.0
		if f.state == "attack":
			var u: float = f.st + a
			if u < f.move.windup:
				swing = -ease(u / f.move.windup, 0.5)
			elif u < f.move.windup + f.move.active:
				swing = lerpf(-1.0, 1.0, (u - f.move.windup) / f.move.active)
			else:
				swing = lerpf(1.0, 0.0, clampf((u - f.move.windup - f.move.active) / f.move.recover, 0, 1))
		Gear.weapon(self, f.cls, Vector2(24, -34), swing, clock + a)


func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2.from_angle(i * TAU / 20.0) * r)
	return pts


## One sheet frame around the feet at (0,0), with pegs and bandages for lost limbs.
func body(f, s: Dictionary, frame: int, skin: int, col: Color) -> void:
	var tex: Texture2D = s.tex[skin]
	var src := Vector2(frame % int(s.cols) * s.w, frame / int(s.cols) * s.h)
	var top: Vector2 = -s.foot
	var cut: float = 0.0 if not (f.lost.leg_l or f.lost.leg_r) else 17.0 + s.h - s.foot.y
	draw_texture_rect_region(tex, Rect2(top, Vector2(s.w, s.h - cut)), Rect2(src, Vector2(s.w, s.h - cut)), col)
	if cut > 0:
		var y: float = s.h - cut
		for leg in [[f.lost.leg_l, 0.0, s.foot.x, -1], [f.lost.leg_r, s.foot.x, s.w - s.foot.x, 1]]:
			if not leg[0]:
				draw_texture_rect_region(tex, Rect2(top + Vector2(leg[1], y), Vector2(leg[2], cut)), Rect2(src + Vector2(leg[1], y), Vector2(leg[2], cut)), col)
			else:
				var x: float = leg[3] * s.feet
				_box(Rect2(x - 3, -18, 6, 17), Color("c08048"), 1.5)
				_box(Rect2(x - 6, -22, 12, 5), Color("fff4e0"), 1.5)
	for leg in [["leg_l", -1], ["leg_r", 1]]:
		if f.level(leg[0]) == 2:  # broken: a splint
			var x: float = leg[1] * (s.feet - 5)
			_box(Rect2(x - 6, -19, 12, 11), Color("fff4e0"), 1.5)
			draw_line(Vector2(x - 6, -12), Vector2(x + 6, -16), Color("e05848"), 2)
			draw_line(Vector2(x - 8, -23), Vector2(x - 8, -5), Color("c08048"), 2.5)
	for arm in [["arm_l", -1], ["arm_r", 1]]:
		if f.level(arm[0]) == 2:
			var x: float = arm[1] * s.arms
			_box(Rect2(x - 6, -47, 12, 8), Color("fff4e0"), 1.5)
			draw_line(Vector2(x - 6, -41), Vector2(x + 6, -45), Color("e05848"), 2)
	if f.level("head") == 2:
		_box(Rect2(-9, -77, 18, 5), Color("fff4e0"), 1.5)
	for arm in [[f.lost.arm_l, -1], [f.lost.arm_r, 1]]:
		if arm[0]:
			var x: float = arm[1] * s.arms
			draw_circle(Vector2(x, -46), 9, INK)
			draw_circle(Vector2(x, -46), 7, Color("fff4e0"))
			for i in 3:
				draw_line(Vector2(x - 6, -48 + i * 3), Vector2(x + 6, -51 + i * 3), Color("c8a888"), 1.2)


func _palette(cls: String) -> Array:
	return {"warrior": MINT, "archer": COLD, "mage": HOT}[cls]


## A crescent over the area the blow covers, so its reach is easy to read.
func _swing(f) -> void:
	var boxes: Array = f.melee_boxes()
	for i in boxes.size():
		var b := Rect2(boxes[i].position + at(f) - f.pos, boxes[i].size)
		var dir: int = f.face if i == 0 else -f.face
		var u: float = (f.st - f.move.windup) / float(f.move.active)
		var pal := _palette(f.cls)
		var big := 1.0 if not f.move_id in ["throw"] else 0.6
		for ring in 3:
			var inner := 0.55 + ring * 0.1 + u * 0.15
			var pts := PackedVector2Array()
			for side in 2:
				for n in 13:
					var v0 := (n if side == 0 else 12 - n) / 12.0
					var rim := 1.0 - ring * 0.05
					var r := rim if side == 0 else lerpf(rim, inner, sin(v0 * PI)) - 0.004
					var arc := lerpf(-1.35, 1.35, v0)
					var v := Vector2(cos(arc) * dir, sin(arc)) * r
					var from := Vector2(b.position.x if dir > 0 else b.end.x, b.get_center().y)
					var reach := Vector2(b.size.x, b.size.y * 0.55)
					if f.move.angle >= 70:
						v = Vector2(sin(arc) * dir, -cos(arc)) * r
						from = Vector2(b.get_center().x, b.end.y)
						reach = Vector2(b.size.x * 0.6, b.size.y)
					elif f.move.angle < 0:
						v = Vector2(sin(arc), cos(arc)) * r
						from = Vector2(b.get_center().x, b.position.y)
						reach = Vector2(b.size.x * 0.6, b.size.y)
					pts.append(from + v * reach * big)
			_poly(pts, Color(pal[ring], 0.92 - u * 0.4))


func _poly(pts: PackedVector2Array, c: Color) -> void:
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, c)


func _shot(s: Dictionary) -> void:
	var p: Vector2 = s.pos + s.vel * (a - 1.0)
	var pal := _palette(s.cls)
	var dir := signf(s.vel.x) if s.vel.x != 0 else float(s.face)
	var flick := 1.0 + sin(clock * 0.9) * 0.12
	match s.kind:
		"wave":
			for ring in 3:
				var pts := PackedVector2Array()
				for side in 2:
					for n in 11:
						var v0 := (n if side == 0 else 10 - n) / 10.0
						var arc := lerpf(-1.4, 1.4, v0)
						var r := 1.0 - ring * 0.08 - (0.0 if side == 0 else 0.004 + (0.6 - ring * 0.18) * sin(v0 * PI))
						pts.append(p + Vector2(cos(arc) * dir * 34 * r - dir * 18, sin(arc) * 32 * r))
				_poly(pts, pal[ring])
		"arrow", "power":
			var v: Vector2 = s.vel.normalized()
			var n := v.orthogonal()
			var strong: bool = s.kind == "power"
			if strong:
				for i in 3:
					draw_line(p - v * (70 - i * 14), p + v * 26, Color(pal[i], 0.6 + i * 0.2), 14 - i * 5)
			draw_line(p - v * 18, p + v * 14, INK, 6)
			draw_line(p - v * 17, p + v * 13, Color("d89858"), 2.5)
			_poly(PackedVector2Array([p + v * 25, p + v * 10 + n * 8, p + v * 10 - n * 8]), INK)
			_poly(PackedVector2Array([p + v * 21, p + v * 12 + n * 4, p + v * 12 - n * 4]), Color("e8f0f8"))
			_poly(PackedVector2Array([p - v * 12, p - v * 22 + n * 6, p - v * 22 - n * 6]), Color("f05040"))
		"trap":
			var foot: float = p.y + s.size.y / 2.0
			var ready: bool = s.age >= s.arm
			for sx in [-1, 1]:
				for i in 3:
					var x: float = p.x + sx * (4 + i * 6)
					var top: float = foot - (13 if ready else 6) - i * 1.5
					_poly(PackedVector2Array([Vector2(x - 5, foot), Vector2(x + 5, foot), Vector2(x + sx * 2, top - 3)]), INK)
					_poly(PackedVector2Array([Vector2(x - 2.5, foot - 2), Vector2(x + 2.5, foot - 2), Vector2(x + sx * 2, top + 2)]), Color("d8e0e8"))
			_box(Rect2(p.x - 20, foot - 4, 40, 3), Color("f05040") if ready and clock / 10 % 2 == 0 else Color("808898"), 1.5)
		"comet":
			for i in 3:
				var r := (24.0 - i * 7.0) * flick
				_poly(PackedVector2Array([p + Vector2(dir * 30, -r * 0.7), p + Vector2(dir * (48 - i * 6), 0), p + Vector2(dir * 30, r * 0.7), p + Vector2(0, r), p + Vector2(-dir * (90 - i * 22), 0), p + Vector2(0, -r)]), pal[i])
		"fireball":
			for i in 3:
				var r := (17.0 - i * 5.0) * flick
				_poly(PackedVector2Array([p + Vector2(dir * r, 0), p + Vector2(dir * r * 0.5, r * 0.9), p + Vector2(-dir * r * 0.4, r * 0.8), p + Vector2(-dir * r * 2.3, 0), p + Vector2(-dir * r * 0.4, -r * 0.8), p + Vector2(dir * r * 0.5, -r * 0.9)]), pal[i])
		"beam":
			var fade: float = 1.0 - s.age / float(s.life) * 0.6
			for i in 3:
				var h: float = s.size.y * (1.25 - i * 0.38) * fade * flick
				draw_rect(Rect2(p.x - s.size.x / 2.0, p.y - h / 2.0, s.size.x, h), pal[i])
				draw_circle(Vector2(p.x + s.face * s.size.x / 2.0, p.y), h * 0.75, pal[i])
				draw_circle(Vector2(p.x - s.face * s.size.x / 2.0, p.y), h * 0.6, pal[i])
		"pillar", "sun":
			var foot := Vector2(p.x, p.y + s.size.y / 2.0)
			if s.age < s.arm:  # the warning
				var g: float = s.age / float(s.arm)
				for i in 3:
					draw_rect(Rect2(foot.x - s.size.x / 2.0 * g, foot.y - 4 + i, s.size.x * g, 5 - i * 2), pal[i])
			elif s.kind == "pillar":
				for i in 3:
					var w: float = s.size.x * (0.55 - i * 0.14) * flick
					var h: float = s.size.y * (1.05 - i * 0.12)
					var sway := sin(clock * 0.5 + i) * 5
					_poly(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(-w * 1.05, -h * 0.45), foot + Vector2(-w * 0.55 + sway, -h * 0.75), foot + Vector2(sway * 1.6, -h * 1.08), foot + Vector2(w * 0.6 + sway, -h * 0.7), foot + Vector2(w * 1.05, -h * 0.4), foot + Vector2(w, 0)]), pal[i])
			else:
				for i in 3:
					draw_circle(foot + Vector2(0, -74), (86 - i * 20) * flick, pal[i])


func _effect(p: Dictionary) -> void:
	var u: float = p.age / float(p.life)
	match p.kind:
		"puff": draw_circle(p.pos, p.r * (1.0 - u * 0.7), Color(p.col, p.col.a * (1.0 - u)))
		"chip": draw_rect(Rect2(p.pos - Vector2(2, 2), Vector2(4, 4) * (1.2 - u)), p.col)
		"ring": draw_arc(p.pos, p.r * sqrt(u), 0, TAU, 30, Color(p.col, 1.0 - u), 5.0 * (1.0 - u) + 1)
		"star":
			for layer in 2:
				var pts := PackedVector2Array()
				for i in 16:
					var r: float = p.r * (1.0 if i % 2 == 0 else 0.36) * (1.0 - u * 0.7) * (1.0 - layer * 0.35)
					pts.append(p.pos + Vector2.from_angle(i * TAU / 16.0 + 0.2) * r)
				_poly(pts, p.col if layer == 0 else Color.WHITE)
		"drop":
			draw_circle(p.pos, 3.4, INK)
			draw_circle(p.pos, 2.2, p.col)
		"crack":
			for i in 5:
				var dir := Vector2.from_angle(i * TAU / 5.0 + 0.4)
				var far: float = 34.0 * sqrt(u)
				var bend := dir.orthogonal() * (5.0 if i % 2 == 0 else -5.0)
				var line := PackedVector2Array([p.pos + dir * far * 0.3, p.pos + dir * far * 0.6 + bend, p.pos + dir * far])
				draw_polyline(line, INK, 6.0 * (1.0 - u) + 1)
				draw_polyline(line, p.col, 3.0 * (1.0 - u) + 0.5)
		"burst":
			var to_mid: float = (Vector2(0, -40) - p.pos).angle()
			for i in 9:
				var ray := to_mid + (i - 4) * 0.11
				var far: float = 520.0 * sqrt(u) * (1.0 - absf(i - 4) * 0.12)
				draw_line(p.pos, p.pos + Vector2.from_angle(ray) * far, Color(p.col if i % 2 == 0 else Color.WHITE, 1.0 - u), 16 * (1.0 - u) + 2)
		"limb":
			_cam(Transform2D(p.age * 0.24 * signf(p.vel.x), p.pos))
			var skin: Color = p.col
			_box(Rect2(-13, -5, 20, 10), skin, 2)
			_box(Rect2(7, -6 if p.part == "arm" else -5, 8, 12 if p.part == "arm" else 16), skin.darkened(0.35), 2)
			_box(Rect2(-17, -4, 5, 8), Color("fff4e0"), 1.5)
			_cam()


## Name tag, dizzy stars and guard bar, in screen pixels.
func _marker(f, to: Transform2D) -> void:
	if f.state == "dead":
		return
	var col := tint(f.id)
	var here := at(f)
	var p: Vector2 = to * (here + Vector2(0, -104))
	Text.put(self, "YOU" if f.id == 0 else "CPU", p + Vector2(0, -24), 17, col.lightened(0.35), 0.5, true, 5)
	_poly(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(8, -1), p + Vector2(0, 8)]), col)
	if f.state == "daze":
		for i in 3:
			var turn := clock * 0.12 + i * TAU / 3
			draw_circle(to * (here + Vector2(cos(turn) * 22, -84 + sin(turn) * 6)), 6, Color("ffe060"))
	if f.state == "block" or f.state == "ledge":
		var left: float = f._guard_left() / f.cfg.guard_max if f.state == "block" else 1.0 - f.st / float(maxi(1, f.ledge_time()))
		var q: Vector2 = to * (here + Vector2(0, 9 if f.state == "block" else -88))
		draw_rect(Rect2(q.x - 34, q.y, 68, 8), INK)
		draw_rect(Rect2(q.x - 32, q.y + 2, 64 * clampf(left, 0, 1), 4), Color("ff5a4a").lerp(Color("7af0a0"), clampf(left, 0, 1)))


## An arrow at the screen edge for a fighter out of view.
func _offscreen(f, to: Transform2D) -> void:
	if f.state == "dead":
		return
	var p: Vector2 = to * (at(f) + Vector2(0, -36))
	var q := p.clamp(Vector2(30, 150), Vector2(1250, 690))
	if p.distance_to(q) < 28:
		return
	var v := (p - q).normalized()
	_poly(PackedVector2Array([q + v * 28, q + v.orthogonal() * 20 - v * 10, q - v.orthogonal() * 20 - v * 10]), INK)
	_poly(PackedVector2Array([q + v * 20, q + v.orthogonal() * 12 - v * 6, q - v.orthogonal() * 12 - v * 6]), tint(f.id))
