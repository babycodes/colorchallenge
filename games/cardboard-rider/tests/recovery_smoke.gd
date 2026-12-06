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
	game.permanent_double = false
	game.double_timer = 0.0
	game.max_hearts = 3
	game.portal_stacks = 0
	game.dragon_stacks = 0
	game.level_number = 1
	game.collected_shards.assign(Suit.PART_IDS.keys())
	game.shards = Suit.PART_IDS.size()
	game.suit_ready = true
	game.recovery_mode = false
	game.checkpoint_pos = Layout.SPAWN
	game.reset_health()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(4)

	for i in 5:
		game.damage_player()
	_check("five hits break the suit", not game.suit_ready and game.recovery_mode and game.armor == 0)
	_check("broken suit loses every part", game.part_count() == 0 and game.shards == 0)

	await create_timer(2.8).timeout
	var spawned := get_nodes_in_group("recovery_part")
	_check("stage spawns replacement parts", spawned.size() >= 1, "count=%d" % spawned.size())

	for id in Suit.PART_IDS.keys():
		game.collect_shard(id)
	_check("collecting all parts restores the suit",
		game.suit_ready and not game.recovery_mode and game.armor == game.MAX_ARMOR)
	await _frames(3)
	_check("leftover recovery parts are removed", get_nodes_in_group("recovery_part").is_empty())

	# A rider without a suit must still be able to defeat a boss by stomping.
	game.suit_ready = false
	game.recovery_mode = true
	game.collected_shards.clear()
	game.shards = 0
	game.level_number = 10
	game.checkpoint_pos = Layout.SPAWN
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(5)
	var boss: CharacterBody2D = current_scene.boss
	var player: CharacterBody2D = current_scene.get_node("Player")
	player.set_physics_process(false)
	var before: int = boss.health
	for i in 6:
		player.global_position = boss.global_position - Vector2(0, boss.size.y + 2)
		player.velocity = Vector2(0, 400)
		await _frames(2)
	_check("stomping hurts a boss without powers",
		boss.health < before, "before=%d after=%d" % [before, boss.health])

	current_scene.queue_free()
	await create_timer(0.5).timeout
	print("RECOVERY TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("RECOVERY %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
