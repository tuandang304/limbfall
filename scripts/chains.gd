# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Sylos's side of the picture: his two cut chains, and what they hold. Only draws.

const INK := Color("20141c")
const IRON := Color("b8c4cc")
const SOUL := [Color("0f5a50"), Color("38e0b8"), Color("e8fff6")]


## Links from a to b. sag hangs the middle down, wave runs along it, lit = how much stolen light is in it.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, clock: float, sag := 0.0, wave := 0.0, lit := 0.0) -> void:
	var n := maxi(2, int(a.distance_to(b) / 9.0))
	var side := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in n + 1:
		var u := i / float(n)
		pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * sag) + side * sin(u * 9.0 - clock * 0.7) * wave * sin(u * PI))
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


## The open cuff at the end of a chain, wide like a jaw, closing as shut goes to 1.
static func cuff(ci: CanvasItem, p: Vector2, way: Vector2, shut: float, lit: float) -> void:
	var on := way.angle()
	var gap := lerpf(1.0, 0.1, shut)
	for pass_no in 2:
		var c: Color = INK if pass_no == 0 else IRON.lerp(SOUL[1], lit)
		ci.draw_arc(p + way * 9.0, 11.0, on + gap, on + TAU - gap, 20, c, 9.0 if pass_no == 0 else 4.5)
	for s in [-1, 1]:
		ci.draw_circle(p + way * 9.0 + Vector2.from_angle(on + gap * s) * 11.0, 3.6, INK)
		ci.draw_circle(p + way * 9.0 + Vector2.from_angle(on + gap * s) * 11.0, 2.0, SOUL[2])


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
	cuff(ci, end, (end - hand).normalized(), u, 0.5)


## The moves he carries, one small flame each, circling him.
static func held(ci: CanvasItem, p: Vector2, n: int, clock: float) -> void:
	for i in n:
		var on := clock * 0.05 + i * PI
		var q := p + Vector2(cos(on) * 30.0, -44.0 + sin(on) * 9.0)
		for k in 3:
			var r := 6.5 - k * 2.0
			ci.draw_circle(q, r, SOUL[k])
			ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-r, 0), q + Vector2(r, 0), q + Vector2(sin(clock * 0.3 + i) * 3.0, -r * 2.3)]), SOUL[k])
