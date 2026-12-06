extends Node2D

var airy := false
var tint := Color("#efa975")


func _draw() -> void:
	for x in [-560, 560]:
		draw_line(Vector2(x, 0), Vector2(x, -194), tint.darkened(.50), 6.0, true)
		var banner := PackedVector2Array([Vector2(x - 27, -186), Vector2(x + 27, -186),
			Vector2(x + 27, -135), Vector2(x, -150), Vector2(x - 27, -135)])
		draw_colored_polygon(banner, tint.darkened(.16))
		draw_line(Vector2(x - 34, -187), Vector2(x + 34, -187), tint.lightened(.35), 4.0, true)
		var mark := Vector2(x, -169)
		if airy:
			draw_polyline(PackedVector2Array([mark + Vector2(-10, 5), mark + Vector2(0,-5),
				mark + Vector2(10,5)]), Color("#fff1c9"), 2.8, true)
		else:
			draw_polyline(PackedVector2Array([mark + Vector2(-12, 3), mark + Vector2(-5,-4),
				mark + Vector2(3,3), mark + Vector2(10,-4)]), Color("#fff1c9"), 2.8, true)
