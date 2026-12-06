extends Area2D
## Dropped pickup: heart (heal / armor conversion) or double shot.

var kind := "heart"
var time := 0.0
var origin_y := 0.0
var lifetime := 26.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	origin_y = position.y
	z_index = 3
	add_to_group("pickup")
	if kind.begins_with("rare"):
		lifetime = 0.0


func _process(delta: float) -> void:
	time += delta
	position.y = origin_y + sin(time * 3.0) * 5.0
	if lifetime > 0.0:
		lifetime -= delta
		if lifetime <= 0.0:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 16.0, Color(0.16, 0.11, 0.09, 0.88))
	match kind:
		"double":
			draw_circle(Vector2.ZERO, 16.0, Color("#ffc95e"), false, 2.0, true)
			_draw_double(Color("#ffd66e"))
		"rare_heart":
			draw_circle(Vector2.ZERO, 16.0, Color("#ffd166"), false, 2.4, true)
			_draw_heart(Color("#ff7c95"), 1.05)
			_draw_spark(Vector2(13, -13))
		"rare_double":
			draw_circle(Vector2.ZERO, 16.0, Color("#ffd166"), false, 2.4, true)
			_draw_double(Color("#fff09a"))
			_draw_spark(Vector2(13, -13))
		_:
			draw_circle(Vector2.ZERO, 16.0, Color("#e9a0a8"), false, 2.0, true)
			_draw_heart(Color("#ef6a7a"), 1.0)


func _draw_heart(color: Color, scale_y: float) -> void:
	var p := Vector2(0, 2)
	draw_circle(p + Vector2(-5, -3) * scale_y, 5.2 * scale_y, color)
	draw_circle(p + Vector2(5, -3) * scale_y, 5.2 * scale_y, color)
	var points := PackedVector2Array([
		p + Vector2(-10.2, -2.5) * scale_y,
		p + Vector2(10.2, -2.5) * scale_y,
		p + Vector2(0, 10) * scale_y,
	])
	draw_colored_polygon(points, color)


func _draw_double(color: Color) -> void:
	for i in 2:
		var x := -5.0 + i * 10.0
		draw_line(Vector2(x, -8), Vector2(x, 8), color, 3.0, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 4, 4), Vector2(x + 4, 4), Vector2(x, 10),
		]), color)


func _draw_spark(at: Vector2) -> void:
	var points := PackedVector2Array([
		at + Vector2(0, -6), at + Vector2(2, -2), at + Vector2(6, 0),
		at + Vector2(2, 2), at + Vector2(0, 6), at + Vector2(-2, 2),
		at + Vector2(-6, 0), at + Vector2(-2, -2),
	])
	draw_colored_polygon(points, Color("#fff3b0"))


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	match kind:
		"heart":
			Game.heal_player()
		"double":
			Game.grant_double(false)
		"rare_heart":
			Game.grant_rare_heart()
		"rare_double":
			Game.grant_double(true)
	Sfx.play("collect", -5.0)
	queue_free()
