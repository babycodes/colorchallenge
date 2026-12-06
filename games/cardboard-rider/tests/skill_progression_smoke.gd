extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")
const Skills := preload("res://scripts/skill_catalog.gd")
const SkillCast := preload("res://scripts/skill_cast.gd")

var game: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.save_path = "user://skill_progression_%d.json" % OS.get_process_id()
	check(game.unlocked_kits == [0] and game.loadout == [0] and not game.select_kit(1),
		"new save starts with Fire and cannot equip a locked kit")
	check(not game.replay_level(1) and not game.set_kit_carried(0, false),
		"replay and an empty loadout are unavailable at the start")
	game.collected_shards.assign(game.Suit.PART_IDS.keys())
	game.suit_ready = true
	game.reset_health()
	game.level_number = 5
	check(game.award_boss_skill() == -1, "outpost bosses do not grant a kit")
	game.level_number = 10
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await process_frame
	var map := current_scene
	var rider: CharacterBody2D = map.get_node("Player")
	check(rider.try_power() and rider.use_ultimate() and not rider.use_ultimate(),
		"Fire casts its original skill and cooldown-based ultimate")
	check(game.unlocked_kits == [0], "the live level-10 boss has not granted Ice")
	var boss: CharacterBody2D = map.boss
	boss.invulnerability = 0.0
	boss.take_element_hit(game.Suit.FIRE, 0, 1, boss.health)
	check(game.unlocked_kits == [0, 1] and game.loadout == [0, 1] and game.award_boss_skill() == -1,
		"defeating the real boss grants Ice exactly once and adds it to a free slot")
	var hud := map.get_node("HUD")
	check(hud.message_label.text.contains(Skills.ultimate_name(1)),
		"boss reward announces the paired ultimate")
	game.load_game()
	check(game.unlocked_kits == [0, 1] and game.loadout == [0, 1],
		"boss award survives loading a save taken before the exit")
	for id in range(2, Skills.LAST_ID + 1):
		game.level_number = id * 10
		if game.award_boss_skill() != id:
			check(false, "milestone reward matches its skill ID %d" % id)
	var titles := {}
	var ultimates := {}
	var patterns := {}
	for id in range(Skills.LAST_ID + 1):
		titles[Skills.title(id)] = true
		ultimates[Skills.ultimate_name(id)] = true
		var signature := Vector3i(Skills.family(id), Skills.pattern(id, false), Skills.pattern(id, true))
		patterns[signature] = true
	check(titles.size() == 101 and ultimates.size() == 101 and patterns.size() == 101,
		"all 101 kits have distinct names and distinct family-and-pattern combinations")
	check(game.unlocked_kits.size() == 101 and game.loadout == [0, 1, 2, 3, 4]
		and not game.set_kit_carried(100, true) and not game.select_kit(100),
		"the sixth kit goes to storage and cannot be equipped until there is room")
	check(game.set_kit_carried(2, false) and game.set_kit_carried(100, true) and game.select_kit(100),
		"players can exchange a carried kit for a late boss reward")
	await _test_combat(rider, map)
	var expected: Array[int] = game.loadout.duplicate()
	hud.open_skill_library()
	var library: Control = hud.skill_library
	await process_frame
	check(paused and library.visible and library.list.item_count == 101 and library.slots.get_child_count() == 5,
		"the real collection screen pauses play and displays all 101 kits and five slots")
	library.filter.select(Skills.family(100) + 1)
	library.filter.item_selected.emit(library.filter.selected)
	check(library.list.item_count == 10, "color filter narrows the stored kits to a family")
	library.order.select(1)
	library.order.item_selected.emit(1)
	check(library.list.item_count == 10, "sorting by specialty preserves the color filter")
	library.close()

	game.select_kit(100)
	game.level_number = Layout.LEVEL_COUNT
	game.suit_ready = false
	game.finish_level()
	hud.show_complete()
	check(hud.replay_button.visible, "finishing level 1000 displays a replay entry point")
	hud.replay_button.pressed.emit()
	await process_frame
	check(library.level_grid.get_child_count() == 100 and library.level_grid.get_child(99).text == "1000",
		"replay picker includes the final level")
	for _page in 9:
		library.previous.pressed.emit()
	check(library.level_grid.get_child(0).text == "1", "replay picker includes the first level")
	library.level_grid.get_child(6).pressed.emit()
	await scene_changed
	await process_frame
	check(game.level_number == 7 and game.campaign_finished and game.replay_mode and not game.level_finished and not paused and game.suit_ready,
		"choosing any level resumes play in that level")
	game.load_game()
	check(game.level_number == 7 and game.campaign_finished and game.replay_mode and game.loadout == expected
		and game.active_kit == 100 and game.unlocked_kits.size() == 101,
		"replay progress and full collection survive app reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	current_scene.queue_free()
	await create_timer(.15).timeout
	print("SKILL PROGRESSION TEST SUMMARY failures=%d" % failures)
	quit(1 if failures else 0)


func _test_combat(rider: CharacterBody2D, map: Node) -> void:
	rider.global_position = Vector2(450, 640)
	rider.facing = 1
	rider.power_cooldown = 0
	rider.ultimate_cooldown = 0
	check(rider.try_power() and _last_cast(map).pattern == Skills.pattern(100, false),
		"the equipped late kit casts its configured skill pattern")
	check(rider.use_ultimate() and _last_cast(map).ultimate and not rider.use_ultimate(),
		"the equipped late kit casts its paired ultimate with a cooldown")
	# Clear the active effects before the next damage assertion.
	for child in map.get_children():
		if child.get_script() == SkillCast:
			child.queue_free()
	game.set_kit_carried(0, false)
	game.set_kit_carried(6, true)
	game.select_kit(6)
	rider.power_cooldown = 0
	var enemy_script: Script = load("res://scripts/campaign_enemy.gd")
	var target: CharacterBody2D = enemy_script.new()
	target.kind = "beetle"
	target.position = rider.global_position + Vector2(190, 0)
	map.add_child(target)
	target.pause = 10.0
	var before: int = target.health
	check(rider.try_power(), "Batu casts its wide zone")
	await create_timer(.25).timeout
	check(is_instance_valid(target) and target.health < before, "a new skill deals real damage to an enemy in range")
	game.set_kit_carried(6, false)
	game.set_kit_carried(18, true)
	game.select_kit(18)
	rider.power_cooldown = 0.0
	rider.invulnerable = 0.0
	var armor: int = game.armor
	check(rider.try_power() and rider.skill_guard > 0.0, "the support kit raises a guard")
	rider.take_damage(rider.global_position + Vector2(50, 0))
	check(game.armor == armor and rider.skill_guard == 0.0, "guard absorbs exactly one enemy hit")
	game.select_kit(100)
	check(game.set_kit_carried(18, false) and game.set_kit_carried(0, true), "loadout can restore earlier choices")


func _last_cast(map: Node) -> Node:
	for index in range(map.get_child_count() - 1, -1, -1):
		var child := map.get_child(index)
		if child.get_script() == SkillCast:
			return child
	return null


func check(condition: bool, description: String) -> void:
	print("TEST %s %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		failures += 1
