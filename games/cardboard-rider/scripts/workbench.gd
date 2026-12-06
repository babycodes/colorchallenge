extends Area2D
## The power core activates when the five distinct parts are present.

@onready var sprite: Sprite2D = $Sprite

var player_inside: Node2D = null
var hud: Node = null
var base_modulate := Color(1, 1, 1, 1)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	hud = get_tree().get_first_node_in_group("hud")
	base_modulate = sprite.modulate
	Game.suit_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if player_inside == null:
		return
	if Game.suit_ready:
		_show_prompt("J jurus · U ganti elemen")
	elif Game.part_count() == 5:
		_show_prompt("[E] Aktifkan kostum")
	else:
		_show_prompt("Kumpulkan dua tangan, dua kaki, dan helm (%d/5)" % Game.part_count())
	if Input.is_action_just_pressed("interact") and Game.assemble_suit():
		Sfx.play("unlock", -4.0)
		player_inside.play_unlock()


func _refresh() -> void:
	if sprite:
		sprite.modulate = Color(1.25, 1.15, 0.8, 1.0) if not Game.suit_ready and Game.part_count() == 5 else base_modulate


func _show_prompt(text: String) -> void:
	if hud and hud.has_method("show_prompt"):
		hud.show_prompt(text)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = body
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body == player_inside:
		player_inside = null
		if hud and hud.has_method("show_prompt"):
			hud.show_prompt("")
