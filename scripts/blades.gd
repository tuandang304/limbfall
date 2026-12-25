# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Saku's side of the picture: cuts in the air, the cone of fire, the hound and the guard. Only draws.

const Shape := preload("res://scripts/shape.gd")
const INK := Color("20141c")
const FIRE := [Color("8a1220"), Color("e8401c"), Color("ff9a28"), Color("fff0b0")]
const FUR := Color("3a2434")
const BONE := Color("eadfc8")


static func _fill(ci: CanvasItem, pts: Array, c: Color, line := 2.0) -> void:
	Shape.fill(ci, PackedVector2Array(pts), c, line * 2.0)


## One stroke: thick in the middle, nothing at the ends.
static func stroke(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color, bow := 0.0) -> void:
	var n := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for side in 2:
		for i in 11:
			var u := (i if side == 0 else 10 - i) / 10.0
			var thick := sin(u * PI) * w * (0.5 if side == 0 else -0.5)
			pts.append(a.lerp(b, u) + n * (sin(u * PI) * bow + thick))
	Shape.fill(ci, pts, c)


## The air itself, cut: a tall thin crescent with the marks it leaves behind.
static func cut(ci: CanvasItem, p: Vector2, v: Vector2, tilt: float, clock: float) -> void:
	var dir := v.normalized()
	var up := dir.orthogonal().rotated(tilt)
	for i in 4:
		var q := p - v * (i + 1) * 0.9
		stroke(ci, q - up * (36 - i * 5), q + up * (36 - i * 5), 3.0, Color(1, 1, 1, 0.32 - i * 0.07), -14.0)
	stroke(ci, p - up * 44, p + up * 44, 15.0, INK, -18.0)
	stroke(ci, p - up * 41, p + up * 41, 10.0, Color("ff4a5a"), -18.0)
	stroke(ci, p - up * 38, p + up * 38, 5.5, Color.WHITE, -18.0)
	for i in 4:
		var y := (i - 1.5) * 19.0
		ci.draw_line(p + up * y - dir * 20, p + up * y - dir * (52 + 26 * absf(sin(clock + i * 2.0))), Color(1, 1, 1, 0.5), 1.5)


## A line flying through the shrine. u 0..1: it shoots along itself and is gone.
static func flying(ci: CanvasItem, p: Vector2, way: Vector2, u: float, c: Color) -> void:
	var head := p + way * (smoothstep(0.0, 0.55, u) * 2.0 - 1.0)
	var tail := p + way * (smoothstep(0.25, 1.0, u) * 2.0 - 1.0)
	stroke(ci, tail, head, 9.0, Color(INK, 0.9))
	stroke(ci, tail, head, 4.5, c)


## Fire gathered between the hands. u 0..1.
static func charge(ci: CanvasItem, p: Vector2, u: float, clock: float) -> void:
	for i in 14:
		var k := fmod(clock * 0.035 + i * 0.618, 1.0)
		var d := Vector2.from_angle(i * 2.4 + k * 2.0)
		ci.draw_line(p + d * 78.0 * (1.0 - k), p + d * (78.0 * (1.0 - k) + 12.0), Color(FIRE[2], sin(k * PI) * u), 2.5)
	for i in 4:
		var r := (26.0 - i * 6.0) * (0.25 + 0.75 * u) * (1.0 + 0.14 * sin(clock * 0.9 + i))
		tongue(ci, p + Vector2(0, r * 0.6), Vector2(sin(clock * 0.4 + i) * 4.0, -r * 2.0), r, FIRE[i])
	ci.draw_arc(p, 42.0, -PI / 2, -PI / 2 + TAU * u, 40, INK, 7.0)
	ci.draw_arc(p, 42.0, -PI / 2, -PI / 2 + TAU * u, 40, FIRE[3] if u > 0.85 and int(clock) / 3 % 2 == 0 else FIRE[2], 3.5)


static func tongue(ci: CanvasItem, foot: Vector2, to: Vector2, r: float, c: Color) -> void:
	var n := to.orthogonal().normalized() * r
	ci.draw_circle(foot, r, c)
	if to.length() > 1.0:
		ci.draw_colored_polygon(PackedVector2Array([foot - n, foot + n, foot + to]), c)


## The cone: tongues rolling outward, wider and darker the further they get. age 0..1 of its life.
static func cone(ci: CanvasItem, p: Vector2, face: int, length: float, spread: float, age: float, clock: float) -> void:
	var reach := length * smoothstep(0.0, 0.18, age)
	var left := 1.0 - smoothstep(0.88, 1.0, age)
	for layer in 4:
		var wide := 1.12 - layer * 0.26
		var far := reach * (1.0 - layer * 0.13)
		for i in 34:
			var k := fmod(i * 0.5698 + clock * (0.035 + layer * 0.006), 1.0)
			var x := far * k
			var lane := (fmod(i * 0.7549 + layer * 0.31, 1.0) * 2.0 - 1.0) * wide * 0.85
			var q := p + Vector2(face * x, lane * (5.0 + x * spread) + sin(clock * 0.3 + i) * 4.0)
			var r := (8.0 + x * spread * 0.36) * wide * (1.0 - k * k * 0.55)
			tongue(ci, q, Vector2(face * r * 2.1, lane * r * 0.9), r, Color(FIRE[layer], left * (0.55 if layer == 0 else 0.62)))
	for i in 18:
		var k := fmod(i * 0.381 + clock * 0.03, 1.0)
		var q := p + Vector2(face * reach * (0.2 + k), sin(i * 3.1) * reach * spread * k - k * k * 60.0)
		ci.draw_rect(Rect2(q, Vector2(5, 5) * (1.0 - k)), Color(FIRE[3 - i % 2], left))
	stroke(ci, p, p + Vector2(face * reach * 0.5, 0), 26.0, Color(FIRE[3], 0.8 * left))


static func beast(ci: CanvasItem, b: Dictionary, p: Vector2, tint: Color, clock: float) -> void:
	var up := minf(1.0, b.st / 24.0) if b.act == "rise" else 1.0
	var left: float = b.row.life - b.age
	if left < 90 and int(clock) / 4 % 2 == 0:
		return
	var lit := Color.WHITE if b.flash > 4 else FUR
	if b.act == "rise":  # out of a pool of shadow
		for i in 3:
			ci.draw_circle(p + Vector2((i - 1) * 17, -2), 15.0 * (1.0 - absf(up - 0.5)), Color(INK, 0.7))
	if b.kind == "hound":
		_hound(ci, b, p, lit, tint, up, clock)
	else:
		_guard(ci, b, p, lit, tint, up, clock)


## Lean, low, all jaw. A skull for a face.
static func _hound(ci: CanvasItem, b: Dictionary, p: Vector2, fur: Color, tint: Color, up: float, clock: float) -> void:
	var f: int = b.face
	var at := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y * up)
	var run: float = clock * 0.55 if b.act == "run" and absf(b.vel.x) > 0.8 else 0.0
	var low := 7.0 if b.act == "crouch" else 0.0
	var fly: bool = b.act == "leap"
	for i in 4:  # legs
		var x := [-19.0, -12.0, 13.0, 20.0][i] as float
		var s := sin(run + i * 1.9) * 11.0 if run != 0.0 else 0.0
		if fly:
			s = -14.0 if i < 2 else 14.0
		var knee: Vector2 = at.call(x + s * 0.4 - 3.0, -12.0)
		var foot: Vector2 = at.call(x + s, -1.0 - (maxf(0.0, cos(run + i * 1.9)) * 6.0 if run != 0.0 else 0.0) - (6.0 if fly else 0.0))
		for w in [[7.0, INK], [3.6, fur.darkened(0.25 if i % 2 else 0.0)]]:
			ci.draw_line(at.call(x, -20.0 + low), knee, w[1], w[0])
			ci.draw_line(knee, foot, w[1], w[0])
	var tail := PackedVector2Array()
	for i in 6:
		tail.append(at.call(-24.0 - i * 5.0, -25.0 + low - i * 3.0 + sin(clock * 0.3 + i * 0.7) * i))
	ci.draw_polyline(tail, INK, 7.0)
	ci.draw_polyline(tail, tint, 3.0)
	_fill(ci, [at.call(-26, -24 + low), at.call(-14, -31 + low), at.call(4, -30 + low), at.call(20, -36 + low), at.call(24, -22 + low), at.call(8, -14 + low), at.call(-12, -17 + low), at.call(-24, -15 + low)], fur)
	for i in 5:  # a mane of flame
		_fill(ci, [at.call(-10 + i * 7, -29 + low), at.call(-16 + i * 7 + sin(clock * 0.4 + i) * 2.0, -41 + low), at.call(-3 + i * 7, -30 + low)], tint, 1.0)
	var gape := 9.0 if fly else 5.0 if b.act == "crouch" else 2.5
	_fill(ci, [at.call(20, -30 + low), at.call(38, -26 + low + gape * 0.5), at.call(37, -22 + low + gape), at.call(22, -21 + low + gape * 0.6)], BONE.darkened(0.15), 1.5)
	_fill(ci, [at.call(17, -36 + low), at.call(23, -43 + low), at.call(27, -38 + low), at.call(42, -32 + low), at.call(41, -28 + low), at.call(21, -26 + low)], BONE, 1.5)
	for i in 4:
		_fill(ci, [at.call(27 + i * 3.6, -28.5 + low), at.call(30 + i * 3.6, -28.5 + low), at.call(28.6 + i * 3.6, -24 + low)], Color.WHITE, 0.0)
	ci.draw_circle(at.call(27, -34 + low), 3.0, INK)
	ci.draw_circle(at.call(27.6, -34 + low), 1.7, Color("ff4040"))


## Broad, slow, behind a door of bone.
static func _guard(ci: CanvasItem, b: Dictionary, p: Vector2, fur: Color, tint: Color, up: float, clock: float) -> void:
	var f: int = b.face
	var at := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y * up)
	var step := sin(clock * 0.35) * 5.0 if absf(b.vel.x) > 0.6 else 0.0
	var br := sin(clock * 0.08) * 1.5
	for s in [-1, 1]:
		_fill(ci, [at.call(s * 10 - 7 + step * s, 0), at.call(s * 10 + 8 + step * s, 0), at.call(s * 9 + 6, -20), at.call(s * 9 - 7, -20)], fur.darkened(0.3))
	_fill(ci, [at.call(-20, -14), at.call(-25, -34), at.call(-16, -52 - br), at.call(6, -56 - br), at.call(18, -44), at.call(16, -14)], fur)
	for i in 4:
		_fill(ci, [at.call(-23 + i * 6, -40 - i * 4), at.call(-31 + i * 6, -52 - i * 4), at.call(-17 + i * 6, -47 - i * 3)], tint, 1.0)
	_fill(ci, [at.call(-2, -58 - br), at.call(-8, -70 - br), at.call(4, -63 - br)], BONE, 1.5)
	_fill(ci, [at.call(10, -58 - br), at.call(18, -70 - br), at.call(17, -55 - br)], BONE, 1.5)
	_fill(ci, [at.call(-3, -60 - br), at.call(17, -59 - br), at.call(20, -48 - br), at.call(8, -43 - br), at.call(-3, -47 - br)], BONE, 1.5)
	for x in [5, 14]:
		ci.draw_circle(at.call(x, -53 - br), 3.0, INK)
		ci.draw_circle(at.call(x + 0.5, -53 - br), 1.6, Color("ff4040"))
	var worn: float = clampf(b.hp / b.row.guard_hp, 0.0, 1.0)
	var push := 5.0 if b.flash > 0 else 0.0
	_fill(ci, [at.call(16 - push, -48), at.call(27 - push, -44), at.call(29 - push, -8), at.call(22 - push, -2), at.call(15 - push, -8)], BONE.lerp(Color("a86a58"), 1.0 - worn))
	for i in 3:
		ci.draw_line(at.call(17 - push, -38 + i * 12), at.call(28 - push, -36 + i * 12), INK, 1.5)
	ci.draw_circle(at.call(22.5 - push, -25), 4.0, tint)
	if worn < 0.55:
		ci.draw_polyline(PackedVector2Array([at.call(19 - push, -46), at.call(24 - push, -33), at.call(19 - push, -24), at.call(25 - push, -9)]), INK, 2.0)
