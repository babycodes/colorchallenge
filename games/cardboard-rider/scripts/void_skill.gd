extends Node2D
## Void skill: a black hole swallows every enemy around the rider.

const RADIUS := 1100.0

var age := 0.0
var done := false


func _ready() -> void:
	z_index = 7
	add_to_group("void_skill")


func _process(delta: float) -> void:
	age += delta
	if not done and age >= 0.55:
		done = true
		_unleash()
	if age > 1.9:
		queue_free()
		return
	queue_redraw()


func _unleash() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if global_position.distance_to(enemy.global_position) > RADIUS:
			continue
		enemy.invulnerability = 0.0
		if enemy.boss or enemy.mini_boss:
			enemy._hit(20)
			enemy.pause = maxf(enemy.pause, 1.5)
		else:
			enemy.invulnerability = 0.0
			if enemy.has_method("take_portal_hit"):
				enemy.take_portal_hit(999)
			else:
				enemy._hit(999)


func _draw() -> void:
	var grow := clampf(age / 0.55, 0.0, 1.0)
	var fade := 1.0 - clampf((age - 1.3) / 0.55, 0.0, 1.0)
	var core := 28.0 + 130.0 * grow
	draw_circle(Vector2.ZERO, core, Color(0.01, 0.0, 0.03, 0.94 * fade))
	draw_arc(Vector2.ZERO, core, 0.0, TAU, 64, Color(0.6, 0.24, 1.0, 0.9 * fade), 4.0, true)
	for i in 3:
		var ring := 150.0 + age * 820.0 + i * 110.0
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 80,
			Color(0.42, 0.12, 0.66, maxf(0.0, 0.32 - i * 0.08) * fade), 3.0, true)
	for i in 5:
		draw_arc(Vector2.ZERO, 58.0 + i * 26.0,
			age * 4.0 + i, age * 4.0 + i + 2.6, 32,
			Color(0.72, 0.42, 1.0, 0.6 * fade), 2.0, true)
