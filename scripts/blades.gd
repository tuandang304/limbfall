# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Sukana's side of the picture: cuts in the air, the cone of fire, Arito and Maho. Only draws.

const Shape := preload("res://scripts/shape.gd")
const INK := Color("20141c")
const FIRE := [Color("8a1220"), Color("e8401c"), Color("ff9a28"), Color("fff0b0")]
const EDGE := Color("33415e")
const FUR := Color("d8683c")
const GOLD := Color("b88a3a")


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
	for i in 6:
		var t := fposmod(clock * 0.09 + i * 0.618, 1.0)
		var spark := p + up * (i - 2.5) * 14 - dir * t * 66
		ci.draw_line(spark, spark - dir * 10, Color(1, 1, 1, 0.7 * (1.0 - t)), 1.5)
	for i in 4:
		var q := p - v * (i + 1) * 0.9
		stroke(ci, q - up * (36 - i * 5), q + up * (36 - i * 5), 3.0, Color(1, 1, 1, 0.3 - i * 0.07), -14.0)
	stroke(ci, p - up * 45, p + up * 45, 17.0, Color(EDGE, 0.34), -18.0)  # the air bent round it, seen through
	stroke(ci, p - up * 42, p + up * 42, 11.0, Color(0.9, 0.95, 1.0, 0.36), -18.0)
	stroke(ci, p - up * 39, p + up * 39, 4.0, Color(1, 1, 1, 0.95), -19.5)
	for i in 4:
		var y := (i - 1.5) * 19.0
		ci.draw_line(p + up * y - dir * 20, p + up * y - dir * (52 + 26 * absf(sin(clock + i * 2.0))), Color(1, 1, 1, 0.4), 1.5)


## A line flying through the shrine. u 0..1: it shoots along itself and is gone.
static func flying(ci: CanvasItem, p: Vector2, way: Vector2, u: float, c: Color) -> void:
	var head := p + way * (smoothstep(0.0, 0.55, u) * 2.0 - 1.0)
	var tail := p + way * (smoothstep(0.25, 1.0, u) * 2.0 - 1.0)
	stroke(ci, tail, head, 10.0, Color(EDGE, 0.4))
	stroke(ci, tail, head, 4.5, c)


## A bow of fire: it flares up in the front hand, the other hand draws the string and an arrow takes shape on it. u 0..1.
static func bow(ci: CanvasItem, p: Vector2, hand: Vector2, face: int, u: float, clock: float) -> void:
	var lit := smoothstep(0.08, 0.3, u)
	if lit <= 0.0:
		return
	var drawn := clampf((p.x - hand.x) * face / 40.0, 0.0, 1.0)
	var tall := 46.0 * lit - drawn * 7.0
	var limb := func(k: float) -> Vector2:  # -1 the lower tip, 1 the upper; the tips bend back as it is drawn
		return p + Vector2(face * (7.0 * (1.0 - k * k) - k * k * (9.0 + drawn * 15.0) + 5.0 * sin(absf(k) * PI)), -k * tall)
	var wood := PackedVector2Array()
	for i in 17:
		wood.append(limb.call(i / 8.0 - 1.0))
	for i in 13:  # flames standing off its back
		var k := i / 6.0 - 1.0
		var wave := 0.6 + 0.4 * sin(clock * 0.8 + i * 2.1)
		tongue(ci, limb.call(k), Vector2(face * 7.0, -12.0) * wave, 4.4 - absf(k) * 2.0, Color(FIRE[1], 0.75))
	for q in [[9.0, INK], [6.0, FIRE[1]], [3.4, FIRE[2]], [1.4, FIRE[3]]]:
		ci.draw_polyline(wood, q[1], q[0])
	var nock := hand if drawn > 0.05 else p - Vector2(face * 6.0, 0)
	ci.draw_polyline(PackedVector2Array([wood[0], nock, wood[16]]), Color(FIRE[3], 0.9 * lit), 1.6)
	var ready := smoothstep(0.25, 0.85, u)
	if ready > 0.0:
		arrow(ci, p + Vector2(face * 20.0, 0), nock, 0.5 + 0.5 * ready, clock)
		for i in 12:  # everything around is drawn into the head of it
			var k := fmod(clock * 0.035 + i * 0.618, 1.0)
			var d := Vector2.from_angle(i * 2.4 + k * 2.0)
			var head := p + Vector2(face * 24.0, 0)
			ci.draw_line(head + d * 64.0 * (1.0 - k), head + d * (64.0 * (1.0 - k) + 9.0), Color(FIRE[2], sin(k * PI) * ready), 2.2)
	if u > 0.85:  # full draw
		ci.draw_arc(p + Vector2(face * 24.0, 0), 16.0 + 5.0 * sin(clock * 0.9), 0, TAU, 20, Color(FIRE[3], 0.8), 2.0)


## An arrow of fire from its nock to its head.
static func arrow(ci: CanvasItem, head: Vector2, tail: Vector2, big: float, clock: float) -> void:
	var way := (head - tail).normalized()
	var n := way.orthogonal()
	ci.draw_line(tail, head, INK, 7.0 * big)
	ci.draw_line(tail, head, FIRE[1], 4.6 * big)
	ci.draw_line(tail, head, FIRE[3], 2.0 * big)
	for i in 4:
		var r := (13.0 - i * 3.0) * big * (1.0 + 0.14 * sin(clock * 0.9 + i))
		_fill(ci, [head + way * r * 1.9, head + n * r * 0.8, head - way * r * (1.7 + 0.4 * sin(clock * 0.6 + i)), head - n * r * 0.8], FIRE[i], 0.0)
	for s in [-1.0, 1.0]:  # feathers of flame
		for i in 2:
			var q := tail + way * (4.0 + i * 6.0)
			ci.draw_line(q, q - way * 9.0 + n * s * 6.0, FIRE[2 - i], 2.4 * big)


static func tongue(ci: CanvasItem, foot: Vector2, to: Vector2, r: float, c: Color) -> void:
	var n := to.orthogonal().normalized() * r
	ci.draw_circle(foot, r, c)
	if to.length() > 1.0:
		ci.draw_colored_polygon(PackedVector2Array([foot - n, foot + n, foot + to]), c)


## The arrow goes and the cone opens behind it: tongues rolling outward, wider and darker the further they get. age 0..1 of its life.
static func cone(ci: CanvasItem, p: Vector2, face: int, length: float, spread: float, age: float, clock: float) -> void:
	var reach := length * smoothstep(0.0, 0.18, age)
	var left := 1.0 - smoothstep(0.88, 1.0, age)
	for i in 9:
		var smoke := fposmod(clock * 0.024 + i * 0.618, 1.0)
		var point := p + Vector2(face * reach * (0.56 + i * 0.05), -reach * spread * 0.7 - smoke * 38)
		ci.draw_circle(point, 6 + smoke * 11, Color(INK, (1 - smoke) * left * 0.28))
		ci.draw_circle(point + Vector2(5, 3), 2, Color(1, 0.65, 0.18, left * (1 - smoke)))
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
	if age < 0.3:  # the arrow leads, the fire opens behind it
		var on := p + Vector2(face * (length + 60.0) * minf(1.0, age / 0.24), 0)
		var fade := 1.0 - smoothstep(0.22, 0.3, age)
		stroke(ci, p, on, 20.0 * fade, Color(FIRE[2], 0.8 * fade))
		if fade > 0.3:
			arrow(ci, on, on - Vector2(face * 52.0, 0), 1.7, clock)
		for i in 2:
			ci.draw_arc(p + Vector2(face * (20 + i * 26), 0), 12.0 + age * 190.0 - i * 6.0, -1.2 if face > 0 else PI - 1.2, 1.2 if face > 0 else PI + 1.2, 18, Color(FIRE[3], 0.8 * fade), 4.0 - i)


static func beast(ci: CanvasItem, b: Dictionary, p: Vector2, tint: Color, clock: float) -> void:
	var up := minf(1.0, b.st / 24.0) if b.act == "rise" else 1.0
	if b.act == "rise":  # out of a pool of shadow
		for i in 3:
			ci.draw_circle(p + Vector2((i - 1) * 17, -2), 15.0 * (1.0 - absf(up - 0.5)), Color(INK, 0.7))
	if b.kind == "arito":
		_arito(ci, b, p, up, clock)
	else:
		_maho(ci, b, p, tint, up, clock)


## A jointed limb with an outline.
static func _limb(ci: CanvasItem, pts: Array, w: float, c: Color) -> void:
	var line := PackedVector2Array(pts)
	for pass_no in 2:
		var wide: float = w + 4.0 if pass_no == 0 else w
		var col: Color = INK if pass_no == 0 else c
		ci.draw_polyline(line, col, wide)
		for q in line:
			ci.draw_circle(q, wide / 2.0, col)


## A shaggy limb, wider at a than at b.
static func _shag(ci: CanvasItem, a: Vector2, b: Vector2, wa: float, wb: float, c: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var pts := []
	for side in [1.0, -1.0]:
		for i in 7:
			var u: float = i / 6.0 if side > 0.0 else 1.0 - i / 6.0
			pts.append(a.lerp(b, u) + n * side * (lerpf(wa, wb, u) + (2.2 if i % 2 else -0.6)))
	_fill(ci, pts, c, 1.5)
	for i in 4:
		var q := a.lerp(b, 0.15 + i * 0.22) + n * (3.0 if i % 2 else -3.0)
		ci.draw_line(q, q + (b - a).normalized() * 5.0 + n * 1.5, c.darkened(0.35), 1.4)


## Orange fur over a striped body, an owl's mask with turning eyes, antlers, and a snake for a tail. All attack.
static func _arito(ci: CanvasItem, b: Dictionary, p: Vector2, up: float, clock: float) -> void:
	var f: int = b.face
	var hurt: bool = b.flash > 4
	var at := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y * up)
	var fur := Color.WHITE if hurt else FUR
	var pale := Color.WHITE if hurt else Color("e8dcec")
	var black := Color("211b2a")
	var walk := sin(clock * 0.5) * 10.0 if b.act == "run" and absf(b.vel.x) > 0.8 else 0.0
	var fly: bool = b.act == "leap"
	var low := 9.0 if b.act == "crouch" else sin(clock * 0.1) * 0.8
	var lean := 8.0 if fly or b.act in ["claw", "hug"] else 3.0 if walk != 0.0 else 0.0
	# the snake
	var snake := []
	for i in 7:
		snake.append(at.call(-9.0 - sin(i * 0.55) * 14.0 + sin(clock * 0.09 + i * 0.6) * i * 0.4, -44.0 + low - i * 6.2))
	_limb(ci, snake, 7.0, Color("e6d8b0"))
	for i in range(1, 6):
		ci.draw_line(snake[i] + Vector2(-3, 0), snake[i] + Vector2(3, 1), Color("a08c60"), 1.2)
	var end: Vector2 = snake[6]
	_fill(ci, [end + Vector2(-5 * f, 3), end + Vector2(-4 * f, -5), end + Vector2(5 * f, -5), end + Vector2(12 * f, -1), end + Vector2(5 * f, 4)], Color("e6d8b0"), 1.5)
	ci.draw_circle(end + Vector2(3 * f, -1.5), 2.0, Color("e0902c"))
	ci.draw_circle(end + Vector2(3 * f, -1.5), 0.9, INK)
	# arms: where the hands are
	var far := Vector2(25, -20 + low)
	var near := Vector2(-20, -16 + low)
	if fly:
		far = Vector2(34, -48)
		near = Vector2(27, -36)
	elif b.act == "claw":
		var first: bool = b.st < 16
		var u: float = clampf((b.st - (3 if first else 15)) / 9.0, 0.0, 1.0)
		var sweep := Vector2(14, -84).lerp(Vector2(38, -26), u * u)
		if first:
			near = sweep
		else:
			far = sweep
		if u > 0.35:
			for i in 3:
				stroke(ci, at.call(16 + i * 7, -78 + i * 4), at.call(42 + i * 4, -26 + i * 5), 6.0 * (1.2 - u), Color("ffd8b0"), 9.0 * f)
	elif b.act == "grasp":  # wide open, then a clap on nothing if they are gone
		var shut: float = clampf((b.st - b.row.hug.windup + 3.0) / 5.0, 0.0, 1.0)
		var open: float = minf(1.0, b.st / 9.0) * (1.0 - shut)
		far = Vector2(25, -20 + low).lerp(Vector2(38, -84), open).lerp(Vector2(40, -46), shut)
		near = Vector2(-20, -16 + low).lerp(Vector2(-24, -80), open).lerp(Vector2(38, -32), shut)
	elif b.act == "hug":
		var squeeze := sin(clock * 0.35) * 1.5
		far = Vector2(41 - squeeze, -50)
		near = Vector2(39 - squeeze, -30)
	elif walk != 0.0:
		far.x += walk * 0.5
		near.x -= walk * 0.5
	_arito_arm(ci, at.call(15 + lean, -52 + low), at.call(far.x, far.y), fur.darkened(0.2), pale, f)
	# legs in wide black cloth
	for s in [1.0, -1.0]:
		var foot := Vector2(s * 9.0 + walk * s, -1.0 - maxf(0.0, cos(clock * 0.5) * s) * absf(walk) * 0.5)
		if fly:
			foot = Vector2(-20.0 + s * 5.0, -8.0 - s * 4.0)
		_limb(ci, [at.call(foot.x - 1, foot.y - 9), at.call(foot.x, foot.y - 2)], 4.0, pale)
		_fill(ci, [at.call(foot.x - 4, foot.y - 4), at.call(foot.x + 4, foot.y - 4), at.call(foot.x + 9, foot.y + 1), at.call(foot.x - 4, foot.y + 1)], pale, 1.3)
		_fill(ci, [at.call(s * 2 - 6, -36 + low), at.call(s * 2 + 7, -36 + low), at.call(s * 9 + foot.x * 0.3 + 6, -22), at.call(foot.x + 6, foot.y - 9), at.call(foot.x - 6, foot.y - 9), at.call(s * 6 + foot.x * 0.3 - 7, -22)], black if s < 0 else black.darkened(0.2), 1.5)
		ci.draw_line(at.call(s * 4 + 1, -30 + low), at.call(foot.x + 1, foot.y - 13), Color("4e4660"), 1.4)
	# the striped body
	_fill(ci, [at.call(-8, -34 + low), at.call(8, -34 + low), at.call(12 + lean, -52 + low), at.call(-9 + lean, -52 + low)], pale, 1.5)
	for i in 3:
		ci.draw_line(at.call(-7 + i, -37 + low - i * 4), at.call(-1 + i, -39 + low - i * 4), Color("3a2030"), 1.8)
		ci.draw_line(at.call(9 + i, -38 + low - i * 4), at.call(4 + i, -40 + low - i * 4), Color("3a2030"), 1.8)
	# the mantle of fur
	var ruff := []
	for i in 22:
		ruff.append(at.call(1 + lean + cos(i * TAU / 22.0) * (22.0 if i % 2 else 18.5), -57 + low + sin(i * TAU / 22.0) * (12.5 if i % 2 else 10.0)))
	_fill(ci, ruff, fur, 1.6)
	for i in 6:
		var q: Vector2 = at.call(-14 + lean + i * 5, -60 + low + (i % 3) * 4)
		ci.draw_line(q, q + Vector2(3 * f, 4), fur.darkened(0.35), 1.4)
	# the mask
	var hx := 13.0 + lean
	var hy := -61.0 + low
	for s in [-1.0, 1.0]:  # antlers
		var horn := [at.call(hx + s * 4, hy - 8), at.call(hx + s * 7, hy - 16), at.call(hx + s * 5, hy - 25)]
		ci.draw_polyline(PackedVector2Array(horn), black, 3.4)
		ci.draw_line(horn[1], at.call(hx + s * 13, hy - 21), black, 2.6)
		ci.draw_line(at.call(hx + s * 6, hy - 20), at.call(hx + s * 1, hy - 26), black, 2.0)
	_fill(ci, [at.call(hx - 10, hy - 5), at.call(hx - 5, hy - 11), at.call(hx + 5, hy - 11), at.call(hx + 10, hy - 5), at.call(hx + 9, hy + 4), at.call(hx + 2, hy + 11), at.call(hx - 5, hy + 7)], Color.WHITE if hurt else Color("9a8c98"), 1.6)
	for s in [-1.0, 1.0]:
		var eye: Vector2 = at.call(hx + 1 + s * 5.2, hy - 2)
		ci.draw_circle(eye, 5.0, INK)
		ci.draw_circle(eye, 4.0, Color("f2d878"))
		ci.draw_arc(eye, 2.4, clock * 0.15, clock * 0.15 + 5.0, 10, Color("a85a28"), 1.2)
		ci.draw_circle(eye, 1.1, Color("8a2020"))
	_fill(ci, [at.call(hx - 1, hy + 2), at.call(hx + 4, hy + 2), at.call(hx + 2.4, hy + 9)], Color("4a3c48"), 1.0)
	_arito_arm(ci, at.call(-15 + lean, -53 + low), at.call(near.x, near.y), fur, pale, f)


static func _arito_arm(ci: CanvasItem, from: Vector2, hand: Vector2, fur: Color, pale: Color, f: int) -> void:
	var d := (hand - from).normalized()
	for i in 3:
		var a := d.rotated((i - 1) * 0.5)
		_fill(ci, [hand + a.orthogonal() * 2.0, hand + a * 10.0 + Vector2(2 * f, 0), hand - a.orthogonal() * 2.0], pale, 1.3)
	_shag(ci, from, hand, 9.0, 6.0, fur)


## White and huge, eyeless behind four wings, a blade in the bound hand. The wheel overhead turns as he learns.
static func _maho(ci: CanvasItem, b: Dictionary, p: Vector2, tint: Color, up: float, clock: float) -> void:
	var f: int = b.face
	var skin := Color("ffa49c") if b.flash > 4 else Color("e4dcd8")
	var line := skin.darkened(0.3)
	var cloth := Color("221f28")
	var sash := Color("6e6458").lerp(tint, 0.25)
	var at := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y * up)
	var walk := sin(clock * 0.3) * 7.0 if absf(b.vel.x) > 0.6 else 0.0
	var br := sin(clock * 0.08) * 0.9
	var raised := 0.0
	var struck := false
	if b.act == "raise":
		struck = b.st >= b.row.slam_windup
		raised = 0.0 if struck else sin(minf(1.0, b.st / (b.row.slam_windup * 0.7)) * PI / 2.0)
	var bend := 7.0 if struck else 2.0 - raised * 4.0
	var tail := []
	for i in 9:  # out of the back of the skull
		tail.append(at.call(bend - 2.0 - i * 4.2, -80 - br - sin(i * 0.42) * 9.0 + i * 1.4 + sin(clock * 0.07 + i * 0.6) * i * 0.3))
	for i in 8:
		ci.draw_line(tail[i], tail[i + 1], INK, 9.0 - i * 0.7)
	for i in 8:
		ci.draw_line(tail[i], tail[i + 1], skin.darkened(0.12), 5.5 - i * 0.6)
	# the free arm, on the far side
	_limb(ci, [at.call(12 + bend, -64 - br), at.call(20 + bend, -51), at.call(22 + bend - walk * 0.4, -37)], 7.5, skin.darkened(0.14))
	ci.draw_line(at.call(18 + bend - walk * 0.4, -41), at.call(26 + bend - walk * 0.4, -41), cloth, 2.6)
	for s in [1.0, -1.0]:  # bare feet, iron rings
		var c := skin.darkened(0.14) if s > 0 else skin
		var x: float = s * 9.0 + walk * s
		_limb(ci, [at.call(s * 7, -24), at.call(s * 8 + walk * s * 0.7 + 1, -14), at.call(x, -5)], 7.0, c)
		_fill(ci, [at.call(x - 5, -5), at.call(x + 4, -5), at.call(x + 11, 0), at.call(x - 5, 0)], c, 1.5)
		for i in 3:
			ci.draw_line(at.call(x + 5 + i * 2, -1.8), at.call(x + 6 + i * 2, -0.4), cloth, 1.2)
		ci.draw_line(at.call(x - 5, -8), at.call(x + 5, -8), cloth, 2.8)
	_fill(ci, [at.call(-10, -44), at.call(11, -44), at.call(16 + walk * 0.5, -17), at.call(9 + walk * 0.4, -14), at.call(2, -18), at.call(-6 - walk * 0.3, -13), at.call(-16 - walk * 0.5, -17)], cloth, 1.8)
	for i in 5:
		ci.draw_line(at.call(-7 + i * 3.6, -41), at.call(-12 + i * 5.8, -18), Color("454052"), 1.3)
	# the body
	_fill(ci, [at.call(-9, -43), at.call(10, -43), at.call(12 + bend, -54), at.call(17 + bend, -65 - br), at.call(8 + bend, -71 - br), at.call(-6 + bend, -71 - br), at.call(-17 + bend, -65 - br), at.call(-12 + bend, -54)], skin, 1.8)
	_fill(ci, [at.call(-9, -43), at.call(-4, -43), at.call(-9 + bend, -62), at.call(-16 + bend, -64)], skin.darkened(0.13), 0.0)
	ci.draw_line(at.call(2 + bend * 0.7, -58), at.call(1, -45), line, 1.4)
	for s in [-1.0, 1.0]:
		ci.draw_polyline(PackedVector2Array([at.call(2 + bend + s * 1, -57), at.call(2 + bend + s * 6, -57.5), at.call(2 + bend + s * 11, -61)]), line, 1.4)
	for i in 3:
		ci.draw_line(at.call(-3 + bend * 0.5, -54 + i * 3.4), at.call(6 + bend * 0.5, -54 + i * 3.4), line, 1.2)
	ci.draw_polyline(PackedVector2Array([at.call(-10 + bend, -66), at.call(-3 + bend, -62), at.call(4 + bend, -61.5), at.call(12 + bend, -66)]), cloth, 2.0)
	for i in 5:
		ci.draw_line(at.call(-8 + bend + i * 4.6, -64.4 + 2.4 * sin(i * PI / 4.0)), at.call(-8.6 + bend + i * 4.8, -59.6 + 2.4 * sin(i * PI / 4.0)), cloth, 2.0)
	ci.draw_line(at.call(-11, -43), at.call(12, -43), INK, 8.0)
	ci.draw_line(at.call(-10, -43), at.call(11, -43), sash, 5.0)
	_fill(ci, [at.call(0, -44), at.call(5, -44), at.call(9 - walk * 0.3, -30), at.call(11 - walk * 0.5, -21), at.call(4 - walk * 0.4, -24)], sash, 1.4)
	ci.draw_circle(at.call(2.5, -43), 4.6, INK)
	ci.draw_circle(at.call(2.5, -43), 3.2, sash.lightened(0.12))
	# the skull: bared teeth, no eyes, two wings on either side
	var hx := 5.0 + bend * 1.5
	var hy := -80.0 - br + (5.0 if struck else 0.0)
	_fill(ci, [at.call(hx - 7, hy - 8), at.call(hx - 1, hy - 14), at.call(hx + 6, hy - 9), at.call(hx + 7.5, hy), at.call(hx + 6, hy + 8), at.call(hx + 2, hy + 12), at.call(hx - 3, hy + 11), at.call(hx - 7, hy + 4)], skin, 1.8)
	for s in [-1.0, 1.0]:
		ci.draw_line(at.call(hx + s * 1.5, hy - 1), at.call(hx + s * 3.5, hy - 9), line, 1.2)
	_fill(ci, [at.call(hx - 3.6, hy + 3), at.call(hx + 5.4, hy + 3), at.call(hx + 4.6, hy + 8), at.call(hx - 3, hy + 8)], Color("d8c48c"), 1.1)
	ci.draw_line(at.call(hx - 3.2, hy + 5.6), at.call(hx + 5, hy + 5.6), INK, 1.0)
	for i in 4:
		ci.draw_line(at.call(hx - 1.8 + i * 1.8, hy + 3.4), at.call(hx - 1.6 + i * 1.7, hy + 7.8), INK, 0.8)
	var beat := sin(clock * 0.09) * 1.5
	for s in [-1.0, 1.0]:
		for k in 2:
			var out: float = 25.0 - k * 2.0
			var tip: float = (-13.0 - beat) if k == 0 else (-1.0 + beat * 0.5)
			var root := Vector2(hx + 1 + s * 2.5, hy - 2 + k * 2.5)
			_fill(ci, [at.call(root.x, root.y + 1.4), at.call(root.x + s * 9, root.y - 2 + k * 3.6), at.call(root.x + s * out * 0.72, root.y + tip * 0.45 + 2), at.call(root.x + s * out, root.y + tip - 4), at.call(root.x + s * out * 0.62, root.y + tip * 0.6 - 4), at.call(root.x + s * 8, root.y - 4.6)], skin.lightened(0.2), 1.3)
			for i in 4:
				ci.draw_line(at.call(root.x + s * (9 + i * 3.4), root.y + tip * (0.14 + i * 0.1) - 3.6), at.call(root.x + s * (8 + i * 3.4), root.y + tip * (0.1 + i * 0.08) + 0.4), line, 1.0)
	# the bound arm and the blade
	var elbow := Vector2(-21 + bend, -51)
	var hand := Vector2(-15 + bend + walk * 0.4, -37)
	var point := Vector2(17 + walk * 0.4, -7)
	if struck:
		elbow = Vector2(2 + bend, -52)
		hand = Vector2(20, -34)
		point = Vector2(50, -2)
	elif raised > 0.0:
		elbow = elbow.lerp(Vector2(-19, -80), raised)
		hand = hand.lerp(Vector2(-10, -95), raised)
		point = point.lerp(Vector2(-34, -124), raised)
	var h: Vector2 = at.call(hand.x, hand.y)
	var way: Vector2 = (at.call(point.x, point.y) - h).normalized()
	var side := way.orthogonal() * 3.2
	var tip_at: Vector2 = at.call(point.x, point.y)
	if struck and b.st < b.row.slam_windup + 8:
		stroke(ci, at.call(-14, -112), at.call(54, -6), 20.0, Color("fff0d0b0"), 26.0 * f)
	_fill(ci, [h - way * 5 + side, tip_at - way * 7 + side, tip_at, tip_at - way * 7 - side, h - way * 5 - side], Color("565866"), 1.5)
	ci.draw_line(h, tip_at - way * 4, Color("a4a8b8"), 1.4)
	_limb(ci, [at.call(-14 + bend, -64 - br), at.call(elbow.x, elbow.y), h], 8.5, skin)
	var e: Vector2 = at.call(elbow.x, elbow.y)
	ci.draw_line(e.lerp(h, 0.2), h, Color("5c5248"), 8.5)
	for i in 4:
		var q := e.lerp(h, 0.3 + i * 0.2)
		ci.draw_line(q - (h - e).normalized().orthogonal() * 4, q + (h - e).normalized().orthogonal() * 4 + way, Color("352e2a"), 1.2)
	# the wheel
	var mid: Vector2 = at.call(hx - 1, hy - 24)
	var busy: float = b.turn - b.wheel
	var gold := Color("ffe070") if busy > 0.0 else GOLD
	if busy > 0.0:
		ci.draw_circle(mid, 26.0, Color(1.0, 0.8, 0.3, 0.16))
	var balls := []
	for i in 8:
		var a: float = (b.wheel + i) * TAU / 8.0 + 0.2
		balls.append(Vector2(cos(a), sin(a)))
	balls.sort_custom(func(q, r): return q.y < r.y)
	var flat := Vector2(17, 5.5 * up)
	for q in balls:
		if q.y < 0.0:
			_ball(ci, mid + q * flat * 1.38, gold.darkened(0.25))
	var rim := PackedVector2Array()
	for i in 25:
		rim.append(mid + Vector2.from_angle(i * TAU / 24.0) * flat)
	ci.draw_polyline(rim, INK, 6.0)
	for q in balls:
		ci.draw_line(mid, mid + q * flat * 1.3, INK, 3.4)
	for q in balls:
		ci.draw_line(mid, mid + q * flat * 1.3, gold.darkened(0.15), 1.5)
	ci.draw_polyline(rim, gold, 2.8)
	_ball(ci, mid, gold)
	for q in balls:
		if q.y >= 0.0:
			_ball(ci, mid + q * flat * 1.38, gold)


static func _ball(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_circle(p, 4.4, INK)
	ci.draw_circle(p, 3.1, c)
	ci.draw_circle(p + Vector2(-0.8, -0.9), 1.1, c.lightened(0.5))
