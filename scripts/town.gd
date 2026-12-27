# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-28
extends RefCounted
## Shinjuku at dusk, painted by code: the lit canyon of a side street, its houses, what stands on it, and the wreckage.
## Paint functions run once each into a small picture, see Arena; draw functions run every frame.

const Shape := preload("res://scripts/shape.gd")
const INK := Color("15121f")
const NEON := [Color("ff3b4e"), Color("ffd23f"), Color("35d6ff"), Color("ff5fb0"), Color("4dff9e"), Color("f6f2ff")]
const DARK := [Color("7a0f22"), Color("8a4a08"), Color("0c3d78"), Color("7a1458"), Color("0b5a3c"), Color("34304e")]
const FAR := Vector2(500, 326)   ## where the street vanishes
## Each letter in strokes on a 10 by 10 field, so no font is needed.
const KANA := {
	"カ": [[1, 3, 9, 3, 8, 9, 6.5, 8.5], [4.5, 0.5, 4, 5, 1, 9.5]],
	"ラ": [[2, 1, 8, 1], [1, 4, 9, 4, 7, 7.5, 3, 9.5]],
	"オ": [[1, 3, 9, 3], [6, 0.5, 6, 9, 4.5, 8.5], [6, 3, 1, 8.5]],
	"ケ": [[3.5, 0.5, 1, 5], [3, 3, 9.5, 3], [6.5, 3, 6, 6.5, 3.5, 9.5]],
	"メ": [[8, 0.5, 5, 6, 1, 9.5], [2, 3, 8, 8]],
	"ン": [[1.5, 1.5, 4, 3], [1.5, 9, 6, 7.5, 9, 2.5]],
	"ホ": [[1, 3, 9, 3], [5, 0.5, 5, 9.5], [3, 5, 1, 8], [7, 5, 9, 8]],
	"テ": [[2, 1, 8, 1], [1, 4, 9, 4], [5, 4, 5, 7, 3, 9.5]],
	"ル": [[3.5, 1, 3, 6, 1, 9.5], [6, 1, 6, 9, 9.5, 6]],
	"バ": [[3.5, 3, 1, 9], [6, 3, 9, 9], [7, 0.5, 8, 2], [9, 0, 10, 1.5]],
	"サ": [[0.5, 3.5, 9.5, 3.5], [3, 1, 3, 6], [7, 0.5, 7, 6, 4.5, 9.5]],
	"ウ": [[5, 0.5, 5, 2.5], [1.5, 5.5, 1.5, 2.8, 8.5, 2.8, 7.5, 7, 4, 9.5]],
	"ナ": [[1, 3.5, 9, 3.5], [5.5, 0.5, 5, 6, 2.5, 9.5]],
	"ゲ": [[3.5, 0.5, 1, 5], [3, 3, 8.5, 3], [6, 3, 5.5, 6.5, 3, 9.5], [8, 0, 9, 1.6], [9.6, 0, 10.4, 1.4]],
	"ム": [[4.5, 0.5, 2, 8.5, 9, 7.8], [6.8, 5.5, 9.5, 9.5]],
	"ス": [[1.5, 1.5, 8, 1.5, 5.5, 5.5, 1, 9.5], [5.8, 5.5, 9.3, 9.3]],
	"シ": [[2, 1, 4, 2.2], [1, 4, 3, 5.2], [1.5, 9, 6, 7.5, 9, 2.5]],
	"ー": [[1, 5, 9, 5]], "|": [[5, 0.5, 5, 9.5]],
}
const WORDS := ["カラオケ", "ラーメン", "ホテル", "サウナ", "ゲーム", "スシ", "バー"]
## Where each thing lies in the picture of props, and how far its foot is from the cell's top left corner.
const CELLS := {
	"karaoke": Rect2(0, 0, 220, 170), "ramen": Rect2(220, 0, 220, 170), "gate": Rect2(440, 0, 300, 260),
	"vending": Rect2(0, 180, 60, 90), "neon": Rect2(60, 180, 60, 120), "lamp": Rect2(120, 180, 70, 165), "bike": Rect2(190, 180, 80, 52),
	"arcade": Rect2(0, 340, 220, 250), "sushi": Rect2(220, 420, 220, 170),
	"sign": Rect2(280, 180, 80, 40), "pole": Rect2(280, 224, 100, 24), "slab": Rect2(380, 180, 60, 44), "scrap_bike": Rect2(280, 252, 80, 48), "vend": Rect2(360, 252, 80, 48)}
const PROPS := Vector2i(740, 600)
const SIDE := 240.0        ## how wide the houses at both ends are drawn
const DEEP := 300.0


static func _fill(n: CanvasItem, pts: Array, c: Color, line := 0.0) -> void:
	Shape.fill(n, PackedVector2Array(pts), c, line, INK)


static func word(n: CanvasItem, s: String, at: Vector2, size: float, c: Color, down: bool, thick := 0.14) -> void:
	var step := (Vector2(0, 1) if down else Vector2(1, 0)) * size * 1.12
	for i in s.length():
		for line in KANA["|" if down and s[i] == "ー" else s[i]]:
			var pts := PackedVector2Array()
			for k in range(0, line.size(), 2):
				pts.append(at + step * i + Vector2(line[k], line[k + 1]) * size / 10.0)
			n.draw_polyline(pts, c, maxf(1.0, size * thick))


## A lit board: dark frame, coloured face, light letters or the other way round.
static func board(n: CanvasItem, r: Rect2, s: String, hue: int, down: bool, lit := true) -> void:
	var bright: Color = NEON[hue]
	var face: Color = bright if lit else DARK[hue].darkened(0.25)
	var ink: Color = (DARK[hue].darkened(0.3) if hue in [1, 5] else Color.WHITE) if lit else bright.lightened(0.25)
	n.draw_rect(r.grow(1.5), INK)
	n.draw_rect(r, face)
	n.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, r.size.y * 0.05))), face.lightened(0.45))
	n.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.86, 0), Vector2(r.size.x * 0.14, r.size.y)), Color(face.darkened(0.3), 0.55))
	var room := (r.size.y if down else r.size.x) * 0.92
	var size := minf(room / (s.length() * 1.12), (r.size.x if down else r.size.y) * 0.72)
	var span := size * (s.length() * 1.12 - 0.12)
	var at := r.get_center() - (Vector2(size, span) if down else Vector2(span, size)) / 2.0
	word(n, s, at, size, ink, down)


# ---- the far layers, 1000 by 560 ---------------------------------------------
static func sky(n: Node2D) -> void:
	var steps := [Color("2b3f78"), Color("4a64a4"), Color("7b8fc4"), Color("b7a8cc"), Color("f0b9a8"), Color("ffd9a6")]
	for y in range(0, 560, 2):
		var u := clampf(y / 330.0, 0.0, 0.999) * (steps.size() - 1)
		n.draw_rect(Rect2(0, y, 1000, 2), steps[int(u)].lerp(steps[int(u) + 1], roundf((u - int(u)) * 5.0) / 5.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 40:
		var w := rng.randf_range(40, 170)
		n.draw_rect(Rect2(floorf(rng.randf() * 1000), floorf(rng.randf_range(60, 290)), w, 2), Color(1, 0.86, 0.84, rng.randf_range(0.06, 0.2)))
	for i in 22:  # roofs far behind
		var w := rng.randf_range(24, 60)
		var tall := rng.randf_range(50, 130)
		var x := floorf(i * 48.0 + rng.randf_range(-10, 10))
		n.draw_rect(Rect2(x, FAR.y - tall, w, tall + 20), Color("6d72a4").lerp(Color("5a5c90"), rng.randf()))
		for j in 10:
			n.draw_rect(Rect2(floorf(x + 3 + rng.randf() * (w - 8)), floorf(FAR.y - tall + 5 + rng.randf() * (tall - 8)), 3, 2), Color("ffdca0", 0.6))
	# the tower at the end of the street
	n.draw_rect(Rect2(472, 40, 74, 290), Color("20243c"))
	n.draw_rect(Rect2(472, 40, 26, 290), Color("343a5a"))
	for y in range(52, 214, 6):
		n.draw_rect(Rect2(500, y, 42, 3), Color("a9c4ea") if y % 18 else Color("e6f0ff"))
	n.draw_rect(Rect2(452, 218, 104, 112), Color("7780a4"))
	n.draw_rect(Rect2(452, 218, 104, 4), Color("c3c9e0"))
	for y in range(230, 322, 8):
		n.draw_rect(Rect2(456, y, 96, 1), Color("5a628a"))
	n.draw_rect(Rect2(466, 238, 28, 34), Color("a83048"))
	n.draw_rect(Rect2(470, 242, 20, 20), Color("ffb0a0"))
	board(n, Rect2(502, 240, 40, 13), "ホテル", 0, false)
	n.draw_rect(Rect2(502, 260, 40, 24), Color("d8ecff"))
	# a great lizard looks over its roof
	var o := Vector2(466, 218)
	_fill(n, [o + Vector2(-16, 0), o + Vector2(-20, -16), o + Vector2(-12, -34), o + Vector2(2, -40), o + Vector2(16, -36), o + Vector2(28, -28), o + Vector2(29, -22), o + Vector2(14, -19), o + Vector2(26, -14), o + Vector2(14, -9), o + Vector2(16, 0)], Color("2b2f3c"))
	_fill(n, [o + Vector2(-16, 0), o + Vector2(-20, -16), o + Vector2(-12, -34), o + Vector2(-4, -36), o + Vector2(-8, -16), o + Vector2(-4, 0)], Color("4c5268"))
	for i in 5:
		_fill(n, [o + Vector2(-18 + i * 3, -14 - i * 5), o + Vector2(-26 + i * 4, -20 - i * 5), o + Vector2(-15 + i * 3, -20 - i * 5)], Color("5e657e"))
	for i in 4:
		n.draw_rect(Rect2(o + Vector2(14 + i * 3, -20), Vector2(1.5, 3)), Color("fff6e0"))
	n.draw_rect(Rect2(o + Vector2(8, -31), Vector2(4, 2)), Color("ffd23f"))


## House fronts on both sides, each step nearer, bigger and fuller of signs.
static func canyon(n: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var steps := [54.0, 74.0, 100.0, 134.0, 178.0, 236.0, 312.0, 420.0, 520.0]
	for i in steps.size() - 1:
		for s in [-1.0, 1.0]:
			var a: float = steps[i]
			var b: float = steps[i + 1]
			var k := i / 7.0
			var tall: float = 1.02 + 0.22 * rng.randf()
			var wall: Color = [Color("4a4468"), Color("5c5470"), Color("3d3c5e"), Color("6a5a68")][rng.randi() % 4].darkened(0.1 + 0.18 * k)
			var edge := func(d: float, u: float) -> Vector2: return FAR + Vector2(s * d, lerpf(-d * tall - 14.0, d * 0.14 + 6.0, u))
			_fill(n, [edge.call(a, 0.0), edge.call(b, 0.0), edge.call(b, 1.0), edge.call(a, 1.0)], wall)
			for row in 9:  # windows
				var u0 := 0.05 + row * 0.085
				var warm: Color = [Color("ffe2a4"), Color("bcd8ff"), Color("2a2a46")][rng.randi() % 3]
				for c in 3:
					var d0 := lerpf(a, b, 0.1 + c * 0.3)
					var d1 := lerpf(a, b, 0.32 + c * 0.3)
					_fill(n, [edge.call(d0, u0), edge.call(d1, u0), edge.call(d1, u0 + 0.045), edge.call(d0, u0 + 0.045)], Color(warm, 0.85 if rng.randf() < 0.7 else 0.25))
			# shop fronts, wide open and bright
			var hue := rng.randi() % 6
			_fill(n, [edge.call(a, 0.86), edge.call(b, 0.86), edge.call(b, 0.99), edge.call(a, 0.99)], Color("ffe6b4"))
			_fill(n, [edge.call(a, 0.8), edge.call(b, 0.8), edge.call(b, 0.865), edge.call(a, 0.865)], NEON[hue])
			n.draw_line(edge.call(b, 0.0), edge.call(b, 1.0), wall.darkened(0.45), 1.5 + k * 2.0)
			n.draw_line(edge.call(a, 0.0), edge.call(b, 0.0), wall.lightened(0.25), 1.5)
			for q in 2 + int(k * 2.0):  # signs that stick out over the street
				var d := lerpf(a, b, 0.25 + 0.5 * rng.randf())
				var wide := 5.0 + d * 0.075
				var high: float = wide * rng.randf_range(2.6, 4.2)
				var at: Vector2 = edge.call(d, 0.12 + q * 0.2 + rng.randf() * 0.05)
				var s_word: String = WORDS[rng.randi() % WORDS.size()]
				var r := Rect2((at + Vector2(-wide if s > 0.0 else 0.0, 0)).floor(), Vector2(wide, high).floor())
				board(n, r, s_word, rng.randi() % 6, true, rng.randf() < 0.75)
	for y in range(int(FAR.y) - 40, int(FAR.y) + 30, 2):  # light hanging in the haze at the end
		var u := 1.0 - absf(y - FAR.y) / 40.0
		n.draw_rect(Rect2(FAR.x - 130, y, 260, 2), Color(1.0, 0.72, 0.56, maxf(0.0, u) * 0.22))
	n.draw_rect(Rect2(0, FAR.y + 14, 1000, 240), Color("4c4458"))
	for i in 30:
		n.draw_rect(Rect2(floorf(rng.randf() * 1000), floorf(FAR.y + 18 + i * 3), 20 + rng.randf() * 60, 1), Color("ffb48c", 0.28))


## People out for the evening. They keep well back.
static func crowd(n: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for layer in 3:
		for i in 46 - layer * 8:
			var k := 0.55 + layer * 0.28
			var p := Vector2(rng.randf() * 1000, FAR.y + 24 + layer * 9 + rng.randf_range(-2, 2)).floor()
			var c: Color = [Color("2a2840"), Color("38344e"), Color("222036"), Color("7a3440"), Color("8a7a68"), Color("3c4c78")][rng.randi() % 6].lightened(0.12 - layer * 0.06)
			var tall := 26.0 * k * rng.randf_range(0.9, 1.1)
			n.draw_rect(Rect2(p + Vector2(-3 * k, -tall * 0.45), Vector2(2.6 * k, tall * 0.45)), c.darkened(0.35))
			n.draw_rect(Rect2(p + Vector2(0.6 * k, -tall * 0.45), Vector2(2.6 * k, tall * 0.42)), c.darkened(0.35))
			n.draw_rect(Rect2(p + Vector2(-4 * k, -tall * 0.84), Vector2(8 * k, tall * 0.44)), c)
			n.draw_circle(p + Vector2(0, -tall * 0.93), 2.9 * k, Color("241c28"))
			if rng.randf() < 0.3:
				n.draw_rect(Rect2(p + Vector2(4 * k, -tall * 0.5), Vector2(3 * k, 4 * k)), Color("d8c8a8"))


# ---- the street itself, in world units ----------------------------------------
## The floor from one end to the other: a worn kerb line, then paving that runs towards the eye.
static func floor_of(n: Node2D, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var wide := (h + SIDE) * 2.0
	n.draw_rect(Rect2(0, 0, wide, DEEP), Color("3b3750"))
	var y := 0.0
	var row := 0
	while y < DEEP:
		var tall := 9.0 + row * 4.0
		var long := 34.0 + row * 9.0
		var x := -long * (0.5 if row % 2 else 0.0)
		while x < wide:
			var c := Color("7d7488").lerp(Color("2e2a42"), clampf(y / 210.0, 0, 1)).lightened(rng.randf_range(0, 0.07))
			n.draw_rect(Rect2(floorf(x) + 1, floorf(y) + 1, long - 2, tall - 2), c)
			n.draw_rect(Rect2(floorf(x) + 1, floorf(y) + 1, long - 2, 1), c.lightened(0.16))
			x += long
		y += tall
		row += 1
	for i in 60:  # neon on damp stone
		var c: Color = NEON[rng.randi() % 5]
		n.draw_rect(Rect2(floorf(rng.randf() * wide), floorf(8 + rng.randf() * 150), 24 + rng.randf() * 70, 2), Color(c, 0.16))
	for x in range(60, int(wide), 330):  # yellow guide blocks for the blind
		for i in 9:
			n.draw_rect(Rect2(x + i * 11, 11, 9, 8), Color("d8a63a"))
			n.draw_rect(Rect2(x + i * 11 + 2, 13, 5, 1), Color("ffdf80"))
	n.draw_rect(Rect2(0, 0, wide, 3), Color("f0dcd0"))
	n.draw_rect(Rect2(0, 3, wide, 2), Color("5a5068"))


## The two houses that close the street. 480 by 640, the left one first, ground at the bottom.
static func ends(n: Node2D) -> void:
	for i in 2:
		var x := i * SIDE
		var wall := Color("4b4560") if i == 0 else Color("3f4262")
		n.draw_rect(Rect2(x, 0, SIDE, 640), wall)
		for y in range(20, 480, 46):
			for c in 5:
				var lit: bool = (y * 7 + c * 13 + i * 5) % 4 > 0
				n.draw_rect(Rect2(x + 12 + c * 45, y, 34, 26), INK)
				n.draw_rect(Rect2(x + 14 + c * 45, y + 2, 30, 22), Color("ffe0a0") if lit else Color("23233c"))
				if lit:
					n.draw_rect(Rect2(x + 14 + c * 45, y + 2, 30, 6), Color("fff4d4"))
			n.draw_rect(Rect2(x, y + 34, SIDE, 3), wall.darkened(0.3))
		board(n, Rect2(x + 6, 486, SIDE - 12, 40), ["ゲームバー", "カラオケ"][i], [2, 0][i], false)
		n.draw_rect(Rect2(x + 6, 532, SIDE - 12, 108), INK)
		for y in range(536, 638, 7):  # the shutter is down
			n.draw_rect(Rect2(x + 10, y, SIDE - 20, 5), Color("8a86a0"))
			n.draw_rect(Rect2(x + 10, y, SIDE - 20, 1), Color("c4c0d4"))
		var inner := x + SIDE - 40 if i == 0 else x + 8
		board(n, Rect2(inner, 250, 32, 200), ["ラーメン", "サウナ"][i], [1, 4][i], true)
		n.draw_rect(Rect2(x + SIDE - 4 if i == 0 else x, 0, 4, 640), INK)


# ---- things that break ---------------------------------------------------------
static func _foot(what: String) -> Vector2:
	return CELLS[what].position + Vector2(CELLS[what].size.x / 2.0, CELLS[what].size.y - 6.0)


static func props(n: Node2D) -> void:
	_booth(n, _foot("karaoke"), 0)
	_booth(n, _foot("ramen"), 1)
	_booth(n, _foot("sushi"), 2)
	_arcade(n, _foot("arcade"))
	_gate(n, _foot("gate"))
	_vending(n, _foot("vending"))
	var o := _foot("neon")
	n.draw_rect(Rect2(o + Vector2(-15, -7), Vector2(30, 7)), INK)
	n.draw_rect(Rect2(o + Vector2(-13, -5), Vector2(26, 3)), Color("8a86a0"))
	board(n, Rect2(o + Vector2(-13, -102), Vector2(26, 94)), "サウナ", 3, true)
	o = _foot("lamp")
	n.draw_rect(Rect2(o + Vector2(-8, -8), Vector2(16, 8)), INK)
	n.draw_rect(Rect2(o + Vector2(-3.5, -150), Vector2(7, 146)), INK)
	n.draw_rect(Rect2(o + Vector2(-2, -148), Vector2(4, 142)), Color("5c6484"))
	n.draw_rect(Rect2(o + Vector2(-2, -148), Vector2(1, 142)), Color("aab4d4"))
	for s in [-1, 1]:  # paper banners, and a lamp each
		board(n, Rect2(o + Vector2(-21 if s < 0 else 5, -122), Vector2(16, 40)), "バー" if s < 0 else "スシ", 0 if s < 0 else 5, true)
		n.draw_line(o + Vector2(0, -148), o + Vector2(s * 20, -148), INK, 4.0)
		n.draw_rect(Rect2(o + Vector2(s * 20 - 6, -150), Vector2(12, 9)), INK)
		n.draw_rect(Rect2(o + Vector2(s * 20 - 4, -146), Vector2(8, 4)), Color("fff6d0"))
	_bike(n, _foot("bike"), 1.0)
	# wreckage: gripped at its left end
	board(n, Rect2(CELLS.sign.position + Vector2(7, 9), Vector2(66, 22)), "カラオケ", 0, false)
	n.draw_line(CELLS.sign.position + Vector2(30, 9), CELLS.sign.position + Vector2(36, 18), INK, 1.5)
	var p: Vector2 = CELLS.pole.position + Vector2(8, 12)
	n.draw_line(p, p + Vector2(84, 0), INK, 8.0)
	n.draw_line(p + Vector2(1, 0), p + Vector2(83, 0), Color("7d86a8"), 5.0)
	n.draw_line(p + Vector2(1, -1.4), p + Vector2(83, -1.4), Color("cdd6ee"), 1.4)
	_fill(n, [p + Vector2(80, -4), p + Vector2(91, -8), p + Vector2(87, 1), p + Vector2(92, 6), p + Vector2(80, 4)], Color("7d86a8"), 3.0)
	p = CELLS.slab.position + Vector2(6, 6)
	_fill(n, [p + Vector2(0, 8), p + Vector2(12, 1), p + Vector2(34, 0), p + Vector2(47, 9), p + Vector2(44, 25), p + Vector2(28, 32), p + Vector2(8, 28)], Color("8d8798"), 4.0)
	_fill(n, [p + Vector2(0, 8), p + Vector2(12, 1), p + Vector2(34, 0), p + Vector2(40, 5), p + Vector2(14, 9), p + Vector2(4, 16)], Color("c2bccb"))
	for rod in [[44, 12, 53, 8], [43, 20, 52, 22]]:
		n.draw_line(p + Vector2(rod[0], rod[1]), p + Vector2(rod[2], rod[3]), Color("a4553c"), 2.0)
	_bike(n, CELLS.scrap_bike.position + Vector2(40, 42), 0.95)
	p = CELLS.vend.position + Vector2(4, 5)
	n.draw_rect(Rect2(p, Vector2(72, 38)), INK)
	n.draw_rect(Rect2(p + Vector2(2, 2), Vector2(68, 34)), Color("d8344a"))
	n.draw_rect(Rect2(p + Vector2(2, 2), Vector2(68, 5)), Color("ff8088"))
	n.draw_rect(Rect2(p + Vector2(8, 10), Vector2(38, 22)), Color("dff2ff"))
	for i in 10:
		n.draw_rect(Rect2(p + Vector2(11 + i % 5 * 7, 13 + i / 5 * 9), Vector2(5, 7)), NEON[(i * 2 + i / 5) % 5])
	n.draw_rect(Rect2(p + Vector2(52, 14), Vector2(12, 14)), INK)


static func _booth(n: Node2D, o: Vector2, kind: int) -> void:
	var wall: Color = [Color("5a2f58"), Color("7a4630"), Color("28507a")][kind]
	n.draw_rect(Rect2(o + Vector2(-96, -106), Vector2(192, 106)), INK)
	n.draw_rect(Rect2(o + Vector2(-93, -104), Vector2(186, 102)), wall)
	n.draw_rect(Rect2(o + Vector2(-93, -104), Vector2(5, 102)), wall.lightened(0.25))
	# lit inside
	n.draw_rect(Rect2(o + Vector2(-82, -62), Vector2(164, 58)), INK)
	n.draw_rect(Rect2(o + Vector2(-80, -60), Vector2(160, 54)), Color("ffcf86"))
	n.draw_rect(Rect2(o + Vector2(-80, -60), Vector2(160, 10)), Color("fff0c4"))
	if kind == 0:
		for i in 4:  # doors to the singing rooms
			var x := -76 + i * 39
			n.draw_rect(Rect2(o + Vector2(x, -48), Vector2(34, 42)), DARK[[2, 3, 0, 4][i]])
			n.draw_rect(Rect2(o + Vector2(x + 6, -42), Vector2(22, 16)), NEON[[2, 3, 1, 4][i]].lightened(0.2))
			n.draw_circle(o + Vector2(x + 28, -20), 1.6, Color("ffe8a0"))
	else:
		n.draw_rect(Rect2(o + Vector2(-80, -26), Vector2(160, 20)), Color("8c4a2c"))  # the counter
		n.draw_rect(Rect2(o + Vector2(-80, -28), Vector2(160, 4)), Color("e0a060"))
		for i in 4:
			var b := o + Vector2(-58 + i * 38, -30)
			_fill(n, [b + Vector2(-8, -5), b + Vector2(8, -5), b + Vector2(4, 1), b + Vector2(-4, 1)], Color("d8344a"), 2.0)
			n.draw_line(b + Vector2(-2, -9), b + Vector2(-3, -15), Color(1, 1, 1, 0.6), 1.5)
			n.draw_line(b + Vector2(2, -8), b + Vector2(4, -16), Color(1, 1, 1, 0.5), 1.5)
		for i in 6:  # cloth over the opening
			n.draw_rect(Rect2(o + Vector2(-80 + i * 27, -62), Vector2(25, 17)), Color("b02434") if kind == 1 else Color("1c3c7c"))
			n.draw_rect(Rect2(o + Vector2(-72 + i * 27, -57), Vector2(9, 7)), Color("fff0dc"))
	board(n, Rect2(o + Vector2(-88, -98), Vector2(176, 30)), ["カラオケ", "ラーメン", "スシ"][kind], [3, 1, 2][kind], false)
	for i in 15:  # bulbs round the board
		n.draw_circle(o + Vector2(-86 + i * 12.3, -66), 1.7, Color("fff4c0"))
	# the roof people stand on
	n.draw_rect(Rect2(o + Vector2(-102, -113), Vector2(204, 10)), INK)
	n.draw_rect(Rect2(o + Vector2(-100, -112), Vector2(200, 7)), Color("a49cb8"))
	n.draw_rect(Rect2(o + Vector2(-100, -112), Vector2(200, 2)), Color("f2ecff"))
	for s in [-1, 1]:  # lanterns
		var l := o + Vector2(s * 88, -48)
		n.draw_rect(Rect2(l + Vector2(-6, -9), Vector2(12, 19)), INK)
		n.draw_rect(Rect2(l + Vector2(-5, -7), Vector2(10, 15)), Color("ff4a3c"))
		n.draw_rect(Rect2(l + Vector2(-2, -5), Vector2(4, 11)), Color("ffc890"))


## Two floors of games.
static func _arcade(n: Node2D, o: Vector2) -> void:
	n.draw_rect(Rect2(o + Vector2(-96, -192), Vector2(192, 192)), INK)
	n.draw_rect(Rect2(o + Vector2(-93, -190), Vector2(186, 188)), Color("3a3470"))
	n.draw_rect(Rect2(o + Vector2(-93, -190), Vector2(5, 188)), Color("6a62b0"))
	for i in 4:  # upstairs
		var w := Rect2(o + Vector2(-82 + i * 42, -146), Vector2(36, 34))
		n.draw_rect(w.grow(2), INK)
		n.draw_rect(w, Color("bfe4ff") if i % 2 else Color("ffd9a0"))
		n.draw_rect(Rect2(w.position, Vector2(36, 8)), Color.WHITE)
		n.draw_rect(Rect2(w.position + Vector2(10 + i * 3, 14), Vector2(9, 20)), Color("3a3458"))
	n.draw_rect(Rect2(o + Vector2(-96, -108), Vector2(192, 6)), INK)
	board(n, Rect2(o + Vector2(-88, -100), Vector2(176, 28)), "ゲーム", 4, false)
	n.draw_rect(Rect2(o + Vector2(-84, -66), Vector2(168, 62)), INK)
	n.draw_rect(Rect2(o + Vector2(-82, -64), Vector2(164, 58)), Color("6a4ac8"))
	for i in 5:  # cabinets, each with a lit screen
		var c := o + Vector2(-76 + i * 32, -54)
		n.draw_rect(Rect2(c, Vector2(24, 48)), INK)
		n.draw_rect(Rect2(c + Vector2(2, 2), Vector2(20, 44)), DARK[(i + 2) % 5])
		n.draw_rect(Rect2(c + Vector2(4, 6), Vector2(16, 13)), NEON[(i + 1) % 5].lightened(0.3))
		n.draw_rect(Rect2(c + Vector2(4, 24), Vector2(16, 5)), Color("d8d0e4"))
	board(n, Rect2(o + Vector2(-60, -184), Vector2(120, 30)), "ゲームバー", 0, false)
	n.draw_rect(Rect2(o + Vector2(-102, -197), Vector2(204, 10)), INK)
	n.draw_rect(Rect2(o + Vector2(-100, -196), Vector2(200, 7)), Color("a49cb8"))
	n.draw_rect(Rect2(o + Vector2(-100, -196), Vector2(200, 2)), Color("f2ecff"))


static func _gate(n: Node2D, o: Vector2) -> void:
	for s in [-1, 1]:
		var x: float = s * 120
		n.draw_rect(Rect2(o + Vector2(x - 11, -10), Vector2(22, 10)), INK)
		n.draw_rect(Rect2(o + Vector2(x - 8, -170), Vector2(16, 168)), INK)
		n.draw_rect(Rect2(o + Vector2(x - 6, -170), Vector2(12, 164)), Color("b8263a"))
		n.draw_rect(Rect2(o + Vector2(x - 6, -170), Vector2(3, 164)), Color("ff7078"))
		for y in range(-150, -10, 14):
			n.draw_circle(o + Vector2(x + 1, y), 2.0, Color("ffe9a0"))
	n.draw_rect(Rect2(o + Vector2(-135, -204), Vector2(270, 50)), INK)
	n.draw_rect(Rect2(o + Vector2(-132, -196), Vector2(264, 39)), Color("b8263a"))
	board(n, Rect2(o + Vector2(-104, -194), Vector2(208, 34)), "ゲームバー", 1, false)
	for i in 22:
		n.draw_circle(o + Vector2(-127 + i * 12.1, -156), 1.8, Color("fff4c0"))
	n.draw_rect(Rect2(o + Vector2(-137, -207), Vector2(274, 10)), INK)
	n.draw_rect(Rect2(o + Vector2(-135, -206), Vector2(270, 7)), Color("d8d0e4"))
	n.draw_rect(Rect2(o + Vector2(-135, -206), Vector2(270, 2)), Color.WHITE)


static func _vending(n: Node2D, o: Vector2) -> void:
	n.draw_rect(Rect2(o + Vector2(-22, -76), Vector2(44, 76)), INK)
	n.draw_rect(Rect2(o + Vector2(-20, -74), Vector2(40, 71)), Color("d8344a"))
	n.draw_rect(Rect2(o + Vector2(-20, -74), Vector2(4, 71)), Color("ff8088"))
	n.draw_rect(Rect2(o + Vector2(-14, -68), Vector2(30, 38)), INK)
	n.draw_rect(Rect2(o + Vector2(-13, -67), Vector2(28, 36)), Color("dff2ff"))
	for i in 12:
		n.draw_rect(Rect2(o + Vector2(-11 + i % 4 * 6.5, -64 + i / 4 * 11), Vector2(4.5, 8)), NEON[(i * 2 + i / 4) % 5])
	n.draw_rect(Rect2(o + Vector2(-13, -20), Vector2(20, 9)), INK)
	n.draw_rect(Rect2(o + Vector2(11, -26), Vector2(4, 9)), Color("fff0b0"))


static func _bike(n: Node2D, o: Vector2, k: float) -> void:
	var at := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	for x in [-20, 20]:
		n.draw_arc(at.call(x, -13), 12.0 * k, 0, TAU, 20, INK, 5.0)
		n.draw_arc(at.call(x, -13), 12.0 * k, 0, TAU, 20, Color("a8b0c8"), 1.8)
		for i in 3:
			var v := Vector2.from_angle(i * PI / 3.0) * 11.0 * k
			n.draw_line(at.call(x, -13) - v, at.call(x, -13) + v, Color("8890a8", 0.8), 0.8)
	for pass_no in 2:
		var c: Color = INK if pass_no == 0 else Color("2fb8a0")
		var w := 5.5 if pass_no == 0 else 2.6
		for l in [[-20, -13, -2, -13], [-2, -13, 14, -30], [14, -30, -9, -29], [-9, -29, -2, -13], [-20, -13, -9, -29], [20, -13, 13, -36], [13, -36, 21, -38], [-9, -29, -10, -35]]:
			n.draw_line(at.call(l[0], l[1]), at.call(l[2], l[3]), c, w)
	n.draw_rect(Rect2(at.call(-16, -37), Vector2(12, 3.5) * k), INK)


# ---- drawn every frame ---------------------------------------------------------
static func standing(ci: CanvasItem, tex: Texture2D, world, clock: float) -> void:
	for p in world.props:
		var c: Rect2 = CELLS[p.kind]
		var jolt := Vector2(sin(clock * 2.6) * p.flash * 0.35, 0)
		var at := Rect2(Vector2(p.x - c.size.x / 2.0, 6.0 - c.size.y) + jolt, c.size)
		ci.draw_texture_rect_region(tex, at, c, Color(2.2, 2.2, 2.2) if p.flash > 5 else Color.WHITE)
		var left: float = p.hp / p.full
		var row: Dictionary = world.t.scrap.props[p.kind]
		for i in 0 if left > 0.99 else 2 if left > 0.66 else 5 if left > 0.33 else 9:
			var q := Vector2(p.x + (fmod(i * 0.618 + 0.3, 1.0) - 0.5) * row.wide * 0.8, -row.tall * (0.15 + fmod(i * 0.377 + 0.5, 1.0) * 0.75)) + jolt
			if row.has("parts") and absf(q.x - p.x) < 108.0:
				q.y = -row.tall + 12.0 + i * 3.0
			var way := Vector2.from_angle(i * 2.4) * minf(16.0, row.wide * 0.3)
			ci.draw_polyline(PackedVector2Array([q - way, q + way.orthogonal() * 0.3, q + way * 0.4, q + way]), INK, 2.4)
			ci.draw_line(q, q + way.orthogonal() * 0.7, INK, 1.6)


## A piece of wreckage. at: where it is gripped if held, else its middle.
static func scrap(ci: CanvasItem, tex: Texture2D, screen: Transform2D, kind: String, at: Vector2, turn: float, held: bool, face := 1.0) -> void:
	var c: Rect2 = CELLS["scrap_bike" if kind == "bike" else kind]
	ci.draw_set_transform_matrix(screen * Transform2D(turn, Vector2(1, face), 0.0, at))
	ci.draw_texture_rect_region(tex, Rect2(Vector2(-12.0, -c.size.y / 2.0) if held else -c.size / 2.0, c.size), c)
	ci.draw_set_transform_matrix(screen)
