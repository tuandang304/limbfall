# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## One way to fill any polygon. draw_colored_polygon cuts it into triangles again after
## the check for a broken shape; this does it once.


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
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), cut, pts, PackedColorArray([c]))
	return true
