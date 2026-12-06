extends Area2D
## Level exit: finishes the run when the player reaches it.

var used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if used or not body.is_in_group("player"):
		return
	var reason: String = get_parent().exit_lock_reason()
	if not reason.is_empty():
		Game.message_requested.emit(reason)
		return
	used = true
	Game.finish_level()
	Sfx.play("unlock", -4.0)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_complete"):
		hud.show_complete()
