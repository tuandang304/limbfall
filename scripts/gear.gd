# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## What a class holds: weapons, the three ways to block, and the class icons.
## Everything is drawn around (0,0) = the feet, facing +x.

const INK := Color("20141c")


static func _poly(ci: CanvasItem, pts: PackedVector2Array, c: Color, line := 0.0) -> void:
	if line > 0.0:
		var loop := pts.duplicate()
		loop.append(pts[0])
		loop.append(pts[1])
		ci.draw_polyline(loop, INK, line)
	ci.draw_colored_polygon(pts, c)


static func _put(pts: Array, at: Vector2, turn: float, size := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + (p * size).rotated(turn))
	return out


## Small class sign for menus and the fight panels, r = half its height.
static func icon(ci: CanvasItem, cls: String, at: Vector2, r: float, c: Color) -> void:
	var u := r / 10.0
	match cls:
		"warrior":
			ci.draw_colored_polygon(_put([Vector2(-1.8, 3), Vector2(-1.8, -7), Vector2(0, -10), Vector2(1.8, -7), Vector2(1.8, 3)], at, 0.7, u), c)
			ci.draw_colored_polygon(_put([Vector2(-5, 3), Vector2(5, 3), Vector2(5, 5.2), Vector2(-5, 5.2)], at, 0.7, u), c)
			ci.draw_colored_polygon(_put([Vector2(-1.2, 5), Vector2(1.2, 5), Vector2(1.2, 10), Vector2(-1.2, 10)], at, 0.7, u), c)
		"archer":
			ci.draw_arc(at + Vector2(-4, 0) * u, 9.0 * u, -1.25, 1.25, 16, c, 2.4 * u, true)
			ci.draw_line(at + Vector2(-1.2, -8.5) * u, at + Vector2(-1.2, 8.5) * u, c, 1.2 * u, true)
			ci.draw_line(at + Vector2(-9, 0) * u, at + Vector2(8, 0) * u, c, 1.8 * u, true)
			ci.draw_colored_polygon(_put([Vector2(10, 0), Vector2(5.5, -3.2), Vector2(5.5, 3.2)], at, 0, u), c)
		"mage":
			var pts := []
			for i in 8:
				pts.append(Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * (10.0 if i % 2 == 0 else 3.6))
			ci.draw_colored_polygon(_put(pts, at, 0, u), c)
			ci.draw_circle(at + Vector2(7, -7) * u, 1.8 * u, c, true, -1.0, true)


# ---- weapons for a body whose drawing holds something else ----------------
## swing: -1 pulled back .. 0 at rest .. 1 struck out.
static func weapon(ci: CanvasItem, cls: String, hand: Vector2, swing: float, clock: float) -> void:
	match cls:
		"warrior":
			var a := lerpf(-0.75, 1.75, (swing + 1.0) / 2.0)
			_poly(ci, _put([Vector2(-4, 0), Vector2(-3.5, -40), Vector2(0, -48), Vector2(3.5, -40), Vector2(4, 0)], hand, a), Color("dff4f0"), 3.5)
			_poly(ci, _put([Vector2(0.4, -2), Vector2(0.4, -45), Vector2(3, -39), Vector2(3.4, -2)], hand, a), Color("96c8c8"))
			_poly(ci, _put([Vector2(-10, -1), Vector2(10, -1), Vector2(10, 4), Vector2(-10, 4)], hand, a), Color("f8c848"), 3)
			_poly(ci, _put([Vector2(-2.5, 4), Vector2(2.5, 4), Vector2(2.5, 12), Vector2(-2.5, 12)], hand, a), Color("a05838"), 3)
		"archer":
			bow(ci, hand + Vector2(6, 0), 0.0, maxf(0.0, -swing))
		"mage":
			var p := hand + Vector2(8 + swing * 12.0, -10 + sin(clock * 0.09) * 3.0)
			var r := 7.0 + maxf(0.0, -swing) * 7.0
			for i in 3:
				ci.draw_circle(p, r - i * r * 0.28, [Color("7a3cff"), Color("c898ff"), Color.WHITE][i])
			for i in 3:
				var q := p + Vector2(cos(clock * 0.08 + i * 2.09) * (r + 8), sin(clock * 0.08 + i * 2.09) * (r * 0.5 + 3))
				_poly(ci, _put([Vector2(0, -3), Vector2(2.4, 0), Vector2(0, 3), Vector2(-2.4, 0)], q, 0.0), Color("e8d0ff"), 1.5)


static func bow(ci: CanvasItem, at: Vector2, turn: float, pull: float, fade := 1.0) -> void:
	var limb := PackedVector2Array()
	for i in 13:
		var a := lerpf(-1.25, 1.25, i / 12.0)
		limb.append(at + Vector2(cos(a) * 20 - 8, sin(a) * 27).rotated(turn))
	var nock := at + Vector2(-3 - pull * 16, 0).rotated(turn)
	ci.draw_polyline(PackedVector2Array([limb[0], nock, limb[12]]), Color(1, 1, 1, 0.9 * fade), 1.5)
	ci.draw_polyline(limb, Color(INK, fade), 8)
	ci.draw_polyline(limb, Color(Color("c87838"), fade), 4)


# ---- blocking -------------------------------------------------------------
## left: how much guard remains, 0..1. kick: 1 right after a blocked hit, fading. fresh: the parry window.
static func guard(ci: CanvasItem, cls: String, native: bool, left: float, kick: float, fresh: bool, clock: float) -> void:
	match cls:
		"warrior": _shield(ci, native, left, kick, fresh, clock)
		"mage": _ward(ci, left, kick, fresh, clock)
		"archer": _whirl(ci, left, kick, fresh, clock)


static func _shield(ci: CanvasItem, native: bool, left: float, kick: float, fresh: bool, clock: float) -> void:
	var at := Vector2(28 - kick * 9, -38 + sin(clock * 0.1) * 1.2)
	var turn := -0.06 - kick * 0.22
	var size := 0.92 if native else 1.0
	var rim := [Vector2(-15, -25), Vector2(0, -29), Vector2(15, -25), Vector2(15, 2), Vector2(9, 18), Vector2(0, 28), Vector2(-9, 18), Vector2(-15, 2)]
	var glow := Color.WHITE if fresh else Color("ffe9a8")
	_poly(ci, _put(rim, at, turn, size), glow if fresh else Color("f0b840"), 5)
	_poly(ci, _put(rim, at, turn, size * 0.78), Color.WHITE if fresh else Color("4c7898").lerp(Color("b05040"), 1.0 - left))
	_poly(ci, _put([Vector2(-15, -25), Vector2(0, -29), Vector2(0, 28), Vector2(-9, 18), Vector2(-15, 2)], at, turn, size * 0.78), Color(1, 1, 1, 0.16))
	_poly(ci, _put([Vector2(-2.5, -18), Vector2(2.5, -18), Vector2(2.5, 16), Vector2(-2.5, 16)], at, turn, size), glow)
	_poly(ci, _put([Vector2(-10, -9), Vector2(10, -9), Vector2(10, -4), Vector2(-10, -4)], at, turn, size), glow)
	var shine := fmod(clock, 90.0) / 22.0
	if shine < 1.0:
		var x := lerpf(-12.0, 12.0, shine)
		ci.draw_line(at + Vector2(x - 3, 14).rotated(turn), at + Vector2(x + 3, -20).rotated(turn), Color(1, 1, 1, 0.75), 3)
	if left < 0.66:
		ci.draw_polyline(_put([Vector2(-9, -20), Vector2(-3, -11), Vector2(-7, -3), Vector2(-1, 6)], at, turn, size), INK, 2)
	if left < 0.36:
		ci.draw_polyline(_put([Vector2(11, -14), Vector2(5, -5), Vector2(9, 3), Vector2(3, 14), Vector2(5, 20)], at, turn, size), INK, 2)
	if kick > 0.05:  # sparks off the metal
		for i in 6:
			var a := -1.2 + i * 0.48
			var p := at + Vector2(17, 0)
			ci.draw_line(p + Vector2.from_angle(a) * (10 - kick * 6), p + Vector2.from_angle(a) * (30 - kick * 16), Color("fff0a0"), 1 + kick * 2.5)


## A curved wall of rune tiles. Tiles go out as the guard wears down.
static func _ward(ci: CanvasItem, left: float, kick: float, fresh: bool, clock: float) -> void:
	var tiles := 18
	for n in tiles:
		var col := n % 3
		var line := n / 3
		var y := -90.0 + line * 17.0 + (8.5 if col == 1 else 0.0)
		var bend := absf(y + 42.0) / 50.0
		var at := Vector2(30 + col * 13.0 - bend * bend * 16.0 - kick * 6.0, y + sin(clock * 0.06 + n) * 1.2)
		if (n * 7 % tiles) / float(tiles) >= left:
			continue
		var pulse := 0.5 + 0.5 * sin(clock * 0.12 - line * 0.8 + col)
		var hot := maxf(1.0 if fresh else 0.0, kick * (1.0 - absf(line - 2.5) * 0.25))
		var hexa := []
		for i in 6:
			hexa.append(Vector2.from_angle(i * PI / 3.0) * (9.2 + hot * 1.6))
		var pts := _put(hexa, at, 0.0)
		ci.draw_colored_polygon(pts, Color(Color("6a2ce8").lerp(Color.WHITE, hot * 0.7), 0.62 + pulse * 0.2))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color("f0dcff").lerp(Color.WHITE, hot), 2.0)
		if n % 4 == 1:
			ci.draw_line(at + Vector2(-3, 3), at + Vector2(0, -4), Color.WHITE, 1.4)
			ci.draw_line(at + Vector2(0, -4), at + Vector2(3, 3), Color.WHITE, 1.4)
	for i in 5:  # sparks drifting up from the hand
		var u := fmod(clock * 0.012 + i * 0.2, 1.0)
		var q := Vector2(20 + sin(i * 2.4 + clock * 0.05) * 12, -20 - u * 74)
		_poly(ci, _put([Vector2(0, -3), Vector2(2.2, 0), Vector2(0, 3), Vector2(-2.2, 0)], q, 0.0, 1.0 - u * 0.6), Color(0.92, 0.82, 1.0, 1.0 - u))


## The bow spun like a propeller; it slows as the guard wears down.
static func _whirl(ci: CanvasItem, left: float, kick: float, fresh: bool, clock: float) -> void:
	var at := Vector2(30 - kick * 8, -42)
	var spin := clock * lerpf(0.18, 0.62, left)
	for i in 4:
		bow(ci, at, spin - (3 - i) * 0.34, 0.0, [0.14, 0.24, 0.42, 1.0][i])
	for i in 3:
		var a := spin + i * TAU / 3.0
		ci.draw_arc(at, 33 - i * 6, a, a + 1.1, 10, Color(1, 1, 1, 0.8 if fresh else 0.3 + kick * 0.5), 2.0 + kick * 2.0)
