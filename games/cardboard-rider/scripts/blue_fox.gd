extends Node2D
## Blue fire fox: four blue flames hover behind the rider and auto-fire.

const Bolt := preload("res://scripts/blue_flame_bolt.gd")

const DURATION := 9.0
const FIRE_INTERVAL := 0.42
const RANGE := 560.0

var age := 0.0
var fire_clock := 0.55
var flame_index := 0
var player: CharacterBody2D


func _ready() -> void:
	z_index = 5
	add_to_group("blue_fox")
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	Game.suit_changed.connect(_on_suit_changed)
	Game.message_requested.emit("Rubah Api Biru: 4 api siap menyerang!")


func _on_suit_changed() -> void:
	if not Game.suit_ready:
		queue_free()


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION or not is_instance_valid(player) or not Game.suit_ready:
		queue_free()
		return
	global_position = player.global_position + Vector2(-player.facing * 58.0, -74.0)
	fire_clock -= delta
	if fire_clock <= 0.0:
		fire_clock = FIRE_INTERVAL
		_fire()
	queue_redraw()


func _flame_offsets() -> Array[Vector2]:
	var f := float(player.facing) if is_instance_valid(player) else 1.0
	var points: Array[Vector2] = [
		Vector2(-f * 8.0, -20.0),
		Vector2(-f * 26.0, 2.0),
		Vector2(-f * 44.0, 22.0),
		Vector2(-f * 60.0, -6.0),
	]
	return points


func _fire() -> void:
	if not is_instance_valid(player):
		return
	var offsets := _flame_offsets()
	var origin := global_position + offsets[flame_index % 4]
	flame_index += 1
	var target := _nearest_enemy(origin)
	if target == null:
		return
	var bolt := Bolt.new()
	bolt.shooter = player
	bolt.direction = (target.global_position + Vector2(0, -35) - origin).normalized()
	get_parent().add_child(bolt)
	bolt.global_position = origin


func _nearest_enemy(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_dist := RANGE
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var dist := player.global_position.distance_to(enemy.global_position)
		if dist > best_dist:
			continue
		if absf(enemy.global_position.y - player.global_position.y) > 300.0:
			continue
		best_dist = dist
		best = enemy
	return best


func _draw() -> void:
	var offsets := _flame_offsets()
	var fade := 1.0 - clampf((age - (DURATION - 1.0)) / 1.0, 0.0, 1.0)
	for i in offsets.size():
		var p: Vector2 = offsets[i]
		var flicker := 0.85 + 0.15 * sin(age * 12.0 + i * 1.7)
		# Flame body.
		draw_circle(p + Vector2(0, 2), 9.0 * flicker, Color(0.12, 0.45, 1.0, 0.9 * fade))
		draw_circle(p + Vector2(0, -4), 6.0 * flicker, Color(0.3, 0.78, 1.0, 0.95 * fade))
		draw_circle(p + Vector2(0, -8), 3.0 * flicker, Color(0.85, 0.98, 1.0, fade))
		# Fox ears.
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-8, -10), p + Vector2(-3, -20), p + Vector2(-1, -11),
		]), Color(0.16, 0.52, 1.0, 0.9 * fade))
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(8, -10), p + Vector2(3, -20), p + Vector2(1, -11),
		]), Color(0.16, 0.52, 1.0, 0.9 * fade))
		# Tail.
		draw_arc(p + Vector2(6, 6), 11.0, -0.4, 1.7, 10, Color(0.25, 0.7, 1.0, 0.8 * fade), 2.4, true)
