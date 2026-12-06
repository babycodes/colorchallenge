extends Node2D

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")
var element := Suit.FIRE
var direction := 1
var shooter: CollisionObject2D
var wind := Status.Wind.GUST
var speed := 675.0
var additional_targets := 0
var age := 0.0
var duration := 0.77
var excluded: Array[RID] = []


func _ready() -> void:
	excluded.append(shooter.get_rid())
	if element == Suit.WIND:
		match wind:
			Status.Wind.GUST: speed = 720.0
			Status.Wind.VORTEX: speed = 520.0
			Status.Wind.BLADE:
				speed = 890.0
				additional_targets = 1


func _physics_process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
		return
	var destination := global_position + Vector2(direction * speed * delta, 0)
	var ray := PhysicsRayQueryParameters2D.create(global_position, destination, 1, excluded)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	while not hit.is_empty():
		var target: Object = hit.collider
		if not target.has_method("take_element_hit"):
			queue_free()
			return
		target.take_element_hit(element, wind, direction)
		if additional_targets <= 0:
			queue_free()
			return
		additional_targets -= 1
		excluded.append(hit.rid)
		ray.exclude = excluded
		hit = get_world_2d().direct_space_state.intersect_ray(ray)
	global_position = destination
	queue_redraw()


func _draw() -> void:
	var color: Color = Suit.COLORS[element]
	match element:
		Suit.FIRE:
			var trail := PackedVector2Array([Vector2(-34 * direction, 0), Vector2(-6 * direction, -10), Vector2(4 * direction, 11)])
			draw_colored_polygon(trail, color.darkened(0.18))
			draw_circle(Vector2.ZERO, 12, color, true, -1, true)
			draw_circle(Vector2(3 * direction, -2), 6, Color("#ffe998"), true, -1, true)
		Suit.ICE:
			draw_colored_polygon(PackedVector2Array([Vector2(-13, 0), Vector2(0, -11), Vector2(13, 0), Vector2(0, 11)]), color)
			draw_line(Vector2(-23 * direction, 0), Vector2(9 * direction, 0), Color("#e7fbff"), 2.5, true)
		Suit.WIND:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(direction, 1))
			match wind:
				Status.Wind.GUST:
					for y in [-9, 0, 9]:
						draw_line(Vector2(-28 + absi(y), y), Vector2(7, y), color, 3.1, true)
					draw_arc(Vector2(-1, 0), 13, -1.4, 1.4, 19, Color("#edffcc"), 3.3, true)
				Status.Wind.VORTEX:
					for i in 3:
						var phase := age * 9.0 + i * 1.4
						draw_arc(Vector2(-i * 4, 0), 7 + i * 4, phase, phase + 3.9, 19, color, 3.0, true)
				Status.Wind.BLADE:
					draw_colored_polygon(PackedVector2Array([Vector2(17, 0), Vector2(-14,-13),
						Vector2(-7,0), Vector2(-14,13)]), Color("#eaffd4"))
					draw_line(Vector2(-37, 0), Vector2(5, 0), color, 3.4, true)
			draw_set_transform(Vector2.ZERO)
