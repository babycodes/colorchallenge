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
	game.element = Suit.DRAGON
	var front: Array = []
	for i in 2:
		var enemy = enemy_script.new()
		enemy.kind = "sprout"
		enemy.position = player.global_position + Vector2(130 + i * 80, 0)
		current_scene.add_child(enemy)
		enemy.pause = 999.0
		front.append(enemy)
	var behind = enemy_script.new()
	behind.kind = "sprout"
	behind.position = player.global_position + Vector2(-160, 0)
	current_scene.add_child(behind)
	behind.pause = 999.0
	await _frames(3)
	var cast: bool = player.try_power()
	await _frames(2)
	_check("J casts dragon breath", cast and get_nodes_in_group("dragon_breath").size() == 1)
	await create_timer(0.8).timeout
	var hit := 0
	for enemy in front:
		if not is_instance_valid(enemy) or enemy.health < 2:
			hit += 1
	_check("dragon breath burns the cone in front", hit == 2, "hit=%d" % hit)
	_check("dragon breath spares enemies behind", is_instance_valid(behind))

	game.loadout.assign([0, 1, 2, 3, 4])
	game.select_kit(Suit.FIRE)
	for i in 4:
		game.cycle_element()
	_check("element cycle reaches Naga", game.element == Suit.DRAGON)

	# Naga ultimate: two stacks transform into a big form for five seconds.
	game.dragon_stacks = 1
	_check("naga ultimate needs two stacks", not player.use_ultimate())
	game.dragon_stacks = 2
	var big: bool = player.use_ultimate()
	_check("naga ultimate transforms with two stacks",
		big and game.dragon_stacks == 0 and player.dragon_form_timer > 4.0)
	_check("big form enables M1",
		InputMap.has_action("primary_attack") and not InputMap.action_get_events("primary_attack").is_empty())

	var foe = enemy_script.new()
	foe.kind = "sprout"
	foe.position = player.global_position + Vector2(100, 0)
	current_scene.add_child(foe)
	foe.pause = 999.0
	await _frames(2)
	var foe_hp: int = foe.health
	player._try_dragon_swipe()
	await _frames(3)
	_check("M1 swipe damages an enemy in front",
		not is_instance_valid(foe) or foe.health < foe_hp)

	await create_timer(5.2).timeout
	_check("big form ends after five seconds",
		player.dragon_form_timer == 0.0 and player.sprite.scale == Vector2.ONE,
		"timer=%.2f scale=%s" % [player.dragon_form_timer, str(player.sprite.scale)])

	# Naga V: two dragons pincer the nearest enemy, 60 s cooldown.
	var victim = enemy_script.new()
	victim.kind = "shield"
	victim.position = player.global_position + Vector2(150, 0)
	current_scene.add_child(victim)
	victim.pause = 999.0
	await _frames(2)
	var victim_hp: int = victim.health
	var pincered: bool = player.use_dragon_pincer()
	await _frames(2)
	_check("V summons two dragons",
		pincered and get_nodes_in_group("dragon_pincer").size() == 1)
	await create_timer(0.7).timeout
	_check("dragons crush the target",
		not is_instance_valid(victim) or victim.health <= victim_hp - 10,
		"valid=%s hp=%s before=%d" % [
			str(is_instance_valid(victim)),
			str(victim.health) if is_instance_valid(victim) else "-", victim_hp])
	_check("V has a 60 second cooldown", not player.use_dragon_pincer())

	current_scene.queue_free()
	await create_timer(0.4).timeout
	print("DRAGON TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("DRAGON %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
