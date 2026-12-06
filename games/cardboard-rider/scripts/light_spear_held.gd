extends Node2D
## Glowing spear carried in the rider's hand while Light is active.

var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.8 + 0.2 * sin(time * 6.0)
	draw_line(Vector2(0, 8), Vector2(13, -36), Color(0.98, 0.9, 0.5, 0.9), 4.0, true)
	draw_line(Vector2(0, 8), Vector2(13, -36), Color(1.0, 1.0, 0.92, 0.85), 1.8, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(13, -48), Vector2(7, -36), Vector2(19, -36),
	]), Color(1.0, 0.97, 0.65, 0.95))
	draw_circle(Vector2(13, -42), 9.0 * pulse, Color(1.0, 0.95, 0.55, 0.22))
	draw_circle(Vector2(13, -44), 3.5, Color(1.0, 1.0, 0.9, 0.95))
