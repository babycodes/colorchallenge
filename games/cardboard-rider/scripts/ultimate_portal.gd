extends Node2D
## Ultimate: opens a realm portal that drags nearby enemies into another world.

const RADIUS := 620.0

var age := 0.0
var done := false
var portals: Array[Vector2] = []


func _ready() -> void:
	z_index = 6
	add_to_group("ultimate_portal")


func _process(delta: float) -> void:
	age += delta
	if not done and age < 0.32:
		portals.clear()
		for enemy in get_tree().get_nodes_in_group("enemy"):
			if global_position.distance_to(enemy.global_position) <= RADIUS:
				portals.append(enemy.global_position - global_position)
	if not done and age >= 0.32:
		done = true
		_banish()
	if age > 1.3:
		queue_free()
		return
	queue_redraw()


func _banish() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if global_position.distance_to(enemy.global_position) > RADIUS:
			continue
		enemy.invulnerability = 0.0
		if enemy.boss or enemy.mini_boss:
			enemy._hit(6)
			enemy.pause = maxf(enemy.pause, 0.9)
		else:
			enemy.invulnerability = 0.0
			if enemy.has_method("take_portal_hit"):
				enemy.take_portal_hit(999)
			else:
				enemy._hit(999)


func _draw() -> void:
	var expand := clampf(age / 0.9, 0.0, 1.0)
	var fade := 1.0 - clampf((age - 0.9) / 0.4, 0.0, 1.0)
	var purple := Color(0.66, 0.38, 1.0, 0.75 * fade)
	# Realm portal under each caught enemy.
	for point in portals:
		var p := point + Vector2(0, -20)
		var rx := 30.0 * clampf(age / 0.32, 0.0, 1.0)
		var ry := 10.0 * clampf(age / 0.32, 0.0, 1.0)
		_ellipse(p, rx, ry, Color(0.16, 0.05, 0.3, 0.8 * fade), purple)
		draw_arc(p, maxf(rx, 2.0), age * 5.0, age * 5.0 + 2.6, 14, purple, 1.6, true)
	# Shock ring from the rider.
	var ring := 60.0 + 520.0 * expand
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 64, purple, 3.0, true)
	draw_arc(Vector2.ZERO, ring * 0.72, 0.4, 4.6, 48, Color(0.82, 0.58, 1.0, 0.5 * fade), 1.8, true)


func _ellipse(center: Vector2, rx: float, ry: float, fill: Color, stroke: Color) -> void:
	if rx < 1.0 or ry < 1.0:
		return
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * i / 24.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, stroke, 2.0, true)
