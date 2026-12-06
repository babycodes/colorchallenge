extends Node2D
## Light element C: void shards rain over an area in front of the rider.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")

const DURATION := 1.0
const RAIN_HEIGHT := 250.0
const OFFSETS := [-72.0, -36.0, 0.0, 36.0, 72.0]

var age := 0.0
var struck := false


func _ready() -> void:
	z_index = 5
	add_to_group("void_rain")


func _process(delta: float) -> void:
	age += delta
	if age >= 0.52 and not struck:
		struck = true
		_strike()
	if age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _strike() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var dx := absf(enemy.global_position.x - global_position.x)
		var dy := absf(enemy.global_position.y - global_position.y)
		if dx > 120.0 or dy > 110.0:
			continue
		enemy.invulnerability = 0.0
		if enemy.has_method("_hit"):
			enemy._hit(3)
		elif enemy.has_method("take_element_hit"):
			enemy.take_element_hit(Suit.LIGHT, Status.Wind.GUST, 1)


func _draw() -> void:
	var fade := 1.0 - clampf((age - 0.7) / 0.3, 0.0, 1.0)
	var progress := clampf(age / 0.52, 0.0, 1.0)
	for i in OFFSETS.size():
		var x: float = OFFSETS[i]
		var y := lerpf(-RAIN_HEIGHT, -18.0, progress)
		draw_line(Vector2(x, y - 26), Vector2(x, y), Color(0.35, 0.12, 0.55, 0.8 * fade), 4.0, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, y), Vector2(x - 6, y - 10), Vector2(x, y - 24), Vector2(x + 6, y - 10),
		]), Color(0.62, 0.3, 0.95, 0.9 * fade))
		draw_circle(Vector2(x, y + 2), 5.0, Color(0.8, 0.55, 1.0, 0.5 * fade))
	if progress >= 1.0:
		draw_circle(Vector2.ZERO, 110.0 * fade, Color(0.25, 0.06, 0.4, 0.18 * fade))
