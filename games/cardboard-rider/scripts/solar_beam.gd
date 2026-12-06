extends Node2D
## Light element J: a wide solar beam that scorches everything ahead.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")

const DURATION := 0.62
const REACH := 720.0
const TICKS := [0.06, 0.24, 0.42]

var age := 0.0
var facing := 1
var next_tick := 0


func _ready() -> void:
	z_index = 5
	add_to_group("solar_beam")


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
		if forward < -6.0 or forward > REACH or dy > 85.0:
			continue
		enemy.invulnerability = 0.0
		if enemy.has_method("_hit"):
			enemy._hit(2)
		elif enemy.has_method("take_element_hit"):
			enemy.take_element_hit(Suit.LIGHT, Status.Wind.GUST, facing)


func _draw() -> void:
	var grow := clampf(age / 0.08, 0.0, 1.0)
	var fade := 1.0 - clampf((age - 0.38) / 0.24, 0.0, 1.0)
	var pulse := 0.85 + 0.15 * sin(age * 55.0)
	var length := REACH * grow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	# Outer glow.
	draw_colored_polygon(PackedVector2Array([
		Vector2(6, -34 * pulse), Vector2(length, -22 * pulse),
		Vector2(length, 22 * pulse), Vector2(6, 34 * pulse),
	]), Color(1.0, 0.92, 0.45, 0.28 * fade))
	# Beam body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(6, -20), Vector2(length, -13),
		Vector2(length, 13), Vector2(6, 20),
	]), Color(1.0, 0.98, 0.65, 0.85 * fade))
	# White core.
	draw_colored_polygon(PackedVector2Array([
		Vector2(6, -8), Vector2(length, -5),
		Vector2(length, 5), Vector2(6, 8),
	]), Color(1.0, 1.0, 0.94, 0.95 * fade))
	draw_circle(Vector2(10, 0), 24.0 * grow * pulse, Color(1.0, 0.96, 0.6, 0.8 * fade))
	for i in 5:
		var t := fmod(age * 2.4 + i * 0.23, 1.0)
		draw_circle(Vector2(length * t, sin(i * 1.9 + age * 12.0) * 16.0),
			3.0 + 2.0 * (1.0 - t), Color(1.0, 0.97, 0.7, 0.7 * fade))
	draw_set_transform(Vector2.ZERO)
