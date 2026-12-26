# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-27
extends RefCounted
## Yunta's phantom: an eyeless head full of teeth, long clawed arms, ribs, and a dark tail for legs.

const Shape := preload("res://scripts/shape.gd")
const INK := Color("15131c")
const PALE := Color("ececf4")
const SHADE := Color("b0b1c6")
const TAIL := Color("2c2a38")
const GLOW := [Color("6f7cf0a0"), Color("c4ccff"), Color.WHITE]


static func draw(ci: CanvasItem, b: Dictionary, p: Vector2, clock: float) -> void:
	var up := minf(1.0, b.st / 20.0) if b.act == "rise" else 1.0
	var bob := sin(clock * 0.07) * 2.5
	var hit := Color("ffb0a8") if b.flash > 4 else PALE
	var at := func(x: float, y: float) -> Vector2: return p + Vector2(x * b.face, y + bob) * (0.4 + 0.6 * up)
	# how far a claw has come: back first, then through
	var reach := 0.0
	if b.act in ["claw", "strike"]:
		var u: float = b.st / float(b.row.windup)
		reach = -u if u < 0.7 else clampf((u - 0.7) * 5.0 - 0.7, -0.7, 1.0) if u < 1.6 else maxf(0.0, 1.0 - (u - 1.6) * 2.0)
	elif b.act == "rake":
		reach = -0.7 if b.st < b.sic.windup else 1.0 if b.st < b.sic.windup + b.sic.frames + 4 else 0.3
	elif b.act == "grasp":
		reach = -0.6 if b.st < b.row.hug.windup - 3 else 0.9
	elif b.act == "hug":
		reach = 0.55
	var gather := clampf(b.st / float(b.order.charge), 0.0, 1.0) if b.act == "charge" else 0.0

	# the tail winds down and curls away behind
	var tail := PackedVector2Array()
	for i in 19:
		var u := i / 18.0
		tail.append(at.call(-2.0 + sin(u * 5.2 + clock * 0.05) * (4.0 + u * 15.0) - u * 9.0, -46.0 + u * 46.0 - 14.0 * maxf(0.0, u - 0.75) * 4.0 * (u - 0.75)))
	for layer in [[INK, 4.0], [TAIL, 0.0]]:
		for i in 18:
			var w := lerpf(17.0, 3.0, i / 17.0)
			ci.draw_line(tail[i], tail[i + 1], layer[0], w + layer[1])
			ci.draw_circle(tail[i + 1], (w + layer[1]) * 0.5, layer[0])
	for i in range(2, 15, 3):
		ci.draw_line(tail[i] + Vector2(-3, 0), tail[i + 1] + Vector2(-1, 0), Color("56536c"), 1.6)

	_arm(ci, at, Vector2(-11, -80), reach * (1.0 if b.act in ["rake", "grasp", "hug"] else 0.5), gather, hit.lerp(SHADE, 0.7), clock + 40.0)
	# knotted loops of hair over the back
	for q in [[-15, -92, 8.0], [-19, -103, 7.0], [-9, -110, 9.0], [-4, -99, 9.0], [3, -115, 7.0], [-13, -84, 6.0]]:
		var m: Vector2 = at.call(q[0] + sin(clock * 0.05 + q[1]) * 1.0, q[1])
		ci.draw_arc(m, q[2], 0, TAU, 18, INK, 7.0)
		ci.draw_arc(m, q[2], 0, TAU, 18, SHADE, 4.0)
		ci.draw_arc(m, q[2] + 0.8, 3.4, 5.6, 8, hit, 1.8)
	# hunched trunk, thin at the waist, ribs showing
	_fill(ci, [at.call(-17, -84), at.call(-6, -92), at.call(12, -88), at.call(17, -78), at.call(12, -62), at.call(8, -44), at.call(1, -38), at.call(-9, -44), at.call(-10, -60)], hit)
	_fill(ci, [at.call(-16, -82), at.call(-9, -84), at.call(-3, -46), at.call(-8, -46), at.call(-9, -60)], SHADE, 0.0)
	for i in 4:
		ci.draw_polyline(PackedVector2Array([at.call(-7, -72 + i * 6), at.call(2, -69 + i * 6), at.call(11 - i, -73 + i * 6)]), Color("77788f"), 1.4)
	_fill(ci, [at.call(8, -46), at.call(4, -54), at.call(0, -47), at.call(-5, -55), at.call(-9, -45), at.call(0, -36)], TAIL, 0.0)
	_arm(ci, at, Vector2(5, -77), reach, gather, hit, clock)
	# the head hangs forward: a ridged dome with no eyes, then only mouth
	var face := func(x: float, y: float) -> Vector2: return at.call(x + 6.0, y + 2.0)
	var gape := (3.0 if b.act == "hug" and b.st > b.row.hug.at - 7 else 9.0) + maxf(absf(reach), gather) * 6.0 + sin(clock * 0.05) * 0.8
	_fill(ci, [face.call(3, -88), face.call(22, -90), face.call(24, -78 + gape), face.call(16, -70 + gape), face.call(7, -73 + gape)], Color("4a1420"))
	for i in 6:
		var x := 6.0 + i * 3.2
		_fill(ci, [face.call(x - 1.6, -89), face.call(x + 1.6, -89), face.call(x + 0.4, -80)], Color("f6f0dc"), 0.0)
		_fill(ci, [face.call(x - 1.4, -72.5 + gape), face.call(x + 1.4, -72.5 + gape), face.call(x + 0.4, -79 + gape)], Color("e2dac4"), 0.0)
	ci.draw_polyline(PackedVector2Array([face.call(3, -84), face.call(7, -71 + gape), face.call(16, -68 + gape), face.call(24, -77 + gape)]), INK, 5.5)
	ci.draw_polyline(PackedVector2Array([face.call(3, -84), face.call(7, -71 + gape), face.call(16, -68 + gape), face.call(24, -77 + gape)]), hit, 2.6)
	_fill(ci, [face.call(0, -86), face.call(-3, -98), face.call(2, -109), face.call(12, -114), face.call(22, -109), face.call(27, -98), face.call(25, -87), face.call(13, -84)], hit)
	for i in 4:
		var x := 3.0 + i * 6.2
		ci.draw_polyline(PackedVector2Array([face.call(lerpf(x, 12, 0.6), -112), face.call(x - 1.0, -99), face.call(x, -88)]), Color("8b8ca4"), 1.4)

	if gather > 0.0 and b.st <= b.order.charge:
		var orb: Vector2 = at.call(36, -58)
		for i in 3:
			ci.draw_circle(orb, (22.0 - i * 6.0) * gather + sin(clock * 0.8) * 1.2, GLOW[i])
		for i in 7:
			var u := fmod(clock * 0.05 + i / 7.0, 1.0)
			var out := Vector2.from_angle(i * 2.4) * (1.0 - u) * 52.0
			ci.draw_line(orb + out, orb + out * 0.8, Color(GLOW[1], u), 2.0)


## Shoulder, a sharp elbow, and four long fingers.
static func _arm(ci: CanvasItem, at: Callable, from: Vector2, reach: float, gather: float, c: Color, clock: float) -> void:
	var sway := sin(clock * 0.06) * 2.0
	var elbow := Vector2(from.x + 13.0, -62.0 + sway).lerp(Vector2(from.x + (22.0 if reach > 0.0 else -8.0), -94.0 if reach < 0.0 else -76.0), absf(reach)).lerp(Vector2(from.x + 12.0, -56.0), gather)
	var hand := Vector2(from.x + 16.0, -38.0 + sway).lerp(Vector2(from.x + 46.0, -58.0) if reach > 0.0 else Vector2(from.x - 2.0, -120.0), absf(reach)).lerp(Vector2(from.x + 22.0 + (13.0 - from.x) * 0.4, -44.0 if from.x > 0.0 else -72.0), gather)
	for layer in [[INK, 4.0], [c, 0.0]]:
		ci.draw_line(at.call(from.x, from.y), at.call(elbow.x, elbow.y), layer[0], 7.0 + layer[1])
		ci.draw_line(at.call(elbow.x, elbow.y), at.call(hand.x, hand.y), layer[0], 5.0 + layer[1])
		for q in [[from, 4.6], [elbow, 3.4], [hand, 3.4]]:
			ci.draw_circle(at.call(q[0].x, q[0].y), q[1] + layer[1] * 0.5, layer[0])
	var way := (hand - elbow).normalized()
	for i in 4:
		var out := way.rotated((i - 1.5) * 0.36)
		var knuckle := hand + out * 8.0
		var tip := knuckle + out.rotated(0.35) * 9.0
		_fill(ci, [at.call(hand.x - out.y * 1.8, hand.y + out.x * 1.8), at.call(knuckle.x - out.y * 1.6, knuckle.y + out.x * 1.6), at.call(tip.x, tip.y), at.call(knuckle.x + out.y * 1.6, knuckle.y - out.x * 1.6), at.call(hand.x + out.y * 1.8, hand.y - out.x * 1.8)], c, 1.4)


static func _fill(ci: CanvasItem, pts: Array, c: Color, line := 2.0) -> void:
	Shape.fill(ci, PackedVector2Array(pts), c, line, INK)
