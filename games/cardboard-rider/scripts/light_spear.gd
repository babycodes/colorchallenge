extends Node2D
## Light element M1: a glowing spear thrust.

const LIFE := 0.26

var age := 0.0
var facing := 1


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := age / LIFE
	var alpha := 1.0 - t
	var reach := lerpf(90.0, 190.0, clampf(age / 0.09, 0.0, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	draw_line(Vector2(12, -52), Vector2(reach, -52), Color(1.0, 0.96, 0.6, 0.95 * alpha), 6.0, true)
	draw_line(Vector2(12, -52), Vector2(reach, -52), Color(1.0, 1.0, 0.95, 0.9 * alpha), 2.5, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(reach, -52), Vector2(reach - 26, -62), Vector2(reach - 26, -42),
	]), Color(1.0, 0.98, 0.7, 0.95 * alpha))
	draw_circle(Vector2(reach, -52), 16.0 * alpha, Color(1.0, 0.95, 0.55, 0.35 * alpha))
	draw_set_transform(Vector2.ZERO)


func _draw_glow(alpha: float) -> void:
	pass
