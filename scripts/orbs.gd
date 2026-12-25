# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Light: Gozo's orbs, explosions and the upgrade lights. Only draws.

const BLUE := [Color("1838e8"), Color("48a0ff"), Color("e8f8ff")]
const RED := [Color("e01828"), Color("ff6a4a"), Color("fff0e0")]
const PURPLE := [Color("8a18d8"), Color("e060ff"), Color("fff0ff")]
const LIGHT := {"might": [Color("f09018"), Color("ffd850"), Color("fffbe0")], "armor": [Color("10a890"), Color("60f0d0"), Color("f0fffa")]}


## A soft ball of light, white in the middle.
static func ball(ci: CanvasItem, p: Vector2, r: float, pal: Array, clock: float) -> void:
	var beat := 1.0 + sin(clock * 0.5) * 0.07
	for i in 6:
		ci.draw_circle(p, r * beat * (2.0 - i * 0.22), Color(pal[0], 0.10 + i * 0.025))
	ci.draw_circle(p, r * 0.78 * beat, Color(pal[0], 0.9))
	ci.draw_circle(p, r * 0.52 * beat, pal[1])
	ci.draw_circle(p, r * 0.28 * beat, pal[2])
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


## The two made one: rays, a haze and a ring of sparks.
static func purple(ci: CanvasItem, p: Vector2, r: float, clock: float) -> void:
	for i in 7:
		ci.draw_circle(p, r * (1.0 - i * 0.12), Color(PURPLE[0].lerp(PURPLE[1], i / 7.0), 0.16))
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
		ci.draw_circle(p, r * (0.3 - i * 0.06), Color(PURPLE[2], 0.35 + i * 0.2))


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
	ci.draw_circle(p, 16.0 * u, Color(PURPLE[1], u * 0.6))


static func boom(ci: CanvasItem, p: Vector2, r: float, pal: Array, u: float) -> void:
	for i in 3:
		ci.draw_circle(p, r * sqrt(u) * (1.0 - i * 0.22), Color(pal[i], (1.0 - u) * 0.5))
	ci.draw_arc(p, r * sqrt(u), 0, TAU, 40, Color(pal[2], 1.0 - u), 8.0 * (1.0 - u) + 1.0)
	for i in 14:
		var d := Vector2.from_angle(i * TAU / 14.0 + 0.2)
		ci.draw_line(p + d * r * u * 0.7, p + d * r * minf(1.15, u * 1.7), Color(pal[1], 1.0 - u), 4.0 * (1.0 - u) + 1.0)


## An upgrade waiting on the floor: a column of light and its sign, sword or shield.
static func pickup(ci: CanvasItem, l: Dictionary, stay: float, clock: float) -> void:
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
		ci.draw_circle(foot + Vector2(sin(i * 2.1 + clock * 0.03) * 20, -u * 130), 2.4 * (1.0 - u) + 0.6, Color(pal[2], 1.0 - u))
	var p := foot + Vector2(0, -34 + sin(clock * 0.07) * 4.0)
	ball(ci, p, 17.0, pal, clock)
	var ink := Color("20141c")
	var sign_of := [Vector2(0, -12), Vector2(4, -7), Vector2(4, 3), Vector2(8, 3), Vector2(8, 6), Vector2(2, 6), Vector2(2, 12), Vector2(-2, 12), Vector2(-2, 6), Vector2(-8, 6), Vector2(-8, 3), Vector2(-4, 3), Vector2(-4, -7)] if l.what == "might" else [Vector2(0, -11), Vector2(9, -7), Vector2(8, 4), Vector2(0, 12), Vector2(-8, 4), Vector2(-9, -7)]
	ci.draw_colored_polygon(PackedVector2Array(sign_of.map(func(v): return p + v)), ink)
