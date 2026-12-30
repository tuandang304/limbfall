# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## Draws the fight: background, stage, fighters, shots, sparks. Reads the world, never changes it.

const Text := preload("res://scripts/text.gd")
const Rig := preload("res://scripts/rig.gd")
const Doll := preload("res://scripts/doll.gd")
const Orbs := preload("res://scripts/orbs.gd")
const Shade := preload("res://scripts/shade.gd")
const Blades := preload("res://scripts/blades.gd")
const Chains := preload("res://scripts/chains.gd")
const Shrine := preload("res://scripts/shrine.gd")
const BladeField := preload("res://scripts/blade_field.gd")
const Phantom := preload("res://scripts/phantom.gd")
const Town := preload("res://scripts/town.gd")
const Gear := preload("res://scripts/gear.gd")
const Arena := preload("res://scripts/arena.gd")
const Shape := preload("res://scripts/shape.gd")
const INK := Color("20141c")
const HOT := [Color("ff5a28"), Color("ffc83c"), Color("fff6d8")]
const COLD := [Color("3878e8"), Color("78d8ff"), Color("f4ffff")]
const AIR := [Color("dfeaff50"), Color("f2f7ff80"), Color("ffffffe0")]  ## Sukana cuts with the air itself
const STEEL := [Color("aeb8c450"), Color("dde4ea70"), Color("ffffff90")]  ## blows with nothing magic in them
const PURE := [Color("6f7cf0a0"), Color("c4ccff"), Color.WHITE]  ## Yunta's energy
const MINT := [Color("48d8a0"), Color("98ffd0"), Color("ffffff")]

var world
var skins := [0, 0]
var looks := ["", ""]    ## what each wears, a key of Rig.LOOKS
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
var spaces := []           ## one for each fighter: the picture of the round space their super opens
var arena := Arena.new()    ## sea, ruins and island
var flames := Node2D.new()  ## every fire, over the fighters
var blank := _white()
var halo := Node2D.new()   ## light added on top of the picture
var shock := ColorRect.new() ## bends the picture around great blasts
var shade := GradientTexture2D.new() ## darker corners
var shadow := GradientTexture2D.new()
var soft := GradientTexture2D.new()  ## one round patch of light
var trail := {}            ## where each fighter was lately, newest last
var fine := true:          ## false leaves out light, bending and trails, and paints realms smaller
	set(on):
		fine = on
		for sp in spaces:
			sp.port.size = Vector2i(640, 360) if on else Vector2i(320, 180)
			sp.pane.size = sp.port.size
var loose := {}            ## the picture of each severed limb, by its number


func _ready() -> void:
	add_child(arena)
	for g in [shade, soft, shadow]:
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 128
		g.height = 128
		g.gradient = Gradient.new()
	shade.fill_to = Vector2(1.18, 0.5)
	shade.gradient.offsets = PackedFloat32Array([0.45, 1.0])
	shade.gradient.colors = PackedColorArray([Color(0.05, 0.03, 0.14, 0.0), Color(0.05, 0.03, 0.14, 0.62)])
	shadow.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	shadow.gradient.colors = PackedColorArray([Color("100a20cf"), Color("100a2077"), Color("100a2000")])
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(0.5, 0.5, 0.5), Color(0.12, 0.12, 0.12), Color.BLACK])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/pixel.gdshader")
	var shrine := Shrine.new()
	add_child(shrine)
	var field := BladeField.new()
	add_child(field)
	for i in 4:
		var sp := {"port": SubViewport.new(), "pane": ColorRect.new(), "looks": {}, "t": -1, "left": 0.0, "pos": Vector2.ZERO, "radius": 1.0, "grow": 24.0, "style": "sky"}
		for k in ["sky", "shrine", "blades"]:
			sp.looks[k] = ShaderMaterial.new()
			sp.looks[k].shader = {"sky": preload("res://scripts/canvas_vfx_hollow_sky.gdshader"), "shrine": preload("res://scripts/canvas_vfx_red_shrine.gdshader"), "blades": preload("res://scripts/canvas_vfx_blade_field.gdshader")}[k]
		sp.looks.blades.set_shader_parameter("art", field.get_texture())
		sp.looks.shrine.set_shader_parameter("art", shrine.get_texture())
		sp.port.size = Vector2i(640, 360)
		sp.port.transparent_bg = true
		sp.port.disable_3d = true
		sp.port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		sp.pane.size = sp.port.size
		sp.port.add_child(sp.pane)
		add_child(sp.port)
		spaces.append(sp)
	flames.material = ShaderMaterial.new()
	flames.material.shader = preload("res://scripts/canvas_vfx_flame.gdshader")
	flames.draw.connect(_burn)
	halo.material = CanvasItemMaterial.new()
	halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	halo.draw.connect(_light_up)
	add_child(halo)
	add_child(flames)
	shock.size = Vector2(1280, 720)
	shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shock.material = ShaderMaterial.new()
	shock.material.shader = preload("res://scripts/canvas_vfx_shock.gdshader")
	shock.visible = false
	add_child(shock)


func reset(p_world, p_skins: Array, p_looks: Array) -> void:
	looks = p_looks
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
	night = 0.0
	crowd = 0.0
	for sp in spaces:
		sp.t = -1
	for f in world.fighters:
		kick[f.id] = 0.0
		rigs[f.id] = Rig.new(looks[f.id], tint(f.id))
		add_child(rigs[f.id])
		trail[f.id] = []
	remember()


func tint(id: int) -> Color:
	var c := Color(world.fighters[id].me.color)
	return other(c, skins[id])


## The nth colour of the same person in the same clothes.
static func other(c: Color, n := 1) -> Color:
	return c if n == 0 else Color.from_hsv(fmod(c.h + 0.45 * n, 1.0), c.s, c.v)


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


var night := 0.0           ## how far a great night has darkened the sky
var crowd := 0.0           ## and how clearly the army behind it stands

const GROUND := ["trap", "pillar", "sun", "umbra"]  ## shots that stand on the floor
const BEHIND := ["steam", "wisp"]  ## drawn behind the fighters, so faces stay in sight


func _process(delta: float) -> void:
	if world == null or not visible:
		return
	a = 1.0 if still else Engine.get_physics_interpolation_fraction()
	for f in world.fighters:
		kick[f.id] = maxf(0.0, kick[f.id] - delta * 5.0)
		rigs[f.id].follow(f, clock + a, 0.0 if still else delta, spin.get(f.id, 0.0), kick[f.id])
	_limbs()
	_spaces()
	arena.build(world.t.stage)
	_bend()
	halo.visible = fine
	halo.queue_redraw()
	flames.queue_redraw()
	queue_redraw()


## Where each open space lies on the screen now, and where a second one presses on it.
func _spaces() -> void:
	var to_uv := _screen().scaled(Vector2(1 / 1280.0, 1 / 720.0))
	for i in spaces.size():
		var sp: Dictionary = spaces[i]
		sp.port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sp.t >= 0 else SubViewport.UPDATE_DISABLED
		if sp.t < 0:
			continue
		var m: ShaderMaterial = sp.looks[sp.style]
		sp.pane.material = m
		var other_one: Dictionary = sp
		var way := Vector2.ZERO
		for j in spaces.size():
			if j != i and spaces[j].t >= 0 and sp.pos.distance_to(spaces[j].pos) < sp.radius + spaces[j].radius:
				other_one = spaces[j]
				way = other_one.pos - sp.pos
				way = way.normalized() if way.length() > 12.0 else Vector2(1 if i < j else -1, 0)
				break
		m.set_shader_parameter("age", sp.t + a)
		m.set_shader_parameter("left", sp.left)
		m.set_shader_parameter("origin", to_uv * sp.pos)
		m.set_shader_parameter("radius", sp.radius * _screen().x.x / 720.0)
		m.set_shader_parameter("cut_at", to_uv * ((sp.pos + other_one.pos) / 2.0))
		m.set_shader_parameter("cut_way", way)
		m.set_shader_parameter("strain", world.strain)
		m.set_shader_parameter("grow", float(sp.grow))


## Both spaces turn black and break, first where they met, then outward along the line of the collision.
func _break_spaces(from: Vector2, way: Vector2, whose: Array) -> void:
	var to_uv := _screen().scaled(Vector2(1 / 1280.0, 1 / 720.0))
	var step := 92.0
	for i in spaces.size():
		var sp: Dictionary = spaces[i]
		if sp.t < 0 or not i in whose:
			continue
		sp.t = -1
		var n := int(sp.radius / step) + 1
		var knot := func(x: int, y: int) -> Vector2:
			return sp.pos + Vector2(x + 0.36 * sin(x * 12.9 + y * 4.1), y + 0.36 * cos(x * 3.7 + y * 9.2)) * step
		for x in range(-n, n):
			for y in range(-n, n):
				var q := [knot.call(x, y), knot.call(x + 1, y), knot.call(x + 1, y + 1), knot.call(x, y + 1)]
				for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
					var mid: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
					if mid.distance_to(sp.pos) > sp.radius + 10.0:
						continue
					var pts := PackedVector2Array()
					var uv := PackedVector2Array()
					for p in tri:
						pts.append(p - mid)
						uv.append(to_uv * p)
					var off := (mid - from).dot(way)
					var out := way * signf(off) * (9.0 + 5.0 * absf(sin(x * 7.0 + y))) + (mid - from - way * off) * 0.012
					fx.append({"kind": "shard", "wait": int(absf(off) * 0.035), "pos": mid, "vel": out, "g": 0.12, "age": 0, "life": 40 + posmod(x * 3 + y * 5, 9), "col": Color.WHITE, "pts": pts, "uv": uv, "tex": sp.port.get_texture(), "turn": sin(x * 3.1 + y * 1.7) * 0.09})


func _size(sp: Dictionary) -> float:
	return sp.radius * world.grown(sp.t + a, sp.grow)


## True for a place some open space hides.
func _hidden(p: Vector2) -> bool:
	return spaces.any(func(sp): return sp.t >= 0 and sp.pos.distance_to(p) < _size(sp))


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
	_dolls()
	shake *= 0.86
	for i in spaces.size():
		var sp: Dictionary = spaces[i]
		if sp.t >= 0:
			sp.t += 1
			if not world.realms.any(func(r): return r.owner == i):
				sp.left -= 0.08
				if sp.left <= 0.0:
					sp.t = -1
	if world.strain > 0.0:
		shake = maxf(shake, 3.0 + 6.0 * world.strain)
	night = move_toward(night, 1.0 if not world.nights.is_empty() else 0.7 if world.fighters.any(func(f): return f.reign > 0 and f.boon.has("waves")) else 0.0, 0.035)
	crowd = move_toward(crowd, 0.0 if world.nights.is_empty() else 1.0, 0.025)
	for e in world.events:
		_react(e)
	world.events.clear()
	for p in fx:
		if p.get("wait", 0) > 0:
			p.wait -= 1
			continue
		p.age += 1
		p.pos += p.vel
		p.vel.y += p.get("g", 0.0)
	fx = fx.filter(func(p): return p.age < p.life)
	for f in world.fighters:
		var fast: bool = f.state in ["dash", "roll", "hurl"] or f.state == "attack" and (f.move.has("slip") or f.move.has("seek") or not f.leash.is_empty()) or f.state == "hitstun" and f.vel.length() > 9.0 or (f.shady() or f.me.has("arsenal")) and f.state == "attack" and (f.move.get("dash", 0.0) > 6.0 or f.move.has("pass") or f.move.has("dive"))
		fast = fast or f.me.has("arsenal") and f.reign > 0 and f.vel.length() > 5.0
		fast = fast or (f.state == "attack" and f.move.has("arc") and f.st < f.move.windup)
		if fast and fine:
			trail[f.id].append(f.pos)
		if trail[f.id].size() > ((9 if f.reign > 0 else 6) if fast else 0):
			trail[f.id].pop_front()
		if f.state == "hitstun" and f.vel.length() > 6.0:
			spin[f.id] = spin.get(f.id, 0.0) + signf(f.vel.x) * clampf(f.vel.length() * 0.018, 0.06, 0.24)
		else:  # rolls on to its feet instead of snapping upright
			var on: float = spin.get(f.id, 0.0)
			spin[f.id] = move_toward(on, roundf(on / TAU) * TAU, 0.34)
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
		if f.revel > 0 and f.state in ["free", "mend"]:
			_revel(f)
		if f.state == "mend" and f.st > f.mender.start and f.revel == 0 and clock % 5 == 0:
			var up_by := Vector2(sin(clock * 1.7) * 22, 0)
			fx.append({"kind": "plus", "pos": f.pos + up_by, "vel": Vector2(0, -1.5), "age": 0, "life": 36, "col": Color("7af0a0")})
		if f.frail() > 0.45 and f.state == "free" and clock % 34 == f.id * 9:
			fx.append({"kind": "drop", "pos": f.pos + Vector2(-f.face * 16, -76), "vel": Vector2(-f.face * 0.8, -1.4), "g": 0.12, "age": 0, "life": 26, "col": Color("a8e8ff")})
	for r in world.realms:  # cuts from every side
		if r.r.get("style", "") != "shrine" or r.age < r.r.grow:
			continue
		for i in 3:
			var h := clock * 7.0 + i * 31.7
			var near: Vector2 = r.pos + Vector2(sin(h * 1.3) * 0.6, cos(h * 2.1) * 0.5) * r.r.radius
			if i == 0 and not r.caught.is_empty():
				near = world.fighters[r.caught[clock % r.caught.size()]].pos + Vector2(sin(h) * 14.0, -40.0 + cos(h * 1.7) * 24.0)
			var way := Vector2.from_angle(h * 2.39) * (70.0 + 70.0 * absf(sin(h * 0.7)))
			fx.append({"kind": "cutline", "pos": near, "vel": Vector2.ZERO, "age": 0, "life": 11, "col": Color.WHITE if i < 2 else Color("cfe0f4"), "way": way})
	_follow()


func _follow() -> void:
	var box := Rect2(-60, -120, 120, 110)
	var edge: float = world.t.stage.half_width + 25.0
	for f in world.fighters:
		if not f.gone():
			var ahead: float = clampf(f.vel.x * 14.0, -90, 90)
			box = box.expand(Vector2(clampf(f.pos.x + ahead, -edge, edge), clampf(f.pos.y - 36, -430, 190)))
	for r in world.realms:  # the whole circle, as far as it goes
		box = box.expand(r.pos - Vector2(r.r.radius - 70.0, 200)).expand(r.pos + Vector2(r.r.radius - 70.0, 100))
	var want := clampf(minf(640.0 / (box.size.x + 300.0), 360.0 / (box.size.y + 270.0)), 0.34 if world.t.stage.get("walled", false) else 0.42, 0.9)
	zoom = lerpf(zoom, want, 0.05 if world.realms.is_empty() else 0.1)
	cam = cam.lerp(box.get_center() + Vector2(0, -26.0), 0.08)
	if world.t.stage.get("walled", false):  # never past the houses at the ends
		var far := maxf(0.0, world.t.stage.half_width + Town.SIDE - 320.0 / zoom)
		cam.x = clampf(cam.x, -far, far)


## Limbs just grown back: Gozo steams with the joy of the fight, Sukana burns dark and looks down on it all.
func _revel(f) -> void:
	var left: float = f.revel / float(f.REVEL)
	var hot: bool = rigs[f.id].look.has("gozo")
	var spots: Array = [Vector2(sin(clock * 2.3) * 22.0, -14.0 - absf(sin(clock * 1.7)) * 46.0)]
	for l in f.fresh:
		spots.append(rigs[f.id].hands[l.right(1)] if l.begins_with("arm") else Vector2(sin(clock * 1.1 + l.length()) * 9.0, -9.0 - clock % 3 * 6.0))
	if not hot:
		spots.append(Vector2(cos(clock * 1.9) * 34.0, 2.0))
	for i in spots.size():
		if hot and (clock + i) % 3 > 0:
			continue
		if hot and i == 0:  # off the shoulders, both sides
			fx.append({"kind": "steam", "pos": f.pos + Vector2(-spots[0].x, -62.0), "vel": Vector2(-spots[0].x * 0.04, -2.2), "age": 0, "life": 40, "col": Color(0.9, 0.95, 1.0, 0.7 * minf(1.0, left * 2.0)), "r": 17.0 + clock % 5 * 2.0})
		if hot:
			fx.append({"kind": "steam", "pos": f.pos + spots[i], "vel": Vector2(sin(clock * 0.9 + i * 2.0) * 0.7, -1.7 - i * 0.3), "g": -0.015, "age": 0, "life": 34, "col": Color(0.96, 0.98, 1.0, 0.85 * minf(1.0, left * 2.0)), "r": 15.0 + clock % 4 * 2.0})
		elif (clock + i) % 2 == 0:
			fx.append({"kind": "wisp", "pos": f.pos + spots[i], "vel": Vector2(0, -1.3), "age": 0, "life": 22, "col": Color("d01c34"), "r": 58.0})
	if f.revel == f.REVEL - 2:  # the moment it bursts out
		shake = maxf(shake, 7.0)
		bend(f.pos + Vector2(0, -44), 0.35, 20)
		for i in 14:
			var out := Vector2.from_angle(-PI * (i + 0.5) / 14.0)
			if hot:
				fx.append({"kind": "steam", "pos": f.pos + Vector2(0, -30) + out * 14.0, "vel": out * 3.4, "age": 0, "life": 30, "col": Color(1, 1, 1, 0.9), "r": 24.0})
			else:
				fx.append({"kind": "wisp", "pos": f.pos + Vector2((i - 6.5) * 7.0, 0), "vel": Vector2((i - 6.5) * 0.25, -0.8), "age": 0, "life": 30, "col": Color("d01c34"), "r": 62.0 - absf(i - 6.5) * 5.0})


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
				puff(e.pos + Vector2(i * 8 - 16, -2), Vector2((i - 2) * 0.86, -0.35 - (i % 2) * 0.45), Color(1, 1, 1, 0.9), 12, 4)
		"recall":
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 13, "col": Orbs.RED[1], "r": 72.0})
		"pulse":
			shake = 10.0
			bend(e.pos, 0.36, 18)
			label(e.pos + Vector2(0, -92), "BLACK PULSE", Color("ff6860"), 36)
			fx.append(e.merged({"vel": Vector2.ZERO, "age": 0, "life": 17}))
		"pincer":
			fx.append(e.merged({"vel": Vector2.ZERO, "age": 0}))
		"anchor":
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 16, "col": Orbs.BLUE[2], "r": 94.0})
		"intercept":
			kick[e.id] = 1.0
			var mid: Vector2 = e.pos + Vector2(0, -42)
			bend(mid, 0.09, 10)
			fx.append({"kind": "ring", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Color("7addee"), "r": 74.0})
		"fold":
			fx.append({"kind": "fold", "pos": e.pos + Vector2(0, -42), "to": e.to + Vector2(0, -42), "vel": Vector2.ZERO, "age": 0, "life": 15})
			bend(e.to + Vector2(0, -40), 0.18, 14)
		"blink":
			for i in 14:
				puff(e.pos + Vector2(0, -36), Vector2.from_angle(i * 0.45) * 2.4, HOT[i % 3], 18, 6)
		"hit":
			var tint: Color = Color("fff08a")
			if e.get("force_color", "") != "":
				var purple: bool = e.force_color == "purple"
				tint = Orbs.PURPLE[1] if purple else Orbs.BLUE[2] if e.force_color == "blue" else Orbs.RED[1]
				fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 16 if purple else 10, "col": tint, "r": 76.0 if purple else 43.0})
				if purple:
					for side in [-1, 1]:
						fx.append({"kind": "cutline", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Orbs.PURPLE[2], "way": Vector2(95, side * 42)})
			shake = maxf(shake, minf(e.speed * 0.55, 9.0))
			if e.speed > 11.0:
				bend(e.pos, 0.3, 16)
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 9, "col": tint, "r": 13.0 + e.speed * 2.6})
			for i in int(3 + e.speed / 2.0):
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2(e.dir * (2 + i % 4), -3.4 + i * 0.9), "g": 0.25, "age": 0, "life": 18, "col": tint})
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
			label(e.pos + Vector2(0, -126), "POWER UP" if e.what == "might" else "ARMOR UP", pal[1], 80)
			shake = maxf(shake, 3.0)
			fx.append({"kind": "ascend", "pos": e.pos, "vel": Vector2.ZERO, "age": 12, "life": 54, "col": pal[1], "id": e.id, "what": e.what})
			for i in 12:
				puff(e.pos + Vector2(i * 6 - 33, -4), Vector2(0, -2.0 - i % 4), pal[1], 26, 4)
		"absorb":
			var to: Vector2 = at(world.fighters[e.id]) + Vector2(0, -44)
			for i in 4 + int(e.much / 3):
				var from: Vector2 = e.pos + Vector2.from_angle(i * 1.3) * (8.0 + i)
				puff(from, (to - from) / 20.0, Shade.VOID if i % 3 == 0 else Shade.VIOLET, 20 + i % 5, 5)
			if e.much >= 10:
				label(to + Vector2(0, -84), "+%d SHADOW" % e.much, Shade.PALE, 45)
		"starved": label(e.pos + Vector2(0, -112), "NO ROOM" if e.full else "MORE SHADOW NEEDED" if world.fighters[e.id].shady() else "MORE ENERGY NEEDED", Shade.PALE, 26)
		"raise":
			for i in 8:
				puff(e.pos + Vector2(i * 9 - 32, -3), Vector2((i - 4) * 0.2, -1.4 - i % 3), Shade.VOID if i % 2 else Shade.VIOLET, 26, 6)
		"beast_guard":
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 9, "col": Shade.CYAN, "r": 26.0})
			label(e.pos + Vector2(0, -44), "GUARDED", Shade.CYAN, 24)
		"beast_gone" when e.shadow:  # falls apart into splinters
			for i in 14:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(sin(i * 2.1) * 18, -10 - i * 5), "vel": Vector2.from_angle(i * 0.9) * (1.6 + i % 3), "g": -0.03, "age": 0, "life": 26 + i % 4 * 4, "col": Shade.VIOLET if i % 2 else Shade.VOID, "size": 1.6})
		"crit":
			label(e.pos + Vector2(0, -130), "FROM BEHIND!", Shade.PALE, 45)
			fx.append({"kind": "cutline", "pos": e.pos + Vector2(0, -42), "vel": Vector2.ZERO, "age": 0, "life": 13, "col": Shade.FLASH, "way": Vector2(120, -60)})
		"swap":
			fx.append({"kind": "portal", "pos": e.pos, "to": e.to, "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Shade.VIOLET})
			for i in 12:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(sin(i * 2.1) * 14, -8 - i * 6), "vel": Vector2.from_angle(i * 1.7) * 2.0, "g": -0.04, "age": 0, "life": 22, "col": Shade.VIOLET if i % 2 else Shade.VOID, "size": 1.4})
		"force":
			shake = maxf(shake, 4.0)
			bend(e.pos, 0.35 if e.push else 0.25, 18)
			for i in 3:
				fx.append({"kind": "ring", "pos": e.pos + Vector2(0 if e.push else world.fighters[e.id].face * i * 26, 0), "vel": Vector2.ZERO, "age": 0, "life": 12 + i * 5, "col": [Shade.CYAN, Shade.BLUE, Shade.VIOLET][i], "r": 60.0 + i * 24 if e.push else 26.0 + i * 12})
			for i in 10 if not e.push else 0:  # the air runs towards the hand
				var on: Vector2 = e.pos + Vector2(world.fighters[e.id].face * (90 + i * 21), sin(i * 2.7) * 44)
				fx.append({"kind": "streak", "pos": on, "vel": (e.pos - on) * 0.07, "age": 0, "life": 12, "col": Shade.CYAN if i % 2 else Shade.BLUE, "way": (e.pos - on) * 0.14})
		"gash":
			var turn: float = e.n * 2.39
			var plain: bool = world.fighters[e.id].me.has("arsenal")
			shake = maxf(shake, 9.0 if e.last else 2.0)
			if e.get("stab", false):  # one line, straight down through the head
				var on: Vector2 = e.pos
				for q in [[Color("5a6470"), 130.0, 20], [Color.WHITE, 112.0, 18]]:
					fx.append({"kind": "cutline", "pos": on, "vel": Vector2.ZERO, "age": 0, "life": q[2], "col": q[0], "way": Vector2(world.fighters[e.id].face * 0.42, 0.91) * q[1]})
				bend(on, 0.35, 18)
				fx.append({"kind": "star", "pos": on, "vel": Vector2.ZERO, "age": 0, "life": 8, "col": Color("fff0c0"), "r": 34.0})
				return
			for i in 2 if e.last else 1:  # the last one leaves an X
				var way := Vector2.from_angle(turn if not e.last else 0.7 + i * 1.75) * (150.0 if e.last else 95.0)
				fx.append({"kind": "cutline", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 20 if e.last else 12, "col": Color("5a6470") if plain else Shade.VIOLET, "way": way * 1.15})
				fx.append({"kind": "cutline", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 18 if e.last else 10, "col": Color.WHITE if plain else Shade.FLASH, "way": way})
			if e.last:
				bend(e.pos, 0.35, 18)
				fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 10, "col": Color("fff0c0") if plain else Shade.PALE, "r": 54.0})
		"crash":
			shake = maxf(shake, 10.0)
			bend(e.pos, 0.35, 18)
			var plain: bool = e.get("plain", world.fighters[e.id].me.has("arsenal"))
			for i in 3:
				fx.append({"kind": "crack", "pos": e.pos + Vector2((i - 1) * 44, -2), "vel": Vector2.ZERO, "age": 0, "life": 26, "col": Color("8a8078") if plain else Shade.VIOLET})
			for i in 10:
				puff(e.pos + Vector2(i * 14 - 63, -3), Vector2((i - 5) * 0.5, -1.3 - i % 3), (Color("a89c90") if plain else Shade.DARK) if i % 2 else (Color("e8e0d4") if plain else Shade.PALE), 20, 6)
		"night":
			shake = 16.0
			bend(e.pos + Vector2(0, -40), 1.0, 40)
			label(e.pos + Vector2(0, -150), "ETERNAL NIGHT", Shade.PALE, 90)
			for i in 5:
				fx.append({"kind": "crack", "pos": e.pos + Vector2((i - 2) * 60, -2), "vel": Vector2.ZERO, "age": 0, "life": 40, "col": Shade.VIOLET})
		"mute":
			label(e.pos + Vector2(0, -130), "SPECIALS CUT OFF", Color("e8e0d4"), 50)
			fx.append({"kind": "cutline", "pos": e.pos + Vector2(0, -42), "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Color.WHITE, "way": Vector2(110, 0)})
		"frenzy":  # only a stamp of the foot and the dust off the floor
			shake = maxf(shake, 6.0)
			label(e.pos + Vector2(0, -126), e.name, Color("f0e8dc"), 60)
			for i in 14:
				puff(e.pos + Vector2(i * 9 - 58, -3), Vector2((i - 6.5) * 0.55, -0.5 - i % 3 * 0.4), Color("e8e0d4"), 20, 6)
		"mark": label(e.pos + Vector2(0, -190), "GET OUT!", Shade.FLASH, 45)
		"verdict":
			shake = 24.0
			bend(e.pos, 1.0, 36)
			fx.append({"kind": "boom", "pos": e.pos + Vector2(0, -30), "vel": Vector2.ZERO, "age": 0, "life": 26, "col": Color.WHITE, "r": 130.0, "pal": Shade.PAL})
			for i in 7:
				fx.append({"kind": "cutline", "pos": e.pos + Vector2(0, -50), "vel": Vector2.ZERO, "age": 0, "life": 16 + i, "col": Shade.FLASH if i % 2 else Shade.VIOLET, "way": Vector2.from_angle(i * 0.45) * 210.0})
		"beast", "beast_gone":
			for i in 12:
				puff(e.pos + Vector2(i * 6 - 33, -8 - i % 4 * 9), Vector2((i - 6) * 0.3, -1.2 - i % 3), Color("3a2434") if i % 3 else Color("c83a4a"), 26, 9)
		"beast_hit":
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 8, "col": Color("fff08a"), "r": 24.0})
			if e.dmg >= 1.0:
				label(e.pos + Vector2(0, -44), "%d" % roundi(e.dmg), Color("ffd0a0"), 24)
			elif e.dmg == 0.0:
				label(e.pos + Vector2(0, -44), "NO EFFECT", Color("ffd850"), 24)
		"crown":
			bend(e.pos, 0.5, 20)
			label(e.pos + Vector2(0, -34), "THE WHEEL IS HIS", Color("ffd850"), 70)
			for i in 2:
				fx.append({"kind": "ring", "pos": e.pos + Vector2(0, i * 50), "vel": Vector2.ZERO, "age": 0, "life": 20 + i * 8, "col": Color("ffd850"), "r": 70.0 + i * 30})
		"immune":
			label(e.pos + Vector2(0, -112), "NO EFFECT", Color("ffd850"), 24)
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -44), "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Color("ffd850"), "r": 46.0})
		"split":
			shake = 14.0
			bend(e.pos.lerp(e.to, 0.33), 0.55, 12)
			fx.append({"kind": "split", "pos": e.pos, "to": e.to, "age": 0, "life": 21, "vel": Vector2.ZERO})
		"web", "bolt", "blade":
			fx.append(e.merged({"age": 0, "life": 24 if e.kind == "web" else 13, "vel": Vector2.ZERO}))
		"renew":
			fx.append({"kind": "plus", "pos": e.pos + Vector2(0,-50), "vel": Vector2(0,-1), "age": 0, "life": 35, "col": Color("5dffaa")})
		"kindle":
			var hue := Color("fff2ae") if e.full else Color("ff653d")
			for i in 9:
				puff(e.pos + Vector2(0, -40), Vector2.from_angle(i * TAU / 9) * 2.5, hue, 16, 4)
			if e.full:
				label(e.pos + Vector2(0, -108), "WHITE FIRE", hue, 38)
		"reel":
			fx.append({"kind": "reel", "pos": e.pos, "id": e.id, "foe": e.foe, "vel": Vector2.ZERO, "age": 0, "life": 18})
			shake = maxf(shake, 4.0)
		"blaze":
			shake = maxf(shake, 15.0)
			bend(e.pos, 0.9, 26)
			fx.append({"kind": "blaze", "white": e.white, "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 74, "col": Color.WHITE, "face": e.face, "length": e.length, "spread": e.spread, "spreads": e.spreads, "seed": fmod(clock * 0.137, 1.0)})
			fx.append({"kind": "star", "pos": e.pos + Vector2(e.face * 10, 0), "vel": Vector2.ZERO, "age": 0, "life": 9, "col": Color("fff0b0"), "r": 70.0})
			for i in 34:  # embers, thrown out with it and left to float
				var far: float = fmod(i * 0.618, 1.0)
				fx.append({"kind": "chip", "pos": e.pos + Vector2(e.face * far * e.length * 0.6, (fmod(i * 0.37, 1.0) - 0.5) * (30.0 + far * e.length * e.spread)), "vel": Vector2(e.face * (6.0 - far * 3.0), -0.6 - i % 5 * 0.5), "g": -0.02, "age": 0, "life": 38 + i % 7 * 7, "col": Color("ffc84a") if i % 3 else Color("ff6a28"), "size": 0.6 + i % 3 * 0.3})
			for i in 12:  # dust driven along the floor
				puff(Vector2(e.pos.x + e.face * i * e.length / 13.0, e.pos.y + 44), Vector2(e.face * 2.2, -0.5 - i % 3 * 0.4), Color("ffb070", 0.6), 26, 8)
		"adapt":
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Color("ffd850"), "r": 40.0})
			for i in 6:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 1.05) * Vector2(3.0, 1.6), "g": 0.12, "age": 0, "life": 18, "col": Color("ffe890")})
			if e.done:
				label(e.pos + Vector2(0, -26), "ADAPTED", Color("ffd850"), 60)
		"beast_slam":
			shake = maxf(shake, 6.0)
			fx.append({"kind": "crack", "pos": e.pos + Vector2(0, -4), "vel": Vector2.ZERO, "age": 0, "life": 22, "col": Shade.VIOLET if e.get("shadow", false) else Color("ff6a70")})
			for i in 10:
				puff(e.pos + Vector2(i * 12 - 54, -3), Vector2((i - 5) * 0.35, -1.6 - i % 3), (Shade.VIOLET if e.get("shadow", false) else Color("c83a4a")) if i % 2 else Color("3a2434"), 20, 7)
		"borrow":
			label(e.pos + Vector2(0, -130), "COPIED " + e.name.to_upper(), Color("c4ccff"), 70)
			for i in 16:
				var from: Vector2 = e.to + Vector2(0, -40) + Vector2.from_angle(i * 0.4) * 24.0
				puff(from, (e.pos + Vector2(0, -44) - from) / 24.0, PURE[1 + i % 2], 22 + i % 5, 6)
		"steal":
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
			bend(e.pos, 0.8, 24)
			spaces[e.id].merge({"t": 0, "left": 1.0, "pos": e.pos, "radius": e.radius, "grow": e.grow, "style": e.style}, true)
		"shatter":
			shake = 26.0
			bend(e.pos, 1.0, 34)
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Color.WHITE, "r": 90.0})
			label(e.pos + Vector2(0, -120), "SHATTERED!", Color("ffffff"), 60)
			_break_spaces(e.pos, e.way, e.get("ids", [e.get("id", -1)]))
		"wall":
			shake = maxf(shake, 4.0)
			label(e.pos + Vector2(0, -60), "WALL  %d%%" % ceili(e.left * 100.0), Color("e8e0f4"), 26)
			for i in 7:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.9 + clock) * 3.0, "g": 0.18, "age": 0, "life": 20, "col": Color("0a0810") if i % 2 else Color("8a80a0")})
		"chipped":
			shake = maxf(shake, 3.0)
			for i in 7:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.9 + clock) * (2.0 + i % 3), "g": 0.2, "age": 0, "life": 22, "col": [Color("ffe6a0"), Color("8d8798"), Town.NEON[i % 5]][i % 3]})
		"wreck":
			shake = maxf(shake, 13.0)
			bend(e.pos, 0.45, 22)
			for d in loose.values():  # whoever lay on its roof falls
				d.doll.asleep = false
			for i in 26:
				var from: Vector2 = e.pos + Vector2(sin(i * 2.7) * e.size.x, cos(i * 1.9) * e.size.y) * 0.45
				fx.append({"kind": "chip", "pos": from, "vel": (from - e.pos) * 0.05 + Vector2(sin(i * 5.0) * 2.0, -3.5 - i % 3), "g": 0.26, "age": 0, "life": 34 + i % 5 * 4, "col": Town.NEON[i % 6] if i % 2 else Color("8d8798"), "size": 2.0 if i % 3 else 3.2})
			for i in 16:
				puff(Vector2(e.pos.x + (i / 15.0 - 0.5) * e.size.x * 1.2, -4.0 - i % 4 * e.size.y * 0.2), Vector2((i - 7.5) * 0.25, -0.8 - i % 3 * 0.5), Color("b8aebc", 0.8), 32, 12)
		"remains_gone":
			shake = maxf(shake, 5.0 if e.big else 2.5)
			for i in 26 if e.big else 11:
				fx.append({"kind": "chip", "pos": e.pos + Vector2(sin(i * 2.1) * (24.0 if e.big else 8.0), -8), "vel": Vector2(sin(i * 4.3) * 3.2, -2.5 - i % 4), "g": 0.24, "age": 0, "life": 30 + i % 5 * 4, "col": [Color("c8323c"), Color("8a1c28"), tint(e.id)][i % 3], "size": 2.0 if i % 3 else 3.0})
		"scrap_gone":
			for i in 12:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.53) * (3.0 + i % 3), "g": 0.2, "age": 0, "life": 24, "col": Color("8d8798") if i % 2 else Town.NEON[i % 5], "size": 2.0})
		"art_pull":
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Orbs.BLUE[1], "r": 90.0})
			for i in 10:
				var from: Vector2 = e.pos + Vector2.from_angle(i * 0.63) * 90.0
				puff(from, (e.pos - from) / 14.0, Orbs.BLUE[1 + i % 2], 14, 5)
		"art": _art(e)
		"phantom_lost":
			label(e.pos + Vector2(0, -120), "PHANTOM LOST", Color("c4ccff"), 60)
			for i in 16:
				puff(e.pos + Vector2(sin(i * 2.1) * 20, -10 - i * 6), Vector2.from_angle(i * 0.8) * 1.4, Color("dfe3ff") if i % 2 else Color("2c2a38"), 34, 7)
		"phantom":
			for i in 8:
				puff(e.pos + Vector2(i * 9 - 32, -20), Vector2((i - 4) * 0.3, -1.6), Color("dfe3ff"), 24, 6)
		"blade_drawn":
			label(e.pos + Vector2(0, -130), e.name, Color("e6e9ff"), 50)
			for i in 6:
				puff(e.pos + Vector2(0, -6 * i), Vector2((i - 3) * 0.6, -1.0), Color("dfe3ff"), 16, 4)
		"sear":
			shake = maxf(shake, 4.0)
			fx.append({"kind": "crack", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 12, "col": Color("dff6ff")})
			for i in 6:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 1.05 + clock) * 3.2, "g": 0.1, "age": 0, "life": 16, "col": Color.WHITE if i % 2 else Color("c8323c")})
		"boom":
			shake = maxf(shake, 8.0)
			bend(e.pos, 0.4, 20)
			var links: bool = e.by == "xchain"
			fx.append({"kind": "boom", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 20, "col": Color.WHITE, "r": e.radius, "pal": Chains.SOUL if links else HOT})
			for i in 12 if links else 0:  # broken links
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.53) * (4.0 + i % 3 * 1.5), "g": 0.2, "age": 0, "life": 24, "col": Chains.IRON if i % 2 else Chains.SOUL[1]})
		"backfire":
			shake = 17.0
			bend(e.pos, 0.6)
			label(e.pos + Vector2(0, -80), "BACKFIRE!", Color("ff5a50"), 80)
		"clash":
			shake = maxf(shake, 9.0)
			bend(e.pos, 0.35, 20)
			label(e.pos + Vector2(0, -50), "CLASH!" if e.even else "OVERPOWERED", Color("fff08a"), 40)
			fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 14, "col": Color("fff08a"), "r": 64.0 if e.even else 40.0})
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color.WHITE, "r": 110.0 if e.even else 70.0})
			for i in 14:
				fx.append({"kind": "chip", "pos": e.pos, "vel": Vector2.from_angle(i * 0.45) * (4.0 + i % 3 * 2), "g": 0.15, "age": 0, "life": 22, "col": Color("fff08a") if i % 2 else Color.WHITE})
		"fuse": shake = maxf(shake, 3.0)
		"surge" when world.fighters[e.id].revel > 0: pass  # the steam and the grin say it
		"surge":
			label(e.pos + Vector2(0, -126), "WHOLE AGAIN", Color("7af0a0"), 80)
			for i in 2:
				fx.append({"kind": "boom", "pos": e.pos + Vector2(0, -36), "vel": Vector2.ZERO, "age": 0, "life": 22 + i * 12, "col": Color.WHITE, "r": 80.0 + i * 50, "pal": [Color("28b060"), Color("7af0a0"), Color("f0fff4")]})
		"shell" when world.fighters[e.id].me.get("untouched", false): kick[e.id] = 1.0
		"shell":
			label(e.pos + Vector2(0, -112), "ABSORBED", Color("60f0d0"), 40)
			fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -40), "vel": Vector2.ZERO, "age": 0, "life": 18, "col": Color("60f0d0"), "r": 70.0})
		"slam":
			if fine:
				for i in 8:
					puff(e.pos + Vector2(0, -36), Vector2.from_angle(i * 2.4) * (2 + i % 3), HOT[i % 3], 13, 3)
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
		"unpaid": label(e.pos + Vector2(0, -112), "NEEDS %d%% SUPER" % e.much, Color("ffd165"), 26)
		"cooling": label(e.pos + Vector2(0, -112), "NOT READY", Color("a8b4d8"), 22)
		"regrow":
			label(e.pos + Vector2(0, -126 - 16 * world.fighters[e.id].LIMBS.find(e.limb)), e.limb.get_slice("_", 0).to_upper() + " GROWN BACK", Color("7af0a0") if world.fighters[e.id].revel == 0 else Color("e8f4ff") if world.fighters[e.id].me.get("halves", false) else Color("ff5060"), 70)
			for i in 3 if world.fighters[e.id].revel == 0 else 0:
				fx.append({"kind": "ring", "pos": e.pos + Vector2(0, -36), "vel": Vector2.ZERO, "age": 0, "life": 16 + i * 8, "col": Color("7af0a0"), "r": 50.0 + i * 20})
		"locked": label(e.pos + Vector2(0, -112), "CAN'T!", Color("ff7a5a"), 26)
		"lift": label(e.pos + Vector2(0, -150), "GOT YOU!", Color("ffe060"), 40)
		"hug": label(e.pos + Vector2(0, -130), "GRABBED!", Color("ff9a60"), 45)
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


## What each of them adds to a blow with a piece of the street.
func _art(e: Dictionary) -> void:
	var who: String = world.fighters[e.id].who
	shake = maxf(shake, 7.0)
	var hue: Color = {"gozo": Orbs.RED[1], "saku": Color("ff4a50"), "tojill": Color("e8e0d4"), "yunta": PURE[1], "sylos": Chains.SOUL[1], "jino": Shade.VIOLET}.get(who, Color("ffd850"))
	fx.append({"kind": "star", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 10, "col": hue, "r": 46.0})
	match who:
		"saku", "jino":
			for i in 3:
				fx.append({"kind": "cutline", "pos": e.pos + Vector2(0, i * 14 - 14), "vel": Vector2.ZERO, "age": 0, "life": 12 + i * 3, "col": hue if i % 2 == 0 else Color.WHITE, "way": Vector2.from_angle(-0.5 + i * 0.5) * 90.0})
		"tojill":  # nothing but weight: dust and a crack in the paving
			fx.append({"kind": "crack", "pos": e.pos + Vector2(0, 36), "vel": Vector2.ZERO, "age": 0, "life": 26, "col": Color("8a8078")})
			for i in 10:
				puff(e.pos + Vector2(i * 9 - 40, 34), Vector2((i - 4.5) * 0.6, -1.0 - i % 3 * 0.5), hue, 20, 7)
		_:
			fx.append({"kind": "ring", "pos": e.pos, "vel": Vector2.ZERO, "age": 0, "life": 16, "col": hue, "r": 80.0})
			for i in 10:
				puff(e.pos, Vector2(e.dir * (3.0 + i % 4), sin(i * 2.0) * 2.4), hue, 18, 6)


## A body gives out: blown to pieces, or cut in two. The pieces themselves are world.items.
func _destroyed(e: Dictionary) -> void:
	var mid: Vector2 = e.pos + Vector2(0, -42)
	if e.how == "halves":  # no blast, no words: he comes apart
		shake = 3.0
		for i in 9:
			fx.append({"kind": "chip", "pos": mid + Vector2(i * 2 - 8, 0), "vel": Vector2((i - 4) * 0.25, -0.6 - i % 3 * 0.3), "g": 0.2, "age": 0, "life": 34, "col": Color("c8323c"), "size": 0.9})
		return
	var col := tint(e.id)
	shake = 18.0
	bend(mid, 0.7, 30)
	if e.how == "head":
		mid = e.pos + Vector2(0, -66)
	label(mid + Vector2(0, -80), {"cleave": "CUT IN HALF!", "head": "HEAD BURST!" if spaces.any(func(sp): return sp.t >= 0 and sp.style == "sky") else "HEAD LOST!"}.get(e.how, "BLOWN APART!"), Color("ff5a50"), 90)
	if e.how == "cleave":
		fx.append({"kind": "slash", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 22, "col": Color.WHITE, "dir": e.dir})
	else:
		fx.append({"kind": "star", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 16, "col": Color("ffb03c"), "r": 60.0 if e.how == "head" else 120.0})
		for i in 1 if e.how == "head" else 2:
			fx.append({"kind": "ring", "pos": mid, "vel": Vector2.ZERO, "age": 0, "life": 20 + i * 12, "col": [Color.WHITE, col][i], "r": 70.0 if e.how == "head" else 130.0 + i * 60})
		for i in 6 if e.how == "head" else 18:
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
	arena.backdrop(self, cam_was.lerp(cam, a), lerpf(zoom_was, zoom, a), clock + a)
	if fine:
		_dust()
	if night > 0.0:
		Shade.sky(self, night, crowd, clock + a)
	_cam()
	arena.island(self)
	_cam()
	if not world.props.is_empty():
		Town.standing(self, arena.layers.props.get_texture(), world, clock + a)
	_hollow_sky()
	for l in world.lights:
		var shown: Dictionary = l.duplicate()
		shown.pos = l.get("was", l.pos).lerp(l.pos, a)
		Orbs.pickup(self, shown, world.t.lights.stay, clock + a)
	for e in world.echoes:
		Shade.echo(self, e.pos, 1.0 - e.age / float(world.t.army.echo_stay), clock + a)
	for s in world.shots:
		if s.kind in GROUND:
			_shot(s)
	for p in fx:
		if p.kind in BEHIND:
			_effect(p)
	for f in world.fighters:
		if f.shady() and f.reign > 0:
			Shape.circle(self, at(f), f.boon.domain, Color(Shade.VIOLET, 0.08))
			draw_arc(at(f), f.boon.domain, 0, TAU, 80, Color(Shade.VIOLET, 0.55), 2)
	for big in [true, false]:  # soldiers stand behind the fighters, Big Lion behind them all
		for b in world.beasts:
			if b.has("rank") and (b.kind == "lion") == big:
				Shade.soldier(self, b, b.pos + b.vel * (a - 1.0), tint(b.owner), clock + a)
	for b in world.beasts:  # behind its master
		if b.kind == "phantom":
			Phantom.draw(self, b, b.pos + b.vel * (a - 1.0), clock + a)
	var order: Array = world.fighters.duplicate()
	order.sort_custom(func(d, c): return d.held_by >= 0 and c.held_by < 0)  # the carried lies behind the carrier's head
	order.sort_custom(func(d, c): return not d.flurry.get("fin", false) and c.flurry.get("fin", false))  # the blade shows over the head it is in
	for f in order:
		if not f.gone():
			_fighter(f)
	_cam()
	for b in world.beasts:
		if b.has("rank") or b.kind == "phantom":
			continue
		draw_texture_rect(shadow, Rect2(b.pos + Vector2(-30, -4), Vector2(60, 14)), false)
		if b.act == "storm":
			draw_arc(b.aim, 38, 0, TAU, 28, Color("86f2ff"), 2)
		Blades.beast(self, b, b.pos + b.vel * (a - 1.0), tint(b.owner), clock + a)
	for f in world.fighters:
		if not f.wheel.is_empty() and not f.gone():
			Blades.wheel(self, at(f) + Vector2(0, -98 + sin(clock * 0.06) * 2.0), f.wheel)
	for c in world.crowns:
		Blades.wheel(self, c.pos + c.vel * (a - 1.0), c)
	for n in world.nights:
		if n.mark != null:
			Shade.mark(self, n.mark, n.row.verdict.radius, (n.age + a - n.row["for"]) / float(n.row.verdict.warn), clock + a)
	for f in world.fighters:
		_swing(f)
		if not f.leash.is_empty():
			var bound: Vector2 = at(world.fighters[f.leash.foe]) + Vector2(0, -40)
			var hand: Vector2 = at(f) + rigs[f.id].hands.r
			Chains.line(self, hand, bound, clock + a, 0.0, 3.0, 0.7)
		if not f.stolen.is_empty() and not f.gone():
			Chains.held(self, at(f), f.stolen_left, clock + a)
		if f.brands > 0 and f.might > 0 and not f.gone():
			Blades.seals(self, at(f), f.brands, clock + a)
		if f.charges > 0 and f.might > 0 and not f.gone():
			Chains.marks(self, at(f), f.charges, clock + a)
		if f.slowed > 0 and not f.gone():
			Chains.shackle(self, at(f), clock + a)
	for i in world.items:
		if i.has("scrap"):
			_wreckage(i, i.pos + (Vector2.ZERO if i.still else i.vel * (a - 1.0)) + Vector2(0, -9), i.turn)
		elif loose.has(i.n):
			_limb(i, loose[i.n].doll.was.lerp(loose[i.n].doll.center(), a))
	for f in world.fighters:
		if f.item.has("scrap") and not f.gone():
			var way: float = deg_to_rad(rigs[f.id].now.wp if f.able("weapon") else 60.0)
			var along := Vector2(sin(way) * f.face, cos(way))
			var hand: Vector2 = rigs[f.id].hands["r" if f.able("weapon") else "l"]
			Town.scrap(self, arena.layers.props.get_texture(), _screen(), f.item.scrap, at(f) + hand, along.angle(), true, -1.0 if f.face < 0 else 1.0)
		elif not f.item.is_empty():
			if loose.has(f.item.n):
				_limb(f.item, loose[f.item.n].doll.center() + at(f) - f.pos)
	for s in world.shots:
		if not s.kind in GROUND:
			_shot(s)
	for p in fx:
		if p.kind != "text" and not p.kind in BEHIND:
			_effect(p)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(shade, Rect2(0, 0, 1280, 720), false)
	var to := _screen()
	for b in world.beasts:  # each has its own life
		var p: Vector2 = to * (b.pos + b.vel * (a - 1.0) + Vector2(0, {"arito": -100, "iris": -112, "ant": -112, "lion": -134}.get(b.kind, -134)))
		if b.has("rank"):  # many of them: a thin bar, and none for those only lent
			if not b.temp:
				draw_rect(Rect2(p.x - 22, p.y, 44, 6), INK)
				draw_rect(Rect2(p.x - 21, p.y + 1, 42 * clampf(b.hp / b.full, 0.0, 1.0), 4), Color.WHITE if b.flash > 4 else tint(b.owner).lightened(0.3))
			continue
		draw_rect(Rect2(p.x - 32, p.y, 64, 9), INK)
		Text.put(self, b.kind.to_upper(), p + Vector2(0, -12), 14, Color.WHITE, 0.5, true, 4)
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
		if i % 5 == 0:
			draw_line(p, p + Vector2(-2, 5) * near, Color(1, 0.54, 0.2, 0.38), near * 1.7)
			continue
		draw_rect(Rect2(p, Vector2(3, 3) * near), Color(1.0, 0.82, 0.6, 0.28 + 0.3 * sin((clock + a) * 0.03 + i * 1.7)))


func _glow(p: Vector2, r: float, c: Color, k: float) -> void:
	halo.draw_texture_rect(soft, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r * k, c.g * k, c.b * k))


## Everything that shines lights the air around it. All of it is one texture, so one draw call.
func _light_up() -> void:
	if world == null:
		return
	halo.draw_set_transform_matrix(_screen())
	for i in arena.spots.size():
		if not _hidden(arena.spots[i]):
			_glow(arena.spots[i], 88.0, Color("ff9a40"), 0.42 + 0.07 * sin(clock * 0.21 + i * 2.0) + 0.04 * sin(clock * 0.53 + i))
	for p in world.props:
		if p.hp > 0.0:
			var row: Dictionary = world.t.scrap.props[p.kind]
			if p.kind != "bike" and not _hidden(Vector2(p.x, -row.tall * 0.7)):
				_glow(Vector2(p.x, -row.tall * 0.75), 50.0 + row.wide * 0.55, {"karaoke": Town.NEON[3], "arcade": Town.NEON[4], "sushi": Town.NEON[2], "ramen": Color("ffb040"), "neon": Town.NEON[3], "vending": Color("bfe4ff")}.get(p.kind, Color("ffd9a0")), 0.26 + 0.03 * sin(clock * 0.2 + p.x))
	for l in world.lights:
		_glow(l.pos + Vector2(0, -30), 100.0, Orbs.LIGHT[l.what][1], 0.5 + 0.1 * sin(clock * 0.1))
	for s in world.shots:
		var c: Color = {"blue": Orbs.BLUE[1], "red": Orbs.RED[1], "purple": Orbs.PURPLE[1], "xchain": Chains.SOUL[1], "siphon": Chains.SOUL[1], "snare": Chains.SOUL[1]}.get(s.kind, _palette(s.cls)[1])
		if s.kind in ["trap", "limb", "boom", "arrow", "umbra"] or s.age < s.get("arm", 0):
			continue
		_glow(s.pos + s.vel * (a - 1.0), 60.0 + maxf(s.size.x, s.size.y) * 0.9, c, 0.6)
	for f in world.fighters:
		if f.state == "attack" and f.move.has("cone"):
			if f.st < f.move.windup:
				_glow(at(f) + Vector2(f.face * 40, -46), 130.0 * f.st / float(f.move.windup), Color("ff7a28"), 0.6)
		elif f.state == "attack" and f.move.has("overload") and f.st <= f.move.windup:
			_glow(at(f) + Vector2(f.face * 40, -46), 150.0, Orbs.PURPLE[1], 0.5)
		elif f.state == "mend" and f.revel == 0:
			_glow(at(f) + Vector2(0, -36), 100.0, Orbs.PURPLE[1] if f.mender.kind == "aura" else Color("50e090"), 0.35)
	for p in fx:
		var left: float = 1.0 - p.age / float(p.life)
		match p.kind:
			"blaze": _glow(p.pos + Vector2(p.face * p.length * 0.5 * _spread_of(p), 0), 90.0 + p.length * 0.75 * _spread_of(p), Color("ff6a1c"), 0.75 * left * left)
			"wisp": _glow(p.pos + Vector2(0, -12), 40.0, p.col, 0.1 * left)
			"star": _glow(p.pos, p.r * 3.4, p.col, 0.55 * left)
			"boom": _glow(p.pos, p.r * 2.2, p.pal[1], 0.8 * left)
			"unmake": _glow(p.pos, p.r * 2.6, Orbs.PURPLE[1], 0.9 * left)
			"ascend": _glow(at(world.fighters[p.id]) + Vector2(0, -60), 170.0, p.col, 0.6 * left)
			"burst": _glow(p.pos, 420.0, p.col, 0.8 * left)


## How far a blast has run, 0..1. The same frames as in the rules.
func _spread_of(p: Dictionary) -> float:
	return minf(1.0, (p.age + 1 + a) / float(p.spreads))


## All fire is drawn by one shader: what each flame is rides in its colour (spread, burnt out, seed, kind).
func _burn() -> void:
	if world == null:
		return
	flames.material.set_shader_parameter("clock", (clock + a) / 60.0)
	for f in world.fighters:
		if f.state != "attack" or not f.move.has("cone") or f.st >= f.move.windup:
			continue
		var u: float = f.st / float(f.move.windup)
		var front: Vector2 = at(f) + rigs[f.id].hands.l
		var back: Vector2 = at(f) + rigs[f.id].hands.r
		var gap := front - back
		_flame(back - gap * 0.12, gap.angle(), Vector2(gap.length() * 1.2, 22.0), Color(smoothstep(0.3, 0.8, u), 0.0, 0.3, 0.25))
		_flame(back + Vector2(f.face * -26.0, 1.0), 0.0, Vector2(f.face * 38.0, 30.0), Color(smoothstep(0.15, 0.6, u), 0.0, 0.7, 0.5))
		_flame(front + Vector2(f.face * -16.0, 0), 0.0, Vector2(f.face * 74.0, 118.0), Color(smoothstep(0.05, 0.95, u), 0.0, 0.1, 0.75))
	for p in fx:
		if p.kind == "blaze":
			var tall: float = (34.0 + p.length * p.spread) * 2.5
			_flame(p.pos - Vector2(p.face * 10.0, 0), 0.0, Vector2(p.face * p.length * 1.2, tall), Color(_spread_of(p), smoothstep(16.0, 44.0 if p.white else float(p.life), p.age + a), p.seed, 0.94 if p.white else 1.0))


func _white() -> ImageTexture:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


## A flame in a box: from = the middle of its near edge, size.x < 0 = it burns to the left.
func _flame(from: Vector2, turn: float, size: Vector2, what: Color) -> void:
	if what.r <= 0.0:
		return
	flames.draw_set_transform_matrix(_screen() * Transform2D(turn, Vector2(signf(size.x), 1.0), 0.0, from))
	flames.draw_texture_rect(blank, Rect2(0, -size.y / 2.0, absf(size.x), size.y), false, what)


## The round spaces, over beach and stage alike; only the lines people stand on stay.
func _hollow_sky() -> void:
	for sp in spaces:
		if sp.t < 0:
			continue
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_texture_rect(sp.port.get_texture(), Rect2(0, 0, 1280, 720), false)
		_cam()
		var there: float = sp.left * smoothstep(3.0, 10.0, sp.t)
		var size := _size(sp)
		var line := Color(1.0, 0.62, 0.5) if sp.style == "shrine" else Color("16151d") if sp.style == "blades" else Color(1.0, 0.98, 0.9)
		for p in [[0.0, 0.0, world.t.stage.half_width]] + world.t.stage.platforms:
			var off: float = p[1] - sp.pos.y
			if absf(off) >= size:
				continue
			var reach := sqrt(size * size - off * off)
			var from := maxf(p[0] - p[2], sp.pos.x - reach)
			var to := minf(p[0] + p[2], sp.pos.x + reach)
			if from < to:
				draw_line(Vector2(from, p[1] + 2), Vector2(to, p[1] + 2), Color(line, 0.25 * there), 9.0)
				draw_line(Vector2(from, p[1] + 1), Vector2(to, p[1] + 1), Color(line, 0.95 * there), 2.5)
	for r in world.realms:
		_wall(r)


## The black wall round a space, cracked by what it has taken, and the swords standing inside.
func _wall(r: Dictionary) -> void:
	var there := clampf((r.age + a - r.r.grow * 0.5) / (r.r.grow * 0.5), 0.0, 1.0)
	var size: float = r.r.radius * world.grown(r.age + a, r.r.grow)
	draw_arc(r.pos, size + 5.0, 0, TAU, 96, Color(0.02, 0.01, 0.04, there), 17.0)
	draw_arc(r.pos, size - 4.0, 0, TAU, 96, Color(tint(r.owner).lightened(0.35), 0.7 * there), 1.8)
	var worn := int((1.0 - r.hp / r.r.wall) * 22.0)
	for i in worn:
		var out := Vector2.from_angle(i * 2.39)
		var side := out.orthogonal() * (5.0 if i % 2 else -5.0)
		draw_polyline(PackedVector2Array([r.pos + out * (size - 5), r.pos + out * (size + 3) + side, r.pos + out * (size + 8) - side, r.pos + out * (size + 15)]), Color("f0e8ff"), 2.4)
	for b in r.blades:
		var up := Vector2.UP.rotated(b.lean)
		draw_line(Vector2(b.x, 2) + up * 6.0, Vector2(b.x, 2) + up * 44.0, Color(tint(r.owner).lightened(0.4), 0.45 + 0.2 * sin(clock * 0.12 + b.x)), 11.0)  # these can be taken
		BladeField.katana(self, Vector2(b.x, 4), up, 60.0)


func _box(r: Rect2, c: Color, line := 2.0) -> void:
	draw_rect(r.grow(line), INK)
	draw_rect(r, c)


func _fighter(f) -> void:
	var here := at(f)
	if f.state == "attack" and f.move.has("split") and f.st < f.move.windup:
		var line := here + Vector2(0, -43)
		var progress: float = f.st / f.move.windup
		draw_line(line, line + Vector2(f.face * f.move.split.reach, 0), Color("ff5757", 0.25 + progress * 0.75), 2)
		draw_arc(line, 44 * (1 - progress) + 5, 0, TAU, 36, Color.WHITE, 1.5)
		if f.who == "saku":
			# Two edges converge on the actual cut at release.
			for sign_y in [-1, 1]:
				var edge := line + Vector2(0, sign_y * f.move.split.height * (1.0 - progress))
				draw_line(edge, edge + Vector2(f.face * f.move.split.reach * progress, 0), Color(1, 0.18, 0.24, progress), 1.4)
	if f.who == "gozo" and f.state == "attack" and f.move_id in ["lf", "ld"]:
		var u := clampf(f.st / float(f.move.windup), 0, 1)
		var fade := 1.0 - smoothstep(f.move.windup + f.move.active, f.move.windup + f.move.active + 8, f.st)
		var mid := here + Vector2(0, -48)
		for i in 2:
			var tint := Color(Color("56dcff" if i == 0 else "bc83ff"), fade)
			var angle: float = i * PI + f.st * 0.23
			if f.move_id == "ld":
				draw_arc(mid, lerpf(f.move.box[2], 30, u * u), angle, angle + 2.6, 32, tint, 3)
			else:
				var palm := mid + Vector2(f.face * (16 + u * 36), -5)
				draw_arc(palm, 6 + 18 * u, angle, angle + 2.8, 24, tint, 3)
				if u == 1:
					for j in 3:
						var offset := Vector2(0, (i * 2 - 1) * (9 + j * 8))
						draw_line(palm + offset, mid + offset - Vector2(f.face * (85 - j * 20), 0), tint, 2)
	if f.grounded:
		draw_texture_rect(shadow, Rect2(here + Vector2(-36, -5), Vector2(72, 16)), false)
	var col := Color.WHITE
	if f.state == "hitstun" and f.freeze > 0:
		col = Color(2.4, 2.2, 1.8)
	elif f.invuln > 0 and not f.state in ["roll", "climb", "ledge"] and f.invuln < 9999 and clock / 4 % 2 == 0:
		col = Color(1.5, 1.5, 1.5, 0.5)
	for p in fx:  # lit up while an upgrade settles in
		if p.kind == "ascend" and p.id == f.id and p.age > 13:
			col = col.lerp(Color(2.2, 2.1, 1.8), 1.0 - (p.age - 13) / float(p.life - 13))
	if f.veil > 0:
		col.a *= 0.28
	if f.revel == 0 and (f.aura > 0 or f.state == "mend" and f.mender.kind == "aura"):
		var k: float = minf(1.0, f.aura / 25.0) if f.aura > 0 else clampf(f.st / float(f.mender.start), 0.15, 1.0)
		Orbs.aura(self, here, k, clock + a)
	for i in trail[f.id].size():
		draw_texture_rect(rigs[f.id].get_texture(), Rect2(trail[f.id][i] - Rig.FEET, Rig.SIZE), false, Color(tint(f.id).lightened(0.3), 0.07 + 0.05 * i) if not f.shady() else Color(Shade.DARK if i % 2 else Shade.VIOLET, 0.12 + 0.07 * i))
	var sprite: Texture2D = rigs[f.id].get_texture()
	if fine:
		var rim := Color(2.9, 2.4, 1.9, 0.72 * col.a)
		if f.state == "hitstun" and f.freeze > 0:
			rim = Color(5, 3, 2)
		elif f.who == "saku" and f.might > 0:
			rim = Color(4, 0.45, 0.65, col.a)
		elif f.reign > 0 and f.boon.has("waves"):
			rim = Color(1.6, 0.9, 4.0, col.a)
		draw_texture_rect(sprite, Rect2(here - Rig.FEET + Vector2(-1.5, -1.5), Rig.SIZE), false, rim)
	draw_texture_rect(sprite, Rect2(here - Rig.FEET, Rig.SIZE), false, col)
	if f.state == "mend" and f.shady():  # the shadow climbs up him from the floor
		Shade.pool(self, here, 40.0 * minf(1.0, f.st / float(f.mender.start)), clock + a)
		for i in 9:
			var u := fposmod((clock + a) * 0.016 + i / 9.0, 1.0)
			Shape.circle(self, here + Vector2(sin(i * 2.4 + u * 5.0) * 19.0 * (1.0 - u * 0.4), -u * 74.0), 5.0 * (1.0 - u), Color(Shade.VIOLET if i % 2 else Shade.VOID, 0.8))
	elif f.state == "mend" and f.mender.kind == "focus" and f.revel == 0:  # the circle a mage stands in
		var wide := 34.0 * minf(1.0, f.st / float(f.mender.start))
		for i in 2:
			var ring := _oval(here + Vector2(0, 2), Vector2(wide - i * 9, (wide - i * 9) * 0.24))
			ring.append(ring[0])
			draw_polyline(ring, Color("7af0a0") if i == 0 else Color("e0ffe8"), 2.5 - i)
	if f.barrier():
		Orbs.horizon(self, here + Vector2(0, -42), int(f.focus / f.me.focus.stop), clock + a)
	if f.state == "attack" and f.move.has("force_color"):
		if f.st < f.move.windup + f.move.active:
			var hands: Dictionary = rigs[f.id].hands
			var lead: Vector2 = hands.l if not f.lost.arm_l and (f.lost.arm_r or hands.l.x * f.face >= hands.r.x * f.face) else hands.r
			Orbs.fist(self, here + lead, f.move.force_color, f.st / float(f.move.windup), clock + a)
	elif f.focused() and f.state == "attack" and f.move_id.begins_with("j"):
		var palm := here + Vector2(f.face * 36, -48)
		if f.move.has("draw_in"):
			Orbs.field(self, palm, 42.0, Orbs.BLUE, 1, clock + a)
		elif f.move_id == "j3":
			Orbs.field(self, palm, 52.0, Orbs.RED, -1, clock + a)
	if f.me.get("untouched", false):
		if f.state == "block" or kick[f.id] > 0.02:
			Orbs.untouched(self, here + Vector2(0, -40), f.face, kick[f.id], f.state == "block" and f.st <= world.t.global.parry_frames, clock + a)
	if f.rooted > 0:
		for i in 2:
			draw_line(here + Vector2(-7 + i * 14, 2), here + Vector2(-12 + i * 24, -18), INK, 5)
			draw_line(here + Vector2(-7 + i * 14, 2), here + Vector2(-12 + i * 24, -18), Color("d89858"), 2.5)
	if f.state == "attack" and f.move.has("overload") and f.st <= f.move.windup:
		if f.hold_t >= f.move.get("through", INF):
			var center := here + Vector2(f.face * 40, -46)
			draw_arc(center, 36.0 + sin(clock * 0.24) * 2, 0, TAU, 48, Color.WHITE, 2.5)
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
		if i.has("scrap"):
			continue
		live[i.n] = true
		if not loose.has(i.n):
			loose[i.n] = Rig.new(looks[i.id], tint(i.id), i.limb, i.gone, i.bare)
			var live_rig = rigs[i.id]
			var hip: Vector2 = i.pos + Vector2(0, 14.0 if not i.has("way") else 24.0 if i.limb == "top" else 0.0)
			var turn: float = i.way * (0.05 if i.limb == "top" else 0.11) if i.has("way") else signf(i.vel.x) * 0.035 if i.limb == "body" else 0.16 if i.n % 2 else -0.16
			loose[i.n].doll = Doll.new(i.limb, live_rig.now, live_rig.flip, i.gone, not i.bare and not live_rig.look.weapon in ["", "daggers"], hip, Vector2(i.way * 2.2, -0.5) if i.has("way") and i.limb == "bottom" else i.vel, turn)  # his legs fold from under him, feet away from the head
			add_child(loose[i.n])
	for n in loose.keys():
		if not live.has(n):
			loose[n].queue_free()
			loose.erase(n)


## The bones of every piece move on by one game frame.
func _dolls() -> void:
	var floors: Array = [[0.0, 0.0, world.t.stage.half_width]] + world.t.stage.platforms
	var pulled := {}  # drawn through the air to someone's hand
	for f in world.fighters:
		if f.tug.has("item"):
			pulled[f.tug.item.n] = f.pos
	for i in world.items:
		if loose.has(i.n) and pulled.has(i.n):
			loose[i.n].doll.step(i.pos, (pulled[i.n] - i.pos).limit_length(8.0), false, false, world.t.global.gravity, floors, true)
			loose[i.n].fall()
		elif loose.has(i.n) and not loose[i.n].doll.asleep:
			loose[i.n].doll.step(i.pos + Vector2(0, -6), i.vel, i.still, false, world.t.global.gravity, floors)
			loose[i.n].fall()
	for f in world.fighters:
		if not f.item.is_empty() and loose.has(f.item.n):  # only the floor its carrier stands on: any other would hold it back as he goes through
			loose[f.item.n].doll.step(f.pos + rigs[f.id].hold_at, Vector2.ZERO, false, true, world.t.global.gravity, [f.plat] if f.grounded else [], false, f.item.limb == "body")
			loose[f.item.n].fall()
	for s in world.shots:
		if s.has("item") and loose.has(s.item.n):
			loose[s.item.n].doll.step(s.pos + Vector2(0, 5), s.vel, false, false, world.t.global.gravity, floors.slice(0, 1), true)  # flies through platforms, as in the rules
			loose[s.item.n].fall()


func _wreckage(i: Dictionary, p: Vector2, turn: float) -> void:
	Town.scrap(self, arena.layers.props.get_texture(), _screen(), i.scrap, p, turn, false)


func _limb(i: Dictionary, p: Vector2) -> void:
	if loose.has(i.n):
		_cam(Transform2D(0.0, p))
		var part: Texture2D = loose[i.n].get_texture()
		if fine:
			draw_texture_rect(part, Rect2(-Rig.MID + Vector2(0, -2), Rig.SIZE), false, Color(4, 2.4, 1.6))
		draw_texture_rect(part, Rect2(-Rig.MID, Rig.SIZE), false)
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
	if f.flurry.get("fin", false):  # a stab, no swing
		return
	var boxes: Array = f.melee_boxes()
	if f.move.has("whirl") and not boxes.is_empty():
		var hands: Dictionary = rigs[f.id].hands
		var here := at(f)
		Chains.whirl(self, here + Vector2(0, -44), here + hands["r" if f.lost.arm_l else "l"], here + hands["l" if f.lost.arm_r else "r"], boxes[0].size.x - 12.0, (f.st - f.move.windup) / float(f.move.active), clock + a)
		return
	if f.move.has("crescent") and not boxes.is_empty():
		var center := at(f) + Vector2(0, -34)
		var phase: float = (f.st - f.move.windup + a) / f.move.active
		for side in [-1, 1]:
			var trail_arc := PackedVector2Array()
			for step in 23:
				var angle: float = phase * PI - step * 0.115
				trail_arc.append(center + Vector2.from_angle(angle) * Vector2(120, 30) * side)
			draw_polyline(trail_arc, Color("735ad7", 0.66), 9)
			draw_polyline(trail_arc, Color("d9faff"), 3)
			Shape.circle(self, trail_arc[0], 4, Color.WHITE)
		return
	if f.move.has("trace"):  # a short streak of energy runs on ahead of the point
		var u0: float = (f.st - f.move.windup) / float(f.move.active)
		var tip := at(f) + Vector2(f.face * 60.0, -48)
		for k in 3:
			draw_line(tip, tip + Vector2(f.face * (62.0 + 22.0 * u0), 0), PURE[k], (13.0 - k * 5.0) * (1.0 - u0 * 0.7))
	for i in boxes.size():
		var b := Rect2(boxes[i].position + at(f) - f.pos, boxes[i].size)
		var dir: int = f.face if i == 0 else -f.face
		if f.shady() and f.move_id != "throw":
			Shade.slash(self, b, dir, f.move.get("anim", ""), (f.st - f.move.windup) / float(f.move.active), 1.35 if f.reign > 0 else 1.0)
			continue
		if f.move.has("chain") and f.move.get("wield", "") == "hook":
			if f.connected:  # the pull draws it from here on
				continue
			var hand: Vector2 = at(f) + rigs[f.id].hands.r
			var out := minf(1.0, (f.st - f.move.windup + 1) / 4.0)
			Chains.hook(self, hand, hand.lerp(Vector2(b.end.x if dir > 0 else b.position.x, b.get_center().y), out), clock + a)
			continue
		if f.move.has("chain"):
			Chains.lash(self, at(f) + rigs[f.id].hands["r" if i == 0 and not f.lost.arm_r or f.lost.arm_l else "l"], b, dir, f.move.angle, (f.st - f.move.windup) / float(f.move.active), clock + a)
			continue
		var u: float = (f.st - f.move.windup) / float(f.move.active)
		if f.who == "saku" and f.move_id in ["k", "kf", "kan"]:
			Blades.melee_cut(self, b, dir, f.move_id == "kf", u)
			continue
		var pal: Array = Chains.SOUL if f.move.has("seek") and f.combo.is_empty() else AIR if f.who == "saku" else STEEL if f.me.has("arsenal") else PURE if f.me.has("energy") else _palette(f.move.cls)
		if f.focused():
			pal = Orbs.RED if f.move_id in ["j3", "jad", "kd", "kf", "kad"] else Orbs.BLUE
			if f.move.get("force_color") == "purple":
				pal = Orbs.PURPLE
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
			_poly(pts, Color(pal[ring], (0.92 - u * 0.4) * pal[ring].a))


func _poly(pts: PackedVector2Array, c: Color) -> void:
	Shape.fill(self, pts, c)


func _shot(s: Dictionary) -> void:
	var p: Vector2 = s.pos + s.vel * (a - 1.0)
	var pal := _palette(s.cls)
	var dir := signf(s.vel.x) if s.vel.x != 0 else float(s.face)
	var flick := 1.0 + sin(clock * 0.9) * 0.12
	match s.kind:
		"cross":
			Blades.flying_cross(self, p, s.size, s.vel, clock + a)
		"blue":
			if s.vel == Vector2.ZERO:
				draw_arc(p, 30, -PI / 2, -PI / 2 + TAU * (1.0 - s.age / float(s.life)), 44, Color("d4faff"), 2.5)
			if fine:
				for i in range(1, 6):
					Shape.circle(self, p - s.vel * i * 1.75, 18 - i * 2, Color(Orbs.BLUE[1], 0.29 - i * 0.045))
			Orbs.whirl(self, p, s.move.shot.radius * 0.6, Orbs.BLUE, 1, clock + a)
			Orbs.ball(self, p, 20.0, Orbs.BLUE, clock + a)
		"red":
			if s.has("loop"):
				Orbs.returning(self, p, s, clock + a)
				return
			var far: float = s.move.shot.radius * (0.9 if s.has("caught") else 0.6)
			Orbs.whirl(self, p, far, Orbs.RED, -1, clock + a)
			for i in 7:  # the air torn open behind it
				var y := (i - 3) * 9.0
				draw_line(p + Vector2(-dir * (24 + absf(y)), y), p + Vector2(-dir * (90 + 50 * absf(sin(clock * 0.7 + i * 1.9))), y * 1.5), Color(Orbs.RED[1], 0.7), 4.0 - absf(i - 3))
			if s.has("caught"):  # pressure in front of whoever is being driven
				for i in 3:
					draw_arc(p + Vector2(dir * (6 + i * 9), 0), 46.0 + i * 5, -1.1 if dir > 0 else PI - 1.1, 1.1 if dir > 0 else PI + 1.1, 20, Color(Orbs.RED[2], 0.85 - i * 0.25), 5.0 - i)
			for i in 4:
				Shape.circle(self, p - s.vel * i * 1.6, 15.0 - i * 3, Color(Orbs.RED[0], 0.3))
			Orbs.ball(self, p, 18.0, Orbs.RED, clock + a)
		"purple":
			for i in 5:  # what it leaves of the air behind it
				Shape.circle(self, p - s.vel * (i + 1) * 4.5, s.size.x * (0.5 - i * 0.07), Color(Orbs.PURPLE[0], 0.16))
			Orbs.whirl(self, p, s.size.x * 1.35, Orbs.PURPLE, 1, (clock + a) * 1.4)
			for i in 4:  # arcs of raw force
				var from := Vector2.from_angle(clock / 3 * 1.9 + i * TAU / 4.0)
				var bolt := PackedVector2Array()
				for n in 6:
					bolt.append(p + from.rotated(sin(n * 2.6 + clock / 2 + i) * 0.24) * s.size.x * (0.3 + n * 0.13))
				draw_polyline(bolt, Color("fff0ff"), 2.5)
			Orbs.purple(self, p, s.size.x * 0.62, clock + a)
		"boom": pass
		"umbra": Shade.pillar(self, s, p, clock + a)
		"xchain":
			var by = world.fighters[s.owner]
			var hands: Array = ["l", "r"].map(func(k): return at(by) + rigs[s.owner].hands[k if not by.lost["arm_" + k] else "r" if k == "l" else "l"])
			Chains.cross(self, p, s.size, dir, minf(1.0, (s.age + a) / float(s.life)), clock + a, hands)
		"siphon", "snare":
			var hand: Vector2 = at(world.fighters[s.owner]) + rigs[s.owner].hands["l" if s.kind == "siphon" and not world.fighters[s.owner].lost.arm_l else "r"]
			Chains.line(self, hand, p, clock + a, 0.0, 6.0, 1.0 if s.kind == "siphon" else 0.25)
		"limb" when s.item.has("scrap"): _wreckage(s.item, p, (clock + a) * 0.32 * dir)
		"limb": _limb(s.item, loose[s.item.n].doll.center() + p - s.pos if loose.has(s.item.n) else p)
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
			if world.fighters[s.owner].me.has("energy"):
				pal = PURE
			for i in 3:
				var h: float = s.size.y * (1.25 - i * 0.38) * fade * flick
				draw_rect(Rect2(p.x - s.size.x / 2.0, p.y - h / 2.0, s.size.x, h), pal[i])
				Shape.circle(self, Vector2(p.x + s.face * s.size.x / 2.0, p.y), h * 0.75, pal[i])
				Shape.circle(self, Vector2(p.x - s.face * s.size.x / 2.0, p.y), h * 0.6, pal[i])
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
					Shape.circle(self, foot + Vector2(0, -74), (86 - i * 20) * flick, pal[i])


func _effect(p: Dictionary) -> void:
	var u: float = p.age / float(p.life)
	match p.kind:
		"reel" when world.fighters[p.id].me.has("arsenal"):
			var caster = world.fighters[p.id]
			if not caster.gone() and not world.fighters[p.foe].gone() and caster.move.has("chain"):
				Chains.hook(self, at(caster) + rigs[p.id].hands.r, at(world.fighters[p.foe]) + Vector2(0, -42), clock + a)
		"pulse":
			Orbs.pulse(self, p.pos, p.dir, u)
		"pincer":
			var col := Color("ff3852", 1.0 - u * 0.6)
			var size := Vector2(49, 10) * sin(PI * u)
			_poly(_oval(p.pos, size), Color("120e1a", 0.9))
			draw_polyline(_oval(p.pos, size), col, 2.5)
			Blades.stroke(self, p.from, p.pos, 12 * (1.0 - u), Color("170d19", 1.0 - u), 12 * p.dir)
			for i in 7:
				var foot: Vector2 = p.pos + Vector2((i - 3) * size.x * 0.28, 0)
				var tip := foot + Vector2(p.dir * 16, -sin(u * PI) * (32 + 24 * sin(i * 3.8)))
				Blades.stroke(self, foot, tip, 6, Color("1a0c19", 1.0 - u), 7 * p.dir)
				Blades.stroke(self, foot, tip, 2, col, 7 * p.dir)
		"split", "web", "bolt", "blade":
			Blades.technique(self, p, u)
		"reel":
			var caster = world.fighters[p.id]
			var foe = world.fighters[p.foe]
			if not caster.gone() and not foe.gone():
				var hand: Vector2 = at(caster) + rigs[p.id].hands.r
				for side in [-1, 1]:
					Chains.line(self, hand, at(foe) + Vector2(0, -42 + 19 * side), clock + a, side * 16.0 * u, 2.0, 1.0 - u)
		"fold":
			for i in 7:
				var offset := Vector2(0, (i - 3) * 8)
				draw_line(p.pos.lerp(p.to, u) + offset, p.to + offset * 0.5, Color(Orbs.BLUE[2 if i % 2 else 1], (1.0 - u) * 0.75), 3.0)
			for point in [p.pos, p.to]:
				draw_arc(point, 48.0 * (1.0 + u), 0, TAU, 40, Color("acf4ff", 1.0 - u), 3)
		"bend": pass
		"puff": Shape.circle(self, p.pos, p.r * (1.0 - u * 0.7), Color(p.col, p.col.a * (1.0 - u)))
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
			Shape.circle(self, p.pos, 3.4, INK)
			Shape.circle(self, p.pos, 2.2, p.col)
		"ascend": Orbs.ascend(self, at(world.fighters[p.id]), p.what, u, clock + a)
		"shard":
			var pts := PackedVector2Array()
			for q in p.pts:
				pts.append(p.pos + q.rotated(p.turn * p.age) * (1.0 - u * 0.35))
			var lit := maxf(0.1, 0.8 - p.age * 0.12)  # the picture in the glass goes out
			draw_primitive(pts, PackedColorArray([Color(lit, lit * 0.94, lit * 1.1, minf(1.0, 2.2 - u * 2.2))]), p.uv, p.tex)
			if p.age > 0:
				pts.append(pts[0])
				draw_polyline(pts, Color(0.02, 0.0, 0.04, minf(1.0, 2.0 - u * 2.0)), 3.0)
				draw_line(pts[0], pts[1], Color(0.75, 0.7, 0.9, 0.5 * (1.0 - u)), 1.2)
		"steam":  # rises, swells and thins out
			var r: float = p.r * (0.55 + 1.5 * u)
			var on: Vector2 = p.pos + Vector2(sin(p.age * 0.17 + p.r + p.life) * 7.0 * u, 0)
			var thin: float = p.col.a * minf(1.0, u * 6.0) * (1.0 - u)
			Shape.circle(self, on, r, Color(p.col, thin * 0.42))
			Shape.circle(self, on + Vector2(-r * 0.2, -r * 0.24), r * 0.62, Color(p.col, thin * 0.5))
		"wisp":  # a tongue of dark flame
			var tall: float = p.r * (1.0 - u)
			var lean := sin(clock * 0.3 + p.pos.x) * 6.0
			for k in [[1.0, Color("14060e")], [0.62, p.col]]:
				draw_colored_polygon(PackedVector2Array([p.pos + Vector2(-5.0 * k[0], 0), p.pos + Vector2(0, 4.0 * k[0]), p.pos + Vector2(5.0 * k[0], 0), p.pos + Vector2(3.0 * k[0] + lean * 0.4, -tall * 0.5 * k[0]), p.pos + Vector2(lean, -tall * k[0]), p.pos + Vector2(-3.0 * k[0] + lean * 0.4, -tall * 0.45 * k[0])]), Color(k[1], 0.9 * (1.0 - u)))
		"cutline": Blades.flying(self, p.pos, p.way, u, p.col)
		"portal":
			Shade.door(self, p.pos, u)
			Shade.door(self, p.to, u)
			draw_line(p.pos + Vector2(0, -36), p.to + Vector2(0, -36), Color(Shade.PALE, 0.8 * (1.0 - u)), 2.0)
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
	Text.put(self, "YOU" if f.id == 0 else "CPU" if world.fighters.size() == 2 else "CPU %d" % f.id, p + Vector2(0, -24), 17, col.lightened(0.35), 0.5, true, 5)
	_poly(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(8, -1), p + Vector2(0, 8)]), col)
	if f.id == 0 and not f.loaded() and f.state == "free" and f.able("arm") and not f.downed() and not world.light_near(f).is_empty():
		Text.put(self, "J / U  TAKE", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
	elif f.id == 0 and f.item.is_empty() and f.state == "free" and f.able("arm") and not f.downed() and world.in_reach(f).get("item", {}).has("scrap"):
		Text.put(self, "U  TAKE", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
	if f.id != 0 and f.can_be_lifted() and not world.fighters[0].loaded() and world._near(world.fighters[0], f.pos):
		Text.put(self, "U  LIFT", p + Vector2(0, -52), 22, Color("ffe060"), 0.5, true, 7)
	if f.state == "held":
		var grip: float = 1.0 - (f.st + f.struggle * world.t.carry.struggle) / f.grip()
		draw_rect(Rect2(p.x - 34, p.y - 58, 68, 8), INK)
		draw_rect(Rect2(p.x - 32, p.y - 56, 64 * clampf(grip, 0, 1), 4), Color("ffe060"))
		if f.id == 0:
			Text.put(self, "MASH TO BREAK FREE", p + Vector2(0, -84), 20, Color.WHITE, 0.5, true, 6)
	if f.state == "daze":
		for i in 3:
			var turn := clock * 0.12 + i * TAU / 3
			Shape.circle(self, to * (here + Vector2(cos(turn) * 22, -84 + sin(turn) * 6)), 6, Color("ffe060"))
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
