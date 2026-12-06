extends Node2D
## Dragon element: a cone of dragon fire that burns everything in front.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")

const DURATION := 0.72
const REACH := 250.0
const TICKS := [0.06, 0.24, 0.42]

var age := 0.0
var facing := 1
var next_tick := 0


func _ready() -> void:
	z_index = 4
	add_to_group("dragon_breath")


func _process(delta: float) -> void:
	age += delta
	while next_tick < TICKS.size() and age >= TICKS[next_tick]:
		_burn()
		next_tick += 1
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _burn() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var forward: float = (enemy.global_position.x - global_position.x) * facing
		var dy := absf(enemy.global_position.y - global_position.y)
		if forward < -8.0 or forward > REACH or dy > 115.0:
			continue
		enemy.invulnerability = 0.0
		if enemy.has_method("take_element_hit"):
			enemy.take_element_hit(Suit.DRAGON, Status.Wind.GUST, facing)
		elif enemy.has_method("_hit"):
			enemy._hit(1)


func _draw() -> void:
	var grow := clampf(age / 0.1, 0.0, 1.0)
	var fade := 1.0 - clampf((age - 0.45) / 0.27, 0.0, 1.0)
	var length := REACH * grow
	var flicker := 0.9 + 0.1 * sin(age * 40.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * flicker, 1.0))
	var outer := PackedVector2Array([
		Vector2(8, -22), Vector2(length, -100), Vector2(length, 100), Vector2(8, 22),
	])
	draw_colored_polygon(outer, Color(1.0, 0.42, 0.08, 0.45 * fade))
	var inner := PackedVector2Array([
		Vector2(10, -14), Vector2(length * 0.85, -62), Vector2(length * 0.85, 62), Vector2(10, 14),
	])
	draw_colored_polygon(inner, Color(1.0, 0.72, 0.2, 0.62 * fade))
	draw_circle(Vector2(16, 0), 16.0 * grow, Color(1.0, 0.9, 0.55, 0.85 * fade))
	for i in 5:
		var t := fmod(age * 3.0 + i * 0.37, 1.0)
		var p := Vector2(length * t, sin(i * 2.1 + age * 10.0) * 60.0 * t)
		draw_circle(p, 3.0, Color(1.0, 0.75, 0.3, 0.8 * fade))
	draw_set_transform(Vector2.ZERO)
