# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Draws the fight: background, stage, fighters, shots, sparks. Reads the world, never changes it.

const Text := preload("res://scripts/text.gd")
const Rig := preload("res://scripts/rig.gd")
const Orbs := preload("res://scripts/orbs.gd")
const Blades := preload("res://scripts/blades.gd")
const Chains := preload("res://scripts/chains.gd")
const Thrust := preload("res://scripts/thrust.gd")
const Shrine := preload("res://scripts/shrine.gd")
const Gear := preload("res://scripts/gear.gd")
const Arena := preload("res://scripts/arena.gd")
const Shape := preload("res://scripts/shape.gd")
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
var sky := SubViewport.new() ## the space inside the hollow sky
var sky_look := ShaderMaterial.new()
var shrine_look := ShaderMaterial.new()
var pane := ColorRect.new()
var floor_line := Color(1.0, 0.98, 0.9)
var sky_t := -1            ## frames since it opened; -1 = closed
var sky_left := 0.0        ## 1 open, falling to 0 once it ends
var arena := Arena.new()    ## sea, ruins and island
var halo := Node2D.new()   ## light added on top of the picture
var shock := ColorRect.new() ## bends the picture around great blasts
var shade := GradientTexture2D.new() ## darker corners
var soft := GradientTexture2D.new()  ## one round patch of light
var trail := {}            ## where each fighter was lately, newest last
var fine := true:          ## false leaves out light, bending and trails, and paints realms smaller
	set(on):
		fine = on
		sky.size = Vector2i(640, 360) if on else Vector2i(320, 180)
		pane.size = sky.size
var loose := {}            ## the picture of each severed limb, by its number


func _ready() -> void:
	add_child(arena)
	for g in [shade, soft]:
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 128
		g.height = 128
		g.gradient = Gradient.new()
	shade.fill_to = Vector2(1.18, 0.5)
	shade.gradient.offsets = PackedFloat32Array([0.45, 1.0])
	shade.gradient.colors = PackedColorArray([Color(0.05, 0.03, 0.14, 0.0), Color(0.05, 0.03, 0.14, 0.62)])
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(0.5, 0.5, 0.5), Color(0.12, 0.12, 0.12), Color.BLACK])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/pixel.gdshader")
	sky.size = Vector2i(640, 360)
	sky.transparent_bg = true
	sky.disable_3d = true
	sky.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sky_look.shader = preload("res://scripts/canvas_vfx_hollow_sky.gdshader")
	shrine_look.shader = preload("res://scripts/canvas_vfx_red_shrine.gdshader")
	var shrine := Shrine.new()
	add_child(shrine)
	shrine_look.set_shader_parameter("art", shrine.get_texture())
	halo.material = CanvasItemMaterial.new()
	halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	halo.draw.connect(_light_up)
	add_child(halo)
	shock.size = Vector2(1280, 720)
	shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shock.material = ShaderMaterial.new()
	shock.material.shader = preload("res://scripts/canvas_vfx_shock.gdshader")
	shock.visible = false
	add_child(shock)
	pane.size = sky.size
	pane.material = sky_look
	sky.add_child(pane)
	add_child(sky)


func reset(p_world, p_skins: Array) -> void:
	world = p_world
	skins = p_skins
	fx.clear()
	spin.clear()
	was.clear()
	kick.clear()
	trail.clear()
	arena.build(world.t.stage)
	for r in rigs.values() + loose.values():
		r.queue_free()
	rigs.clear()
	loose.clear()
	cam = Vector2(0, -70)
	zoom = 0.8
	sky_t = -1
	for f in world.fighters:
		kick[f.id] = 0.0
		rigs[f.id] = Rig.new(f.me.look, tint(f.id))
		add_child(rigs[f.id])
		trail[f.id] = []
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
	sky.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sky_t >= 0 else SubViewport.UPDATE_DISABLED
	if sky_t >= 0:
		pane.material.set_shader_parameter("age", sky_t + a)
		pane.material.set_shader_parameter("left", sky_left)
	arena.build(world.t.stage)
	_bend()
	halo.visible = fine
	halo.queue_redraw()
	queue_redraw()


## Great blasts push the picture outward for a moment.
func _bend() -> void:
	var waves := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	var n := 0
	for p in fx:
		if n < 3 and p.has("bend"):
			var u: float = (p.age + a) / p.life
			var on: Vector2 = _screen() * p.pos / Vector2(1280, 720)
			waves[n] = Vector4(on.x, on.y, 0.05 + 0.95 * sqrt(u) * p.bend, 0.045 * p.bend * (1.0 - u) * (1.0 - u))
			n += 1
	shock.visible = fine and n > 0
	if shock.visible:
		shock.material.set_shader_parameter("waves", waves)


## Once per game frame, after the world has moved.
func tick() -> void:
	clock += 1
	shake *= 0.86
	if sky_t >= 0:
		sky_t += 1
		if world.realm.is_empty():
			sky_left -= 0.05
			if sky_left <= 0.0:
				sky_t = -1
	for e in world.events:
		_react(e)
	world.events.clear()
	for p in fx:
		p.age += 1
		p.pos += p.vel
		p.vel.y += p.get("g", 0.0)
	fx = fx.filter(func(p): return p.age < p.life)
	for f in world.fighters:
		var fast: bool = f.state in ["dash", "roll", "hurl"] or f.state == "attack" and (f.move.has("slip") or f.move.has("steer") or f.move.has("seek") or not f.leash.is_empty()) or f.state == "hitstun" and f.vel.length() > 9.0
		if fast and fine:
			trail[f.id].append(f.pos)
		if trail[f.id].size() > (6 if fast else 0):
			trail[f.id].pop_front()
		if f.state == "hitstun" and f.vel.length() > 6.0:
			spin[f.id] = spin.get(f.id, 0.0) + signf(f.vel.x) * clampf(f.vel.length() * 0.018, 0.06, 0.24)
		else:  # rolls on to its feet instead of snapping upright
			var on: float = spin.get(f.id, 0.0)
			spin[f.id] = move_toward(on, roundf(on / TAU) * TAU, 0.34)
		if f.me.get("jets", false) and not f.gone():  # sparks and light left behind by every nozzle that burns
			for n in ["fl", "fr", "hl", "hr"]:
				var burn: float = rigs[f.id].jets[n]
				if burn > 0.35 and (clock + int(n.ends_with("r"))) % 2 == 0:
					var from: Vector2 = f.pos + (rigs[f.id].feet if n[0] == "f" else rigs[f.id].hands)[n[1]] + rigs[f.id].ways[n] * 16.0 * burn
					puff(from, rigs[f.id].ways[n] * 2.2 * burn, Color(Thrust.JET[1], 0.75), 16, 4.0 + burn * 2.5)
					if clock % 6 < 2:
						fx.append({"kind": "chip", "pos": from, "vel": rigs[f.id].ways[n] * 3.0 + Vector2(sin(clock * 2.3) * 1.6, 0), "g": 0.12, "age": 0, "life": 18, "col": Color.WHITE})
		if f.state == "dash" and clock % 2 == 0:
			puff(f.pos + Vector2(-f.face * 14, -10 - clock % 7 * 8), Vector2(-f.face, 0), Color(1, 1, 1, 0.8), 10, 4)
		if f.state == "hitstun" and f.vel.length() > 7.0 and clock % 2 == 0:
			puff(f.pos + Vector2(0, -36), Vector2.ZERO, Color(1, 1, 1, 0.8), 16, 9)
		if f.flip_t > 0 and f.flip_t % 3 == 0:  # the air it pushes off in a second jump
			puff(f.pos + Vector2(0, -20), Vector2(-f.vel.x * 0.1, 0.8), Color(1, 1, 1, 0.55), 14, 4)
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
	if pane.material == shrine_look and not world.realm.is_empty() and world.realm.age > 26:  # cuts from every side
		var r: Dictionary = world.realm
		for i in 3:
			var h := clock * 7.0 + i * 31.7
			var near: Vector2 = r.pos + Vector2(sin(h * 1.3) * 420.0, -90.0 + cos(h * 2.1) * 150.0)
			if i == 0 and not r.caught.is_empty():
				near = world.fighters[r.caught[clock % r.caught.size()]].pos + Vector2(sin(h) * 14.0, -40.0 + cos(h * 1.7) * 24.0)
			var way := Vector2.from_angle(h * 2.39) * (150.0 + 170.0 * absf(sin(h * 0.7)))
			fx.append({"kind": "cutline", "pos": near, "vel": Vector2.ZERO, "age": 0, "life": 11, "col": Color.WHITE if i < 2 else Color("ff6a70"), "way": way})
	_follow()


func _follow() -> void:
	var box := Rect2(-60, -120, 120, 110)
	for f in world.fighters:
		if not f.gone():
			var ahead: float = clampf(f.vel.x * 14.0, -90, 90)
			box = box.expand(Vector2(clampf(f.pos.x + ahead, -660, 660), clampf(f.pos.y - 36, -430, 190)))
	var want := clampf(minf(640.0 / (box.size.x + 300.0), 360.0 / (box.size.y + 270.0)), 0.42, 0.9)
	zoom = lerpf(zoom, want, 0.05)
	for f in world.fighters:  # come close for the hand sign
		if f.state == "attack" and f.move.has("realm") and f.st < f.move.windup:
			zoom = lerpf(zoom, 1.75, 0.14)
			cam = cam.lerp(f.pos + Vector2(f.face * 12.0, -46), 0.2)
			return
	cam = cam.lerp(box.get_center() + Vector2(0, -26.0), 0.08)


func puff(p: Vector2, v: Vector2, c: Color, life := 14, r := 6.0) -> void:
	fx.append({"kind": "puff", "pos": p, "vel": v, "age": 0, "life": life, "col": c, "r": r})


## A wave through the picture. size 1 crosses the whole screen.
func bend(p: Vector2, size: float, life := 26) -> void:
	fx.append({"kind": "bend", "pos": p, "vel": Vector2.ZERO, "age": 0, "life": life, "col": Color.WHITE, "bend": size})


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
			if e.speed > 11.0:
				bend(e.pos, 0.3, 16)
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
			shake = maxf(shake, 3.0)
			fx.append({"kind": "ascend", "pos": e.pos, "vel": Vector2.ZERO, "age": 12, "life": 54, "col": pal[1], "id": e.id, "what": e.what, "level": e.level})
			for i in 12:
				puff(e.pos + Vector2(i * 6 - 33, -4), Vector2(0, -2.0 - i % 4), pal[1], 26, 4)
		"beast", "beast_gone":
			for i in 12:
				puff(e.pos + Vector2(i * 6 - 33, -8 - i % 4 * 9), Vector2((i - 6) * 0.3, -1.2 - i % 3), Color("3a2434") if i % 3 else Color("c83a4a"), 26, 9)
		"beast_hit":
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 8, "col": Color("fff08a"), "r": 24.0})
			if e.dmg >= 1.0:
				label(e.pos + Vector2(0, -44), "%d" % roundi(e.dmg), Color("ffd0a0"), 24)
		"beast_slam":
			shake = maxf(shake, 6.0)
			fx.append({"kind": "crack", "pos": e.pos + Vector2(0, -4), "vel": Vector2.ZERO, "age": 0, "life": 22, "col": Color("ff6a70")})
			for i in 10:
				puff(e.pos + Vector2(i * 12 - 54, -3), Vector2((i - 5) * 0.35, -1.6 - i % 3), Color("c83a4a") if i % 2 else Color("3a2434"), 20, 7)
		"steal":
			label(e.pos + Vector2(0, -122), "TOOK " + e.name, Chains.SOUL[1], 75)
			fx.append({"kind": "ring", "pos": e.to + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Chains.SOUL[1], "r": 70.0})
			for i in 14:  # it runs down the chain to him
				var from: Vector2 = e.to + Vector2(0, -40) + Vector2.from_angle(i * 0.45) * 22.0
				puff(from, (e.pos + Vector2(0, -44) - from) / 24.0, Chains.SOUL[1 + i % 2], 22 + i % 5, 6)
		"boom" when e.purple:
			shake = 20.0
			bend(e.pos, 1.0, 40)
			fx.append({"kind": "unmake", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 44, "col": Color.WHITE, "r": e.radius * 0.95})
		"realm":
			shake = 14.0
			bend(e.pos + Vector2(0, -56), 1.0, 36)
			sky_t = 0
			sky_left = 1.0
			var on: Vector2 = _screen() * (e.pos + Vector2(0, -56)) / Vector2(1280, 720)
			pane.material = shrine_look if e.style == "shrine" else sky_look
			floor_line = Color(1.0, 0.62, 0.5) if e.style == "shrine" else Color(1.0, 0.98, 0.9)
			pane.material.set_shader_parameter("origin", on)
		"sear":
			shake = maxf(shake, 4.0)
			fx.append({"kind": "crack", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Color("dff6ff")})
			for i in 6:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 1.05 + clock) * 3.2, "g": 0.1, "age": 0, "life": 16, "col": Color.WHITE if i % 2 else Color("c8323c")})
		"boom":
			shake = maxf(shake, 4.0 if e.by == "rocket" else 8.0)
			if e.by != "rocket":
				bend(e.pos, 0.4, 20)
			var links: bool = e.by == "xchain"
			fx.append({"kind": "boom", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE, "r": e.radius, "pal": Chains.SOUL if links else HOT})
			for i in 12 if links else 0:  # broken links
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.53) * (4.0 + i % 3 * 1.5), "g": 0.2, "age": 0, "life": 24, "col": Chains.IRON if i % 2 else Chains.SOUL[1]})
		"backfire":
			shake = 17.0
			bend(e.pos, 0.6)
			label(e.pos + Vector2(0, -80), "BACKFIRE!", Color("ff5a50"), 80)
			for i in 3:
				fx.append({"kind": "boom", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 22 + i * 9, "col": Color.WHITE, "r": 90.0 + i * 40, "pal": Orbs.PURPLE})
		"clash":
			shake = maxf(shake, 9.0)
			bend(e.pos, 0.35, 20)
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
		"slowed": label(e.pos + Vector2(0, -112), "SLOWED", Chains.SOUL[1], 40)
		"faded": label(e.pos + Vector2(0, -112), "IT FADED", Color("8fa8a4"), 45)
		"charge": fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -44), "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Chains.SOUL[1], "r": 34.0})
		"drain":  # life runs from them to him
			label(e.pos + Vector2(0, -126), "HEALED", Color("7af0a0"), 50)
			for i in 12:
				var from: Vector2 = e.to + Vector2(0, -42) + Vector2.from_angle(i * 0.52) * 24.0
				puff(from, (e.pos + Vector2(0, -44) - from) / 18.0, Color("7af0a0") if i % 2 else Color("e8fff0"), 18 + i % 5, 6)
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
			bend(p, 0.8, 34)
			fx.append({"kind": "burst", "pos": p, "vel": Vector2.ZERO, "age": 0, "life": 34, "col": tint(e.id)})


## A body gives out: blown to pieces, or cut in two. The pieces themselves are world.items.
func _destroyed(e: Dictionary) -> void:
	var mid: Vector2 = e.pos + Vector2(0, -42)
	var col := tint(e.id)
	shake = 18.0
	bend(mid, 0.7, 30)
	if e.how == "head":
		mid = e.pos + Vector2(0, -66)
	label(mid + Vector2(0, -80), {"cleave": "CUT IN HALF!", "head": "HEAD BURST!" if pane.material == sky_look else "HEAD LOST!"}.get(e.how, "BLOWN APART!"), Color("ff5a50"), 90)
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
	if sky_t < 0 or sky_t < 40 or sky_left < 1.0:  # behind a full realm nobody sees it
		arena.backdrop(self, cam_was.lerp(cam, a), lerpf(zoom_was, zoom, a), clock + a)
		if fine:
			_dust()
		_cam()
		arena.island(self)
	_cam()
	_hollow_sky()
	for l in world.lights:
		var shown: Dictionary = l.duplicate()
		shown.pos = l.get("was", l.pos).lerp(l.pos, a)
		Orbs.pickup(self, shown, world.t.lights.stay, clock + a)
	for s in world.shots:
		if s.kind in ["trap", "pillar", "sun"]:
			_shot(s)
	for f in world.fighters:
		if not f.gone():
			_fighter(f)
	_cam()
	for b in world.beasts:
		draw_colored_polygon(_oval(b.pos + Vector2(0, 3), Vector2(24, 4)), Color(0, 0, 0, 0.22))
		Blades.beast(self, b, b.pos + b.vel * (a - 1.0), tint(b.owner), clock + a)
	for f in world.fighters:
		if f.state == "attack" and f.move.has("cone"):
			var from: Vector2 = at(f) + Vector2(f.face * 26, -46)
			if f.move.cone.get("look", "") == "ray":
				from = at(f) + Vector2(f.face * 6, -46)
				if f.st < f.move.windup:
					Thrust.gather(self, from, f.st / float(f.move.windup), clock + a)
				elif f.st < f.move.windup + f.move.active:
					Thrust.ray(self, from, f.face, f.move.cone.length, 44.0 if f.move.cone.length > 1000 else 32.0, (f.st - f.move.windup) / float(f.move.active), clock + a)
					shake = maxf(shake, 7.0 if f.move.cone.length > 1000 else 4.0)
			elif f.st < f.move.windup:
				Blades.charge(self, from + Vector2(f.face * 8, 0), f.st / float(f.move.windup), clock + a)
			elif f.st < f.move.windup + f.move.active:
				Blades.cone(self, from, f.face, f.move.cone.length, f.move.cone.spread, (f.st - f.move.windup) / float(f.move.active), clock + a)
				shake = maxf(shake, 3.0)
	for f in world.fighters:
		_swing(f)
		if not f.leash.is_empty():
			var bound: Vector2 = at(world.fighters[f.leash.foe]) + Vector2(0, -40)
			var hand: Vector2 = at(f) + rigs[f.id].hands.r
			Chains.line(self, hand, bound, clock + a, 0.0, 3.0, 0.7)
			Chains.cuff(self, bound, (bound - hand).normalized(), 1.0, 0.8)
		if not f.stolen.is_empty() and not f.gone():
			Chains.held(self, at(f), f.stolen_left, clock + a)
		if f.charges > 0 and not f.gone():
			Chains.marks(self, at(f), f.charges, clock + a)
		if f.slowed > 0 and not f.gone():
			Chains.shackle(self, at(f), clock + a)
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
	draw_texture_rect(shade, Rect2(0, 0, 1280, 720), false)
	var to := _screen()
	for b in world.beasts:  # each has its own life
		var p: Vector2 = to * (b.pos + b.vel * (a - 1.0) + Vector2(0, -50 if b.kind == "hound" else -80))
		draw_rect(Rect2(p.x - 32, p.y, 64, 9), INK)
		draw_rect(Rect2(p.x - 30, p.y + 2, 60 * clampf(b.hp / b.full, 0.0, 1.0), 5), Color.WHITE if b.flash > 4 else tint(b.owner).lightened(0.2))
	for f in world.fighters:
		_marker(f, to)
		_offscreen(f, to)
	for p in fx:
		if p.kind == "text":
			var u: float = p.age / float(p.life)
			Text.put(self, p.s, to * p.pos, 22, Color(p.col, minf(1.0, (1.0 - u) * 3.0)), 0.5, true, 7)


## Warm specks on the wind, between the ruins and the island.
func _dust() -> void:
	var eye := cam_was.lerp(cam, a) * 0.7
	for i in 34:
		var near := 0.5 + fmod(i * 0.618, 1.0)
		var p := Vector2(fposmod(i * 197.0 + (clock + a) * 0.55 * near - eye.x * near, 1360.0) - 40.0, fposmod(i * 131.0 + sin((clock + a) * 0.012 + i) * 40.0 - (clock + a) * 0.16 * near - eye.y * near, 760.0) - 20.0)
		draw_rect(Rect2(p, Vector2(3, 3) * near), Color(1.0, 0.82, 0.6, 0.28 + 0.3 * sin((clock + a) * 0.03 + i * 1.7)))


func _glow(p: Vector2, r: float, c: Color, k: float) -> void:
	halo.draw_texture_rect(soft, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r * k, c.g * k, c.b * k))


## Everything that shines lights the air around it. All of it is one texture, so one draw call.
func _light_up() -> void:
	if world == null:
		return
	halo.draw_set_transform_matrix(_screen())
	if sky_t < 0:
		for i in arena.spots.size():
			_glow(arena.spots[i], 88.0, Color("ff9a40"), 0.42 + 0.07 * sin(clock * 0.21 + i * 2.0) + 0.04 * sin(clock * 0.53 + i))
	for l in world.lights:
		_glow(l.pos + Vector2(0, -30), 100.0, Orbs.LIGHT[l.what][1], 0.5 + 0.1 * sin(clock * 0.1))
	for s in world.shots:
		var c: Color = {"blue": Orbs.BLUE[1], "red": Orbs.RED[1], "purple": Orbs.PURPLE[1], "cut": Color("ff5a6a"), "cross": Color("ff5a6a"), "xchain": Chains.SOUL[1], "siphon": Chains.SOUL[1], "snare": Chains.SOUL[1], "pulse": Thrust.JET[1], "rocket": Thrust.FIRE[1]}.get(s.kind, _palette(s.cls)[1])
		if s.kind in ["trap", "limb", "boom", "arrow"] or s.age < s.get("arm", 0):
			continue
		_glow(s.pos + s.vel * (a - 1.0), 60.0 + maxf(s.size.x, s.size.y) * 0.9, c, 0.6)
	for f in world.fighters:
		if f.state == "attack" and f.move.has("cone"):
			var u: float = minf(1.0, f.st / float(f.move.windup))
			var burns: bool = f.st >= f.move.windup and f.st < f.move.windup + f.move.active
			if f.move.cone.get("look", "") == "ray":
				_glow(at(f) + Vector2(f.face * 10, -46), 200.0 if burns else 120.0 * u, Thrust.JET[1], 0.7)
				for i in int(f.move.cone.length / 160.0) if burns else 0:
					_glow(at(f) + Vector2(f.face * (120 + i * 160), -46), 170.0, Thrust.JET[0], 0.5)
				continue
			_glow(at(f) + Vector2(f.face * (170 if burns else 34), -46), 260.0 if burns else 110.0 * u, Color("ff7a28"), 0.6)
		elif f.state == "attack" and f.move.has("overload") and f.st <= f.move.windup:
			_glow(at(f) + Vector2(f.face * 40, -46), 150.0, Orbs.PURPLE[1], 0.5)
		elif f.me.get("jets", false) and rigs[f.id].jets.fl + rigs[f.id].jets.fr > 0.4:
			_glow(at(f) + (rigs[f.id].feet.l + rigs[f.id].feet.r) / 2.0, 70.0, Thrust.JET[1], 0.4)
		elif f.state == "mend":
			_glow(at(f) + Vector2(0, -36), 100.0, Orbs.PURPLE[1] if f.mender.kind == "aura" else Color("50e090"), 0.35)
	for p in fx:
		var left: float = 1.0 - p.age / float(p.life)
		match p.kind:
			"star": _glow(p.pos, p.r * 3.4, p.col, 0.55 * left)
			"boom": _glow(p.pos, p.r * 2.2, p.pal[1], 0.8 * left)
			"unmake": _glow(p.pos, p.r * 2.6, Orbs.PURPLE[1], 0.9 * left)
			"ascend": _glow(at(world.fighters[p.id]) + Vector2(0, -60), 170.0, p.col, 0.6 * left)
			"burst": _glow(p.pos, 420.0, p.col, 0.8 * left)


## The other space, over beach and stage alike; only the lines people stand on stay.
func _hollow_sky() -> void:
	for f in world.fighters:  # the light goes out while the sign is made
		if f.state == "attack" and f.move.has("realm") and f.st < f.move.windup:
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.01, 0.02, 0.06, 0.78 * f.st / f.move.windup))
			_cam()
	if sky_t < 0:
		return
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(sky.get_texture(), Rect2(0, 0, 1280, 720), false)
	_cam()
	var there := sky_left * smoothstep(10.0, 34.0, sky_t)
	for p in [[0.0, 0.0, world.t.stage.half_width]] + world.t.stage.platforms:
		draw_line(Vector2(p[0] - p[2], p[1] + 2), Vector2(p[0] + p[2], p[1] + 2), Color(floor_line, 0.25 * there), 9.0)
		draw_line(Vector2(p[0] - p[2], p[1] + 1), Vector2(p[0] + p[2], p[1] + 1), Color(floor_line, 0.95 * there), 2.5)


func _box(r: Rect2, c: Color, line := 2.0) -> void:
	draw_rect(r.grow(line), INK)
	draw_rect(r, c)


func _fighter(f) -> void:
	var here := at(f)
	if f.grounded:
		draw_colored_polygon(_oval(here + Vector2(0, 3), Vector2(24, 5)), Color(0, 0, 0, 0.22))
	var col := Color.WHITE
	if f.state == "hitstun" and f.freeze > 0:
		col = Color(2.4, 2.2, 1.8)
	elif f.invuln > 0 and not f.state in ["roll", "climb", "ledge"] and f.invuln < 9999 and clock / 4 % 2 == 0:
		col = Color(1.5, 1.5, 1.5, 0.5)
	for p in fx:  # lit up while an upgrade settles in
		if p.kind == "ascend" and p.id == f.id and p.age > 13:
			col = col.lerp(Color(2.2, 2.1, 1.8), 1.0 - (p.age - 13) / float(p.life - 13))
	if f.aura > 0 or f.state == "mend" and f.mender.kind == "aura":
		var k: float = minf(1.0, f.aura / 25.0) if f.aura > 0 else clampf(f.st / float(f.mender.start), 0.15, 1.0)
		Orbs.aura(self, here, k, clock + a)
	for i in trail[f.id].size():
		draw_texture(rigs[f.id].get_texture(), trail[f.id][i] - Rig.FEET, Color(tint(f.id).lightened(0.3), 0.07 + 0.05 * i))
	if f.me.get("jets", false):
		for n in ["fl", "fr", "hl", "hr"]:
			if rigs[f.id].jets[n] > 0.08:
				Thrust.flame(self, here + (rigs[f.id].feet if n[0] == "f" else rigs[f.id].hands)[n[1]], rigs[f.id].ways[n], rigs[f.id].jets[n], clock + a)
	draw_texture(rigs[f.id].get_texture(), here - Rig.FEET, col)
	if f.state == "mend" and f.mender.kind == "core":
		Thrust.reboot(self, here + Vector2(0, -38), minf(1.0, f.st / float(f.mender.start)), clock + a)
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
	if f.state == "attack" and f.move.has("overload") and f.st <= f.move.windup:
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
		if f.me.get("jets", false):
			Thrust.barrier(self, left, kick[f.id], f.st <= world.t.global.parry_frames, clock + a)
		else:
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
	if f.move.has("whirl") and not boxes.is_empty():
		var hands: Dictionary = rigs[f.id].hands
		var here := at(f)
		Chains.whirl(self, here + Vector2(0, -44), here + hands["r" if f.lost.arm_l else "l"], here + hands["l" if f.lost.arm_r else "r"], boxes[0].size.x - 12.0, (f.st - f.move.windup) / float(f.move.active), clock + a)
		return
	if f.move.has("steer"):  # its jets are the picture
		return
	for i in boxes.size():
		var b := Rect2(boxes[i].position + at(f) - f.pos, boxes[i].size)
		var dir: int = f.face if i == 0 else -f.face
		if f.move.has("chain"):
			Chains.lash(self, at(f) + rigs[f.id].hands["r" if i == 0 and not f.lost.arm_r or f.lost.arm_l else "l"], b, dir, f.move.angle, (f.st - f.move.windup) / float(f.move.active), clock + a)
			continue
		var u: float = (f.st - f.move.windup) / float(f.move.active)
		if f.move.has("plunge"):
			Thrust.shock(self, at(f), dir, f.move.box[2], u)
			continue
		if f.move.has("blast"):
			Thrust.flash(self, at(f) + rigs[f.id].hands["r" if f.lost.arm_l or f.move.anim == "jab" and not f.lost.arm_r else "l"], dir, u)
		var pal: Array = Thrust.JET if f.me.get("jets", false) else Chains.SOUL if f.move.has("seek") else _palette(f.move.cls)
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
	Shape.fill(self, pts, c)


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
			var far: float = s.move.shot.radius * (0.9 if s.has("caught") else 0.6)
			Orbs.whirl(self, p, far, Orbs.RED, -1, clock + a)
			for i in 7:  # the air torn open behind it
				var y := (i - 3) * 9.0
				draw_line(p + Vector2(-dir * (24 + absf(y)), y), p + Vector2(-dir * (90 + 50 * absf(sin(clock * 0.7 + i * 1.9))), y * 1.5), Color(Orbs.RED[1], 0.7), 4.0 - absf(i - 3))
			if s.has("caught"):  # pressure in front of whoever is being driven
				for i in 3:
					draw_arc(p + Vector2(dir * (6 + i * 9), 0), 46.0 + i * 5, -1.1 if dir > 0 else PI - 1.1, 1.1 if dir > 0 else PI + 1.1, 20, Color(Orbs.RED[2], 0.85 - i * 0.25), 5.0 - i)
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
		"boom": pass
		"pulse": Thrust.pulse(self, p, s.size, dir, clock + a)
		"rocket": Thrust.rocket(self, p, s.vel, clock + a + int(s.n) * 7)
		"xchain":
			var by = world.fighters[s.owner]
			var hands: Array = ["l", "r"].map(func(k): return at(by) + rigs[s.owner].hands[k if not by.lost["arm_" + k] else "r" if k == "l" else "l"])
			Chains.cross(self, p, s.size, dir, minf(1.0, (s.age + a) / float(s.life)), clock + a, hands)
		"siphon", "snare":
			var hand: Vector2 = at(world.fighters[s.owner]) + rigs[s.owner].hands["l" if s.kind == "siphon" and not world.fighters[s.owner].lost.arm_l else "r"]
			Chains.line(self, hand, p, clock + a, 0.0, 6.0, 1.0 if s.kind == "siphon" else 0.25)
			Chains.cuff(self, p, Vector2(dir, 0), 0.0, 1.0 if s.kind == "siphon" else 0.3)
		"cut": Blades.cut(self, p, s.vel, 0.35 * dir * (1 if int(s.n) % 2 else -1), clock + a)
		"cross":
			Blades.cut(self, p, s.vel, 0.75, clock + a)
			Blades.cut(self, p + Vector2(dir * 5, 0), s.vel, -0.75, clock + a)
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
		"bend": pass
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
		"ascend": Orbs.ascend(self, at(world.fighters[p.id]), p.what, p.level, u, clock + a)
		"cutline": Blades.flying(self, p.pos, p.way, u, p.col)
		"unmake": Orbs.unmake(self, p.pos, p.r, u, clock + a)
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
	if f.id == 0 and not f.loaded() and f.state == "free" and f.able("arm") and not f.downed() and not world.light_near(f).is_empty():
		Text.put(self, "J / U  TAKE", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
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
