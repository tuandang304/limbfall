# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Sylos's side of the picture: his two cut chains, and what they hold. Only draws.

const Shape := preload("res://scripts/shape.gd")
const INK := Color("20141c")
const IRON := Color("b8c4cc")
const SOUL := [Color("0f5a50"), Color("38e0b8"), Color("e8fff6")]


## Links from a to b. sag hangs the middle down, wave runs along it, lit = how much stolen light is in it.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, clock: float, sag := 0.0, wave := 0.0, lit := 0.0) -> void:
	var n := maxi(2, int(a.distance_to(b) / 9.0))
	var weight := minf(12.0, absf(b.x - a.x) * 0.055) * (1.0 - lit)
	var side := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in n + 1:
		var u := i / float(n)
		pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * (sag + weight)) + side * sin(u * 9.0 - clock * 0.7) * wave * sin(u * PI))
	ci.draw_polyline(pts, INK, 7.0)
	if lit > 0.0:
		ci.draw_polyline(pts, Color(SOUL[1], 0.35 * lit), 13.0)
	for i in n:
		var c := IRON.lerp(SOUL[1], lit * (0.4 + 0.6 * absf(sin(i * 0.8 - clock * 0.35))))
		var mid := (pts[i] + pts[i + 1]) / 2.0
		var half := (pts[i + 1] - pts[i]) * 0.62
		if i % 2 == 0:  # a link seen flat, then one seen from its edge
			ci.draw_line(mid - half, mid + half, c, 5.0)
			ci.draw_line(mid - half * 0.45, mid + half * 0.45, INK, 1.6)
		else:
			ci.draw_line(mid - half, mid + half, c.darkened(0.25), 2.6)


## A blow with a chain: from the hand through the box it covers. u 0..1 of the active frames.
static func lash(ci: CanvasItem, hand: Vector2, box: Rect2, dir: int, angle: float, u: float, clock: float) -> void:
	var tip := Vector2(box.end.x if dir > 0 else box.position.x, box.get_center().y)
	var from := Vector2(tip.x - dir * box.size.x * 0.5, box.position.y)
	if angle >= 70.0:
		tip = Vector2(box.get_center().x + dir * box.size.x * 0.25, box.position.y)
		from = Vector2(box.get_center().x + dir * box.size.x * 0.8, box.get_center().y)
	for i in 3:  # the path it took
		var k := clampf(u + 0.35 - i * 0.13, 0.0, 1.0)
		ci.draw_line(hand, from.lerp(tip, k), Color(SOUL[1], 0.16), 12.0 - i * 3)
	var end := from.lerp(tip, minf(1.0, u + 0.4))
	line(ci, hand, end, clock, 0.0, 9.0 * (1.0 - u), 0.35)


## A hook on a plain chain, thrown and drawn back. Nothing lights it.
static func hook(ci: CanvasItem, hand: Vector2, tip: Vector2, clock: float) -> void:
	line(ci, hand, tip, clock, 0.0, 3.0)
	var d := (tip - hand).normalized()
	var n := d.orthogonal()
	var on := func(x: float, y: float) -> Vector2: return tip + d * x + n * y
	for side in [-1.0, 1.0]:  # a long point and a barb on either side
		Shape.fill(ci, PackedVector2Array([on.call(-6, side * 2), on.call(-5, side * 12), on.call(11, side * 9), on.call(0, side * 6.4), on.call(0, side * 2)]), IRON.darkened(0.15), 3.0, INK)
	Shape.fill(ci, PackedVector2Array([on.call(-9, -4), on.call(4, -5.4), on.call(26, 0), on.call(4, 5.4), on.call(-9, 4)]), IRON, 3.0, INK)
	ci.draw_line(on.call(-4, 0), on.call(20, 0), Color("6f7884"), 1.8)


## The super he carries: one flame circling him, low and flickering in its last seconds.
static func held(ci: CanvasItem, p: Vector2, left: int, clock: float) -> void:
	if left < 150 and int(clock) / 6 % 2 == 0:
		return
	var on := clock * 0.05
	var q := p + Vector2(cos(on) * 32.0, -46.0 + sin(on) * 9.0)
	for k in 3:
		var r := 8.5 - k * 2.6
		Shape.circle(ci, q, r, SOUL[k])
		ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-r, 0), q + Vector2(r, 0), q + Vector2(sin(clock * 0.3) * 3.0, -r * 2.3)]), SOUL[k])


## Marks of the passive: small shining links above the head.
static func marks(ci: CanvasItem, p: Vector2, n: int, clock: float) -> void:
	for i in n:
		var angle := clock * 0.065 + i * TAU / n
		var orbit := Vector2(cos(angle) * 33, -39 + sin(angle) * 13)
		ci.draw_arc(p + orbit, 4, 0, TAU, 8, Color(SOUL[1], 0.72), 2)
		var q := p + Vector2((i - (n - 1) / 2.0) * 15.0, -88.0 + sin(clock * 0.1 + i) * 1.5)
		for k in 2:
			ci.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -7 + k * 2.5), q + Vector2(6 - k * 2.2, 0), q + Vector2(0, 7 - k * 2.5), q + Vector2(-6 + k * 2.2, 0)]), INK if k == 0 else SOUL[1])


## Both chains swung round him. u 0..1 of the active frames.
static func whirl(ci: CanvasItem, mid: Vector2, hand_l: Vector2, hand_r: Vector2, wide: float, u: float, clock: float) -> void:
	for i in 2:
		var on := u * TAU * 1.25 + i * PI
		var tail := PackedVector2Array()
		for k in 11:
			tail.append(mid + Vector2(cos(on - k * 0.16) * wide, sin(on - k * 0.16) * 25.0))
		ci.draw_polyline(tail, Color(SOUL[0], 0.45), 15.0)
		ci.draw_polyline(tail.slice(0, 7), Color(SOUL[1], 0.6), 7.0)
		line(ci, hand_l if i == 0 else hand_r, tail[0], clock, 0.0, 4.0, 0.7)


## Two chains across each other, whipped out from him; where they cross it gathers, then blows. u 0..1 of its time.
static func cross(ci: CanvasItem, p: Vector2, size: Vector2, dir: float, u: float, clock: float, hands: Array) -> void:
	var out := minf(1.0, u * 5.0)
	for s in [-1.0, 1.0]:
		var from := p + Vector2(-dir * size.x * 0.55, s * size.y * 0.55)
		var to := p + Vector2(dir * size.x * 0.55, -s * size.y * 0.55)
		if u < 0.45:  # still in his hands
			line(ci, hands[0 if s < 0.0 else 1], from, clock, 0.0, 3.0, 0.25)
		line(ci, from, from.lerp(to, out), clock, 0.0, 7.0 * (1.0 - out), 0.25 + 0.75 * u)
	if out < 1.0:
		return
	if u > 0.72:
		var blast := (u - 0.72) / 0.28
		for i in 8:
			var axis := Vector2.from_angle(i * PI / 4)
			ci.draw_line(p + axis * blast * 18, p + axis * blast * 45, Color(SOUL[2], 1.0 - blast * 0.75), 3)
		Shape.circle(ci, p, 10 * (1 - blast), Color.WHITE)
	ci.draw_arc(p, lerpf(46.0, 8.0, u), 0, TAU, 28, Color(SOUL[1], 0.8 * u), 3.0)
	for k in 2:  # a glint where they cross, not a ball
		var r := (7.0 + 14.0 * u) * (1.0 - k * 0.45)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.5), p + Vector2(r * 0.4, 0), p + Vector2(0, r * 1.5), p + Vector2(-r * 0.4, 0)]), Color(SOUL[1 + k], 0.85))


## Round the ankles of someone slowed.
static func shackle(ci: CanvasItem, p: Vector2, clock: float) -> void:
	line(ci, p + Vector2(-17, -7), p + Vector2(17, -7), clock, 5.0, 1.5, 0.6)
