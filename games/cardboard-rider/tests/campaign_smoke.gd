extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")

var game: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.save_path = "user://campaign_smoke_%d.json" % OS.get_process_id()
	game.permanent_double = false
	game.double_timer = 0.0
	game.max_hearts = 3
	game.portal_stacks = 0
	game.dragon_stacks = 0
	game.element = game.Suit.FIRE
	game.collected_shards.assign(game.Suit.PART_IDS.keys())
	game.suit_ready = true
	game.reset_health()
	game.campaign_finished = false
	game.level_number = 1
	game.checkpoint_pos = Layout.SPAWN
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(4)
	var distinct_kinds := {}
	var unique_layouts := {}
	var prior_kinds := {}
	var boss_ids := {}
	var mini_ids := {}

	for level in range(1, Layout.SOURCE_LEVEL_COUNT + 1):
		var map := current_scene
		var player := map.get_node("Player") as CharacterBody2D
		_check("loaded level %d" % level, game.level_number == level and player.global_position.distance_to(Layout.SPAWN) < 4.0)
		if level == 1:
			_verify_hud_and_health(map.get_node("HUD"), player)
			await _crouch_and_jump(map, player)
			await _feet()
		if level > 1:
			var layout := Layout.build(level)
			unique_layouts[str(layout.ground) + str(layout.platforms)] = true
			_check("expanded stage %d" % level, map.world_right > 3800.0)
			if level == 2:
				await _cross_gap(player, layout.ground[0], layout.ground[1])
			var roster := {}
			var fair_health := true
			for enemy in get_nodes_in_group("enemy"):
				roster[enemy.kind] = enemy
				distinct_kinds[enemy.kind] = true
				if not enemy.boss and enemy.health not in [2, 3]:
					fair_health = false
			_check("ordinary enemies have 2–3 health in level %d" % level, fair_health)

			var former_boss := Layout.boss_kind(level - 1)
			if not former_boss.is_empty():
				var mini := Layout.mini_kind(former_boss)
				_check("level %d introduces the previous boss as a new mini" % level,
					roster.has(mini) and not prior_kinds.has(mini))
				mini_ids[mini] = true
				if roster.has(mini):
					await _mini_combat(player, roster[mini], level)
				if level == 11 or level == 21:
					var debut := "shield" if level == 11 else "dart"
					_check("new regular enemy in level %d" % level, roster.has(debut) and not prior_kinds.has(debut))
			for kind in roster:
				prior_kinds[kind] = true
			for i in range(1, layout.ground.size()):
				var previous: Rect2 = layout.ground[i - 1]
				var current: Rect2 = layout.ground[i]
				var gap := current.position.x - previous.end.x
				var rise := previous.position.y - current.position.y
				if rise > 78.0:
					var found := false
					for ladder: Vector3 in layout.ladders:
						if ladder.x > previous.end.x and ladder.x < current.position.x and ladder.y < current.position.y and ladder.z == previous.position.y:
							found = true
					_check("ladder route %d.%d" % [level, i], found)
				else:
					_check("jump route %d.%d" % [level, i], gap <= 105.0 and rise >= -90.0)
			if level == 4:
				await _climb_terrace(player, layout.ground[1], layout.ground[2], layout.ladders[0])
			if level % 10 != 0:
				_check("elevated exit in level %d" % level, layout.exit.y < Layout.SPAWN.y)

		if level % 5 == 0:
			boss_ids[Layout.boss_kind(level)] = true
			await _challenge(map, player, level)
		else:
			_check("no boss in level %d" % level, not is_instance_valid(map.boss))

		player.global_position = map.get_node("Exit").global_position
		player.velocity = Vector2.ZERO
		await _frames(5)
		_check("exit clears level %d" % level, game.level_finished)
		if level < Layout.SOURCE_LEVEL_COUNT:
			var next := InputEventAction.new()
			next.action = &"interact"
			next.pressed = true
			game._unhandled_input(next)
			if not game.transitioning:
				_check("continue input", false)
				break
			await scene_changed
			await _frames(4)

	_check("layout variation", unique_layouts.size() == Layout.SOURCE_LEVEL_COUNT - 1)
	_check("enemy roster", distinct_kinds.size() == 45 and boss_ids.size() == 20 and mini_ids.size() == 19)
	_check("level 100 unlocks the expanded campaign", not game.campaign_finished and game.advance_level())
	await scene_changed
	await _frames(4)
	_check("level 101 opens the first area", game.level_number == 101 and Layout.chapter(101) == 0)
	game.level_number = Layout.LEVEL_COUNT
	game.checkpoint_pos = Layout.SPAWN
	reload_current_scene()
	await scene_changed
	await _frames(4)
	var final_map := current_scene
	var final_player := final_map.get_node("Player") as CharacterBody2D
	await _challenge(final_map, final_player, Layout.LEVEL_COUNT)
	final_player.global_position = final_map.get_node("Exit").global_position
	final_player.velocity = Vector2.ZERO
	await _frames(5)
	_check("campaign complete", game.campaign_finished and not game.advance_level())
	game.campaign_finished = false
	game.level_number = 1
	game.suit_ready = false
	game.load_game()
	_check("save restores completed campaign", game.level_number == Layout.LEVEL_COUNT and game.suit_ready and game.campaign_finished)
	game.level_number = 20
	game.checkpoint_pos = Vector2(2320, 640)
	game.save_game()
	game.load_game()
	_check("old completed level-20 save resumes at 21",
		game.level_number == 21 and game.suit_ready and not game.campaign_finished and game.checkpoint_pos == Layout.SPAWN)
	game.level_number = 25
	game.campaign_finished = true
	game.checkpoint_pos = Vector2(2320, 640)
	game.save_game()
	game.load_game()
	_check("old completed level-25 save resumes at 26",
		game.level_number == 26 and game.suit_ready and not game.campaign_finished and game.checkpoint_pos == Layout.SPAWN)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	await create_timer(.45).timeout
	print("CAMPAIGN TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _verify_hud_and_health(hud: Node, player: CharacterBody2D) -> void:
	_check("HUD displays five icons for equipped parts",
		hud.collection_icons.parts_mask == game.Suit.FULL and hud.vitals_icons.show_armor)
	for i in game.MAX_ARMOR:
		player.invulnerable = 0.0
		player.take_damage(player.global_position + Vector2(100, 0))
		_check("armor hit %d consumes one plate" % (i + 1),
			game.armor == game.MAX_ARMOR - i - 1 and game.half_hearts == 6 and hud.vitals_icons.armor == game.armor)
	player.invulnerable = 0.0
	player.take_damage(player.global_position + Vector2(100, 0))
	_check("unarmored hit costs half a heart and updates HUD",
		game.half_hearts == 5 and hud.vitals_icons.half_hearts == 5)
	game.cycle_element()
	_check("switching element does not refill armor", game.armor == 0)
	_check("empty armor shatters the suit", not game.suit_ready and game.recovery_mode)
	# The rest of the campaign test needs the suit back.
	game.collected_shards.assign(game.Suit.PART_IDS.keys())
	game.shards = game.Suit.PART_IDS.size()
	game.suit_ready = true
	game.recovery_mode = false
	game.armor = game.MAX_ARMOR
	game.suit_changed.emit()
	game.element = game.Suit.FIRE
	game.reset_health()
	game.vitals_changed.emit(game.half_hearts, game.armor)
	player.hurt_timer = 0.0
	player.velocity = Vector2.ZERO
	player.invulnerable = 0.0


func _crouch_and_jump(map: Node, player: CharacterBody2D) -> void:
	_check("Up and Space input bindings coexist",
		InputMap.action_get_events("jump_up")[0].physical_keycode == KEY_UP and
		InputMap.action_get_events("jump")[0].physical_keycode == KEY_SPACE)
	Input.action_press("move_down")
	await _frames(3)
	var collider: CollisionShape2D = player.get_node("Collision")
	_check("Down lowers the collider while preserving its foot position",
		player.crouched and collider.shape.size.y < 70 and absf(collider.position.y + collider.shape.size.y / 2.0) < .1)
	var ceiling: StaticBody2D = map._add_static(Rect2(player.global_position - Vector2(25, 105), Vector2(50, 32)))
	await _frames(2)
	Input.action_release("move_down")
	await _frames(3)
	_check("release under a low ceiling keeps Rider crouched", player.crouched)
	ceiling.queue_free()
	await _frames(4)
	_check("Rider stands when there is clearance", not player.crouched and collider.shape.size.y == 103)
	Input.action_press("jump_up")
	await _frames(6)
	Input.action_release("jump_up")
	_check("Up sends Rider into a real jump", player.velocity.y < -100.0 and not player.is_on_floor())
	await _frames(42)


func _mini_combat(player: CharacterBody2D, enemy: CharacterBody2D, level: int) -> void:
	var label := "mini in level %d" % level
	_check(label + " fights as a normal enemy", enemy.mini_boss and not enemy.boss and enemy.maximum == 3 and enemy.airborne == Layout.is_airborne(Layout.boss_kind(level - 1)))
	game.element = game.Suit.FIRE
	enemy.pause = 5.0
	for expected_health in [2, 1, 0]:
		player.global_position = enemy.global_position + Vector2(-140, 50.0 - enemy.size.y * .5)
		player.velocity = Vector2.ZERO
		player.facing = 1
		player.power_cooldown = 0.0
		_check(label + " accepts a shot", player.try_power())
		await _frames(20)
		var health_after := int(enemy.health) if is_instance_valid(enemy) else 0
		_check(label + " health is %d after a real shot" % expected_health, health_after == expected_health)
		if not is_instance_valid(enemy):
			return


func _cross_gap(player: CharacterBody2D, takeoff: Rect2, landing: Rect2) -> void:
	player.global_position = Vector2(takeoff.end.x - 44.0, takeoff.position.y - 1.0)
	await _frames(6)
	Input.action_press("move_right")
	await _frames(5)
	Input.action_press("jump")
	await _frames(50)
	Input.action_release("move_right")
	Input.action_release("jump")
	await _frames(4)
	_check("player jumps and lands across a campaign gap",
		player.global_position.x > landing.position.x and player.is_on_floor() and absf(player.global_position.y - landing.position.y) < 2.0)


func _climb_terrace(player: CharacterBody2D, low: Rect2, high: Rect2, ladder: Vector3) -> void:
	player.global_position = Vector2(low.end.x - 25.0, low.position.y - 1.0)
	player.velocity = Vector2.ZERO
	await _frames(6)
	Input.action_press("move_up")
	Input.action_press("jump_up")
	var frame_count := ceili((low.position.y - high.position.y + 10.0) / 130.0 * 60.0)
	await _frames(frame_count)
	Input.action_release("move_up")
	Input.action_release("jump_up")
	_check("real input climbs the terrace ladder",
		absf(player.global_position.x - ladder.x) < 4.0 and player.global_position.y < high.position.y)
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(58)
	Input.action_release("jump")
	Input.action_release("move_right")
	await _frames(5)
	_check("player climbs then lands on the elevated terrace",
		player.is_on_floor() and player.global_position.x > high.position.x and absf(player.global_position.y - high.position.y) < 2.0)


func _challenge(map: Node, player: CharacterBody2D, level: int) -> void:
	player.global_position = map.get_node("Exit").global_position
	await _frames(5)
	_check("boss %d locks exit" % level, not game.level_finished)
	var boss: CharacterBody2D = map.boss
	_check("boss %d arena and identity" % level, boss.kind == Layout.boss_kind(level) and boss.airborne == Layout.is_airborne(boss.kind))
	player.global_position = boss.global_position - Vector2(230, 0)
	boss.attack_time = 0.02
	await _frames(59)
	var shots := get_nodes_in_group("boss_hazard")
	_check("boss %d launches telegraphed hazards" % level, not shots.is_empty())
	if not shots.is_empty():
		var shot: Node2D = shots.back()
		var origin := shot.global_position
		await _frames(4)
		_check("boss %d hazard travels or hits a surface" % level, not is_instance_valid(shot) or shot.global_position.distance_to(origin) > 15.0)
	for projectile in get_nodes_in_group("boss_hazard"):
		projectile.queue_free()
	boss.pause = 3.0
	player.global_position = boss.global_position + Vector2(-145, 50.0 - boss.size.y * .5)
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0.0
	player.power_cooldown = 0.0
	player.facing = 1
	game.element = game.Suit.FIRE
	var before: int = boss.health
	_check("cast at boss %d" % level, player.try_power())
	await _frames(18)
	_check("real projectile hits boss %d" % level, boss.health == before - 1)
	if level == 10:
		await _test_boss_frost(player, boss)
	while boss.health > 0:
		boss.invulnerability = 0.0
		boss.take_element_hit(game.Suit.FIRE)
	await _frames(3)
	_check("defeated boss %d opens exit" % level, map.exit_lock_reason().is_empty())


func _test_boss_frost(player: CharacterBody2D, boss: CharacterBody2D) -> void:
	var first_hp: int = boss.health
	boss.pause = 6.0
	player.hurt_timer = 0.0
	game.element = game.Suit.ICE
	for stack in range(1, boss.status.frost_limit + 1):
		player.global_position = boss.global_position + Vector2(-145, 50.0 - boss.size.y * .5)
		player.velocity = Vector2.ZERO
		player.power_cooldown = 0.0
		_check("boss ice projectile %d cast" % stack, player.try_power())
		await _frames(21)
		_check("boss ice projectile %d damages and adds frost" % stack, boss.health == first_hp - stack and boss.status.frost == stack)
		_check("boss freeze threshold at hit %d" % stack, (boss.status.frozen > 0.0) == (stack == boss.status.frost_limit))
	game.element = game.Suit.FIRE


func _feet() -> void:
	var player := current_scene.get_node("Player") as CharacterBody2D
	var sprite := player.get_node("Sprite")
	await _frames(5)
	_check("idle sole against physical ground", absf(player.global_position.y + sprite.visual_sole_y - 640.0) < 1.2)
	Input.action_press("move_right")
	for i in 16:
		await _frames(1)
		_check("running sole contact %d" % i, sprite.planted and absf(player.global_position.y + sprite.visual_sole_y - 640.0) < 1.2)
	Input.action_release("move_right")
	Input.action_press("jump")
	await _frames(5)
	Input.action_release("jump")
	_check("sole is released in the air", not sprite.planted and player.global_position.y < 620.0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool) -> void:
	if not passed:
		failures += 1
	print("CAMPAIGN %s %s" % ["PASS" if passed else "FAIL", label])
