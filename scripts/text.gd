# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Text at a top-left point. align: 0 left, 0.5 centre, 1 right.

const BOLD := preload("res://assets/Lato-Bold.ttf")
const BLACK := preload("res://assets/Lato-Black.ttf")


static var _widths := {}   ## measured once each


static func width(s: String, size: int, heavy := false) -> float:
	var key := s + ("#%d" if heavy else "_%d") % size
	if not _widths.has(key):
		if _widths.size() > 3000:
			_widths.clear()
		_widths[key] = (BLACK if heavy else BOLD).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return _widths[key]


static func put(ci: CanvasItem, s: String, at: Vector2, size: int, col := Color.WHITE, align := 0.0, heavy := false, edge := 0) -> void:
	var font: Font = BLACK if heavy else BOLD
	var p := (at + Vector2(0.0 if align == 0.0 else -width(s, size, heavy) * align, font.get_ascent(size))).round()
	if edge > 0:
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(0.06, 0.05, 0.09, col.a))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
