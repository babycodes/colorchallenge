extends Node2D
## Naga skill V: two dragons flank and crush a target together.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Status := preload("res://scripts/element_status.gd")

const BITE_TIME := 0.5
const LIFE := 1.5

var target: Node2D
var age := 0.0
var bitten := false


func _ready() -> void:
	z_index = 6
	add_to_group("dragon_pincer")


func _process(delta: float) -> void:
	age += delta
	if is_instance_valid(target):
		global_position = target.global_position
	modulate.a = 1.0 - clampf((age - 1.05) / 0.45, 0.0, 1.0)
	if age >= BITE_TIME and not bitten:
		bitten = true
		_bite()
	if age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _bite() -> void:
	if not is_instance_valid(target):
		return
	for i in 2:
		if not is_instance_valid(target):
			break
		target.invulnerability = 0.0
		if target.has_method("_hit"):
			target._hit(5)
		elif target.has_method("take_element_hit"):
			target.take_element_hit(Suit.DRAGON, Status.Wind.GUST, 1 if i == 0 else -1)


func _draw() -> void:
	var close_t := clampf(age / 0.45, 0.0, 1.0)
	var retreat := clampf((age - 0.75) / 0.35, 0.0, 1.0)
	var distance := lerpf(150.0, 42.0, close_t) + retreat * 40.0
	for side in [-1.0, 1.0]:
		var head_pos := Vector2(side * distance, -42.0)
		var facing: float = -side
		draw_set_transform(head_pos, 0.0, Vector2(facing, 1.0))
		# Skill horn behind the skull.
		draw_line(Vector2(-10, -12), Vector2(-26, -28), Color("#ffcf6e"), 4.0, true)
		draw_line(Vector2(-18, -8), Vector2(-32, -18), Color("#ffb347"), 3.0, true)
		# Golden skull and snout.
		draw_colored_polygon(PackedVector2Array([
			Vector2(26, 0), Vector2(8, -14), Vector2(-20, -16),
			Vector2(-20, 16), Vector2(8, 14),
		]), Color("#ffb347"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(26, 0), Vector2(10, -6), Vector2(-6, -6),
			Vector2(-6, 6), Vector2(10, 6),
		]), Color("#ffe0a0"))
		# Teeth.
		draw_colored_polygon(PackedVector2Array([
			Vector2(24, -1), Vector2(16, -7), Vector2(16, -1),
		]), Color("#fff6d8"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(24, 1), Vector2(16, 7), Vector2(16, 1),
		]), Color("#fff6d8"))
		# Eye.
		draw_circle(Vector2(4, -6), 2.6, Color("#3b2410"))
		draw_circle(Vector2(4.8, -6.6), 1.0, Color("#fff2c4"))
	draw_set_transform(Vector2.ZERO)
