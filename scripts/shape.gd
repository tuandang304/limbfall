# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## One way to fill any polygon. draw_colored_polygon cuts it into triangles again after
## the check for a broken shape; this does it once.
## Whatever the engine draws as a polygon costs a new buffer on the graphics card, about 13 us each on a laptop.
## Circles share one mesh and small shapes go out as primitives, like lines do, so neither needs one.

const FEW := 24  ## corners of a shape's triangles up to which primitives are cheaper than one polygon

static var _disc := _round()


## The engine's own circle of 64 corners, radius 1.
static func _round() -> ArrayMesh:
	var pts := PackedVector2Array()
	for i in range(1, 63):
		for k in [0, i, i + 1]:
			pts.append(Vector2.from_angle(k * TAU / 64.0))
	var rows := []
	rows.resize(Mesh.ARRAY_MAX)
	rows[Mesh.ARRAY_VERTEX] = pts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rows)
	return mesh


## The same picture as draw_circle.
static func circle(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void:
	ci.draw_mesh(_disc, null, Transform2D(0.0, Vector2(r, r), 0.0, at), c)


## Returns false, drawing nothing, if the points make no proper shape.
static func fill(ci: CanvasItem, pts: PackedVector2Array, c: Color, line := 0.0, ink := Color("20141c")) -> bool:
	var cut := Geometry2D.triangulate_polygon(pts)
	if cut.is_empty():
		return false
	if line > 0.0:
		var loop := pts.duplicate()
		loop.append(pts[0])
		loop.append(pts[1])
		ci.draw_polyline(loop, ink, line)
	var col := PackedColorArray([c])
	if cut.size() > FEW:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), cut, pts, col)
		return true
	for i in range(0, cut.size(), 3):  # the last corner twice: lines have four too, and what is alike is drawn in one go
		var last := pts[cut[i + 2]]
		ci.draw_primitive(PackedVector2Array([pts[cut[i]], pts[cut[i + 1]], last, last]), col, PackedVector2Array())
	return true
