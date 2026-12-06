extends Node2D
## Portal rain: four portals open at a fixed spot in front of the rider.

const PORTAL_HEIGHT := 250.0
const PORTAL_XS := [-84.0, -28.0, 28.0, 84.0]
const DAMAGE := 1
const SWORD_HALF_WIDTH := 90.0

var age := 0.0
var struck := false


func _ready() -> void:
	z_index = 4
	add_to_group("portal_strike")


func _process(delta: float) -> void:
	age += delta
	if age >= 0.58 and not struck:
		struck = true
		_strike()
	if age >= 1.15:
		queue_free()
		return
	queue_redraw()


func _strike() -> void:
	# Each sword deals 1 damage in its own column; overlapping swords stack.
	for lane in PORTAL_XS:
		var impact_x: float = global_position.x + lane
		for enemy in get_tree().get_nodes_in_group("enemy"):
			var dx := absf(enemy.global_position.x - impact_x)
			var dy: float = enemy.global_position.y - global_position.y
			if dx <= SWORD_HALF_WIDTH and dy > -190.0 and dy < 80.0:
				enemy.invulnerability = 0.0
				if enemy.has_method("take_portal_hit"):
					enemy.take_portal_hit(DAMAGE)
				else:
					enemy._hit(DAMAGE)


func _draw() -> void:
	var open_t := clampf(age / 0.26, 0.0, 1.0)
	var fade := 1.0 - clampf((age - 0.9) / 0.25, 0.0, 1.0)
	var center := Vector2(0, -PORTAL_HEIGHT)
	var purple := Color(0.64, 0.38, 1.0, fade)
	var dark := Color(0.15, 0.05, 0.27, 0.85 * fade)

	var rx := 27.0 * open_t
	var ry := 9.0 * open_t
	# Four portals open in a row.
	for px in PORTAL_XS:
		var pc := center + Vector2(px, 0)
		var points := PackedVector2Array()
		for i in 20:
			var angle := TAU * i / 20.0
			points.append(pc + Vector2(cos(angle) * rx, sin(angle) * ry))
		if points.size() >= 3:
			draw_colored_polygon(points, dark)
			points.append(points[0])
			draw_polyline(points, purple, 2.2, true)
		for i in 2:
			var arc_radius := 6.0 + i * 4.5
			draw_arc(pc, arc_radius * open_t + 2.0,
				age * 6.0 + i * 1.7, age * 6.0 + i * 1.7 + 2.4, 12, purple, 1.4, true)

	if age > 0.26 and age < 0.95:
		var progress := clampf((age - 0.26) / 0.34, 0.0, 1.0)
		var sword_color := Color(0.9, 0.84, 1.0, fade)
		var y := lerpf(-PORTAL_HEIGHT, -30.0, progress)
		for px in PORTAL_XS:
			_draw_sword(Vector2(px, y), sword_color)


func _draw_sword(at: Vector2, color: Color) -> void:
	draw_line(at + Vector2(0, -20), at, color, 3.0, true)
	draw_line(at + Vector2(-6, -16), at + Vector2(6, -16), color, 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		at, at + Vector2(-3, -6), at + Vector2(3, -6),
	]), color)
