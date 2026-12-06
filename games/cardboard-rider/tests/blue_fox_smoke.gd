extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")

var game: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.preview_run = true
	game.level_number = 1
	game.checkpoint_pos = Layout.SPAWN
	game.collected_shards.assign(Suit.PART_IDS.keys())
	game.shards = Suit.PART_IDS.size()
	game.suit_ready = true
	game.recovery_mode = false
	game.permanent_double = false
	game.double_timer = 0.0
	game.max_hearts = 3
	game.half_hearts = 6
	game.armor = game.MAX_ARMOR
	game.portal_stacks = 0
	game.dragon_stacks = 0
	var enemy_script: Script = load("res://scripts/campaign_enemy.gd")
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(4)

	var player: CharacterBody2D = current_scene.get_node("Player")
	player.facing = 1
	game.element = Suit.FIRE
	_check("blue fox needs the portal element", not player.use_blue_fox())
	game.element = Suit.PORTAL
	var enemy = enemy_script.new()
	enemy.kind = "sprout"
	enemy.position = player.global_position + Vector2(220, 0)
	current_scene.add_child(enemy)
	enemy.pause = 999.0
	await _frames(3)
	var before: int = enemy.health
	var used: bool = player.use_blue_fox()
	await _frames(2)
	_check("G summons the blue fire fox", used and get_nodes_in_group("blue_fox").size() == 1)
	await create_timer(2.2).timeout
	_check("blue flames auto-attack nearby enemies",
		not is_instance_valid(enemy) or enemy.health < before,
		"valid=%s hp=%s before=%d" % [
			str(is_instance_valid(enemy)),
			str(enemy.health) if is_instance_valid(enemy) else "-", before])
	_check("blue fox has a cooldown", not player.use_blue_fox())

	game.suit_ready = false
	game.suit_changed.emit()
	await _frames(3)
	_check("blue fox vanishes with the suit", get_nodes_in_group("blue_fox").is_empty())

	current_scene.queue_free()
	await create_timer(0.4).timeout
	print("BLUE FOX TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("FOX %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
