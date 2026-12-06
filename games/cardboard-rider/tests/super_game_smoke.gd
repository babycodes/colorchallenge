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
	var move: Vector2 = controls.center("move")
	var jump: Vector2 = controls.center("jump")
	touch(move + Vector2(-42, 0), 0, true)
	touch(jump, 1, true)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "move and jump together")
	touch(move, 0, false)
	touch(jump, 1, false)

	var skill: Vector2 = controls.center("skill")
	touch(skill, 2, true)
	await create_timer(0.42).timeout
	check(controls.wheel_open, "hold opens the six-element wheel")
	var portal: Vector2 = controls.wheel_point(game.Suit.PORTAL)
	drag(portal, 2)
	touch(portal, 2, false)
	check(game.element == game.Suit.PORTAL and not controls.wheel_open and not Input.is_action_pressed("element_power"),
		"radial selection equips Portal without casting")
	var special: Vector2 = controls.center("special")
	touch(special, 3, true)
	await create_timer(0.42).timeout
	check(controls.wheel_open, "hold opens Portal actions")
	var fox: Vector2 = controls.wheel_point(2)
	drag(fox, 3)
	touch(fox, 3, false)
	check(Input.is_action_pressed("blue_fox"), "radial action sends the original fox input")
	for frame in 5:
		await physics_frame
	check(not Input.is_action_pressed("blue_fox"), "tap pulse releases after the physics tick")
	game.load_game()
	check(game.element == game.Suit.PORTAL, "selected element persists")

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


func touch(point: Vector2, finger: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = pressed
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
