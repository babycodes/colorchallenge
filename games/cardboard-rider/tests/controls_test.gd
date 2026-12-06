extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	var hud := current_scene.get_node("HUD")
	var controls: Control = load("res://scripts/mobile_controls.gd").new()
	hud.add_child(controls)
	await process_frame
	var game := root.get_node("Game")
	var player := current_scene.get_node("Player")
	var left: Vector2 = controls.center("move") + Vector2(-46, 0)
	var jump: Vector2 = controls.center("jump")
	var skill: Vector2 = controls.center("skill")
	check(not controls.can_craft and not controls.on_ladder, "context controls hidden at spawn")
	send_touch(left, 0, true)
	send_touch(jump, 1, true)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "move and jump together")
	drag(controls.center("move") + Vector2(42, 0), 0)
	check(Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"), "joystick changes direction")
	send_touch(left, 0, false)
	check(not Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"), "independent release")
	controls._pause()
	check(paused and not Input.is_action_pressed("jump"), "pause clears held actions")
	controls._resume()

	send_touch(skill, 2, true)
	await create_timer(0.42).timeout
	check(controls.wheel_open and player.combat.cooldown_fraction("dash") == 0, "holding opens wheel without casting")
	var shield: Vector2 = controls.wheel_point(2)
	drag(shield, 2)
	check(controls.focused_skill == 2, "drag selects the shield icon")
	send_touch(shield, 2, false)
	check(game.selected_skill == 2 and not controls.wheel_open, "release equips without casting")
	check(player.combat.cooldown_fraction("shield") == 0, "equipping leaves the skill ready")

	send_touch(skill, 2, true)
	await create_timer(0.42).timeout
	drag(controls.wheel_point(1), 2)
	send_touch(controls.wheel_point(1), 2, false, true)
	check(game.selected_skill == 2 and not controls.wheel_open, "canceled touch keeps equipped skill")
	send_touch(skill, 2, true)
	send_touch(skill, 2, false)
	check(player.combat.cooldown_fraction("shield") > 0, "short tap casts the equipped skill")
	var hearts: int = game.hearts
	player.take_damage(player.global_position + Vector2(60, 0))
	check(game.hearts == hearts and player.combat.shield_left == 0, "shield absorbs one hit")

	var bot := current_scene.get_node("BoxBot")
	bot.global_position = player.global_position + Vector2(75, 0)
	player.facing = 1
	var attack: Vector2 = controls.center("attack")
	send_touch(attack, 3, true)
	send_touch(attack, 3, false)
	check(bot.defeated and player.combat.cooldown_fraction("attack") > 0, "attack flattens a nearby bot")
	var second: Node2D = load("res://scenes/box_bot.tscn").instantiate()
	current_scene.add_child(second)
	second.global_position = player.global_position + Vector2(-193, 0)
	var ultimate: Vector2 = controls.center("ultimate")
	send_touch(ultimate, 4, true)
	send_touch(ultimate, 4, false)
	check(second.defeated and player.combat.cooldown_fraction("ultimate") > 0, "ultimate hits behind the rider")
	check(not player.combat.use("ultimate"), "cooldown rejects a repeated ultimate")
	game.selected_skill = 0
	game.load_game()
	check(game.selected_skill == 2, "chosen skill survives reopening")

	var previous_x: float = player.global_position.x
	check(player.combat.use("dash"), "dash can be activated after changing skills")
	await physics_frame
	await physics_frame
	await physics_frame
	check(player.global_position.x > previous_x and player.combat.dash_left > 0.0, "dash moves the rider")
	player.combat.reset_motion()
	player.global_position.y -= 110.0
	await physics_frame
	await physics_frame
	check(player.combat.use("slam") and player.combat.slam_pending and player.velocity.y > 700,
		"airborne slam makes the rider drop")

	game.finish_level()
	game.next_level()
	await process_frame
	await process_frame
	check(game.level == 2 and not game.level_finished and game.checkpoint_pos == game.spawn_pos, "next route loads")
	game.level = 1000
	game.finish_level()
	game.next_level()
	game.level = 1
	game.level_finished = false
	game.load_game()
	check(game.level == 1000 and game.level_finished, "last route stays complete after reload")
	quit(1 if errors else 0)


func send_touch(point: Vector2, finger: int, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = pressed
	event.canceled = canceled
	event.position = point
	root.push_input(event, true)


func drag(point: Vector2, finger: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = point
	root.push_input(event, true)


func check(condition: bool, description: String) -> void:
	print("TEST %s %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		errors += 1
