# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Light: Gozo's orbs, explosions and the upgrade lights. Only draws.

const Shape := preload("res://scripts/shape.gd")
const BLUE := [Color("0a1cb4"), Color("1f54f0"), Color("9cc8ff")]
const RED := [Color("e01828"), Color("ff6a4a"), Color("fff0e0")]
const PURPLE := [Color("8a18d8"), Color("e060ff"), Color("fff0ff")]
const LIGHT := {"might": [Color("f09018"), Color("ffd850"), Color("fffbe0")], "armor": [Color("10a890"), Color("60f0d0"), Color("f0fffa")]}


## Energy stays on the striking hand. Only the two colors orbiting it come together.
static func fist(ci: CanvasItem, p: Vector2, color: String, phase: float, clock: float) -> void:
	if color == "purple":
		if phase < 1.0:
			merging(ci, p, phase, 0.0, clock)
		else:
			purple(ci, p, 19.0 + 7.0 * (phase - 1.0), clock)
		return
	var pull := color == "blue"
	var pal := BLUE if pull else RED
	var u := minf(phase, 1.0)
	field(ci, p, 22 + 20 * u, pal, 1 if pull else -1, clock * 1.6)
	ball(ci, p, 4 + 8 * u, pal, clock)


## The curve stays visible for a few frames after Red rounds the far shoulder.
static func returning(ci: CanvasItem, p: Vector2, s: Dictionary, clock: float) -> void:
	var row: Dictionary = s.loop.row
	var tail := p
	for i in s.loop.trail.size():
		var q: Vector2 = s.loop.trail[-1 - i]
		var k: float = 1.0 - i / 15.0
		ci.draw_line(tail, q, Color(RED[0], k * 0.6), 23 * k)
		ci.draw_line(tail, q, Color(RED[2], k), 5 * k)
		tail = q
	ball(ci, p, 18, RED, clock)
	if s.has("caught"):
		var left := clampf((s.life - s.age) / row.wait, 0.0, 1.0)
		ci.draw_arc(p, 29, -PI / 2, -PI / 2 + TAU * left, 36, RED[2], 3)


## Black fissures radiate along the punch, with a red rim and a white centre.
static func pulse(ci: CanvasItem, p: Vector2, dir: int, u: float) -> void:
	var spread := 1.0 - pow(1.0 - u, 4)
	var fade := 1.0 - u * u
	for i in 8:
		var ray := Vector2.from_angle(i * PI / 4 + 0.19 + 0.12 * sin(i * 4)) * Vector2(dir * 1.36, 0.82)
		var prev := p
		for j in range(1, 8):
			var tip := p + (ray * j * (12 + 4 * cos(i * 5)) + ray.orthogonal() * sin(i + j * 2.5) * 9) * spread
			var width := (8 - j) * fade
			ci.draw_line(prev, tip, Color("ff1738", fade), width * 1.5)
			ci.draw_line(prev, tip, Color("100719", fade), width * 0.95)
			prev = tip
	Shape.circle(ci, p, 15 * fade, Color("160417", fade))
	Shape.circle(ci, p, 7 * fade, Color(Color.WHITE, fade))


## A soft ball of light, white in the middle.
static func ball(ci: CanvasItem, p: Vector2, r: float, pal: Array, clock: float) -> void:
	var beat := 1.0 + sin(clock * 0.5) * 0.07
	for i in 6:
		Shape.circle(ci, p, r * beat * (2.0 - i * 0.22), Color(pal[0], 0.10 + i * 0.025))
	Shape.circle(ci, p, r * 0.78 * beat, Color(pal[0], 0.9))
	Shape.circle(ci, p, r * 0.52 * beat, pal[1])
	Shape.circle(ci, p, r * 0.28 * beat, pal[2])
	for side in 0 if pal == BLUE else 2:  # the blue one stays dark and plain
		var start := clock * 0.14 + side * PI
		ci.draw_arc(p, r * (1.18 + 0.12 * sin(start)), start, start + 2.1, 16, Color(pal[2], 0.85), 1.7)
	Shape.circle(ci, p, r * (0.1 if pal == BLUE else 0.16), Color.WHITE)
	for i in 2:  # a glint across it
		var d := Vector2.from_angle(clock * 0.03 + i * PI / 2.0) * r * (1.5 - i * 0.5)
		ci.draw_line(p - d, p + d, Color(pal[2], 0.55), 1.5)


## Streaks that fall into it (way 1) or fly out of it (way -1).
static func field(ci: CanvasItem, p: Vector2, r: float, pal: Array, way: int, clock: float) -> void:
	for i in 22:
		var u := fmod(clock * 0.022 + i * 0.618, 1.0)
		var far := 1.0 - u if way > 0 else u
		var a := i * 2.4 + (far * 1.6 if way > 0 else 0.0)
		var q := p + Vector2.from_angle(a) * r * far
		var tail := p + Vector2.from_angle(a + (0.14 if way > 0 else 0.0)) * r * minf(1.0, far + 0.12 * way)
		ci.draw_line(q, tail, Color(pal[1], sin(u * PI) * 0.75), 2.5)
	for i in 3:
		var u := fmod(clock * 0.018 + i / 3.0, 1.0)
		ci.draw_arc(p, r * (1.0 - u if way > 0 else u), 0, TAU, 36, Color(pal[1], sin(u * PI) * 0.3), 2.0)


## A whirlpool the size of the orb's reach. way 1: arms wind inward and drag rubble in.
## way -1: shock fronts and spikes thrown outward.
static func whirl(ci: CanvasItem, p: Vector2, r: float, pal: Array, way: int, clock: float) -> void:
	field(ci, p, r, pal, way, clock)
	if way > 0:
		for arm in 5:
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for i in 22:
				var u := i / 21.0
				pts.append(p + Vector2.from_angle(arm * TAU / 5.0 + clock * 0.13 + u * 3.6) * r * (0.08 + 0.92 * (1.0 - u) * (1.0 - u * 0.3)))
				cols.append(Color(pal[1 if arm % 2 else 0].lerp(pal[2], u * 0.7), u * 0.75))
			ci.draw_polyline_colors(pts, cols, 5.0)
		for i in 12:  # rubble spiralling in, smaller as it goes
			var u := fmod(clock * 0.02 + i * 0.618, 1.0)
			var q := p + Vector2.from_angle(i * 2.4 + u * u * 6.0) * r * (1.0 - u)
			ci.draw_rect(Rect2(q, Vector2(6, 6) * (1.1 - u)), Color(Color("e0b060"), sin(u * PI)))
		return
	for i in 3:
		var u := fmod(clock * 0.045 + i / 3.0, 1.0)
		ci.draw_arc(p, r * sqrt(u), 0, TAU, 44, Color(pal[1], (1.0 - u) * 0.8), 9.0 * (1.0 - u) + 1.0)
		ci.draw_arc(p, r * sqrt(u) * 0.95, 0, TAU, 44, Color(pal[2], (1.0 - u) * 0.6), 2.0)
	for i in 16:
		var u := fmod(clock * 0.05 + i * 0.382, 1.0)
		var d := Vector2.from_angle(i * TAU / 16.0 + 0.1)
		var side := d.orthogonal() * 5.0 * (1.0 - u)
		var q := p + d * r * (0.15 + 0.7 * u)
		ci.draw_colored_polygon(PackedVector2Array([q + side, q + d * r * 0.24, q - side]), Color(pal[1], (1.0 - u) * 0.8))


## Power pouring off someone standing still: flames behind, stones that forget to fall. k 0..1.
static func aura(ci: CanvasItem, foot: Vector2, k: float, clock: float) -> void:
	for layer in 3:
		var pal: Color = [Color("5a18d8"), Color("b048ff"), Color("f4dcff")][layer]
		for i in 9:
			var x := (i - 4) * 9.0
			var tall := (150.0 - absf(i - 4) * 19.0 - layer * 32.0) * k * (0.78 + 0.22 * sin(clock * 0.31 + i * 2.1 + layer))
			var w := (11.0 - layer * 2.6) * k
			var lick := sin(clock * 0.17 + i * 1.3) * 8.0
			ci.draw_colored_polygon(PackedVector2Array([foot + Vector2(x - w, 0), foot + Vector2(x - w * 0.8 + lick * 0.4, -tall * 0.55), foot + Vector2(x + lick, -tall - 6.0), foot + Vector2(x + w * 0.8 + lick * 0.4, -tall * 0.55), foot + Vector2(x + w, 0)]), Color(pal, 0.34 + layer * 0.08))
	for i in 3:
		var u := fmod(clock * 0.02 + i / 3.0, 1.0)
		ci.draw_set_transform_matrix(ci.get_meta("cam") * Transform2D(0, Vector2(1, 0.22), 0, foot))
		ci.draw_arc(Vector2.ZERO, 95.0 * u * k, 0, TAU, 40, Color(Color("d090ff"), 1.0 - u), 5.0 * (1.0 - u) + 1.0)
	ci.draw_set_transform_matrix(ci.get_meta("cam"))
	for i in 10:
		var u := fmod(clock * 0.009 + i * 0.37, 1.0)
		var q := foot + Vector2(sin(i * 2.7) * 62.0, -u * 105.0 * k)
		ci.draw_rect(Rect2(q - Vector2(3.5, 3.5), Vector2(7, 7) * (1.0 - u * 0.5)), Color(Color("20141c"), 1.0 - u))
		ci.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4) * (1.0 - u * 0.5)), Color([Color("e07038"), Color("4aa0ff"), Color("ff5048")][i % 3], 1.0 - u))
	var orbit := Vector2(cos(clock * 0.09) * 40.0, sin(clock * 0.09) * 10.0 - 56.0)
	ball(ci, foot + orbit, 6.0 * k, BLUE, clock)
	ball(ci, foot + Vector2(-orbit.x, -112.0 - orbit.y), 6.0 * k, RED, clock)


## The space nothing crosses. Barely there, until something runs into it.
static func untouched(ci: CanvasItem, mid: Vector2, face: int, hit: float, fresh: bool, clock: float) -> void:
	var out := 0.0 if face > 0 else PI
	for i in 4:
		var r := 50.0 + i * 9.0
		var wave := 0.5 + 0.5 * sin(clock * 0.12 - i * 1.3)
		ci.draw_arc(mid, r, out - 1.15, out + 1.15, 26, Color(1, 1, 1, 0.05 + 0.07 * wave + (0.25 if fresh else 0.0)), 1.5)
	if hit <= 0.02:
		return
	var at := mid + Vector2(face * 62.0, 0)
	for i in 5:  # ripples across the empty air
		var r := (8.0 + i * 13.0) * (1.6 - hit)
		ci.draw_set_transform_matrix(ci.get_meta("cam") * Transform2D(0, Vector2(0.35, 1), 0, at))
		ci.draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(Color("e8dcff"), hit * (1.0 - i * 0.16)), 3.0)
	ci.draw_set_transform_matrix(ci.get_meta("cam"))
	for i in 8:  # what was thrown hangs there
		var d := Vector2.from_angle(i * 2.4) * (12.0 + i * 5.0)
		ci.draw_line(at + d * 0.8, at + d, Color(1, 1, 1, hit), 2.0)


## The two made one: rays, a haze and a ring of sparks.
static func purple(ci: CanvasItem, p: Vector2, r: float, clock: float) -> void:
	for i in 7:
		Shape.circle(ci, p, r * (1.0 - i * 0.12), Color(PURPLE[0].lerp(PURPLE[1], i / 7.0), 0.16))
	for i in 18:
		var a := i * TAU / 18.0 + sin(clock * 0.05 + i * 1.7) * 0.12
		var far := r * (0.62 + 0.34 * absf(sin(clock * 0.09 + i * 2.3)))
		var side := Vector2.from_angle(a + PI / 2.0) * r * 0.045
		ci.draw_colored_polygon(PackedVector2Array([p + side, p + Vector2.from_angle(a) * far, p - side]), Color(PURPLE[1], 0.5))
	ci.draw_arc(p, r, 0, TAU, 48, Color(PURPLE[1], 0.5), 5.0)
	ci.draw_arc(p, r, 0, TAU, 48, PURPLE[2], 1.8)
	for i in 40:
		var out := 1.0 + 0.13 * fmod(i * 0.618 + clock * 0.03, 1.0)
		ci.draw_rect(Rect2(p + Vector2.from_angle(i * TAU / 40.0 + clock * 0.02) * r * out, Vector2(2, 2)), Color(PURPLE[2], 0.8))
	for i in 4:
		Shape.circle(ci, p, r * (0.3 - i * 0.06), Color(PURPLE[2], 0.35 + i * 0.2))


## Red and blue circling each other, closer and closer, until they are one. u 0..1.
static func merging(ci: CanvasItem, p: Vector2, u: float, held: float, clock: float) -> void:
	if u >= 1.0:
		var shaky := Vector2(sin(clock * 2.3), cos(clock * 2.9)) * maxf(0.0, held - 0.5) * 10.0
		purple(ci, p + shaky, 24.0 + held * 24.0, clock)
		field(ci, p, 70.0, PURPLE, 1, clock)
		if held > 0.6:  # about to go off
			ci.draw_arc(p, 58.0, -PI / 2, -PI / 2 + TAU * (1.0 - held) / 0.4, 30, Color.WHITE if int(clock) / 3 % 2 == 0 else Color("ff3040"), 4.0)
		return
	var d := Vector2.from_angle(u * u * 14.0) * 34.0 * (1.0 - u * 0.85)
	ball(ci, p + d, 11.0, BLUE, clock)
	ball(ci, p - d, 11.0, RED, clock)
	Shape.circle(ci, p, 16.0 * u, Color(PURPLE[1], u * 0.6))


## Purple let loose: it swells to its full size, holds, and tears itself apart. u 0..1.
static func unmake(ci: CanvasItem, p: Vector2, r: float, u: float, clock: float) -> void:
	var big := r * (0.25 + 0.75 * ease(minf(1.0, u / 0.35), 0.35))
	var left := 1.0 - smoothstep(0.55, 1.0, u)
	if u < 0.12:
		Shape.circle(ci, p, big * 1.25, Color(1, 1, 1, 0.9))
	for i in 5:
		Shape.circle(ci, p, big * (1.0 - i * 0.15), Color(PURPLE[0].darkened(0.45 - i * 0.1).lerp(PURPLE[1], i / 6.0), (0.34 + i * 0.05) * left))
	for i in 16:  # lightning from the middle to the rim
		var line := PackedVector2Array()
		var a := i * TAU / 16.0 + clock * 0.02
		for n in 7:
			line.append(p + Vector2.from_angle(a + sin(n * 2.3 + i * 1.7 + int(clock) / 2) * 0.16) * big * (0.18 + n * 0.15))
		ci.draw_polyline(line, Color(PURPLE[2] if i % 2 else PURPLE[1], left), 3.0 if i % 2 else 5.0)
	Shape.circle(ci, p, big * 0.26 * left, Color(PURPLE[2], left))
	ci.draw_arc(p, big, 0, TAU, 64, Color(PURPLE[2], left), 9.0 * left + 1.0)
	ci.draw_arc(p, r * (0.4 + u * 1.1), 0, TAU, 64, Color(PURPLE[1], (1.0 - u) * 0.8), 5.0)
	for i in 36:
		var out := 1.0 + u * (0.2 + 0.5 * fmod(i * 0.618, 1.0))
		ci.draw_rect(Rect2(p + Vector2.from_angle(i * TAU / 36.0 + u) * big * out - Vector2(2, 2), Vector2(5, 5) * left), PURPLE[2])


static func boom(ci: CanvasItem, p: Vector2, r: float, pal: Array, u: float) -> void:
	for i in 3:
		Shape.circle(ci, p, r * sqrt(u) * (1.0 - i * 0.22), Color(pal[i], (1.0 - u) * 0.5))
	ci.draw_arc(p, r * sqrt(u), 0, TAU, 40, Color(pal[2], 1.0 - u), 8.0 * (1.0 - u) + 1.0)
	for i in 14:
		var d := Vector2.from_angle(i * TAU / 14.0 + 0.2)
		ci.draw_line(p + d * r * u * 0.7, p + d * r * minf(1.15, u * 1.7), Color(pal[1], 1.0 - u), 4.0 * (1.0 - u) + 1.0)


## An upgrade waiting on the floor: a column of light and its sign, sword or shield.
static func pickup(ci: CanvasItem, l: Dictionary, stay: float, clock: float) -> void:
	if l.has("to"):  # on its way to a hand
		var at: Vector2 = l.pos + Vector2(0, -34)
		var trail: Vector2 = at - (l.from + Vector2(0, -34))
		for i in 6:
			Shape.circle(ci, at - trail * i * 0.09, 14.0 - i * 2.0, Color(LIGHT[l.what][1], 0.4 - i * 0.06))
		ball(ci, at, lerpf(17.0, 9.0, l.gone / 9.0), LIGHT[l.what], clock)
		return
	var left: float = stay - l.age
	if left < 180 and int(clock) / 6 % 2 == 0:
		return
	var pal: Array = LIGHT[l.what]
	var foot: Vector2 = l.pos
	for i in 3:
		var w := 26.0 - i * 8.0 + sin(clock * 0.08 + i) * 2.0
		ci.draw_polygon(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(w, 0), foot + Vector2(w * 0.7, -170), foot + Vector2(-w * 0.7, -170)]),
			PackedColorArray([Color(pal[i], 0.42), Color(pal[i], 0.42), Color(pal[i], 0.0), Color(pal[i], 0.0)]))
	for i in 7:
		var u := fmod(clock * 0.011 + i * 0.37, 1.0)
		Shape.circle(ci, foot + Vector2(sin(i * 2.1 + clock * 0.03) * 20, -u * 130), 2.4 * (1.0 - u) + 0.6, Color(pal[2], 1.0 - u))
	var p := foot + Vector2(0, -34 + sin(clock * 0.07) * 4.0)
	ball(ci, p, 17.0, pal, clock)
	emblem(ci, p, l.what, 1.0, Color("20141c"))


## Sword or shield.
static func emblem(ci: CanvasItem, p: Vector2, what: String, k: float, c: Color) -> void:
	var sign_of := [Vector2(0, -12), Vector2(4, -7), Vector2(4, 3), Vector2(8, 3), Vector2(8, 6), Vector2(2, 6), Vector2(2, 12), Vector2(-2, 12), Vector2(-2, 6), Vector2(-8, 6), Vector2(-8, 3), Vector2(-4, 3), Vector2(-4, -7)] if what == "might" else [Vector2(0, -11), Vector2(9, -7), Vector2(8, 4), Vector2(0, 12), Vector2(-8, 4), Vector2(-9, -7)]
	ci.draw_colored_polygon(PackedVector2Array(sign_of.map(func(v): return p + v * k)), c)


## An upgrade taken: light falls in, bursts up as a column, winds round the body and leaves its sign overhead. u 0..1.
static func ascend(ci: CanvasItem, foot: Vector2, what: String, u: float, clock: float) -> void:
	var pal: Array = LIGHT[what]
	var mid := foot + Vector2(0, -40)
	if u < 0.2:  # drawn in
		var v := u / 0.2
		for i in 20:
			var d := Vector2.from_angle(i * TAU / 20.0 + 0.1)
			ci.draw_line(mid + d * 130.0 * (1.0 - v), mid + d * (130.0 * (1.0 - v) + 34.0), Color(pal[1], v), 3.0)
		Shape.circle(ci, mid, 26.0 * v, Color(pal[2], 0.6 * v))
		return
	var v := (u - 0.2) / 0.8
	var out := 1.0 - smoothstep(0.5, 1.0, v)
	for i in 3:  # the column
		var w := (46.0 - i * 13.0) * (1.0 + 0.5 * exp(-v * 9.0)) * (0.35 + 0.65 * out)
		ci.draw_polygon(PackedVector2Array([foot + Vector2(-w, 2), foot + Vector2(w, 2), foot + Vector2(w * 0.8, -340), foot + Vector2(-w * 0.8, -340)]),
			PackedColorArray([Color(pal[i], 0.3 * out), Color(pal[i], 0.3 * out), Color(pal[i], 0.0), Color(pal[i], 0.0)]))
	ci.draw_set_transform_matrix(ci.get_meta("cam") * Transform2D(0, Vector2(1, 0.24), 0, foot))
	for i in 3:  # rings running out along the floor
		var r := smoothstep(0.0, 1.0, v * 1.5 - i * 0.16)
		if r > 0.0 and r < 1.0:
			ci.draw_arc(Vector2.ZERO, 170.0 * r, 0, TAU, 48, Color(pal[1], 1.0 - r), 12.0 * (1.0 - r) + 2.0)
	ci.draw_set_transform_matrix(ci.get_meta("cam"))
	for strand in 3:  # ribbons winding upward
		var last := Vector2.ZERO
		for i in 26:
			var h := i / 25.0
			var a := h * 9.0 + clock * 0.22 + strand * TAU / 3.0
			var q := foot + Vector2(cos(a) * (36.0 - h * 10.0), -h * 118.0 * minf(1.0, v * 3.0) + sin(a) * 7.0)
			if i > 0:
				ci.draw_line(last, q, Color(pal[2 if sin(a) > 0.0 else 1], out * (0.95 if sin(a) > 0.0 else 0.35)), 4.0 * (1.0 - h * 0.6))
			last = q
	for i in 22:
		var k := fmod(i * 0.618 + v * 1.4, 1.0)
		var q := foot + Vector2(sin(i * 2.4) * (30.0 + 30.0 * k), -k * 190.0)
		ci.draw_rect(Rect2(q - Vector2(2.5, 2.5), Vector2(5, 5) * (1.0 - k)), Color(pal[2], out))
	var over := foot + Vector2(0, -128.0 - 26.0 * ease(v, 0.3))
	var pop := (1.0 + 1.4 * exp(-v * 12.0)) * 2.1
	emblem(ci, over, what, pop * 1.35, Color(Color("20141c"), out))
	emblem(ci, over, what, pop, Color(pal[1].lerp(pal[2], 0.4), out))


## One broken orbit per automatic interception still available.
static func horizon(ci: CanvasItem, mid: Vector2, count: int, clock: float) -> void:
	for i in count:
		var radius := 51.0 + i * 6.0 + sin(clock * 0.07 + i) * 1.5
		for side in 2:
			var angle := clock * (0.025 if i == 0 else -0.018) + side * PI
			ci.draw_arc(mid, radius, angle, angle + 1.8, 24, Color("82ddff", 0.38), 1.5)
			var tip := mid + Vector2.from_angle(angle) * radius
			Shape.circle(ci, tip, 4.5, Color("40aaff", 0.24))
			Shape.circle(ci, tip, 1.8, Color("d5ffff"))
