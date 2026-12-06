extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := root.get_node("Game")
	game.save_path = "user://super_game_smoke_%s.json" % OS.get_process_id()
	var old := FileAccess.open(game.save_path, FileAccess.WRITE)
	old.store_string('{"level":69,"armor_stage":1,"checkpoint":[2520,640],"collected":[]}')
	old.close()
	game.load_game()
	check(game.level_number == 69 and game.checkpoint_pos == Layout.SPAWN and game.suit_ready,
		"prototype save resumes at the start of the replacement level")
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await process_frame
	var hud := current_scene.get_node("HUD")
	var rider := current_scene.get_node("Player")
	check(hud.level_label.text.contains("Level 69") and hud.level_label.text.contains("Tambang Karton"),
		"level 69 loads the latest Tambang Karton HUD")
	check(rider.get_node("Sprite").get_script().resource_path.ends_with("rider_visual.gd"),
		"level uses upstream chibi artwork")
	var controls: Control = hud.mobile_controls
	check(is_instance_valid(controls), "campaign level constructs touch controls")
	if not is_instance_valid(controls):
		quit(1)
		return
	var move := Vector2(175, 100)
	var jump: Vector2 = controls.center("jump")
	touch(move, 0, true)
	check(controls.stick_origin == move and not Input.is_action_pressed("move_left")
		and not Input.is_action_pressed("move_right"), "a touch in the upper left starts a neutral joystick")
	drag(move + Vector2(-42, 0), 0)
	touch(jump, 1, true)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "move and jump together")
	var midpoint: float = root.get_visible_rect().size.x * 0.5
	var second_origin := Vector2(midpoint - 10, 410)
	touch(second_origin, 2, true)
	drag(second_origin + Vector2(42, 0), 2)
	touch(second_origin, 2, false)
	check(controls.stick_origin == move and Input.is_action_pressed("move_left"),
		"a second left touch cannot take over the joystick")
	touch(move, 0, false, true)
	check(not Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"),
		"cancelling the joystick releases movement while jump remains held")
	touch(jump, 1, false)
	touch(second_origin, 0, true)
	drag(second_origin + Vector2(42, 35), 0)
	check(controls.stick_origin == second_origin and Input.is_action_pressed("move_right")
		and Input.is_action_pressed("move_down"), "the joystick reanchors and tracks a drag past the midpoint")
	touch(second_origin + Vector2(42, 35), 0, false)
	check(controls.stick.is_zero_approx() and not Input.is_action_pressed("move_right")
		and not Input.is_action_pressed("move_down"), "releasing the joystick stops movement and crouch")

	var skill: Vector2 = controls.center("skill")
	touch(skill, 2, true)
	await create_timer(0.52).timeout
	check(controls.wheel_open, "hold opens the wheel of carried skills")
	var portal: Vector2 = controls.wheel_point(game.loadout.find(game.Suit.PORTAL))
	drag(portal, 2)
	touch(portal, 2, false)
	check(controls.wheel_open and game.element == game.Suit.FIRE and not Input.is_action_pressed("element_power"),
		"releasing the opening finger keeps the menu open")
	touch(move, 0, true)
	drag(move + Vector2(42, 0), 0)
	touch(portal, 3, true)
	touch(portal, 3, false)
	check(game.element == game.Suit.PORTAL and not controls.wheel_open and not Input.is_action_pressed("element_power"),
		"a separate tap equips Portal without casting")
	check(Input.is_action_pressed("move_right"), "selecting a skill leaves the left joystick active")
	touch(move, 0, false)

	var special: Vector2 = controls.center("special")
	touch(special, 4, true)
	await create_timer(0.52).timeout
	touch(special, 4, false)
	check(controls.wheel_open, "hold and release keeps the Portal actions open")
	var fox: Vector2 = controls.wheel_point(2)
	touch(fox, 5, true)
	touch(fox, 5, false)
	check(Input.is_action_pressed("blue_fox") and not controls.wheel_open, "a tap sends the original fox input")
	for frame in 5:
		await physics_frame
	check(not Input.is_action_pressed("blue_fox"), "tap pulse releases after the physics tick")
	touch(skill, 6, true)
	await create_timer(0.52).timeout
	touch(skill, 6, false)
	touch(skill, 7, true)
	touch(skill, 7, false)
	check(not controls.wheel_open and game.element == game.Suit.PORTAL, "a tap outside dismisses the wheel")
	game.load_game()
	check(game.element == game.Suit.PORTAL, "selected element persists")
	check(Engine.max_fps == 60 and Engine.physics_ticks_per_second == 60, "default targets 60 FPS with 60 Hz physics")
	game.toggle_frame_rate()
	check(Engine.max_fps == 30 and Engine.physics_ticks_per_second == 60, "battery mode caps rendering at 30 FPS")
	var settings := ConfigFile.new()
	settings.load(game.DISPLAY_SETTINGS_PATH)
	check(settings.get_value("display", "fps", 0) == 30, "frame rate preference persists")
	game.toggle_frame_rate()

	var layouts := {}
	for level in range(2, Layout.LEVEL_COUNT + 1):
		var route := Layout.build(level)
		layouts[str(route.ground) + str(route.platforms)] = true
	check(layouts.size() == Layout.LEVEL_COUNT - 1, "all 999 generated routes have unique geometry")
	check(Layout.chapter(169) == Layout.chapter(69) and Layout.boss_kind(1000) == "imagination_owl",
		"the extension uses the campaign biomes and bosses through level 1000")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("SUPER GAME TEST SUMMARY failures=%d" % failures)
	quit(1 if failures else 0)


func touch(point: Vector2, finger: int, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)


func drag(point: Vector2, finger: int) -> void:
	var event := InputEventScreenDrag.new()
	event.position = point
	event.index = finger
	root.push_input(event, true)


func check(condition: bool, description: String) -> void:
	print("TEST %s %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		failures += 1
