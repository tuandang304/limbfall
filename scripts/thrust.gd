# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Varro's side of the picture: jets, palm beams, rockets, the ray from the chest, the energy wall. Only draws.

const Shape := preload("res://scripts/shape.gd")
const Blades := preload("res://scripts/blades.gd")
const INK := Color("20141c")
const JET := [Color("2f8cff"), Color("8fe4ff"), Color("ffffff")]
const FIRE := [Color("ff6a28"), Color("ffc850"), Color("fff6d8")]


## Fire out of a nozzle, pointing along dir.
static func flame(ci: CanvasItem, p: Vector2, dir: Vector2, power: float, clock: float) -> void:
	var long := 34.0 * power * (1.0 + 0.22 * sin(clock * 1.7 + p.x) + 0.12 * sin(clock * 2.9))
	var n := dir.orthogonal()
	for i in 3:
		var w := (6.5 - i * 1.9) * (0.6 + 0.4 * power)
		var tip := p + dir * long * (1.0 - i * 0.26)
		Shape.fill(ci, PackedVector2Array([p - n * w * 0.6, p + dir * long * 0.25 - n * w, tip, p + dir * long * 0.25 + n * w, p + n * w * 0.6]), Color(JET[i], 0.6 + i * 0.2))
	ci.draw_circle(p, 3.4, JET[2])


## A flash off an open palm. u 0..1.
static func flash(ci: CanvasItem, p: Vector2, face: int, u: float) -> void:
	for i in 3:
		ci.draw_arc(p + Vector2(face * (8 + u * 30 + i * 9), 0), 14.0 + u * 22.0 + i * 5.0, -1.1 if face > 0 else PI - 1.1, 1.1 if face > 0 else PI + 1.1, 18, Color(JET[2 - i], (1.0 - u) * 0.9), 6.0 - i * 1.5)
	ci.draw_circle(p, 13.0 * (1.0 - u), JET[2])


## The short straight beam from a palm.
static func pulse(ci: CanvasItem, p: Vector2, size: Vector2, dir: float, clock: float) -> void:
	for i in 3:
		var h := size.y * (0.62 - i * 0.18) * (1.0 + 0.1 * sin(clock * 1.3))
		Shape.fill(ci, PackedVector2Array([p + Vector2(dir * size.x * (0.75 - i * 0.08), 0), p + Vector2(dir * size.x * 0.4, -h), p + Vector2(-dir * size.x * (1.7 - i * 0.35), 0), p + Vector2(dir * size.x * 0.4, h)]), JET[i])
	for i in 2:
		var x := fmod(clock * 5.0 + i * 24.0, 48.0)
		ci.draw_arc(p - Vector2(dir * (x - 8.0), 0), size.y * (0.5 + x * 0.012), -PI / 2, PI / 2 if dir > 0 else -PI * 1.5, 14, Color(JET[1], 0.8 - x / 60.0), 2.5)


static func rocket(ci: CanvasItem, p: Vector2, v: Vector2, clock: float) -> void:
	var d := v.normalized()
	var n := d.orthogonal()
	flame(ci, p - d * 8.0, -d, 0.7, clock)
	Shape.fill(ci, PackedVector2Array([p - d * 9 - n * 7, p - d * 3 - n * 3, p - d * 3 + n * 3, p - d * 9 + n * 7]), INK)
	Shape.fill(ci, PackedVector2Array([p - d * 9 - n * 5, p + d * 6 - n * 5, p + d * 13, p + d * 6 + n * 5, p - d * 9 + n * 5]), INK)
	Shape.fill(ci, PackedVector2Array([p - d * 7 - n * 3, p + d * 5 - n * 3, p + d * 5 + n * 3, p - d * 7 + n * 3]), Color("d8a040"))
	Shape.fill(ci, PackedVector2Array([p + d * 5 - n * 3, p + d * 11, p + d * 5 + n * 3]), Color("e84038"))


## Light drawn into the chest before the ray. u 0..1.
static func gather(ci: CanvasItem, p: Vector2, u: float, clock: float) -> void:
	for i in 16:
		var k := fmod(clock * 0.04 + i * 0.618, 1.0)
		var d := Vector2.from_angle(i * 2.4)
		ci.draw_line(p + d * 84.0 * (1.0 - k), p + d * (84.0 * (1.0 - k) + 16.0), Color(JET[1], sin(k * PI) * (0.3 + 0.7 * u)), 2.5)
	for i in 3:
		ci.draw_circle(p, (20.0 - i * 6.0) * u * (1.0 + 0.1 * sin(clock * 1.1 + i)), Color(JET[i], 0.45 + i * 0.27))
	ci.draw_arc(p, 32.0, -PI / 2, -PI / 2 + TAU * u, 36, INK, 6.0)
	ci.draw_arc(p, 32.0, -PI / 2, -PI / 2 + TAU * u, 36, JET[2] if u > 0.85 and int(clock) / 3 % 2 == 0 else JET[1], 3.0)


## The ray itself. age 0..1 of its life; half = half its height where it counts.
static func ray(ci: CanvasItem, p: Vector2, face: int, length: float, half: float, age: float, clock: float) -> void:
	var reach := length * smoothstep(0.0, 0.1, age)
	var h := half * (1.0 - smoothstep(0.86, 1.0, age)) * (1.0 + 0.06 * sin(clock * 1.9)) * smoothstep(0.0, 0.08, age + 0.03)
	var end := p + Vector2(face * reach, 0)
	for i in 4:
		var k: float = [1.0, 0.74, 0.48, 0.24][i]
		var c: Color = [Color(JET[0], 0.35), Color(JET[0], 0.9), JET[1], JET[2]][i]
		Shape.fill(ci, PackedVector2Array([p + Vector2(0, -5), p + Vector2(face * minf(34.0, reach * 0.4), -h * k), end - Vector2(0, h * k), end + Vector2(face * h * k * 0.8, 0), end + Vector2(0, h * k), p + Vector2(face * minf(34.0, reach * 0.4), h * k), p + Vector2(0, 5)]), c)
	for i in int(reach / 60.0) + 1:  # rings running along it
		var x := fmod(i * 60.0 + clock * 16.0, maxf(reach, 1.0))
		var ring := PackedVector2Array()
		for q in 13:
			ring.append(p + Vector2(face * x, 0) + Vector2(cos(q * TAU / 12.0) * 7.0, sin(q * TAU / 12.0) * h * 1.12))
		ci.draw_polyline(ring, Color(JET[2], 0.5), 2.0)
	for i in 12:  # arcs off the edge
		var x := fmod(i * 97.0 + clock * 23.0, maxf(reach, 1.0))
		var side := 1.0 if i % 2 else -1.0
		ci.draw_line(p + Vector2(face * x, side * h * 0.8), p + Vector2(face * (x + 26.0), side * h * (1.1 + 0.3 * absf(sin(clock + i)))), Color(JET[1], 0.8), 2.0)
	ci.draw_circle(p, minf(20.0, h * 0.5), Color(JET[1], 0.6))
	ci.draw_circle(p, minf(12.0, h * 0.3), JET[2])


## Cracks and a low wave running out over the floor. u 0..1, way -1 or 1.
static func shock(ci: CanvasItem, foot: Vector2, way: int, wide: float, u: float) -> void:
	for i in 3:
		var x := wide * sqrt(u) * (1.0 - i * 0.2)
		var h := (40.0 - i * 10.0) * (1.0 - u * 0.5)
		Shape.fill(ci, PackedVector2Array([foot + Vector2(way * maxf(0.0, x - 44.0), 2), foot + Vector2(way * (x - 6.0), -h), foot + Vector2(way * (x + 14.0), -h * 0.45), foot + Vector2(way * (x + 5.0), 2)]), Color(JET[i], 0.9 - u * 0.4))


## A wall of light in front of the open hand.
static func barrier(ci: CanvasItem, left: float, kick: float, fresh: bool, clock: float) -> void:
	var mid := Vector2(28.0 - kick * 8.0, -40)
	var c: Color = JET[2] if fresh else JET[1].lerp(FIRE[0], 1.0 - left)
	for i in 3:
		var rim := PackedVector2Array()
		for q in 7:
			rim.append(mid + Vector2(cos(q * TAU / 6.0 + PI / 6.0) * 0.42, sin(q * TAU / 6.0 + PI / 6.0)) * (42.0 - i * 13.0) * (1.0 + kick * 0.12))
		if i == 0:
			ci.draw_colored_polygon(rim.slice(0, 6), Color(JET[0], 0.22 + kick * 0.4))
			ci.draw_polyline(rim, INK, 6.0)
		ci.draw_polyline(rim, Color(c, 0.95 - i * 0.25), 3.0 - i * 0.7)
	var y := -34.0 + fmod(clock * 1.6, 68.0)
	ci.draw_line(mid + Vector2(-9, y), mid + Vector2(9, y), Color(JET[2], 0.6), 2.0)


## The core starting again: rings closing round the chest. u 0..1 while it starts, 1 while it heals.
static func reboot(ci: CanvasItem, p: Vector2, u: float, clock: float) -> void:
	for i in 3:
		var k := fmod(clock * 0.02 + i / 3.0, 1.0)
		ci.draw_arc(p, 46.0 * (1.0 - k) + 6.0, 0, TAU, 30, Color(JET[1], sin(k * PI) * 0.8 * u), 2.5)
	for i in 4:
		var a := clock * 0.05 + i * TAU / 4.0
		ci.draw_arc(p, 36.0, a, a + 0.9 * u, 10, INK, 6.0)
		ci.draw_arc(p, 36.0, a, a + 0.9 * u, 10, Color("7af0a0"), 3.0)
