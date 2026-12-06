extends Area2D
## Crafting bench: interact to spend a shard threshold and raise armor_stage.

@onready var sprite: Sprite2D = $Sprite

var player_inside: Node2D = null
var hud: Node = null
var base_modulate := Color(1, 1, 1, 1)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	hud = get_tree().get_first_node_in_group("hud")
	base_modulate = sprite.modulate
	Game.stage_changed.connect(func(_stage: int) -> void: _refresh())


func _process(_delta: float) -> void:
	if player_inside == null:
		return
	if _bench_limit_reached():
		_show_prompt("[E] Kostum sudah dirakit")
	elif Game.can_advance():
		_show_prompt("[E] Rakit kostum")
	else:
		_show_prompt("[E] Butuh %d serpihan (%d/%d)" % [
			Game.next_threshold(), Game.shards, Game.next_threshold()])
	if Input.is_action_just_pressed("interact"):
		_interact()


func _interact() -> void:
	if _bench_limit_reached():
		Game.message_requested.emit("Kostum sudah lengkap untuk tahap ini")
		return
	if not Game.can_advance():
		Game.message_requested.emit("Serpihan belum cukup: %d/%d" % [Game.shards, Game.next_threshold()])
		return
	Game.advance_stage()
	Sfx.play("unlock", -4.0)
	if is_instance_valid(player_inside) and player_inside.has_method("play_unlock"):
		player_inside.play_unlock()
	_refresh()


func _bench_limit_reached() -> bool:
	return Game.armor_stage >= Game.MAX_STAGE or (Game.level == 1 and Game.armor_stage >= 1)


func _refresh() -> void:
	if sprite:
		sprite.modulate = Color(1.25, 1.15, 0.8, 1.0) if Game.can_advance() else base_modulate


func _show_prompt(text: String) -> void:
	if hud and hud.has_method("show_prompt"):
		hud.show_prompt(text.trim_prefix("[E] ") if OS.has_feature("android") else text)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = body
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body == player_inside:
		player_inside = null
		if hud and hud.has_method("show_prompt"):
			hud.show_prompt("")
