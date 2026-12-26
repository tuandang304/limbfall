# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SubViewport
## The picture of the red shrine behind Saku's super, drawn once: a roofed gate with a mouth for a
## door, great ribs, heaps of skulls and cold lanterns. The shader adds fog, water and movement.

const Shape := preload("res://scripts/shape.gd")
const SIZE := Vector2i(640, 360)
const INK := Color("0c0408")
const WOOD := [Color("2a070c"), Color("56101a"), Color("8c1c24")]
const BONE := [Color("4c3438"), Color("8c6c64"), Color("cbb09a")]
const COLD := [Color("0c5a60"), Color("2cc0b4"), Color("d0fff0")]
const SHORE := 272.0

var _c := Node2D.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	size = SIZE
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_c)
	_c.draw.connect(_paint)


func _fill(pts: Array, c: Color, line := 1.5) -> void:
	var v := PackedVector2Array(pts)
	if Geometry2D.triangulate_polygon(v).is_empty():
		return
	_c.draw_colored_polygon(v, c)
	if line > 0.0:
		v.append(v[0])
		_c.draw_polyline(v, INK, line, true)


func _paint() -> void:
	_rng.seed = 11
	for y in range(0, 360, 4):
		var u := minf(1.0, y / SHORE)
		_c.draw_rect(Rect2(0, y, 640, 4), Color("050206").lerp(Color("4a0c12"), pow(u, 2.4)))
	for i in 9:
		_c.draw_circle(Vector2(320, 190), 250.0 - i * 24.0, Color(0.75, 0.08, 0.06, 0.045))
	for i in 3:
		_c.draw_arc(Vector2(320, 184), 116 + i * 10, PI, TAU, 80, Color(1, 0.23, 0.09, 0.31 - i * 0.08), 2)
	for s in [-1, 1]:  # ribs of something far too big
		for i in 4:
			var pts := PackedVector2Array()
			for n in 15:
				var a := lerpf(-0.15, 1.75, n / 14.0)
				pts.append(Vector2(320 + s * (150 + i * 46 + cos(a) * (58 + i * 7)), SHORE + 14 - sin(a) * (205 - i * 34)))
			_c.draw_polyline(pts, INK, 15.0 - i * 2, true)
			_c.draw_polyline(pts, BONE[0].lerp(WOOD[0], i * 0.2), 10.0 - i * 2, true)
			_c.draw_polyline(pts, BONE[1].lerp(WOOD[0], 0.25 + i * 0.2), 3.0, true)
	_gate()
	for s in [-1, 1]:
		_heap(Vector2(320 + s * 178, SHORE + 8), 96, 46)
		_heap(Vector2(320 + s * 292, SHORE + 12), 80, 74)
		_post(Vector2(320 + s * 118, SHORE + 6), 82)
		_post(Vector2(320 + s * 236, SHORE + 10), 112)


func _roof(y: float, half: float, tall: float) -> void:
	var top := half * 0.42
	var edge := []
	for i in 13:  # hangs in a curve, then flicks up at the tip
		var u := i / 12.0
		edge.append(Vector2(lerpf(top, half, u), y + tall * (1.0 - pow(1.0 - u, 1.9)) - 20.0 * pow(u, 7.0)))
	var pts := []
	for e in edge:
		pts.append(Vector2(320 + e.x, e.y))
	pts.append(Vector2(320 + half * 0.88, y + tall + 7))
	pts.append(Vector2(320 - half * 0.88, y + tall + 7))
	for i in range(12, -1, -1):
		pts.append(Vector2(320 - edge[i].x, edge[i].y))
	_fill(pts, WOOD[0], 3.0)
	for s in [-1, 1]:
		for i in 13:
			var foot: Vector2 = edge[i]
			var from := Vector2(320 + s * top * i / 12.0, y + 2)
			_c.draw_line(from, Vector2(320 + s * foot.x * 0.9, y + tall + 3), WOOD[1], 1.5, true)
		var rim := PackedVector2Array()
		for e in edge:
			rim.append(Vector2(320 + s * e.x, e.y))
		_c.draw_polyline(rim, WOOD[2], 3.0, true)
		_fill([Vector2(320 + s * half, edge[12].y), Vector2(320 + s * (half + 15), edge[12].y - 20), Vector2(320 + s * (half - 9), edge[12].y - 3)], BONE[1], 1.5)
	_c.draw_line(Vector2(320 - half * 0.88, y + tall + 7), Vector2(320 + half * 0.88, y + tall + 7), WOOD[2], 3.0, true)
	_c.draw_line(Vector2(320 - top, y), Vector2(320 + top, y), INK, 9.0)
	_c.draw_line(Vector2(320 - top, y - 1), Vector2(320 + top, y - 1), WOOD[2], 4.0)


func _gate() -> void:
	for i in 4:
		_fill([Vector2(320 - 122 - i * 11, SHORE - 14 + i * 7), Vector2(320 + 122 + i * 11, SHORE - 14 + i * 7), Vector2(320 + 122 + i * 11, SHORE - 6 + i * 7), Vector2(320 - 122 - i * 11, SHORE - 6 + i * 7)], WOOD[1 if i % 2 else 0])
	_c.draw_rect(Rect2(212, 150, 216, 110), WOOD[0].darkened(0.4))
	for i in 7:  # the glow inside
		_c.draw_circle(Vector2(320, 226), 66.0 - i * 9.0, Color(1.0, 0.16 + i * 0.05, 0.08, 0.13))
	for s in [-1, 1]:
		for x in [62, 103]:
			_c.draw_rect(Rect2(320 + s * x - 8, 146, 16, 114), INK)
			_c.draw_rect(Rect2(320 + s * x - 6, 146, 12, 114), WOOD[1])
			_c.draw_rect(Rect2(320 + s * x - 6, 146, 4, 114), WOOD[2])
			_c.draw_rect(Rect2(320 + s * x - 10, 250, 20, 9), INK)
	for i in 11:  # teeth, above and below
		var x := 320.0 + (i - 5) * 10.4
		var long := 26.0 - absf(i - 5) * 1.6 + (i % 2) * 7.0
		_fill([Vector2(x - 5, 150), Vector2(x + 5, 150), Vector2(x, 150 + long)], BONE[2])
		_fill([Vector2(x - 5, 259), Vector2(x + 5, 259), Vector2(x, 259 - long * 0.62)], BONE[1])
	_roof(104, 176, 44)
	_c.draw_rect(Rect2(262, 72, 116, 34), INK)
	_c.draw_rect(Rect2(265, 74, 110, 32), WOOD[1])
	for i in 6:
		_c.draw_rect(Rect2(270 + i * 18, 78, 9, 26), Color(0.9, 0.2, 0.1, 0.55))
	_roof(38, 122, 36)
	_skull(Vector2(320, 30), 21, true)
	for s in [-1, 1]:
		_lantern(Vector2(320 + s * 166, 146), 1.0)
		_lantern(Vector2(320 + s * 112, 76), 0.8)
		_lantern(Vector2(320 + s * 40, 158), 0.7)


func _skull(p: Vector2, r: float, horned := false) -> void:
	if horned:
		for s in [-1, 1]:
			_fill([p + Vector2(s * r * 0.7, -r * 0.5), p + Vector2(s * r * 1.7, -r * 0.7), p + Vector2(s * r * 2.1, -r * 1.9), p + Vector2(s * r * 1.35, -r * 1.15), p + Vector2(s * r * 0.4, -r * 0.95)], BONE[1])
	_c.draw_circle(p, r + 1.5, INK)
	_c.draw_rect(Rect2(p + Vector2(-r * 0.62 - 1.5, r * 0.3), Vector2(r * 1.24 + 3, r * 0.95 + 1.5)), INK)
	_c.draw_circle(p, r, BONE[1])
	_c.draw_circle(p + Vector2(-r * 0.15, -r * 0.2), r * 0.74, BONE[2])
	_c.draw_rect(Rect2(p + Vector2(-r * 0.62, r * 0.4), Vector2(r * 1.24, r * 0.8)), BONE[1])
	for s in [-1, 1]:
		_c.draw_circle(p + Vector2(s * r * 0.4, r * 0.08), r * 0.28, INK)
		if horned:
			_c.draw_circle(p + Vector2(s * r * 0.4, r * 0.1), r * 0.12, Color("ff3020"))
	_fill([p + Vector2(0, r * 0.32), p + Vector2(r * 0.13, r * 0.58), p + Vector2(-r * 0.13, r * 0.58)], INK, 0.0)
	for i in 4:
		_c.draw_line(p + Vector2((i - 1.5) * r * 0.27, r * 0.72), p + Vector2((i - 1.5) * r * 0.27, r * 1.18), INK, 1.0)


## Skulls piled into a hill, the far ones first and darker.
func _heap(foot: Vector2, half: float, tall: float) -> void:
	for row in range(4, -1, -1):
		var wide := half * (1.0 - row / 5.2)
		var n := int(wide / 6.5)
		for i in n:
			var x := lerpf(-wide, wide, (i + 0.5) / n) + _rng.randf_range(-3, 3)
			var p := foot + Vector2(x, -tall * row / 5.0 + _rng.randf_range(-3, 3))
			if _rng.randf() < 0.2:
				var d := Vector2.from_angle(_rng.randf() * TAU) * 15.0
				_c.draw_line(p - d, p + d, INK, 6.0)
				_c.draw_line(p - d, p + d, BONE[1], 3.0)
			else:
				_skull(p, _rng.randf_range(6.0, 9.5))


func _post(foot: Vector2, tall: float) -> void:
	_c.draw_line(foot, foot + Vector2(0, -tall), INK, 6.0)
	_c.draw_line(foot, foot + Vector2(0, -tall), WOOD[1], 3.0)
	_lantern(foot + Vector2(0, -tall), 1.1)


func _lantern(p: Vector2, k: float) -> void:
	for i in 5:
		_c.draw_circle(p + Vector2(0, 11 * k), (34.0 - i * 6.0) * k, Color(COLD[1], 0.06))
	_fill([p + Vector2(-6, 2) * k, p + Vector2(6, 2) * k, p + Vector2(8, 11) * k, p + Vector2(5, 21) * k, p + Vector2(-5, 21) * k, p + Vector2(-8, 11) * k], COLD[1], 2.0)
	_c.draw_circle(p + Vector2(0, 12) * k, 4.0 * k, COLD[2])
	_c.draw_rect(Rect2(p + Vector2(-6, -1) * k, Vector2(12, 3) * k), INK)
