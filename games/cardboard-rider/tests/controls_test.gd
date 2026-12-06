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
	var left: TouchScreenButton = controls.pads[0]
	var jump: TouchScreenButton = controls.pads.back()
	check(not controls.craft.visible and not controls.arrows[0].visible, "context buttons hidden at spawn")
	send_touch(left, 0, true)
	send_touch(jump, 1, true)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "move and jump together")
	send_touch(left, 0, false)
	check(not Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "independent release")
	controls._pause()
	check(paused and not Input.is_action_pressed("jump"), "pause clears held actions")
	controls._resume()

	var game := root.get_node("Game")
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


func send_touch(pad: TouchScreenButton, finger: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = pressed
	event.position = pad.global_position
	root.push_input(event, true)


func check(condition: bool, description: String) -> void:
	print("TEST %s %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		errors += 1
