# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends Node2D
## The place: a sunset sea with the ruins of a giant, and the stone island people fight on.
## Every layer is painted once into a small picture and from then on only shown, so it costs
## a handful of draw calls however rich it gets.

const Shape := preload("res://scripts/shape.gd")
const Town := preload("res://scripts/town.gd")
const WIDE := Vector2i(1000, 560)
const HORIZON := 236.0
const SKY := [Color("23245c"), Color("3b2f78"), Color("6a3f8c"), Color("a5528f"), Color("e07a80"), Color("ffb07a"), Color("ffdc9a")]
const SEA := [Color("a888b8"), Color("8078b4"), Color("6a6cac"), Color("5860a0"), Color("4a5492"), Color("3c4682")]
const HAZE := [Color("8a74ac"), Color("6e6098"), Color("574f86")]
const INK := Color("20141c")
const SUN := Vector2(392, 214)

var layers := {}           ## name -> SubViewport
var stage := {}            ## the numbers the island was painted from
var look := "ruins"        ## or "shinjuku"
var spots: Array = []      ## where lanterns hang, in the world
var _cells: Array = []     ## each platform's place in the island picture
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	show_behind_parent = true
	use_parent_material = true
	_bake("sky", WIDE, _sky)
	_bake("clouds", Vector2i(1000, 200), _clouds)
	_bake("ruins", WIDE, _ruins)
	_bake("rocks", WIDE, _rocks)
	_bake("dusk", WIDE, Town.sky)
	_bake("canyon", WIDE, Town.canyon)
	_bake("crowd", WIDE, Town.crowd)
	_bake("ends", Vector2i(int(Town.SIDE) * 2, 640), Town.ends)
	_bake("props", Town.PROPS, Town.props)


func _bake(what: String, size: Vector2i, paint: Callable) -> void:
	if layers.has(what):
		layers[what].queue_free()
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.disable_3d = true
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	v.add_child(n)
	n.draw.connect(paint.bind(n))
	add_child(v)
	layers[what] = v


## Paint the island again if its numbers changed.
func build(s: Dictionary) -> void:
	look = s.get("look", "ruins")
	if look == "shinjuku":  # its roofs come and go, the floor stays
		if stage.get("look", "") != look or stage.half_width != s.half_width:
			stage = s.duplicate(true)
			spots.clear()
			_bake("floor", Vector2i(int(s.half_width + Town.SIDE) * 2, int(Town.DEEP)), func(n): Town.floor_of(n, s.half_width))
		return
	if s == stage:
		return
	stage = s.duplicate(true)
	spots.clear()
	_cells.clear()
	var x := 0.0
	var deep: float = s.thickness + 90.0
	for p in s.platforms:
		_cells.append(Rect2(x, deep, p[2] * 2 + 30, 56))
		x += p[2] * 2 + 30
		for side in [-1, 1]:
			spots.append(Vector2(p[0] + side * (p[2] - 16), p[1] + 27))
	_bake("island", Vector2i(int(maxf(s.half_width * 2 + 40, x)), int(deep) + 56), _island)


## The far layers. eye = the camera, near = its zoom.
func backdrop(ci: CanvasItem, eye: Vector2, near: float, clock: float) -> void:
	var put := func(what: String, slide: float, grow: float, off := Vector2.ZERO) -> void:
		var k := 2.05 + near * grow
		var size := Vector2(layers[what].size) * k
		ci.draw_texture_rect(layers[what].get_texture(), Rect2(Vector2(640, 350) - Vector2(WIDE) * k / 2.0 - eye * slide + off * k, size), false)
	if look == "shinjuku":
		put.call("dusk", 0.08, 0.10)
		put.call("canyon", 0.20, 0.24)
		put.call("crowd", 0.34, 0.40)
		return
	put.call("sky", 0.10, 0.12)
	var drift := fmod(clock * 0.035, 1000.0)
	for i in 2:
		put.call("clouds", 0.13, 0.14, Vector2(drift - 1000.0 * i, 40))
	var k: float = 2.05 + near * 0.12
	var from: Vector2 = Vector2(640, 350) - Vector2(WIDE) * k / 2.0 - eye * 0.10
	for i in 36:  # the sun on the water
		var y := fmod(i * 0.618, 1.0)
		var on := sin(clock * 0.026 + i * 2.4)
		if on > 0.0:
			var p := SUN + Vector2(sin(i * 5.1) * (14.0 + y * 70.0) + on * 3.0, HORIZON - SUN.y + 3.0 + y * y * 150.0)
			ci.draw_rect(Rect2(from + p.floor() * k, Vector2((4.0 + y * 16.0) * on, 1.0 + roundf(y)) * k), Color(1.0, 0.86, 0.62, 0.75 - y * 0.35))
	put.call("ruins", 0.22, 0.26)
	# Atmospheric separation between the baked silhouettes.
	ci.draw_rect(Rect2(0, 0, 1280, 720), Color(0.28, 0.28, 0.56, 0.12))
	put.call("rocks", 0.52, 0.54)


## The island and its platforms, in world units.
func island(ci: CanvasItem) -> void:
	if look == "shinjuku":
		var far: float = stage.half_width + Town.SIDE
		ci.draw_texture_rect(layers.floor.get_texture(), Rect2(-far, 0, far * 2.0, Town.DEEP), false)
		for i in 2:
			ci.draw_texture_rect_region(layers.ends.get_texture(), Rect2(-far if i == 0 else far - Town.SIDE, -640, Town.SIDE, 640), Rect2(i * Town.SIDE, 0, Town.SIDE, 640))
		return
	var tex: Texture2D = layers.island.get_texture()
	var h: float = stage.half_width
	ci.draw_texture_rect_region(tex, Rect2(-h - 20, -20, h * 2 + 40, stage.thickness + 90), Rect2(0, 0, h * 2 + 40, stage.thickness + 90))
	for i in stage.platforms.size():
		var p: Array = stage.platforms[i]
		ci.draw_texture_rect_region(tex, Rect2(p[0] - p[2] - 15, p[1] - 14, _cells[i].size.x, 56), _cells[i])


# ---- painting, once each ----------------------------------------------------
func _fill(n: Node2D, pts: Array, c: Color) -> void:
	Shape.fill(n, PackedVector2Array(pts), c)


func _sky(n: Node2D) -> void:
	_rng.seed = 3
	for y in range(0, int(HORIZON), 2):
		var u := pow(y / HORIZON, 1.25) * (SKY.size() - 1)
		var i := mini(int(u), SKY.size() - 2)
		n.draw_rect(Rect2(0, y, WIDE.x, 2), SKY[i].lerp(SKY[i + 1], roundf((u - i) * 5.0) / 5.0))
	for i in 12:
		var ray := Vector2.from_angle(-PI + i * 0.25)
		n.draw_colored_polygon(PackedVector2Array([SUN, SUN + ray * 320, SUN + ray.rotated(0.08) * 320]), Color(1, 0.8, 0.49, 0.045))
	for i in 70:
		var p := Vector2(_rng.randf() * WIDE.x, pow(_rng.randf(), 1.6) * 130.0).floor()
		n.draw_rect(Rect2(p, Vector2.ONE), Color(1, 0.95, 0.9, _rng.randf_range(0.3, 0.9)))
	# Thin veils of light across the lower sky.
	for i in 22:
		var x := _rng.randi_range(130, 850)
		var y := _rng.randi_range(160, 231)
		var span := _rng.randi_range(18, 92)
		n.draw_rect(Rect2(x, y, span, 2), Color(SKY[6], 0.13))
		n.draw_rect(Rect2(x + 12, y - 2, span / 2, 2), Color(SKY[6], 0.09))
	for i in 6:
		n.draw_circle(SUN, 86.0 - i * 9.0, Color(1.0, 0.78, 0.5, 0.09))
	n.draw_circle(SUN, 32.0, Color("ffe6ae"))
	n.draw_circle(SUN, 28.0, Color("fff4d2"))
	for i in 3:
		var half := floorf(sqrt(784.0 - pow(6 + i * 6, 2)))
		n.draw_rect(Rect2(SUN.x - half, SUN.y + 5 + i * 6, half * 2, 1 + i), SKY[5])
	for y in range(int(HORIZON), WIDE.y, 2):
		var u := pow((y - HORIZON) / (WIDE.y - HORIZON), 0.55) * (SEA.size() - 1)
		var i := mini(int(u), SEA.size() - 2)
		n.draw_rect(Rect2(0, y, WIDE.x, 2), SEA[i].lerp(SEA[i + 1], roundf((u - i) * 4.0) / 4.0))
	# A broken path of warm light, widening towards the camera.
	for i in 96:
		var u := i / 96.0
		var half := 26 + floorf(u * 54) + _rng.randi_range(-6, 6)
		var y := HORIZON + i * 2
		n.draw_rect(Rect2(SUN.x - half, y, half * 2, 2), Color(SKY[5], 0.19 * (1.0 - u)))
		n.draw_rect(Rect2(SUN.x - half * 0.5, y, half, 2), Color(SKY[6], 0.16 * (1.0 - u)))
		if i % 3 == 0:
			n.draw_rect(Rect2(SUN.x + _rng.randf_range(-half, half), y, 12, 1), Color(SKY[6], 0.4 * (1.0 - u)))
	n.draw_rect(Rect2(0, HORIZON, WIDE.x, 1), Color(SKY[6], 0.65))
	for i in 260:  # flat waves, longer the nearer they are
		var v := _rng.randf()
		var y := floorf(HORIZON + 4 + v * v * 300.0)
		n.draw_rect(Rect2(floorf(_rng.randf() * WIDE.x), y, 6 + v * 40, 1 + int(v * 1.6)), Color(SEA[0], 0.32) if i % 2 else Color(SEA[5], 0.35))
	for peak in [Vector2(205, 204), Vector2(285, 217), Vector2(556, 210), Vector2(735, 199)]:
		_fill(n, [Vector2(peak.x - 98, HORIZON), peak + Vector2(-20, 6), peak, peak + Vector2(28, 14), Vector2(peak.x + 90, HORIZON)], Color("ca8197", 0.56))
	for m in [[120, 90, 24], [235, 60, 13], [640, 130, 30], [760, 70, 17], [930, 110, 38]]:  # islands far out
		var pts := [Vector2(m[0] - m[1], HORIZON + 1)]
		for i in 9:
			var u := (i + 1) / 10.0
			pts.append(Vector2(m[0] - m[1] + u * m[1] * 2, HORIZON - sin(u * PI) * m[2] * _rng.randf_range(0.65, 1.1)))
		pts.append(Vector2(m[0] + m[1], HORIZON + 1))
		_fill(n, pts, Color("b0749c"))
		for j in 7:
			var half: float = m[1] * (1.0 - j * 0.09)
			n.draw_rect(Rect2(m[0] - half + j % 3 * 4, HORIZON + 1 + j * 2, half * 2, 2), Color(HAZE[1], 0.32 - j * 0.04))


func _clouds(n: Node2D) -> void:
	_rng.seed = 8
	for i in 9:
		var at := Vector2(60 + i * 105 + _rng.randf_range(-20, 20), _rng.randf_range(35, 165))
		var wide := _rng.randf_range(34, 88)
		for layer in 3:
			var c: Color = [Color("7c4a90"), Color("c0688e"), Color("ffb48c")][layer]
			for j in 7:
				var u := (j - 3) / 3.0
				var r := (1.0 - u * u * 0.8) * wide * 0.2
				n.draw_rect(Rect2((at + Vector2(u * wide - r * 2, -r * 0.55 + layer * 3 + absf(u) * 4)).floor(), Vector2(r * 4, maxf(1.0, r * (0.95 - layer * 0.36))).floor()), c)


## A colossus that lost an arm, a hand still reaching out of the sea, broken arches.
func _ruins(n: Node2D) -> void:
	_rng.seed = 21
	var lit := Color("d08a94")
	for a in [[70, 74, 92], [168, 60, 66], [872, 80, 104], [958, 54, 60]]:
		_arch(n, Vector2(a[0], 318), a[1], a[2], lit)
	# the giant
	var o := Vector2(690, 330)
	_fill(n, [o + Vector2(-86, 10), o + Vector2(-78, -46), o + Vector2(-58, -84), o + Vector2(-20, -98), o + Vector2(26, -96), o + Vector2(56, -80), o + Vector2(70, -58), o + Vector2(62, -40), o + Vector2(74, 10)], HAZE[1])
	_fill(n, [o + Vector2(-86, 10), o + Vector2(-78, -46), o + Vector2(-58, -84), o + Vector2(-20, -98), o + Vector2(-34, -74), o + Vector2(-52, -40), o + Vector2(-56, 10)], lit)
	_fill(n, [o + Vector2(-14, -92), o + Vector2(-16, -112), o + Vector2(20, -112), o + Vector2(20, -92)], HAZE[2])
	_fill(n, [o + Vector2(-32, -128), o + Vector2(-28, -160), o + Vector2(-8, -176), o + Vector2(18, -174), o + Vector2(34, -156), o + Vector2(33, -128), o + Vector2(20, -106), o + Vector2(-12, -104)], HAZE[1])
	_fill(n, [o + Vector2(-32, -128), o + Vector2(-28, -160), o + Vector2(-8, -176), o + Vector2(2, -174), o + Vector2(-14, -156), o + Vector2(-18, -128), o + Vector2(-6, -106), o + Vector2(-12, -104)], lit)
	_fill(n, [o + Vector2(4, -176), o + Vector2(22, -174), o + Vector2(34, -156), o + Vector2(16, -160)], HAZE[2])  # the skull is split
	n.draw_rect(Rect2(o + Vector2(-20, -142), Vector2(15, 4)), HAZE[2])
	n.draw_rect(Rect2(o + Vector2(6, -142), Vector2(15, 4)), HAZE[2])
	n.draw_rect(Rect2(o + Vector2(-8, -120), Vector2(18, 3)), HAZE[2])
	n.draw_polyline(PackedVector2Array([o + Vector2(12, -174), o + Vector2(6, -152), o + Vector2(14, -136), o + Vector2(8, -112)]), HAZE[2], 2.0)
	_fill(n, [o + Vector2(56, -80), o + Vector2(74, -74), o + Vector2(80, -62), o + Vector2(70, -50), o + Vector2(62, -40)], HAZE[2])  # the stump
	for i in 7:
		n.draw_rect(Rect2(o + Vector2(-46 + i * 15, -58 + i % 3 * 17), Vector2(9, 2)), HAZE[2])
	# its hand
	var h := Vector2(300, 332)
	_fill(n, [h + Vector2(-17, 10), h + Vector2(-20, -50), h + Vector2(18, -50), h + Vector2(15, 10)], HAZE[1])
	_fill(n, [h + Vector2(-17, 10), h + Vector2(-20, -50), h + Vector2(-10, -50), h + Vector2(-9, 10)], lit)
	for f in [[-20, -92, 9], [-9, -106, 9], [2, -100, 9], [12, -82, 7]]:
		_fill(n, [h + Vector2(f[0], -46), h + Vector2(f[0] - 2, f[1] + 8), h + Vector2(f[0] + 1, f[1]), h + Vector2(f[0] + f[2] - 1, f[1]), h + Vector2(f[0] + f[2], -46)], HAZE[1])
		n.draw_rect(Rect2(h + Vector2(f[0] - 1, f[1] + 6), Vector2(3, -52 - f[1])), lit)
	_fill(n, [h + Vector2(16, -22), h + Vector2(31, -44), h + Vector2(37, -40), h + Vector2(32, -20), h + Vector2(16, -4)], HAZE[1])
	# Chipped stone at the waterline.
	for stack in [Vector2(252, 325), Vector2(345, 333), Vector2(584, 337), Vector2(784, 324)]:
		var tip: Vector2 = stack - Vector2(4, _rng.randi_range(14, 42))
		_fill(n, [stack + Vector2(-22, 0), tip, tip + Vector2(8, 3), stack + Vector2(20, 0)], HAZE[2])
		_fill(n, [stack + Vector2(-22, 0), tip, tip + Vector2(3, 1), stack + Vector2(-10, 0)], lit)
		_foam(n, stack, 27)
	for y in range(280, 352, 2):  # they stand in the sea, in haze
		n.draw_rect(Rect2(0, y, WIDE.x, 2), Color(SEA[2], 0.6 * sin((y - 280) / 72.0 * PI)))
	for i in 60:
		n.draw_rect(Rect2(floorf(_rng.randf() * WIDE.x), floorf(_rng.randf_range(326, 342)), _rng.randf_range(6, 30), 1), Color(SEA[0], 0.6))
	_foam(n, Vector2(300, 341), 42)
	_foam(n, Vector2(684, 340), 96)


func _foam(n: Node2D, at: Vector2, radius: float) -> void:
	for i in 3:
		var span := radius + i * 9
		n.draw_rect(Rect2(at.x - span, at.y + i * 4, span * 2, 3), Color(SEA[5], 0.25))
		for j in 9:
			var x := at.x + span * (j / 4.0 - 1.0)
			var y := at.y + i * 4 + sin(j * 2.1) * 1.5
			n.draw_rect(Rect2(floorf(x), floorf(y), _rng.randi_range(3, 16), 1), Color("ffdfc6", 0.48 - i * 0.12))


func _arch(n: Node2D, foot: Vector2, wide: float, tall: float, lit: Color) -> void:
	for s in [-1, 1]:
		var x: float = foot.x + s * wide / 2.0
		var top: float = foot.y - tall * (1.0 if s < 0 else _rng.randf_range(0.55, 0.95))
		n.draw_rect(Rect2(x - 8, top, 16, foot.y - top + 14), HAZE[1])
		n.draw_rect(Rect2(x - 8, top, 4, foot.y - top + 14), lit)
		n.draw_rect(Rect2(x - 11, top - 5, 22, 6), HAZE[0])
		for y in range(int(top) + 12, int(foot.y), 14):
			n.draw_rect(Rect2(x - 4, y, 12, 1), HAZE[2])
	_fill(n, [foot + Vector2(-wide / 2 - 11, -tall - 5), foot + Vector2(-wide / 2 - 11, -tall - 17), foot + Vector2(wide * 0.12, -tall - 17), foot + Vector2(wide * 0.02, -tall - 10), foot + Vector2(wide * 0.08, -tall - 5)], HAZE[0])


func _rocks(n: Node2D) -> void:
	_rng.seed = 34
	for layer in 2:
		var c: Color = [Color("453f7c"), Color("2c2a5a")][layer]
		var top: Color = [Color("6a5c98"), Color("4c4480")][layer]
		for i in 13:
			var foot := Vector2(i * 84 - 10 + _rng.randf_range(-22, 22), WIDE.y)
			var away := absf(foot.x - 500.0) / 500.0  # low in the middle, out of the fight
			var tall := (52.0 + 195.0 * away * away) * _rng.randf_range(0.7, 1.15) * (1.0 - layer * 0.3)
			var w := _rng.randf_range(40, 72)
			var peak := foot + Vector2(_rng.randf_range(-14, 14), -tall)
			_fill(n, [foot + Vector2(-w, 0), foot + Vector2(-w * 0.62, -tall * 0.55), peak + Vector2(-13, 0), peak + Vector2(11, 5), foot + Vector2(w * 0.7, -tall * 0.45), foot + Vector2(w, 0)], c)
			_fill(n, [foot + Vector2(-w, 0), foot + Vector2(-w * 0.62, -tall * 0.55), peak + Vector2(-13, 0), peak + Vector2(-3, 2), foot + Vector2(-w * 0.35, -tall * 0.4), foot + Vector2(-w * 0.55, 0)], top)
			var ridge := peak + Vector2(-13, 0)
			_fill(n, [ridge, peak + Vector2(11, 5), peak + Vector2(2, 10), ridge + Vector2(-4, 6)], top.lerp(SKY[4], 0.32))
			_fill(n, [peak + Vector2(11, 5), foot + Vector2(w * 0.7, -tall * 0.45), foot + Vector2(w * 0.38, -tall * 0.2)], c.darkened(0.16))
	for i in 40:
		var y := _rng.randf_range(0, 1)
		n.draw_rect(Rect2(floorf(_rng.randf() * WIDE.x), floorf(470 + y * 80), 12 + y * 50, 1), Color(SEA[1], 0.35))


## A slab of old stone: pale worn top, blocks below, moss and roots.
func _slab(n: Node2D, r: Rect2) -> void:
	n.draw_rect(r.grow(2), INK)
	n.draw_rect(r, Color("c89a78"))
	n.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color("fff0cc"))
	n.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), Color("8e6260"))
	n.draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 1)), Color("ffd197"))
	for i in int(r.size.x / 14):
		var chip := r.position + Vector2(_rng.randi_range(2, int(r.size.x) - 8), 5)
		n.draw_rect(Rect2(chip, Vector2(5, 1)), Color(INK, 0.25))
	var x := r.position.x + _rng.randf_range(20, 34)
	while x < r.end.x - 8:
		n.draw_rect(Rect2(floorf(x), r.position.y + 1, 2, r.size.y - 1), Color("6a4450"))
		n.draw_rect(Rect2(floorf(x) + 2, r.position.y + 3, 1, r.size.y - 5), Color("e6bc94"))
		x += _rng.randf_range(26, 46)


func _moss(n: Node2D, x: float, y: float, wide: float) -> void:
	for i in int(wide / 3.0):
		var down := _rng.randi_range(2, 7) * sin((i + 0.5) / (wide / 3.0) * PI)
		n.draw_rect(Rect2(floorf(x + i * 3), y, 3, 2 + floorf(down)), Color("3f7a68") if i % 3 else Color("58a07c"))
	n.draw_rect(Rect2(floorf(x), y, wide, 1), Color("8cd09a"))


func _root(n: Node2D, from: Vector2, long: float) -> void:
	var line := PackedVector2Array()
	var bend := _rng.randf_range(-5, 5)
	for i in 7:
		line.append((from + Vector2(sin(i * 1.1 + bend) * 3.0 + bend * i / 6.0, long * i / 6.0)).floor())
	n.draw_polyline(line, INK, 4.0)
	n.draw_polyline(line, Color("5c4a5e"), 2.0)
	if long > 26:
		for i in 3:
			n.draw_rect(Rect2(line[3 + i] - Vector2(3 if i % 2 else -1, 0), Vector2(3, 2)), Color("58a07c"))


func _island(n: Node2D) -> void:
	_rng.seed = 55
	var h: float = stage.half_width
	var deep: float = stage.thickness
	var mid := h + 20.0
	var top := 20.0
	for i in 26:
		_root(n, Vector2(mid + _rng.randf_range(-h + 130, h - 130), top + deep + 16), _rng.randf_range(12, 48))
	var edge := func(y: float) -> float: return h - 8 - clampf((y - 26.0) / deep, 0, 1) * 108
	var body := [Vector2(mid - h + 6, top + 10), Vector2(mid + h - 6, top + 10), Vector2(mid + h - 6, top + 28), Vector2(mid + h - 112, top + deep + 28), Vector2(mid - h + 112, top + deep + 28), Vector2(mid - h + 6, top + 28)]
	Shape.fill(n, PackedVector2Array(body), Color("3a2840"), 5.0, INK)
	var y := 12.0
	var row := 0
	while y < deep + 26:  # blocks, darker and colder further down
		var tall := 15.0
		var cut: float = edge.call(y + tall)
		var x: float = -cut + 2 + (row % 2) * -16
		while x < cut:
			var w := _rng.randf_range(26, 48)
			var a := maxf(x, -cut + 2)
			var b := minf(x + w, cut - 2)
			if b - a > 5:
				var c := Color("8c5a5c").lerp(Color("4a3658"), clampf(y / (deep + 20), 0, 1)).lightened(_rng.randf_range(0, 0.07))
				n.draw_rect(Rect2(floorf(mid + a), top + y, floorf(b - a - 2), tall - 2), c)
				n.draw_rect(Rect2(floorf(mid + a), top + y, floorf(b - a - 2), 2), c.lightened(0.2))
				n.draw_rect(Rect2(floorf(mid + a), top + y + tall - 4, floorf(b - a - 2), 2), c.darkened(0.25))
				var corner := Vector2(floorf(mid + a), top + y)
				n.draw_rect(Rect2(corner + Vector2(0, 2), Vector2(2, 8)), c.lightened(0.1))
				n.draw_rect(Rect2(corner + Vector2(floorf(b - a) - 4, 2), Vector2(2, 9)), c.darkened(0.18))
				if b - a > 20 and _rng.randf() < 0.3:
					n.draw_rect(Rect2(corner + Vector2(8, 4), Vector2(9, 2)), c.darkened(0.14))
					n.draw_rect(Rect2(corner + Vector2(11, 6), Vector2(5, 1)), c.lightened(0.12))
				if b - a > 14 and _rng.randf() < 0.18:
					var p := Vector2(mid + a + 6, top + y + 2).floor()
					n.draw_polyline(PackedVector2Array([p, p + Vector2(4, 4), p + Vector2(2, 7), p + Vector2(6, 10)]), Color("2c2036"), 1.0)
			x += w
		y += tall
		row += 1
	# The overhang shades the first course.
	n.draw_rect(Rect2(mid - h + 8, top + 12, 2 * h - 16, 7), Color(INK, 0.45))
	n.draw_rect(Rect2(mid - h + 8, top + 19, 2 * h - 16, 4), Color(INK, 0.22))
	_slab(n, Rect2(mid - h, top, h * 2, 12))
	for i in 15:
		_moss(n, mid + _rng.randf_range(-h + 10, h - 70), top + 9, _rng.randf_range(18, 60))
	for s in [-1, 1]:  # worn faces carved into the ends
		var at := Vector2(mid + s * (h - 60), top + 24)
		n.draw_rect(Rect2(at + Vector2(-11, 0), Vector2(22, 20)), Color("5c3c50"))
		n.draw_rect(Rect2(at + Vector2(-7, 5), Vector2(5, 4)), INK)
		n.draw_rect(Rect2(at + Vector2(2, 5), Vector2(5, 4)), INK)
		n.draw_rect(Rect2(at + Vector2(-5, 13), Vector2(10, 2)), INK)
	for i in stage.platforms.size():
		var c: Rect2 = _cells[i]
		var w: float = stage.platforms[i][2] * 2
		var at := c.position + Vector2(15, 14)
		n.draw_rect(Rect2(at + Vector2(7, 9), Vector2(w - 14, 5)), INK)
		n.draw_rect(Rect2(at + Vector2(9, 10), Vector2(w - 18, 2)), Color("825368"))
		for side in [-1, 1]:
			var brace := at + Vector2(w / 2 + side * (w / 2 - 36), 12)
			_fill(n, [brace + Vector2(-10, 0), brace + Vector2(10, 0), brace + Vector2(0, 11)], INK)
			_fill(n, [brace + Vector2(-6, 1), brace + Vector2(6, 1), brace + Vector2(0, 7)], Color("c58b6c"))
		for s in [14, w - 18]:  # the lanterns
			n.draw_line(at + Vector2(s + 2, 10), at + Vector2(s + 2, 20), INK, 2.0)
			n.draw_rect(Rect2(at + Vector2(s - 4, 19), Vector2(12, 15)), INK)
			n.draw_rect(Rect2(at + Vector2(s - 2, 21), Vector2(8, 11)), Color("ff9a3c"))
			n.draw_rect(Rect2(at + Vector2(s, 23), Vector2(4, 7)), Color("fff0b0"))
			n.draw_rect(Rect2(at + Vector2(s - 6, 18), Vector2(16, 2)), INK)
			n.draw_rect(Rect2(at + Vector2(s - 5, 32), Vector2(14, 2)), INK)
			n.draw_rect(Rect2(at + Vector2(s, 34), Vector2(4, 3)), Color("a2514b"))
		for j in 5:
			_root(n, at + Vector2(_rng.randf_range(30, w - 30), 10), _rng.randf_range(6, 16))
		_slab(n, Rect2(at, Vector2(w, 9)))
		_moss(n, at.x + _rng.randf_range(10, w * 0.5), at.y + 6, w * 0.3)
