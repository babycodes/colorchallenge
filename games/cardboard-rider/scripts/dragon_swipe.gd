extends Node2D
## Claw swipe effect for the big Naga form.

const LIFE := 0.28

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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	for i in 3:
		var radius := 34.0 + i * 26.0
		draw_arc(Vector2(12, -42), radius, -0.85 + t * 0.5, 0.95 + t * 0.5, 22,
			Color(1.0, 0.58, 0.16, 0.85 * alpha), 5.5 - i, true)
	draw_set_transform(Vector2.ZERO)
