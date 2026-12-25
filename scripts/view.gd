# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Draws the fight: background, stage, fighters, shots, sparks. Reads the world, never changes it.

const Text := preload("res://scripts/text.gd")
const Rig := preload("res://scripts/rig.gd")
const Orbs := preload("res://scripts/orbs.gd")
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
var kick := {}             ## 1 right after a blocked hit, fading
var rigs := {}             ## the jointed body of each fighter
var loose := {}            ## the picture of each severed limb, by its number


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
	kick.clear()
	for r in rigs.values() + loose.values():
		r.queue_free()
	rigs.clear()
	loose.clear()
	cam = Vector2(0, -70)
	zoom = 0.8
	for f in world.fighters:
		kick[f.id] = 0.0
		rigs[f.id] = Rig.new(f.me.look, tint(f.id))
		add_child(rigs[f.id])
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
		kick[f.id] = maxf(0.0, kick[f.id] - delta * 5.0)
		rigs[f.id].follow(f, clock + a, 0.0 if still else delta, spin.get(f.id, 0.0), kick[f.id])
	_limbs()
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
		if f.grounded and clock % 3 == 0 and (f.shove.length() > 1.5 or f.state == "hitstun" and absf(f.vel.x) > 3.0):  # heels scraping
			var way := signf(f.shove.x if f.shove.length() > 1.5 else f.vel.x)
			puff(f.pos + Vector2(-way * 10, -2), Vector2(-way * 1.2, -0.9), Color("fff0c0"), 18, 6)
			fx.append({"kind": "chip", "pos": f.pos, "vel": Vector2(-way * 2.0, -2.4), "g": 0.25, "age": 0, "life": 14, "col": Color("f8c848")})
		if f.shove.length() > 2.0 and clock % 2 == 0:  # torn along by an orb
			fx.append({"kind": "streak", "pos": f.pos + Vector2(sin(clock * 1.9) * 16, -14 - clock * 13 % 60), "vel": f.shove * 0.5, "age": 0, "life": 10, "col": Color(1, 1, 1, 0.85), "way": f.shove * 5.0})
		if f.state == "mend" and f.st > f.mender.start and clock % 5 == 0:
			var up_by := Vector2(sin(clock * 1.7) * 22, 0)
			fx.append({"kind": "plus", "pos": f.pos + up_by, "vel": Vector2(0, -1.5), "age": 0, "life": 36, "col": Color("7af0a0")})
		if f.frail() > 0.45 and f.state == "free" and clock % 34 == f.id * 9:
			fx.append({"kind": "drop", "pos": f.pos + Vector2(-f.face * 16, -76), "vel": Vector2(-f.face * 0.8, -1.4), "g": 0.12, "age": 0, "life": 26, "col": Color("a8e8ff")})
	_follow()


func _follow() -> void:
	var box := Rect2(-60, -120, 120, 110)
	for f in world.fighters:
		if not f.gone():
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
			kick[e.id] = 1.0
		"parry":
			label(e.pos + Vector2(0, -100), "PARRY!", Color("8ce0ff"))
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 16, "col": Color("8ce0ff"), "r": 60.0})
		"break":
			label(e.pos + Vector2(0, -100), "GUARD BREAK", Color("ff8c5a"))
			shake = 6.0
		"wound":
			var part: String = {"head": "HEAD", "torso": "BODY"}.get(e.limb, e.limb.get_slice("_", 0).to_upper())
			if e.level == 2:
				label(e.pos + Vector2(0, -124), part + " BROKEN", Color("ff9a3c"), 70)
				shake = maxf(shake, 5.0)
				fx.append({"kind": "crack", "pos": e.pos + Vector2(0, {"head": -78, "torso": -46, "arm_l": -46, "arm_r": -46}.get(e.limb, -14)), "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE})
		"stumble": label(e.pos + Vector2(0, -112), "STUMBLES", Color("ffe060"), 40)
		"topple": label(e.pos + Vector2(0, -112), "LOST FOOTING!", Color("ff7a5a"), 60)
		"upgrade":
			var pal: Array = Orbs.LIGHT[e.what]
			label(e.pos + Vector2(0, -126), ("POWER " if e.what == "might" else "ARMOR ") + str(e.level), pal[1], 80)
			shake = maxf(shake, 5.0)
			fx.append({"kind": "boom", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 26, "col": pal[1], "r": 90.0, "pal": pal})
			for i in 12:
				puff(e.pos + Vector2(i * 6 - 33, -4), Vector2(0, -2.0 - i % 4), pal[1], 26, 4)
		"boom":
			shake = maxf(shake, 8.0)
			fx.append({"kind": "boom", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE, "r": e.radius, "pal": Orbs.RED if e.red else HOT})
		"backfire":
			shake = 17.0
			label(e.pos + Vector2(0, -80), "BACKFIRE!", Color("ff5a50"), 80)
			for i in 3:
				fx.append({"kind": "boom", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 22 + i * 9, "col": Color.WHITE, "r": 90.0 + i * 40, "pal": Orbs.PURPLE})
		"clash":
			shake = maxf(shake, 9.0)
			label(e.pos + Vector2(0, -50), "CLASH!" if e.even else "OVERPOWERED", Color("fff08a"), 40)
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Color("fff08a"), "r": 64.0 if e.even else 40.0})
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color.WHITE, "r": 110.0 if e.even else 70.0})
			for i in 14:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.45) * (4.0 + i % 3 * 2), "g": 0.15, "age": 0, "life": 22, "col": Color("fff08a") if i % 2 else Color.WHITE})
		"fuse": shake = maxf(shake, 3.0)
		"surge":
			label(e.pos + Vector2(0, -126), "WHOLE AGAIN", Color("7af0a0"), 80)
			for i in 2:
				fx.append({"kind": "boom", "pos": e.pos + Vector2(0, -36), "vel": Vector2.ZERO, "age": 0, "life": 22 + i * 12, "col": Color.WHITE, "r": 80.0 + i * 50, "pal": [Color("28b060"), Color("7af0a0"), Color("f0fff4")]})
		"shell" when world.fighters[e.id].me.get("untouched", false): kick[e.id] = 1.0
		"shell":
			label(e.pos + Vector2(0, -112), "ABSORBED", Color("60f0d0"), 40)
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color("60f0d0"), "r": 70.0})
		"slam":
			shake = maxf(shake, 9.0)
			fx.append({"kind": "crack", "pos": e.pos + Vector2(0, -36), "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE})
		"pinned": label(e.pos + Vector2(0, -112), "PINNED", Color("ff9a3c"), 45)
		"cooling": label(e.pos + Vector2(0, -112), "NOT READY", Color("a8b4d8"), 22)
		"regrow":
			label(e.pos + Vector2(0, -126), e.limb.get_slice("_", 0).to_upper() + " GROWN BACK", Color("7af0a0"), 70)
			for i in 3:
				fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -36), "vel": Vector2.ZERO, "age": 0, "life": 16 + i * 8, "col": Color("7af0a0"), "r": 50.0 + i * 20})
		"locked": label(e.pos + Vector2(0, -112), "CAN'T!", Color("ff7a5a"), 26)
		"lift": label(e.pos + Vector2(0, -150), "GOT YOU!", Color("ffe060"), 40)
		"escape": label(e.pos + Vector2(0, -120), "BROKE FREE!", Color("8ce0ff"), 50)
		"hurl": shake = maxf(shake, 7.0)
		"slip": label(e.pos + Vector2(0, -112), "GRIP GAVE OUT", Color("ff7a5a"), 50)
		"sever":
			var part: String = e.limb.get_slice("_", 0)
			label(e.pos + Vector2(0, -126), part.to_upper() + " LOST!", Color("ff5a50"), 80)
			shake = 10.0
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color.WHITE, "r": 80.0})
			for i in 12:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(0, -44), "vel": Vector2.from_angle(i * 0.53) * 5.0, "g": 0.2, "age": 0, "life": 26, "col": Color.WHITE})
		"ko" when e.how != "fall": _destroyed(e)
		"ko":
			shake = 13.0
			var s: Dictionary = world.t.stage
			var p := Vector2(clampf(e.pos.x, -s.blast_x, s.blast_x), clampf(e.pos.y, s.blast_top, s.blast_bottom))
			fx.append({"kind": "burst", "pos": p, "vel": Vector2.ZERO, "age": 0, "life": 34, "col": tint(e.id)})


## A body gives out: blown to pieces, or cut in two. The pieces themselves are world.items.
func _destroyed(e: Dictionary) -> void:
	var mid: Vector2 = e.pos + Vector2(0, -42)
	var col := tint(e.id)
	shake = 18.0
	label(mid + Vector2(0, -80), "CUT IN HALF!" if e.how == "cleave" else "BLOWN APART!", Color("ff5a50"), 90)
	if e.how == "cleave":
		fx.append({"kind": "slash", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 22, "col": Color.WHITE, "dir": e.dir})
	else:
		fx.append({"kind": "star", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 16, "col": Color("ffb03c"), "r": 120.0})
		for i in 2:
			fx.append({"kind": "ring", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 20 + i * 12, "col": [Color.WHITE, col][i], "r": 130.0 + i * 60})
		for i in 18:
			puff(mid, Vector2.from_angle(i * 0.35) * (2.0 + i % 4 * 1.3), HOT[i % 3] if i % 2 == 0 else Color("6a5a64"), 26 + i % 3 * 6, 15.0)
	for i in 34:
		var v := Vector2.from_angle(i * 2.4) * (2.5 + i % 6 * 1.4) + Vector2(e.dir * 1.5, -3.0)
		fx.append({"kind": "chip", "pos": mid, "vel": v, "g": 0.24, "age": 0, "life": 40 + i % 5 * 6, "col": [Color("c8323c"), Color("e8505a"), col][i % 3], "size": 2.0 if i % 3 else 3.0})


# ---- drawing ----------------------------------------------------------------
func _cam(t := Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(_screen() * t)
	set_meta("cam", _screen())  # Orbs squashes circles and has to find its way back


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
	for l in world.lights:
		Orbs.pickup(self, l, world.t.lights.stay, clock + a)
	for s in world.shots:
		if s.kind in ["trap", "pillar", "sun"]:
			_shot(s)
	for f in world.fighters:
		if not f.gone():
			_fighter(f)
	_cam()
	for f in world.fighters:
		_swing(f)
	for i in world.items:
		_limb(i, i.pos, i.turn)
	for f in world.fighters:
		if not f.item.is_empty():
			_limb(f.item, at(f) + rigs[f.id].hold_at + Vector2(0, 6), 0.0)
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


func _fighter(f) -> void:
	var here := at(f)
	if f.grounded:
		draw_colored_polygon(_oval(here + Vector2(0, 3), Vector2(24, 5)), Color(0, 0, 0, 0.22))
	var col := Color.WHITE
	if f.state == "hitstun" and f.freeze > 0:
		col = Color(2.4, 2.2, 1.8)
	elif f.invuln > 0 and not f.state in ["roll", "climb", "ledge"] and f.invuln < 9999 and clock / 4 % 2 == 0:
		col = Color(1.5, 1.5, 1.5, 0.5)
	if f.aura > 0 or f.state == "mend" and f.mender.kind == "aura":
		var k: float = minf(1.0, f.aura / 25.0) if f.aura > 0 else clampf(f.st / float(f.mender.start), 0.15, 1.0)
		Orbs.aura(self, here, k, clock + a)
	draw_texture(rigs[f.id].get_texture(), here - Rig.FEET, col)
	if f.state == "mend" and f.mender.kind == "focus":  # the circle a mage stands in
		var wide := 34.0 * minf(1.0, f.st / float(f.mender.start))
		for i in 2:
			var ring := _oval(here + Vector2(0, 2), Vector2(wide - i * 9, (wide - i * 9) * 0.24))
			ring.append(ring[0])
			draw_polyline(ring, Color("7af0a0") if i == 0 else Color("e0ffe8"), 2.5 - i)
	if f.me.get("untouched", false):
		if f.state == "block" or kick[f.id] > 0.02:
			Orbs.untouched(self, here + Vector2(0, -40), f.face, kick[f.id], f.state == "block" and f.st <= world.t.global.parry_frames, clock + a)
	elif f.armor == 2 and f.shell_cd == 0:
		for i in 2:
			draw_arc(here + Vector2(0, -38), 50.0 - i * 4, clock * 0.03 + i * PI, clock * 0.03 + i * PI + 2.4, 24, Color(0.38, 0.94, 0.82, 0.75 - i * 0.25), 3.0 - i)
	if f.rooted > 0:
		for i in 2:
			draw_line(here + Vector2(-7 + i * 14, 2), here + Vector2(-12 + i * 24, -18), INK, 5)
			draw_line(here + Vector2(-7 + i * 14, 2), here + Vector2(-12 + i * 24, -18), Color("d89858"), 2.5)
	if f.state == "attack" and f.move_id == "kp" and f.st <= f.move.windup:
		Orbs.merging(self, here + Vector2(f.face * 40, -46), minf(1.0, f.st / (f.move.windup - 1.0)), f.hold_t / float(f.move.overload), clock + a)
	elif f.state == "attack" and f.move.has("shot") and f.move.shot.kind in ["blue", "red"] and f.st < f.move.windup:
		var pal: Array = Orbs.BLUE if f.move.shot.kind == "blue" else Orbs.RED
		var u: float = f.st / float(f.move.windup)
		Orbs.ball(self, here + Vector2(f.face * 32, -46), 3.0 + 11.0 * u, pal, clock)
		Orbs.field(self, here + Vector2(f.face * 32, -46), 40.0, pal, 1, clock * 2.0)
	if f.state == "block" and (f.might == 0 or f.me.get("untouched", false)):  # bare arms: only how much is left, under the feet
		pass
	elif f.state == "block":
		_cam(Transform2D(0, here) * Transform2D(0, Vector2(f.face, 1), 0, Vector2.ZERO))
		var left: float = clampf(f._guard_left() / f.cfg.guard_max, 0.0, 1.0)
		Gear.guard(self, f.cls, left, kick[f.id], f.st <= world.t.global.parry_frames, clock + a)
		_cam()


## Make a picture for every new severed limb and drop those that are gone.
func _limbs() -> void:
	var live := {}
	var all: Array = world.items.duplicate()
	for s in world.shots:
		if s.has("item"):
			all.append(s.item)
	for f in world.fighters:
		if not f.item.is_empty():
			all.append(f.item)
	for i in all:
		live[i.n] = true
		if not loose.has(i.n):
			loose[i.n] = Rig.new(world.fighters[i.id].me.look, tint(i.id), i.limb, i.gone, i.bare)
			add_child(loose[i.n])
	for n in loose.keys():
		if not live.has(n):
			loose[n].queue_free()
			loose.erase(n)


func _limb(i: Dictionary, p: Vector2, turn: float) -> void:
	if loose.has(i.n):
		_cam(Transform2D(turn, p))
		draw_texture(loose[i.n].get_texture(), -Rig.FEET)
		_cam()


func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2.from_angle(i * TAU / 20.0) * r)
	return pts


func _palette(cls: String) -> Array:
	return {"warrior": MINT, "archer": COLD, "mage": HOT}[cls]


## A crescent over the area the blow covers, so its reach is easy to read.
func _swing(f) -> void:
	var boxes: Array = f.melee_boxes()
	for i in boxes.size():
		var b := Rect2(boxes[i].position + at(f) - f.pos, boxes[i].size)
		var dir: int = f.face if i == 0 else -f.face
		var u: float = (f.st - f.move.windup) / float(f.move.active)
		var pal := _palette(f.move.cls)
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
		"blue":
			Orbs.whirl(self, p, s.move.shot.radius * 0.6, Orbs.BLUE, 1, clock + a)
			Orbs.ball(self, p, 20.0, Orbs.BLUE, clock + a)
		"red":
			Orbs.whirl(self, p, s.move.shot.radius * 0.65, Orbs.RED, -1, clock + a)
			for i in 4:
				draw_circle(p - s.vel * i * 1.6, 15.0 - i * 3, Color(Orbs.RED[0], 0.3))
			Orbs.ball(self, p, 18.0, Orbs.RED, clock + a)
		"purple":
			for i in 5:  # what it leaves of the air behind it
				draw_circle(p - s.vel * (i + 1) * 4.5, s.size.x * (0.5 - i * 0.07), Color(Orbs.PURPLE[0], 0.16))
			Orbs.whirl(self, p, s.size.x * 1.35, Orbs.PURPLE, 1, (clock + a) * 1.4)
			for i in 4:  # arcs of raw force
				var from := Vector2.from_angle(clock / 3 * 1.9 + i * TAU / 4.0)
				var bolt := PackedVector2Array()
				for n in 6:
					bolt.append(p + from.rotated(sin(n * 2.6 + clock / 2 + i) * 0.24) * s.size.x * (0.3 + n * 0.13))
				draw_polyline(bolt, Color("fff0ff"), 2.5)
			Orbs.purple(self, p, s.size.x * 0.62, clock + a)
		"twin":
			var turn := Vector2.from_angle((clock + a) * 0.22) * 44.0
			Orbs.field(self, p, s.size.x, Orbs.PURPLE, 1, clock + a)
			for i in 5:
				var trail := turn.rotated(-i * 0.22)
				draw_circle(p + trail, 16.0 - i * 2, Color(Orbs.BLUE[0], 0.3))
				draw_circle(p - trail, 16.0 - i * 2, Color(Orbs.RED[0], 0.3))
			Orbs.ball(self, p + turn, 22.0, Orbs.BLUE, clock + a)
			Orbs.ball(self, p - turn, 22.0, Orbs.RED, clock + a)
		"boom": pass
		"limb": _limb(s.item, p + Vector2(0, 5), clock * 0.4 * dir)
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
		"chip": draw_rect(Rect2(p.pos - Vector2(2, 2), Vector2(4, 4) * (1.2 - u) * p.get("size", 1.0)), p.col)
		"slash":
			var way := Vector2(p.dir, -0.35).normalized() * 190.0 * minf(1.0, u * 5.0)
			var thin := way.orthogonal().normalized() * 9.0 * (1.0 - u)
			_poly(PackedVector2Array([p.pos - way, p.pos + thin, p.pos + way, p.pos - thin]), p.col)
		"ring": draw_arc(p.pos, p.r * sqrt(u), 0, TAU, 30, Color(p.col, 1.0 - u), 5.0 * (1.0 - u) + 1)
		"star":
			for layer in 2:
				var pts := PackedVector2Array()
				for i in 16:
					var r: float = p.r * (1.0 if i % 2 == 0 else 0.36) * (1.0 - u * 0.7) * (1.0 - layer * 0.35)
					pts.append(p.pos + Vector2.from_angle(i * TAU / 16.0 + 0.2) * r)
				_poly(pts, p.col if layer == 0 else Color.WHITE)
		"plus":
			for r in [[5.0, INK], [3.5, p.col]]:
				var c := Color(r[1], 1.0 - u)
				draw_line(p.pos - Vector2(r[0], 0), p.pos + Vector2(r[0], 0), c, r[0] - 1.0)
				draw_line(p.pos - Vector2(0, r[0]), p.pos + Vector2(0, r[0]), c, r[0] - 1.0)
		"streak": draw_line(p.pos - p.way, p.pos, Color(p.col, p.col.a * (1.0 - u)), 3.0 * (1.0 - u) + 0.5)
		"drop":
			draw_circle(p.pos, 3.4, INK)
			draw_circle(p.pos, 2.2, p.col)
		"boom": Orbs.boom(self, p.pos, p.r, p.pal, maxf(u, 0.02))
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


## Name tag, dizzy stars and guard bar, in screen pixels.
func _marker(f, to: Transform2D) -> void:
	if f.gone():
		return
	var col := tint(f.id)
	var here := at(f)
	var p: Vector2 = to * (here + Vector2(0, -104))
	Text.put(self, "YOU" if f.id == 0 else "CPU", p + Vector2(0, -24), 17, col.lightened(0.35), 0.5, true, 5)
	_poly(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(8, -1), p + Vector2(0, 8)]), col)
	if f.id == 0 and not f.loaded() and f.state == "free" and world.in_reach(f).has("light"):
		Text.put(self, "U  TAKE", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
	if f.id != 0 and f.can_be_lifted() and not world.fighters[0].loaded() and world._near(world.fighters[0], f.pos):
		Text.put(self, "U  LIFT", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
	if f.state == "held":
		var grip: float = 1.0 - (f.st + f.struggle * world.t.carry.struggle) / world.t.carry.hold_frames
		draw_rect(Rect2(p.x - 34, p.y - 58, 68, 8), INK)
		draw_rect(Rect2(p.x - 32, p.y - 56, 64 * clampf(grip, 0, 1), 4), Color("ffe060"))
		if f.id == 0:
			Text.put(self, "MASH TO BREAK FREE", p + Vector2(0, -84), 20, Color.WHITE, 0.5, true, 6)
	if f.state == "daze":
		for i in 3:
			var turn := clock * 0.12 + i * TAU / 3
			draw_circle(to * (here + Vector2(cos(turn) * 22, -84 + sin(turn) * 6)), 6, Color("ffe060"))
	if f.state == "mend":  # to the next limb grown back, else to the end
		var m: Dictionary = f.mender
		var done: float = maxf(0.0, f.st - m.start)
		var grows: bool = m.regrow > 0 and f.lost.values().has(true)
		var u: float = fmod(done, m.regrow) / m.regrow if grows else done / (m.max - m.start)
		draw_rect(Rect2(p.x - 44, p.y - 46, 88, 10), INK)
		draw_rect(Rect2(p.x - 42, p.y - 44, 84 * u, 6), Color("7af0a0"))
		Text.put(self, "GROWING BACK" if grows else "HEALING", p + Vector2(0, -72), 16, Color("7af0a0"), 0.5, true, 5)
	if f.state == "block" or f.state == "ledge":
		var left: float = f._guard_left() / f.cfg.guard_max if f.state == "block" else 1.0 - f.st / float(maxi(1, f.ledge_time()))
		var q: Vector2 = to * (here + Vector2(0, 9 if f.state == "block" else -88))
		draw_rect(Rect2(q.x - 34, q.y, 68, 8), INK)
		draw_rect(Rect2(q.x - 32, q.y + 2, 64 * clampf(left, 0, 1), 4), Color("ff5a4a").lerp(Color("7af0a0"), clampf(left, 0, 1)))


## An arrow at the screen edge for a fighter out of view.
func _offscreen(f, to: Transform2D) -> void:
	if f.gone():
		return
	var p: Vector2 = to * (at(f) + Vector2(0, -36))
	var q := p.clamp(Vector2(30, 150), Vector2(1250, 690))
	if p.distance_to(q) < 28:
		return
	var v := (p - q).normalized()
	_poly(PackedVector2Array([q + v * 28, q + v.orthogonal() * 20 - v * 10, q - v.orthogonal() * 20 - v * 10]), INK)
	_poly(PackedVector2Array([q + v * 20, q + v.orthogonal() * 12 - v * 6, q - v.orthogonal() * 12 - v * 6]), tint(f.id))
