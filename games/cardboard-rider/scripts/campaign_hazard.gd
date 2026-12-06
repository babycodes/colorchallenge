extends Node2D

const Aim := preload("res://scripts/boss_aim.gd")

var speed := Vector2.ZERO
var originator: CollisionObject2D
var sky := false
var attack_move := Aim.Move.AIM
var lifetime := 2.1


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	var destination := global_position + speed * delta
	var omit: Array[RID] = []
	if is_instance_valid(originator):
		omit.append(originator.get_rid())
	var ray := PhysicsRayQueryParameters2D.create(global_position, destination, 1, omit)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var target: Object = hit.collider
		if target.has_method("take_damage") and target.is_in_group("player"):
			target.take_damage(global_position)
		queue_free()
	else:
		global_position = destination


func _draw() -> void:
	if attack_move == Aim.Move.WAVE:
		for i in 3:
			var point := Vector2(-signf(speed.x) * i * 12.0, 8.0)
			draw_arc(point, 16.0 - i * 3.0, PI, TAU, 18, Color("#ffc16e"), 4.0, true)
		return
	var tail := -speed.normalized() * (24.0 if attack_move == Aim.Move.RAIN else 16.0)
	draw_line(tail, Vector2.ZERO, Color("#e2b1f3") if sky else Color("#fa9d6d"), 8.0, true)
	draw_circle(Vector2.ZERO, 7.5, Color("#fff2b2"), true, -1, true)
