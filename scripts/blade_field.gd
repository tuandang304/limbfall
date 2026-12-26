# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-27
extends "res://scripts/shrine.gd"
## The picture inside Yunta's space, drawn once in ink: broken stone crosses under a black sky,
## knotted cords, and swords in everything. The circle of the space fills it from edge to edge.

const SIDE := 512
const FLOOR := 298.0       ## where the stage lies, as in the shader
const LINE := Color("17161d")


func _init() -> void:
	super()
	size = Vector2i(SIDE, SIDE)


func _paint() -> void:
	_rng.seed = 23
	for y in range(0, SIDE, 2):
		_c.draw_rect(Rect2(0, y, SIDE, 2), Color("08070c").lerp(Color("c9c9d2"), smoothstep(40.0, 250.0, y)))
	_cord([Vector2(-10, 60), Vector2(60, 118), Vector2(150, 142), Vector2(256, 128), Vector2(350, 146), Vector2(450, 116), Vector2(522, 48)])
	_knot(Vector2(150, 140), 17)
	_knot(Vector2(352, 144), 20)
	_cord([Vector2(196, -8), Vector2(182, 60), Vector2(150, 118)])
	_cord([Vector2(420, -8), Vector2(404, 70), Vector2(356, 124)])
	for i in 7:  # far off, pale
		_cross(Vector2(26 + i * 77 + _rng.randf_range(-10, 10), 282), 70.0 + (i * 37) % 71, 13, _rng.randf_range(-0.2, 0.2), 0.5)
	_haze(0.28)
	for q in [[112, 158, -0.09], [206, 92, 0.2], [306, 116, -0.16], [402, 170, 0.08]]:
		_cross(Vector2(q[0], 316), q[1], 21, q[2], 0.16)
	_haze(0.22)
	for i in 34:  # rubble around and below the floor
		var y := lerpf(FLOOR + 14, SIDE + 10.0, i / 33.0)
		_block(Vector2(_rng.randf_range(0, SIDE), y), _rng.randf_range(54, 120), _rng.randf_range(20, 34), _rng.randf_range(-1.2, 1.2), 0.06)
	for i in 15:
		katana(_c, Vector2(_rng.randf_range(20, 492), _rng.randf_range(FLOOR + 40, SIDE + 10)), Vector2.UP.rotated(_rng.randf_range(-0.5, 0.5)), _rng.randf_range(52, 92))
	# a few far too large, close to the eye
	katana(_c, Vector2(66, 400), Vector2.UP.rotated(-0.03), 300)
	katana(_c, Vector2(452, 420), Vector2.UP.rotated(0.07), 290)
	katana(_c, Vector2(214, 548), Vector2.UP.rotated(-0.24), 210)
	katana(_c, Vector2(330, 552), Vector2.UP.rotated(0.13), 190)


## Air between the layers.
func _haze(much: float) -> void:
	for y in range(150, SIDE, 4):
		_c.draw_rect(Rect2(0, y, SIDE, 4), Color(0.82, 0.82, 0.86, much * smoothstep(150.0, 270.0, y)))


func _stone(pts: Array, c: Color, line := 1.6) -> void:
	Shape.fill(_c, PackedVector2Array(pts), c, line, LINE)


## A beam of stone, broken off at both ends, its side in shadow, with cracks and small swords.
func _block(mid: Vector2, long: float, wide: float, turn: float, pale: float) -> void:
	var along := Vector2.RIGHT.rotated(turn)
	var side := along.orthogonal() * wide * 0.5
	if side.y < 0.0:
		side = -side
	var depth := side * 0.55 + Vector2(wide * 0.16, 0)
	var ink := Color("3a3944").lerp(Color("c9c9d2"), pale)
	var face := Color("ececf1").lerp(Color("c9c9d2"), pale)
	var a := mid - along * long * 0.5
	var b := mid + along * long * 0.5
	_stone([a + side, b + side, b + side + depth, a + side + depth], ink)
	var pts := []
	for i in 5:
		pts.append(a.lerp(b, 0.0) + side * (i / 2.0 - 1.0) + along * _rng.randf_range(-3, 3))
	for i in 5:
		pts.append(b - side * (i / 2.0 - 1.0) + along * _rng.randf_range(-4, 4))
	_stone(pts, face)
	for i in int(long / 13.0):  # hatching along the shadow, cracks on the face
		var u := _rng.randf()
		_c.draw_line(a.lerp(b, u) + side, a.lerp(b, u) + side * _rng.randf_range(0.35, 0.8), ink, 1.0)
	for i in 2:
		var q := a.lerp(b, _rng.randf_range(0.15, 0.85)) - side * _rng.randf_range(-0.2, 0.9)
		_c.draw_polyline(PackedVector2Array([q, q + Vector2(4, 5), q + Vector2(2, 9), q + Vector2(7, 13)]), ink, 1.0)
	for i in int(long / 30.0):
		katana(_c, a.lerp(b, _rng.randf()) - side * 0.5, Vector2.UP.rotated(_rng.randf_range(-1.0, 1.0)), _rng.randf_range(14, 24), pale)


func _cross(foot: Vector2, tall: float, wide: float, lean: float, pale: float) -> void:
	var up := Vector2.UP.rotated(lean)
	_block(foot + up * tall * 0.5, tall, wide, up.angle(), pale)
	_block(foot + up * tall * 0.7, tall * 0.44, wide * 0.9, up.angle() + PI / 2.0, pale)


## Four strands side by side.
func _cord(through: Array) -> void:
	var curve := Curve2D.new()
	for i in through.size():
		var way: Vector2 = (through[mini(i + 1, through.size() - 1)] - through[maxi(i - 1, 0)]) * 0.2
		curve.add_point(through[i], -way, way)
	_strands(curve.tessellate(4, 3))


func _knot(mid: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 73:
		var u := i / 72.0 * TAU
		pts.append(mid + Vector2(sin(u) + 1.7 * sin(2.0 * u), cos(u) - 1.7 * cos(2.0 * u)) * r * 0.62)
	for i in range(0, 72, 6):  # piece by piece, so that it passes over itself
		_strands(pts.slice(i, i + 8))


func _strands(pts: PackedVector2Array) -> void:
	_c.draw_polyline(pts, LINE, 13.0)
	_c.draw_polyline(pts, Color("d9d8df"), 10.5)
	for k in [-2.6, 0.0, 2.6]:
		var line := PackedVector2Array()
		for i in pts.size():
			var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			line.append(pts[i] + way.orthogonal() * k)
		_c.draw_polyline(line, Color("55545f"), 1.0)


## A sword with its point in something. up: from the point to the pommel. pale: 0 near, 1 lost in the air.
static func katana(ci: CanvasItem, foot: Vector2, up: Vector2, long: float, pale := 0.0) -> void:
	var side := up.orthogonal() * long * 0.034
	var dark := Color("1b1a22").lerp(Color("c9c9d2"), pale)
	var line := clampf(long * 0.016, 0.8, 2.4)
	var guard := foot + up * long * 0.62
	var end := foot + up * long
	if long < 30.0:  # too small for more than strokes
		ci.draw_line(foot, guard, dark, 1.4)
		ci.draw_line(guard - side * 3.0, guard + side * 3.0, dark, 1.6)
		ci.draw_line(guard, end, dark, 2.4)
		return
	Shape.fill(ci, PackedVector2Array([foot - side, foot + side, guard + side, guard - side]), Color("e6e7ee"), line * 2.0, dark)
	Shape.fill(ci, PackedVector2Array([foot - side, foot - side * 0.1, guard - side * 0.1, guard - side]), Color("a4a6b6"))
	Shape.fill(ci, PackedVector2Array([guard - side * 1.15, guard + side * 1.15, end + side * 1.05, end - side * 1.05]), Color("2b2935"), line * 2.0, dark)
	ci.draw_circle(end, side.length() * 1.05, Color("2b2935"))
	for i in 7:  # the wrap leaves a row of diamonds
		var m := guard + up * long * (0.05 + i * 0.048)
		Shape.fill(ci, PackedVector2Array([m - side * 0.6, m + up * long * 0.018, m + side * 0.6, m - up * long * 0.018]), Color("c6c4cf"))
	var ring := PackedVector2Array()
	for i in 16:
		var u := i / 16.0 * TAU
		ring.append(guard + side * 3.1 * cos(u) + up * long * 0.03 * sin(u))
	Shape.fill(ci, ring, Color("4a4856"), line * 2.0, dark)
