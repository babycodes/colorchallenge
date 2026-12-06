extends Node2D
## Blue-fire bolt fired by the fire fox flames.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")

const SPEED := 640.0
const LIFE := 1.2

var direction := Vector2.RIGHT
var shooter: CollisionObject2D
var age := 0.0


func _ready() -> void:
	z_index = 4


func _physics_process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	var destination := global_position + direction * SPEED * delta
	var ray := PhysicsRayQueryParameters2D.create(global_position, destination, 1)
	if is_instance_valid(shooter):
		ray.exclude = [shooter.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var target: Object = hit.collider
		if target.has_method("take_element_hit"):
			target.take_element_hit(Suit.FIRE, Status.Wind.GUST, 1 if direction.x >= 0.0 else -1)
		queue_free()
		return
	global_position = destination
	rotation = direction.angle()
	queue_redraw()


func _draw() -> void:
	var trail := PackedVector2Array([
		Vector2(-18, 0), Vector2(-4, -6), Vector2(6, 0), Vector2(-4, 6),
	])
	draw_colored_polygon(trail, Color(0.16, 0.55, 1.0, 0.55))
	draw_circle(Vector2.ZERO, 7.0, Color(0.24, 0.68, 1.0, 0.95))
	draw_circle(Vector2(2, -1), 3.5, Color(0.85, 0.98, 1.0, 1.0))
