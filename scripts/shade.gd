# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Everything made of shadow: the three soldiers, blades, echoes, doors and the great night. Only draws.

const Shape := preload("res://scripts/shape.gd")
const Blades := preload("res://scripts/blades.gd")
const VOID := Color("05030d")
const DEEP := Color("190a36")
const DARK := Color("4c1d95")
const VIOLET := Color("8b5cf6")
const PALE := Color("b794ff")
const BLUE := Color("2563eb")
const CYAN := Color("67e8ff")
const FLASH := Color("f3e8ff")
const STEEL := Color("58c8ee")
const PLUME := Color("c2402c")
const ROSE := Color("f07cf0")
const PAL := [DARK, VIOLET, FLASH]


## Parts [points, width]: width 0 = a filled shape, else a limb. All edges first, so the body reads as one.
static func _body(ci: CanvasItem, parts: Array, fill: Color, edge: Color) -> void:
	for pass_no in 2:
		for part in parts:
			var pts := PackedVector2Array(part[0])
			var wide: float = part[1] + (4.0 if pass_no == 0 else 0.0)
			var c := edge if pass_no == 0 else fill
			if part[1] > 0.0:
				ci.draw_polyline(pts, c, wide)
				Shape.circle(ci, pts[0], wide / 2.0, c)
				Shape.circle(ci, pts[-1], wide / 2.0, c)
			else:
				Shape.fill(ci, pts, c, 4.0 if pass_no == 0 else 0.0, edge)


static func soldier(ci: CanvasItem, b: Dictionary, p: Vector2, tint: Color, clock: float) -> void:
	var up := smoothstep(0.0, 1.0, b.st / float(b.row.rise)) if b.act == "rise" else 1.0
	if b.act == "rise":  # a pool that wells up, black and thick
		pool(ci, p, 46.0 * sin(minf(1.0, up * 1.2 + 0.1) * PI * 0.5) * (1.4 - up * 0.6), clock)
	var put := func(q: Array) -> Array:
		return q.map(func(v): return p + Vector2(v[0] * b.face, v[1] * up))
	var fill := FLASH if b.flash > 4 else DEEP if not b.temp else VOID
	var edge := tint.lightened(0.25) if not b.temp else Color(tint, 0.8)
	for i in 3:  # it never quite holds together
		var t := fposmod(clock * 0.02 + i * 0.37 + b.n * 0.21, 1.0)
		Shape.circle(ci, p + Vector2(sin(i * 2.4 + b.n) * 18.0, -14.0 - t * 62.0 * up), 3.4 * (1.0 - t), Color(DARK, 0.8 * (1.0 - t)))
	match b.kind:
		"iris": _iris(ci, b, put, fill, STEEL.lerp(edge, 0.3), clock)
		"ant": _ant(ci, b, put, fill, edge, clock)
		"lion": _lion(ci, b, put, fill, ROSE.lerp(edge, 0.3), clock)


static func pool(ci: CanvasItem, p: Vector2, r: float, clock: float) -> void:
	for ring in [[1.0, VIOLET], [0.88, VOID]]:
		var pts := PackedVector2Array()
		for i in 22:
			var a := i * TAU / 22.0
			var far: float = r * ring[0] * (1.0 + 0.09 * sin(a * 3.0 + clock * 0.13))
			pts.append(p + Vector2(cos(a) * far, sin(a) * far * 0.22))
		ci.draw_colored_polygon(pts, Color(ring[1], 0.9))


static func _lines(ci: CanvasItem, put: Callable, rows: Array, c: Color, w := 1.6) -> void:
	for r in rows:
		ci.draw_polyline(PackedVector2Array(put.call(r)), c, w)


## Black plate with ice-blue seams, a horned visor, a long red plume, a torn cloak and a sword as broad as his arm.
static func _iris(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var walk: float = sin(b.age * 0.26) * minf(1.0, absf(b.vel.x) / 2.0) * 10.0
	var sword := 1.35   # angle of the blade: 0 = ahead, up is negative
	var l := 0.0        # how far the body leans in
	var hand := Vector2(15, -46)
	match b.act:
		"slash":
			var n := 0 if b.st < 20 else 1 if b.st < 38 else 2
			var u := smoothstep(0.0, 1.0, (b.st - [6, 24, 40][n]) / 9.0)
			sword = [lerpf(-2.2, 0.7, u), lerpf(0.9, -1.2, u), lerpf(-2.6, 0.5, u)][n]
			l = 8.0 * u
			hand = Vector2(20, -50)
		"lunge":
			sword = 0.0
			l = 14.0 if b.st > 15 else -6.0
			hand = Vector2(26 if b.st > 15 else 4, -48)
		"guard":
			sword = -1.5
			hand = Vector2(22, -30)
		"counter":
			sword = lerpf(-1.6, 0.8, smoothstep(4.0, 10.0, b.st))
			l = 9.0
			hand = Vector2(22, -50)
		"reel": l = -9.0
	var blow := sin(clock * 0.09 + b.n) * 3.0 - absf(b.vel.x) * 2.4
	var h := l * 1.1
	# cloak and plume behind him
	_body(ci, [[put.call([[-8 + l, -66], [8 + l, -66], [6, -30], [1 + blow * 0.3, -8], [-5 + blow * 0.5, -14], [-9 + blow * 0.7, -4], [-14 + blow * 0.8, -13], [-21 + blow, -7], [-18 + blow * 0.6, -34]]), 0.0]], VOID, edge.darkened(0.6))
	var hair := []
	for side in [[[-1, -84], [-10, -97], [-22, -92], [-30, -76]], [[-33, -56], [-31, -42], [-27, -57], [-22, -74], [-14, -84], [-4, -80]]]:
		for v in side:
			var k := clampf((-v[0]) / 32.0, 0.0, 1.0)
			hair.append([v[0] + h + blow * k, v[1] + sin(clock * 0.12 + k * 3.0) * 2.0 * k])
	Shape.fill(ci, PackedVector2Array(put.call(hair)), PLUME if b.flash <= 4 else FLASH, 3.0, VOID)
	_lines(ci, put, [[[-6 + h, -89], [-17 + h + blow * 0.5, -87], [-27 + h + blow * 0.8, -66]]], PLUME.lightened(0.3))
	_body(ci, [
		[put.call([[-4, -32], [-6 - walk * 0.6, -17], [-7 - walk, -3]]), 6.5],
		[put.call([[4, -32], [6 + walk * 0.6, -17], [6 + walk, -3]]), 6.5],
		[put.call([[-10 + l, -65], [10 + l, -65], [7 + l * 0.4, -44], [8, -30], [-8, -30], [-6 + l * 0.4, -44]]), 0.0],
		[put.call([[-9 + l, -61], [-14 + l * 0.6, -47], [-11 + l * 0.5, -35]]), 5.0],
		[put.call([[-16 + l, -62], [-12 + l, -70], [-3 + l, -66], [-7 + l, -57]]), 0.0],
		[put.call([[-5 + h, -67], [-7 + h, -78], [-6 + h, -91], [-2 + h, -84], [3 + h, -86], [6 + h, -93], [8 + h, -80], [8 + h, -72], [3 + h, -65]]), 0.0],
		[put.call([[9 + l, -61], [(9 + l + hand.x) * 0.5 + 2, (-61 + hand.y) * 0.5 + 5], [hand.x, hand.y]]), 5.5],
		[put.call([[4 + l, -66], [13 + l, -70], [18 + l, -61], [9 + l, -56]]), 0.0]], fill, edge)
	# blue seams over breast, belly, hips and greaves
	_lines(ci, put, [[[-5 + l * 0.8, -52], [0 + l * 0.8, -49], [6 + l * 0.8, -52]], [[-5 + l * 0.6, -46], [0 + l * 0.6, -43], [5 + l * 0.6, -46]], [[-8, -34], [-1, -31], [7, -34]],
		[[-9 - walk * 0.8, -12], [-6 - walk * 0.8, -9], [-3 - walk * 0.8, -12]], [[3 + walk * 0.8, -12], [6 + walk * 0.8, -9], [9 + walk * 0.8, -12]]], STEEL, 1.8)
	_lines(ci, put, [[[1 + h, -75], [4 + h, -73.5]], [[5.4 + h, -73.5], [8 + h, -75]]], FLASH, 2.4)
	# the sword
	var d := Vector2.from_angle(sword)
	var n := d.orthogonal()
	var on := func(along: float, off: float) -> Array:
		var q := hand + d * along + n * off
		return [q.x, q.y]
	_lines(ci, put, [[on.call(-9, 0), on.call(6, 0)]], VOID, 5.0)
	Shape.fill(ci, PackedVector2Array(put.call([on.call(5, -5), on.call(52, -5), on.call(62, 0), on.call(52, 5), on.call(5, 5)])), VOID, 3.4, edge)
	Shape.fill(ci, PackedVector2Array(put.call([on.call(8, -1.8), on.call(50, -1.8), on.call(56, 0), on.call(50, 1.8), on.call(8, 1.8)])), STEEL)
	if b.act == "guard":
		_lines(ci, put, [[[30, -92], [35, -56], [30, -18]]], Color(STEEL, 0.5 + 0.3 * sin(clock * 0.5)), 4.0)
	if b.act == "slash" and (b.st in range(12, 18) or b.st in range(28, 34) or b.st in range(46, 53)) or b.act == "counter" and b.st in range(7, 14) or b.act == "lunge" and b.st in range(18, 32):
		var from: Array = put.call([[10, -86], [88, -46]] if b.act != "lunge" else [[-20, -48], [90, -46]])
		Blades.stroke(ci, from[0], from[1], 15.0, Color(BLUE, 0.7), -16.0 * b.face)
		Blades.stroke(ci, from[0], from[1], 5.0, FLASH, -18.0 * b.face)


## Tall, thin and all horns: a hunched black shell, long arms that end in claws, and tendrils that never lie still.
static func _ant(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var walk: float = sin(b.age * 0.34) * minf(1.0, absf(b.vel.x) / 3.0) * 13.0
	var low := 16.0 if b.act == "crouch" else 0.0   # knees bent
	var l := 6.0 + low * 0.5
	var near := Vector2(24 + walk * 0.4, -20 + low * 0.3)
	var back := Vector2(-20 - walk * 0.4, -20 + low * 0.3)
	var feet := [-8.0 - walk, 8.0 + walk]
	match b.act:
		"leap":
			l = 16.0
			near = Vector2(40, -58)
			back = Vector2(34, -76)
			feet = [-26.0, -16.0]
		"rake":
			l = 12.0
			var beat: int = (b.st - 10) / 10
			var u := smoothstep(0.0, 6.0, float((b.st - 10) % 10)) if b.st >= 10 and b.st < 42 else 0.0
			var strike := Vector2(lerpf(6, 46, u), lerpf(-88, -34, u))
			if beat % 2 == 0:
				near = strike
			else:
				back = strike
		"reel": l = -8.0
	var y := low
	var root := Vector2(0, -44 + y)
	for i in 5:  # tendrils from the shoulders and elbows
		var from: Vector2 = [Vector2(-12 + l, -78 + y), Vector2(12 + l, -80 + y), Vector2(-15 + l, -70 + y), Vector2(16 + l, -72 + y), Vector2(-20, -46 + y)][i]
		var way: float = [-0.5, 0.35, -1.0, 0.8, -1.3][i]
		var line := []
		for k in 6:
			line.append([from.x + way * k * 3.6 + sin(clock * 0.1 + i * 1.7 + k * 0.9) * k * 0.9, from.y - k * (6.0 if i < 4 else 2.6)])
		_lines(ci, put, [line], VOID, 5.0 - i * 0.4)
		_lines(ci, put, [line], Color(edge, 0.55), 1.4)
	_body(ci, [
		[put.call([[-10 + l, -76 + y], [-21 + l * 0.4, -54 + y * 0.7], [back.x, back.y]]), 6.0],
		[put.call([[-4, root.y], [-10 + feet[0] * 0.4 - low * 0.3, -24 + y * 0.4], [feet[0], -3]]), 7.0],
		[put.call([[4, root.y], [10 + feet[1] * 0.4 + low * 0.3, -24 + y * 0.4], [feet[1], -3]]), 7.0],
		[put.call([[-13 + l, -80 + y], [-20 + l, -90 + y], [-9 + l, -85 + y], [9 + l, -85 + y], [20 + l, -92 + y], [15 + l, -78 + y], [7 + l * 0.4, -60 + y], [8, root.y], [-8, root.y], [-7 + l * 0.4, -60 + y]]), 0.0],
		[put.call([[0 + l, -80 + y], [-3 + l, -90 + y], [4 + l, -97 + y], [6 + l, -92 + y], [13 + l, -90 + y], [15 + l, -80 + y], [10 + l, -73 + y], [4 + l, -74 + y]]), 0.0],
		[put.call([[12 + l, -76 + y], [25 + l * 0.4, -54 + y * 0.7], [near.x, near.y]]), 6.5]], fill, edge)
	for hand in [near, back]:  # three hooked claws each
		for k in 3:
			var out: float = (0.25 + k * 0.5) if hand.y > -40.0 else (-0.5 + k * 0.45)
			var tip: Vector2 = hand + Vector2(cos(out), sin(out)) * 13.0
			_lines(ci, put, [[[hand.x, hand.y], [tip.x, tip.y]]], edge, 4.6)
			_lines(ci, put, [[[hand.x, hand.y], [tip.x, tip.y]]], VOID, 2.4)
	for k in 3:  # ribs
		_lines(ci, put, [[[-6 + l * (0.8 - k * 0.2), -74 + k * 8 + y], [1 + l * (0.8 - k * 0.2), -71 + k * 8 + y], [8 + l * (0.8 - k * 0.2), -74 + k * 8 + y]]], Color(FLASH, 0.85), 1.5)
	for x in [-1.0, 1.0]:  # horned knees
		var knee: float = 10.0 * x + feet[0 if x < 0 else 1] * 0.4
		_lines(ci, put, [[[knee - 3, -24 + y * 0.4], [knee + 1, -33 + y * 0.4], [knee + 3, -24 + y * 0.4]]], edge, 2.0)
	_lines(ci, put, [[[5 + l, -83 + y], [8 + l, -80 + y]], [[10 + l, -80 + y], [13 + l, -83 + y]]], FLASH, 2.6)
	if b.act == "rake" and (b.st in range(15, 20) or b.st in range(25, 30) or b.st in range(35, 40)):
		var flip: float = -1.0 if b.st in range(25, 30) else 1.0
		for k in 3:
			var cut: Array = put.call([[14 + k * 8, -52 - 32 * flip], [48 + k * 8, -48 + 30 * flip]])
			Blades.stroke(ci, cut[0], cut[1], 6.0, Color(VIOLET, 0.85), 8.0)
			Blades.stroke(ci, cut[0], cut[1], 2.4, FLASH, 8.0)


## Heavy black mail lit from inside: a mane and two wings of rose fire, a horn, a burning skirt, and a whip of blades.
static func _lion(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var walk: float = sin(b.age * 0.15) * minf(1.0, absf(b.vel.x)) * 7.0
	var l := 0.0
	var hand := Vector2(20, -44)
	var u := 0.0
	match b.act:
		"lash":
			u = clampf(b.st / float(b.row.windup), 0.0, 1.0)
			hand = Vector2(lerpf(-6, -14, u), lerpf(-60, -92, u)) if b.st < b.row.windup else Vector2(30, -56)
			l = -4.0 * u if b.st < b.row.windup else 10.0
		"sweep":
			u = clampf(b.st / 34.0, 0.0, 1.0)
			hand = Vector2(-18, -80) if b.st < 30 else Vector2(32, -44)
			l = -5.0 * u if b.st < 30 else 12.0
		"reel": l = -9.0
	var wave := func(k: float) -> float: return sin(clock * 0.13 + k)
	for side in [-1.0, 1.0]:  # wings, the far one darker
		var wing := []
		for v in [[4, -66], [22, -94], [31, -124], [35, -106], [43, -100], [36, -88], [41, -76], [30, -72], [32, -58], [18, -56], [8, -50]]:
			wing.append([v[0] * side * (1.0 if side < 0 else 0.86) + l * 0.6, v[1] + wave.call(v[0] * 0.12) * v[0] * 0.08])
		Shape.fill(ci, PackedVector2Array(put.call(wing)), Color(ROSE.darkened(0.12 if side < 0 else 0.3), 0.8), 3.0, Color(DEEP, 0.9))
		_lines(ci, put, [[[6 * side + l, -64], [22 * side + l, -86], [30 * side + l, -112]], [[8 * side + l, -60], [26 * side + l, -78], [38 * side + l, -98]]], Color(FLASH, 0.7), 1.5)
	var skirt := []
	for v in [[-10, -48], [-19, -20], [-14, -8], [-10, -16], [-5, -6], [0, -15], [6, -7], [11, -16], [17, -10], [10, -48]]:
		skirt.append([v[0] + wave.call(v[0] * 0.3) * 1.8 - absf(b.vel.x), v[1]])
	Shape.fill(ci, PackedVector2Array(put.call(skirt)), Color(ROSE, 0.72), 2.0, DARK)
	var mane := []
	for v in [[-6, -80], [-13, -92], [-9, -96], [-11, -108], [-4, -104], [-1, -119], [4, -106], [9, -111], [9, -98], [12, -90], [7, -80]]:
		mane.append([v[0] + l + wave.call(v[1] * 0.1) * (-(v[1] + 80.0)) * 0.07, v[1]])
	Shape.fill(ci, PackedVector2Array(put.call(mane)), ROSE if b.flash <= 4 else FLASH, 2.6, DARK)
	_body(ci, [
		[put.call([[-5, -44], [-7 - walk * 0.6, -23], [-8 - walk, -3]]), 8.0],
		[put.call([[5, -44], [7 + walk * 0.6, -23], [8 + walk, -3]]), 8.0],
		[put.call([[-12 + l, -76], [12 + l, -76], [9 + l * 0.5, -56], [10, -42], [0, -34], [-10, -42], [-9 + l * 0.5, -56]]), 0.0],
		[put.call([[-11 + l, -72], [-18 + l * 0.6, -56], [-14 + l * 0.5, -42]]), 6.5],
		[put.call([[-10 + l, -80], [-24 + l, -86], [-19 + l, -74], [-21 + l, -66], [-9 + l, -66]]), 0.0],
		[put.call([[-5 + l, -78], [-6 + l, -89], [0 + l, -95], [3 + l, -106], [5 + l, -94], [8 + l, -88], [7 + l, -80], [2 + l, -76]]), 0.0],
		[put.call([[11 + l, -72], [(12 + l + hand.x) * 0.5 + 3, (-72 + hand.y) * 0.5 + 6], [hand.x, hand.y]]), 7.0],
		[put.call([[9 + l, -80], [23 + l, -87], [18 + l, -74], [20 + l, -66], [8 + l, -66]]), 0.0]], fill, edge)
	# the lit crest on the breast, seams, eyes
	Shape.fill(ci, PackedVector2Array(put.call([[-7 + l * 0.9, -72], [-2 + l * 0.9, -68], [0 + l * 0.9, -73], [2 + l * 0.9, -68], [7 + l * 0.9, -72], [3 + l * 0.8, -62], [0 + l * 0.8, -57], [-3 + l * 0.8, -62]])), ROSE)
	_lines(ci, put, [[[-8, -48], [0, -42], [8, -48]], [[-11 - walk * 0.8, -14], [-4 - walk * 0.8, -11]], [[4 + walk * 0.8, -11], [11 + walk * 0.8, -14]]], ROSE, 1.8)
	_lines(ci, put, [[[0 + l, -86], [3 + l, -84]], [[4.4 + l, -84], [7 + l, -86]]], FLASH, 2.6)
	_whip(ci, b, put, hand, clock)


## A chain of blades: hanging in a loop, drawn back, or shot out to its whole length.
static func _whip(ci: CanvasItem, b: Dictionary, put: Callable, hand: Vector2, clock: float) -> void:
	var line := []
	var out := 0.0   # 0 = loose, 1 = straight ahead
	if b.act == "lash":
		out = clampf((b.st - b.row.windup + 3) / 4.0, 0.0, 1.0) * (1.0 - smoothstep(b.row.windup + 9.0, b.row.windup + 26.0, float(b.st)))
	for i in 19:
		var u := i / 18.0
		var a: float = u * 4.4 + sin(clock * 0.07) * 0.1  # one wide loop round the shins, the tip behind him
		var loose := hand + Vector2(sin(a) * 34.0 - u * 26.0, u * 34.0 + sin(u * PI) * 5.0)
		loose.y = minf(loose.y, -4.0)
		if b.act == "sweep" and b.st in range(28, 46):
			var turn := lerpf(-2.2, 0.7, clampf((b.st - 28) / 9.0, 0.0, 1.0)) - u * 0.7
			loose = hand + Vector2.from_angle(turn) * 74.0 * u
		var ahead := Vector2(lerpf(hand.x, b.row.reach - 10.0, u), hand.y + sin(u * 9.0 + clock * 0.9) * 7.0 * (1.0 - u))
		line.append(loose.lerp(ahead, out))
	_lines(ci, put, [line.map(func(v): return [v.x, v.y])], ROSE, 5.0)
	for i in range(1, 19):
		var d: Vector2 = (line[i] - line[i - 1]).normalized()
		var n := d.orthogonal()
		var at: Vector2 = line[i]
		var tip: Array = []
		for v in [at + d * 5.0, at - d * 2.0 + n * 4.2, at - d * 0.5, at - d * 2.0 - n * 4.2]:
			tip.append([v.x, v.y])
		Shape.fill(ci, PackedVector2Array(put.call(tip)), VOID, 1.4, ROSE.lightened(0.3))
	if b.act == "lash" and b.st < b.row.windup and b.st > 6:  # where it will strike
		_lines(ci, put, [[[24, -46], [b.row.reach, -46]]], Color(ROSE, 0.3), 2.0)


# ---- blades and hands ------------------------------------------------------
## One dagger: a curved black blade with saw teeth that burn red, on a bronze guard.
static func dagger(ci: CanvasItem, hand: Vector2, d: Vector2, lit: float) -> void:
	var n := d.orthogonal()
	var on := func(q: Array) -> PackedVector2Array:
		return PackedVector2Array(q.map(func(v): return hand + d * v[0] + n * v[1]))
	if lit > 0.0:
		ci.draw_polyline(on.call([[4, 0], [16, 2], [27, -1]]), Color(Color("ff4a20"), lit), 9.0)
	Shape.fill(ci, on.call([[4, -2.6], [9, -1.6], [15, -0.4], [21, -1.4], [29, -5], [25, 1.6], [21.5, 3.4], [21, 5.4], [18, 4], [16.5, 5.8], [14, 4.2], [12, 5.6], [10, 3.6], [8, 4.6], [4, 2.8]]), Color("d8321c"), 2.4, VOID)
	Shape.fill(ci, on.call([[4, -1.8], [9, -0.8], [15, 0.4], [21, -0.4], [26, -3], [22, 1.6], [16, 3.2], [10, 2.4], [4, 1.8]]), Color("241018"))
	ci.draw_polyline(on.call([[20, 2.6], [25, 0.4], [28, -4]]), Color("ffa040"), 1.2)
	for k in [[VOID, 4.4], [Color("c89a48"), 2.4]]:
		ci.draw_polyline(on.call([[4.6, -5], [3, 0], [4.6, 5]]), k[0], k[1])
		ci.draw_line(hand - d * 5, hand - d * 2, k[0], k[1])


## A cut: black tail, violet edge, white-blue heart. u 0..1.
static func slash(ci: CanvasItem, box: Rect2, dir: int, how: String, u: float, great: float) -> void:
	var mid := box.get_center()
	var w := box.size.x * 0.62
	var h := box.size.y * 0.55
	var cuts := []
	match how:
		"slash": cuts = [[Vector2(-w, -h * 0.35), Vector2(w, h * 0.2), -20.0]]
		"offhand": cuts = [[Vector2(-w * 0.8, h), Vector2(w * 0.8, -h), 20.0]]
		"scissor": cuts = [[Vector2(-w, -h), Vector2(w, h), -10.0], [Vector2(-w, h), Vector2(w, -h), 10.0]]
		"reap": cuts = [[Vector2(-w * 0.2, h), Vector2(w * 0.5, -h), 26.0], [Vector2(-w * 0.8, h * 0.8), Vector2(w * 0.1, -h * 0.9), 24.0]]
		"whirl": cuts = [[Vector2(-w, 0), Vector2(w, -4), -20.0], [Vector2(-w * 0.7, -h), Vector2(w * 0.8, h), -16.0]]
		"descent": cuts = [[Vector2(-10, -h * 3.0), Vector2(-2, h), 0.0], [Vector2(12, -h * 2.4), Vector2(4, h), 0.0]]
		_: cuts = [[Vector2(-w * 1.6, 0), Vector2(w, 0), -5.0]]
	var fade := 1.0 - u * 0.6
	for c in cuts:
		var from: Vector2 = mid + c[0] * Vector2(dir, 1)
		var to: Vector2 = mid + c[1] * Vector2(dir, 1)
		var back := (from - to).normalized() * 16.0 * u
		Blades.stroke(ci, from + back, to + back, 26.0 * great, Color(VOID, 0.5 * fade), c[2] * dir * 0.7)
		Blades.stroke(ci, from, to, 17.0 * great, Color(VIOLET, 0.8 * fade), c[2] * dir)
		Blades.stroke(ci, from, to, 9.0 * great, Color(CYAN, 0.9 * fade), c[2] * dir * 1.1)
		Blades.stroke(ci, from, to, 4.0 * great, Color(FLASH, fade), c[2] * dir * 1.15)


## A door on the floor or in the air. u 0..1 opens and shuts it.
static func door(ci: CanvasItem, p: Vector2, u: float) -> void:
	var k := sin(u * PI)
	for ring in [[1.0, VIOLET], [0.84, DEEP], [0.66, VOID]]:
		var pts := PackedVector2Array()
		for i in 20:
			pts.append(p + Vector2(0, -36) + Vector2.from_angle(i * TAU / 20.0) * Vector2(24.0 * k + 0.5, 46.0 * (0.4 + 0.6 * k)) * ring[0])
		ci.draw_colored_polygon(pts, Color(ring[1], 0.85))


## What the fallen leave: a low black flame he can call a soldier from.
static func echo(ci: CanvasItem, p: Vector2, left: float, clock: float) -> void:
	pool(ci, p + Vector2(0, -1), 17.0 * minf(1.0, left * 6.0), clock)
	for i in 3:
		var sway := sin(clock * 0.14 + i * 2.1) * 3.0
		var tall := (20.0 + 7.0 * sin(clock * 0.21 + i * 1.7)) * minf(1.0, left * 6.0)
		var at := p + Vector2((i - 1) * 8.0, -1)
		for k in [[1.0, VIOLET], [0.6, VOID]]:
			Shape.fill(ci, PackedVector2Array([at + Vector2(-5 * k[0], 0), at + Vector2(sway, -tall * k[0]), at + Vector2(5 * k[0], 0)]), Color(k[1], 0.85))


# ---- the great night -------------------------------------------------------
## The sky goes violet and black, and an army stands behind the stage. On the flat screen. k 0..1.
static func sky(ci: CanvasItem, k: float, crowd: float, clock: float) -> void:
	ci.draw_rect(Rect2(0, 0, 1280, 720), Color(VOID.lerp(DEEP, 0.45), 0.8 * k))
	for i in 5:  # tears in it
		var x := 130.0 + i * 260.0 + sin(i * 3.1) * 50.0
		var bolt := PackedVector2Array()
		for n in 6:
			bolt.append(Vector2(x + sin(n * 2.3 + i) * 26.0, n * 34.0 * k))
		ci.draw_polyline(bolt, Color(VIOLET, 0.35 * k * (0.7 + 0.3 * sin(clock * 0.07 + i))), 3.0)
	if crowd <= 0.0:
		return
	for i in 18:
		var tall := (0.85 + 0.35 * absf(sin(i * 2.9))) * crowd
		var at := Vector2(i * 76.0 + sin(i * 7.7) * 18.0, 590.0 + sin(clock * 0.03 + i) * 2.0)
		var out := PackedVector2Array()
		for v in [[-46, 130], [-40, -70], [-34, -96], [-14, -106], [-13, -126], [-20, -152], [-9, -140], [0, -148], [9, -140], [20, -152], [13, -126], [14, -106], [34, -96], [40, -70], [46, 130]]:  # wide shoulders, a horned helm
			out.append(at + Vector2(v[0], v[1]) * Vector2(1.0, tall))
		if i % 2 == 0:  # a spear held upright
			ci.draw_line(at + Vector2(44, 60), at + Vector2(44, -190 * tall), Color(DARK, crowd), 4.0)
			Shape.fill(ci, PackedVector2Array([at + Vector2(38, -184 * tall), at + Vector2(44, -212 * tall), at + Vector2(50, -184 * tall)]), Color(DARK, crowd))
		Shape.fill(ci, out, Color(VOID, 0.95 * crowd), 3.0, Color(DARK, crowd))
		for x in [-6.0, 6.0]:
			ci.draw_line(at + Vector2(x - 2.5, -127 * tall), at + Vector2(x + 2.5, -125 * tall), Color(PALE, crowd), 3.0)


## Where the last blow falls. u 0..1 up to it, over 1 = it has come down.
static func mark(ci: CanvasItem, p: Vector2, r: float, u: float, clock: float) -> void:
	if u <= 1.0:
		for ring in 2:
			var pts := PackedVector2Array()
			for i in 33:
				pts.append(p + Vector2.from_angle(i * TAU / 32.0) * Vector2(r, r * 0.2) * (1.0 - ring * 0.18 * u))
			ci.draw_polyline(pts, FLASH if ring == 0 and int(clock) / 5 % 2 == 0 else VIOLET, 3.0)
		for x in [-1.0, 1.0]:
			ci.draw_line(p + Vector2(x * r, 0), p + Vector2(x * r, -150), Color(VIOLET, 0.25 + 0.35 * u), 2.0)
	var drop := smoothstep(0.72, 1.0, u)
	var tip := p + Vector2(0, -430.0 * (1.0 - drop))
	var fade := clampf(1.0 - (u - 1.0) * 2.8, 0.0, 1.0) * smoothstep(0.1, 0.5, u)
	var blade := PackedVector2Array([tip, tip + Vector2(-30, -70), tip + Vector2(-24, -330), tip + Vector2(24, -330), tip + Vector2(30, -70)])
	Shape.fill(ci, blade, Color(DEEP, 0.92 * fade), 8.0, Color(VIOLET, fade))
	ci.draw_line(tip + Vector2(0, -12), tip + Vector2(0, -320), Color(FLASH, fade), 4.0)


static func pillar(ci: CanvasItem, s: Dictionary, p: Vector2, clock: float) -> void:
	var foot := Vector2(p.x, p.y + s.size.y / 2.0)
	if s.age < s.arm:
		pool(ci, foot, s.size.x * 0.62 * (0.4 + 0.6 * s.age / float(s.arm)), clock)
		return
	var k := minf(1.0, (s.age - s.arm + 1) / 4.0) * clampf((s.life - s.age) / 8.0, 0.0, 1.0)
	for i in 3:
		var w: float = s.size.x * (0.55 - i * 0.15)
		var h: float = s.size.y * (1.08 - i * 0.1) * k
		Shape.fill(ci, PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(-w * 0.7, -h * 0.6), foot + Vector2(-w * 0.8, -h * 0.72), foot + Vector2(sin(clock + i) * 4.0, -h), foot + Vector2(w * 0.75, -h * 0.66), foot + Vector2(w * 0.62, -h * 0.5), foot + Vector2(w, 0)]), [VIOLET, VOID, DARK][i])
