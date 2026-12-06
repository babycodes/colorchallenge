extends Node2D
## Builds the yard level geometry (visuals are tiled separately from collision).

const GROUND_TEX: Texture2D = preload("res://assets/level/terrain/ground.png")
const PLATFORM_TEX: Texture2D = preload("res://assets/level/terrain/platform.png")
const CRATE_TEX: Texture2D = preload("res://assets/level/terrain/crate.png")
const LADDER_TEX: Texture2D = preload("res://assets/level/terrain/ladder.png")

const Routes := preload("res://scripts/routes.gd")
var route: Dictionary
var ladder_x: float

const DIRT_COLOR := Color(0.42, 0.27, 0.14)
const DIRT_LINE := Color(0.33, 0.20, 0.10)
const CRATES := [
	Rect2(652, 544, 96, 96),
	Rect2(2900, 544, 96, 96),
]
const SOLID_PLATFORMS := [
	Rect2(1960, 400, 440, 32),
	Rect2(1750, 400, 110, 32),
]
const ONE_WAY_PLATFORMS := [
	Rect2(417, 500, 160, 32),
	Rect2(1320, 520, 192, 32),
]
const LADDER_TOP := 400.0
const LADDER_BOTTOM := 640.0


func _ready() -> void:
	route = Routes.layout(Game.level)
	ladder_x = 1900.0 + float(route.middle_shift)
	_place_route_objects()
	_build_ground()
	_build_platforms()
	_build_crates()
	_build_ladder()
	_build_bounds()
	var player := $Player
	player.global_position = Game.checkpoint_pos
	_setup_camera(player)
	var stage_env := OS.get_environment("KARDUS_STAGE")
	if stage_env != "":
		Game.armor_stage = clampi(int(stage_env), 0, 4)
		Game.stage_changed.emit(Game.armor_stage)
	var shot_pos := OS.get_environment("KARDUS_SHOT_POS")
	if shot_pos != "":
		var parts := shot_pos.split(",")
		if parts.size() == 2:
			player.global_position = Vector2(float(parts[0]), float(parts[1]))
	if Game.level_finished:
		$HUD.show_complete()
	elif Game.level == 1:
		Game.message_requested.emit("Kumpulkan 3 serpihan kardus")
	if OS.get_environment("KARDUS_SHOT") == "1":
		_auto_screenshot()
	if OS.get_environment("KARDUS_TEST") == "1":
		_run_smoke_test()


# ---------------------------------------------------------------------------
# Debug helpers (only active when the matching environment variable is set).
# ---------------------------------------------------------------------------
func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


func _check(name: String, ok: bool, detail := "") -> void:
	print("TEST %s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _run_smoke_test() -> void:
	var player := $Player
	var failures := 0
	$BoxBot.queue_free()
	Game.shards = 0
	Game.collected_shards.clear()
	Game.armor_stage = 0
	Game.level_finished = false
	Game.checkpoint_pos = Vector2(220, 640)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE_PATH))
	await _wait_frames(10)

	player.global_position = Vector2(360, 640)
	await _wait_frames(8)
	_check("shard_1", Game.shards >= 1, "shards=%d" % Game.shards)
	if Game.shards < 1: failures += 1

	player.global_position = Vector2(700, 505)
	await _wait_frames(8)
	_check("shard_2", Game.shards >= 2, "shards=%d" % Game.shards)
	if Game.shards < 2: failures += 1

	player.global_position = Vector2(1310, 590)
	await _wait_frames(8)
	_check("shard_3", Game.shards >= 3, "shards=%d" % Game.shards)
	if Game.shards < 3: failures += 1

	player.global_position = Vector2(1400, 640)
	await _wait_frames(8)
	await _press("interact")
	await _wait_frames(3)
	_check("workbench_stage", Game.armor_stage == 1, "stage=%d" % Game.armor_stage)
	if Game.armor_stage != 1: failures += 1

	# Let the Unlock animation finish (it locks controls for 1.3 s).
	await _wait_frames(95)
	player.global_position = Vector2(1900, 640)
	await _wait_frames(8)
	var y_before: float = player.global_position.y
	Input.action_press("move_up")
	await _wait_frames(45)
	Input.action_release("move_up")
	var climbed: float = y_before - player.global_position.y
	_check("ladder_climb", climbed > 40.0, "climbed=%.1f" % climbed)
	if climbed <= 40.0: failures += 1

	player.global_position = Vector2(2380, 640)
	await _wait_frames(8)
	var at_checkpoint := Game.checkpoint_pos.distance_to(Vector2(2380, 640)) < 4.0
	_check("checkpoint", at_checkpoint, "cp=%s" % str(Game.checkpoint_pos))
	if not at_checkpoint: failures += 1

	player.global_position = Vector2(3650, 640)
	await _wait_frames(8)
	_check("exit", Game.level_finished, "finished=%s" % str(Game.level_finished))
	if not Game.level_finished: failures += 1

	print("TEST SUMMARY failures=%d" % failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE_PATH))
	get_tree().quit(1 if failures > 0 else 0)


func _setup_camera(player: Node) -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_right = int(route.right)
	camera.limit_top = 0
	camera.limit_bottom = 900
	if OS.get_environment("KARDUS_SHOT") == "1":
		camera.position_smoothing_enabled = false


func _auto_screenshot() -> void:
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "user://shot.png"
	image.save_png(path)
	print("SHOT_SAVED %s" % ProjectSettings.globalize_path(path))
	get_tree().quit()


func _add_static(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	collision.shape = box
	body.add_child(collision)
	$Terrain.add_child(body)
	return body


func _tile(rect: Rect2, texture: Texture2D, tile: Vector2) -> void:
	var y := rect.position.y
	while y < rect.position.y + rect.size.y:
		var x := rect.position.x
		while x < rect.position.x + rect.size.x:
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.position = Vector2(x + tile.x * 0.5, y + tile.y * 0.5)
			$Terrain.add_child(sprite)
			x += tile.x
		y += tile.y


func _build_ground() -> void:
	for rect: Rect2 in route.ground:
		_add_static(rect)
		# Grass cap tile row.
		_tile(Rect2(rect.position, Vector2(rect.size.x, 64)), GROUND_TEX, Vector2(64, 64))
		# Dirt body below the grass, with faint strata lines.
		var dirt := ColorRect.new()
		dirt.color = DIRT_COLOR
		dirt.position = rect.position + Vector2(0, 56)
		dirt.size = Vector2(rect.size.x, rect.size.y - 56)
		$Terrain.add_child(dirt)
		var y: float = rect.position.y + 88.0
		while y < rect.position.y + rect.size.y:
			var line := ColorRect.new()
			line.color = DIRT_LINE
			line.position = Vector2(rect.position.x, y)
			line.size = Vector2(rect.size.x, 3)
			$Terrain.add_child(line)
			y += 48.0


func _build_platforms() -> void:
	for base: Rect2 in SOLID_PLATFORMS:
		var rect := base
		rect.position.x += float(route.middle_shift)
		_add_static(rect)
		_tile(rect, PLATFORM_TEX, Vector2(64, 32))
	for index in ONE_WAY_PLATFORMS.size():
		var rect: Rect2 = ONE_WAY_PLATFORMS[index]
		if index == 1:
			rect.position.x += float(route.middle_shift)
		var body := _add_static(rect)
		var collision := body.get_child(0) as CollisionShape2D
		collision.one_way_collision = true
		_tile(rect, PLATFORM_TEX, Vector2(64, 32))


func _build_crates() -> void:
	_crate(CRATES[0])
	var last_crate: Rect2 = CRATES[1]
	last_crate.position.x += float(route.last_shift) + 38.0 * float(route.finish)
	_crate(last_crate)
	if int(route.yard) >= 5:
		_crate(Rect2(879 + 15 * int(route.yard), 576, 64, 64))
	if int(route.workshop) >= 5:
		_crate(Rect2(1530 + float(route.middle_shift), 576, 64, 64))


func _crate(rect: Rect2) -> void:
	_add_static(rect)
	var sprite := Sprite2D.new()
	sprite.texture = CRATE_TEX
	sprite.scale = rect.size / Vector2(64, 64)
	sprite.position = rect.position + rect.size * 0.5
	$Terrain.add_child(sprite)


func _place_route_objects() -> void:
	var middle := float(route.middle_shift)
	$Shard3.position.x += middle
	$Shard4.position.x += middle
	$Workbench.position.x += middle
	$BoxBot.position.x += middle
	$BoxBot.patrol_left += middle
	$BoxBot.patrol_right += middle
	$Checkpoint.position.x += float(route.last_shift)
	$Exit.position.x = float(route.right) - 150.0
	if int(route.finish) >= 1:
		var guard := $BoxBot.duplicate()
		guard.position = Vector2($Exit.position.x - 320.0, 640.0)
		guard.patrol_left = guard.position.x - 100.0
		guard.patrol_right = guard.position.x + 110.0
		add_child.call_deferred(guard)


func _build_ladder() -> void:
	var y := LADDER_TOP
	while y < LADDER_BOTTOM:
		var sprite := Sprite2D.new()
		sprite.texture = LADDER_TEX
		sprite.position = Vector2(ladder_x, y + 32.0)
		$Terrain.add_child(sprite)
		y += 64.0

	var area := Area2D.new()
	area.position = Vector2(ladder_x, (LADDER_TOP + LADDER_BOTTOM) * 0.5 - 10.0)
	area.collision_layer = 0
	area.collision_mask = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(160, LADDER_BOTTOM - LADDER_TOP + 60.0)
	shape.shape = box
	area.add_child(shape)
	area.body_entered.connect(_on_ladder_body_entered.bind(area))
	area.body_exited.connect(_on_ladder_body_exited.bind(area))
	$Terrain.add_child(area)


func _on_ladder_body_entered(body: Node2D, area: Area2D) -> void:
	if body.has_method("add_ladder"):
		body.add_ladder(area)


func _on_ladder_body_exited(body: Node2D, area: Area2D) -> void:
	if body.has_method("remove_ladder"):
		body.remove_ladder(area)


func _build_bounds() -> void:
	_add_static(Rect2(-60, -200, 60, 1200))
	_add_static(Rect2(route.right, -200, 60, 1200))
