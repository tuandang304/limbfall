# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-26
extends RefCounted
## Everything made of shadow: the four soldiers, blades, echoes, doors and the great night. Only draws.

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
				ci.draw_circle(pts[0], wide / 2.0, c)
				ci.draw_circle(pts[-1], wide / 2.0, c)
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
		ci.draw_circle(p + Vector2(sin(i * 2.4 + b.n) * 18.0, -14.0 - t * 62.0 * up), 3.4 * (1.0 - t), Color(DARK, 0.8 * (1.0 - t)))
	match b.kind:
		"knight": _knight(ci, b, put, fill, edge, clock)
		"hound": _hound(ci, b, put, fill, edge, clock)
		"giant": _giant(ci, b, put, fill, edge, clock)
		"wyvern": _wyvern(ci, b, put, fill, edge, clock)


static func pool(ci: CanvasItem, p: Vector2, r: float, clock: float) -> void:
	for ring in [[1.0, VIOLET], [0.88, VOID]]:
		var pts := PackedVector2Array()
		for i in 22:
			var a := i * TAU / 22.0
			var far: float = r * ring[0] * (1.0 + 0.09 * sin(a * 3.0 + clock * 0.13))
			pts.append(p + Vector2(cos(a) * far, sin(a) * far * 0.22))
		ci.draw_colored_polygon(pts, Color(ring[1], 0.9))


## A lean swordsman with a long narrow helm and half a cloak.
static func _knight(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var walk: float = sin(b.age * 0.26) * minf(1.0, absf(b.vel.x) / 2.0) * 9.0
	var sword := 2.5   # angle of the blade: 0 = ahead, up is negative
	var lean := 3.0
	match b.act:
		"slash":
			var n := 0 if b.st < 20 else 1 if b.st < 38 else 2
			var u := smoothstep(0.0, 1.0, (b.st - [6, 24, 40][n]) / 9.0)
			sword = [lerpf(-2.2, 0.7, u), lerpf(0.9, -1.2, u), lerpf(-2.6, 0.5, u)][n]
			lean = 8.0 * u
		"lunge":
			sword = 0.0
			lean = 14.0 if b.st > 15 else -6.0
		"guard": sword = -1.45
		"counter":
			sword = lerpf(-1.6, 0.8, smoothstep(4.0, 10.0, b.st))
			lean = 9.0
		"reel": lean = -9.0
	var hand := Vector2(16.0 + lean * 0.6, -42.0) if b.act != "run" else Vector2(12, -34)
	var blow := sin(clock * 0.1 + b.n) * 3.0 - absf(b.vel.x) * 2.0
	var tip := hand + Vector2.from_angle(sword) * (56.0 if b.act != "run" else 44.0)
	_body(ci, [
		[put.call([[-3 + lean * 0.5, -58], [-20 + blow, -14], [-9 + blow * 0.5, -18], [2, -30]]), 0.0],
		[put.call([[-3, -28], [-5 - walk * 0.6, -14], [-6 - walk, -2]]), 7.0],
		[put.call([[4, -28], [7 + walk * 0.6, -15], [6 + walk, -2]]), 7.0],
		[put.call([[-9 + lean, -56], [10 + lean, -57], [6, -26], [-6, -26]]), 0.0],
		[put.call([[-6 + lean, -58], [-5 + lean, -74], [2 + lean, -82], [9 + lean, -73], [7 + lean, -58]]), 0.0],
		[put.call([[6 + lean, -52], [hand.x, hand.y]]), 6.0]], fill, edge)
	var line: Array = put.call([[hand.x, hand.y], [tip.x, tip.y]])
	ci.draw_line(line[0], line[1], edge, 7.0)
	ci.draw_line(line[0], line[1], VOID, 3.0)
	var slit: Array = put.call([[1 + lean, -69], [8 + lean, -69]])
	ci.draw_line(slit[0], slit[1], CYAN, 2.4)
	var guard: bool = b.act == "guard"
	if guard:
		var wall: Array = put.call([[22, -74], [28, -44], [22, -12]])
		ci.draw_polyline(PackedVector2Array(wall), Color(CYAN, 0.5 + 0.3 * sin(clock * 0.5)), 5.0)
	if b.act == "slash" and b.st in range(12, 18) or b.act == "slash" and b.st in range(28, 34) or b.act == "slash" and b.st in range(46, 53) or b.act == "counter" and b.st in range(7, 14) or b.act == "lunge" and b.st in range(18, 32):
		var from: Array = put.call([[10, -78], [84, -46]] if b.act != "lunge" else [[-20, -44], [80, -42]])
		Blades.stroke(ci, from[0], from[1], 14.0, Color(VIOLET, 0.75), -16.0 * b.face)
		Blades.stroke(ci, from[0], from[1], 5.0, FLASH, -18.0 * b.face)


static func _hound(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var run: float = b.age * 0.42
	var k: float = minf(1.0, absf(b.vel.x) / 3.0)
	var low := 7.0 if b.act == "crouch" else 0.0
	var air: bool = not b.grounded
	var legs := []
	for i in 4:
		var x: float = [-18.0, -13.0, 13.0, 18.0][i]
		var swing: float = sin(run + [0.0, 0.7, PI, PI + 0.7][i]) * 11.0 * k if not air else [-16.0, -13.0, 14.0, 17.0][i]
		if b.act == "rake" and i == 3:
			swing = 22.0 if b.st in range(14, 20) or b.st in range(24, 30) else 4.0
		legs.append([put.call([[x, -20 + low], [x + swing * 0.3 - 3, -11 + low * 0.5], [x + swing, -2.0 if not air else -6.0]]), 5.0])
	var wag := sin(clock * 0.2) * 4.0
	_body(ci, legs + [
		[put.call([[-22, -26 + low], [-36, -34 + wag], [-46, -30 + wag * 1.6]]), 3.0],
		[put.call([[-25, -24 + low], [-14, -33 + low], [4, -31 + low], [18, -38 + low], [23, -26 + low], [12, -16 + low], [-14, -18 + low]]), 0.0],
		[put.call([[14, -34 + low], [17, -47 + low], [23, -41 + low], [42, -34 + low], [40, -29 + low], [22, -24 + low]]), 0.0]], fill, edge)
	var jaw := 7.0 if b.act in ["leap", "rake"] else 2.0
	var bite: Array = put.call([[26, -28 + low], [38, -28 + low + jaw]])
	ci.draw_line(bite[0], bite[1], edge, 3.5)
	ci.draw_circle(put.call([[27, -37 + low]])[0], 2.2, CYAN)
	for i in 3:
		var spike: Array = put.call([[-12 + i * 9, -32 + low], [-19 + i * 9, -41 + low - i]])
		ci.draw_line(spike[0], spike[1], edge, 3.0)


## A walking gate: a slab of a body with fists that reach the floor.
static func _giant(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var sway: float = sin(b.age * 0.1) * minf(1.0, absf(b.vel.x)) * 5.0
	var fist := Vector2(36 + sway, -8)
	var back := Vector2(-34 - sway, -8)
	var bow := 0.0
	if b.act == "slam":
		var u := smoothstep(0.0, b.row.windup * 0.7, b.st)
		var hit := smoothstep(b.row.windup - 6.0, float(b.row.windup), b.st) * (1.0 - smoothstep(b.row.windup + 14.0, b.row.windup + 32.0, b.st))
		var raised := Vector2(12, -138)
		fist = fist.lerp(raised, u if b.st < b.row.windup else 0.0).lerp(Vector2(42, -6), hit)
		back = back.lerp(raised - Vector2(20, 0), u if b.st < b.row.windup else 0.0).lerp(Vector2(20, -6), hit)
		bow = hit * 12.0 - u * 6.0 * (1.0 - hit)
	_body(ci, [
		[put.call([[-28 + bow, -86], [-38, -48], [back.x, back.y]]), 14.0],
		[put.call([[-12, -34], [-16 - sway, -4]]), 15.0],
		[put.call([[12, -34], [16 + sway, -4]]), 15.0],
		[put.call([[-32 + bow, -98], [28 + bow, -100], [36 + bow, -78], [20, -30], [-22, -30], [-38 + bow, -74]]), 0.0],
		[put.call([[8 + bow, -98], [10 + bow, -114], [26 + bow, -112], [28 + bow, -96]]), 0.0],
		[put.call([[28 + bow, -86], [40, -50], [fist.x, fist.y]]), 15.0]], fill, edge)
	for seam in [[[-22, -88], [-10, -70], [-16, -52]], [[8, -92], [4, -66], [14, -44]]]:  # cracks with light in them
		ci.draw_polyline(PackedVector2Array(put.call(seam)), Color(VIOLET, 0.6 + 0.3 * sin(clock * 0.08)), 2.0)
	var eye: Array = put.call([[17 + bow, -105], [25 + bow, -105]])
	ci.draw_line(eye[0], eye[1], CYAN, 3.0)


static func _wyvern(ci: CanvasItem, b: Dictionary, put: Callable, fill: Color, edge: Color, clock: float) -> void:
	var beat := sin(b.age * 0.24) * 22.0
	var diving: bool = b.act == "dive" and b.st > 16
	if diving:
		beat = 14.0
	var back := -30.0 if diving else -6.0
	var wing := func(k: float) -> Array:
		return put.call([[6, -22], [-4 + back * 0.4, -34 - beat * k], [-26 + back, -44 - beat * 1.5 * k], [-22 + back, -26 - beat * 0.7 * k], [-38 + back, -22 - beat * 0.9 * k], [-20, -16]])
	_body(ci, [[wing.call(0.75), 0.0]], fill.lightened(0.06), edge.darkened(0.35))
	var t := sin(clock * 0.12) * 4.0
	_body(ci, [
		[put.call([[-14, -16], [-32, -12 + t], [-50, -16 + t * 1.8]]), 4.0],
		[put.call([[-20, -18], [-4, -25], [16, -24], [22, -17], [6, -9], [-10, -10]]), 0.0],
		[put.call([[16, -20], [26, -27]]), 7.0],
		[put.call([[22, -31], [17, -40], [29, -34], [44, -26], [40, -21], [24, -21]]), 0.0],
		[wing.call(1.0), 0.0]], fill, edge)
	ci.draw_circle(put.call([[30, -29]])[0], 2.0, CYAN)
	if b.act == "breath" and b.st > 8:
		var from: Vector2 = put.call([[42, -23]])[0]
		var way := Vector2(b.face * 0.7, 0.72).normalized()
		if b.st < 26:
			ci.draw_circle(from, 3.0 + b.st * 0.25, Color(PALE, 0.8))
			ci.draw_line(from, from + way * b.row.length, Color(VIOLET, 0.25), 2.0)  # where it will go
		elif b.st < 64:
			for i in 13:
				var u := fposmod(i / 13.0 + clock * 0.055, 1.0)
				var on: Vector2 = from + way * u * b.row.length + way.orthogonal() * sin(i * 2.3 + clock * 0.4) * 11.0 * u
				var r := 5.0 + 15.0 * u
				ci.draw_circle(on, r + 2.5, Color(BLUE if i % 2 else VIOLET, 0.8 * (1.0 - u * u)))
				ci.draw_circle(on, r * 0.75, Color(VOID, 0.92 * (1.0 - u * u)))


# ---- blades and hands ------------------------------------------------------
## One dagger: black steel, an edge that shines blue and violet.
static func dagger(ci: CanvasItem, hand: Vector2, d: Vector2, lit: float) -> void:
	var n := d.orthogonal()
	if lit > 0.0:
		ci.draw_line(hand, hand + d * 22.0, Color(VIOLET, lit), 9.0)
	Shape.fill(ci, PackedVector2Array([hand + d * 2 - n * 2.4, hand + d * 13 - n * 3.6, hand + d * 23, hand + d * 13 + n * 1.6, hand + d * 2 + n * 2.4]), DEEP, 2.4, VOID)
	ci.draw_polyline(PackedVector2Array([hand + d * 3 - n * 1.8, hand + d * 13 - n * 2.8, hand + d * 22]), CYAN, 1.5)
	ci.draw_line(hand + d * 4 + n * 1.0, hand + d * 17 + n * 0.6, VIOLET, 1.2)
	ci.draw_line(hand - d * 4, hand + d * 2, VOID, 4.0)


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
