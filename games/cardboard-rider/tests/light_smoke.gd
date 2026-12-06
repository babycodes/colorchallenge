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
	game.element = Suit.LIGHT
	await _frames(2)
	_check("light element holds a glowing spear", player.held_spear.visible)

	var front = enemy_script.new()
	front.kind = "sprout"
	front.position = player.global_position + Vector2(220, 0)
	current_scene.add_child(front)
	front.pause = 999.0
	var behind = enemy_script.new()
	behind.kind = "sprout"
	behind.position = player.global_position + Vector2(-200, 0)
	current_scene.add_child(behind)
	behind.pause = 999.0
	await _frames(3)
	var front_hp: int = front.health
	var cast: bool = player.try_power()
	await _frames(2)
	_check("J casts the solar beam", cast and get_nodes_in_group("solar_beam").size() == 1)
	await create_timer(0.7).timeout
	_check("solar beam scorches the enemy in front",
		not is_instance_valid(front) or front.health < front_hp)
	_check("solar beam spares the enemy behind", is_instance_valid(behind))

	# C: void rain over an area ahead.
	var rain_foe = enemy_script.new()
	rain_foe.kind = "sprout"
	rain_foe.position = player.global_position + Vector2(230, 0)
	current_scene.add_child(rain_foe)
	rain_foe.pause = 999.0
	await _frames(3)
	var rain_hp: int = rain_foe.health
	var rained: bool = player.use_void_rain()
	await _frames(2)
	_check("C summons void rain", rained and get_nodes_in_group("void_rain").size() == 1)
	await create_timer(0.7).timeout
	_check("void rain hurts enemies in the area",
		not is_instance_valid(rain_foe) or rain_foe.health < rain_hp)
	_check("void rain has a cooldown", not player.use_void_rain())

	# M1: glowing spear thrust.
	var spear_foe = enemy_script.new()
	spear_foe.kind = "sprout"
	spear_foe.position = player.global_position + Vector2(120, 0)
	current_scene.add_child(spear_foe)
	spear_foe.pause = 999.0
	await _frames(3)
	var spear_hp: int = spear_foe.health
	player._try_light_spear()
	await _frames(3)
	_check("M1 spear pierces the enemy in front",
		not is_instance_valid(spear_foe) or spear_foe.health < spear_hp)

	game.loadout.assign([0, 1, 2, 3, 5])
	game.select_kit(Suit.FIRE)
	for i in 4:
		game.cycle_element()
	_check("element cycle reaches Light", game.element == Suit.LIGHT)

	current_scene.queue_free()
	await create_timer(0.4).timeout
	print("LIGHT TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("LIGHT %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
