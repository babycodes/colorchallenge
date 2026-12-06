extends Area2D
## Flag checkpoint: updates the respawn point once.

@onready var sprite: Sprite2D = $Sprite

var activated := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if activated or not body.is_in_group("player"):
		return
	activated = true
	Game.activate_checkpoint(global_position)
	Sfx.play("collect", -12.0)
	sprite.modulate = Color(1.2, 1.3, 1.0, 1.0)
	var tween := create_tween()
	tween.tween_property(sprite, "position:y", sprite.position.y - 8.0, 0.12)
	tween.tween_property(sprite, "position:y", sprite.position.y, 0.18)
