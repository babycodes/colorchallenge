extends RefCounted
## Oriented silhouettes shared by the HUD and pickup badges.

const HAND := [Vector2(-6,-8), Vector2(3,-8), Vector2(4,-2), Vector2(7,0),
	Vector2(8,4), Vector2(3,3), Vector2(3,8), Vector2(-5,8), Vector2(-7,5)]
const BOOT := [Vector2(-6,-9), Vector2(2,-9), Vector2(3,2), Vector2(8,4),
	Vector2(8,8), Vector2(-7,8), Vector2(-7,3)]
const HELMET := [Vector2(-9,0), Vector2(-6,-7), Vector2(0,-10), Vector2(6,-7),
	Vector2(9,0), Vector2(8,6), Vector2(4,8), Vector2(-4,8), Vector2(-8,6)]


static func paint(canvas: CanvasItem, slot: int, at: Vector2, tint: Color) -> void:
	var model: Array = HAND if slot < 2 else (BOOT if slot < 4 else HELMET)
	var facing := -1.0 if slot in [1, 3] else 1.0
	var points := PackedVector2Array()
	for vertex: Vector2 in model:
		points.append(at + Vector2(vertex.x * facing, vertex.y))
	canvas.draw_colored_polygon(points, tint)
	points.append(points[0])
	canvas.draw_polyline(points, Color("#3b282c"), 1.45, true)
	if slot == 4:
		for side in [-1, 1]:
			canvas.draw_line(at + Vector2(side * 4, -6), at + Vector2(side * 7, -10), tint, 1.55, true)
			canvas.draw_circle(at + Vector2(side * 3, -1), 1.8, tint.darkened(.55), true, -1, true)
	else:
		var stripe_y := -4.0 if slot < 2 else 1.0
		canvas.draw_line(at + Vector2(-4, stripe_y), at + Vector2(2, stripe_y), tint.darkened(.38), 1.7, true)
