extends Node2D
## Builds the original yard or a procedural campaign stage.
const Campaign := preload("res://scripts/campaign_layout.gd")
const Enemy := preload("res://scripts/campaign_enemy.gd")
const ArenaVisual := preload("res://scripts/boss_arena_visual.gd")
const Scenery := preload("res://scripts/campaign_scenery.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")
const Skills := preload("res://scripts/skill_catalog.gd")
const ElementIcon := preload("res://scripts/element_icon.gd")
const ShardScene := preload("res://scenes/shard.tscn")

const RECOVERY_INTERVAL := 5.0
const RECOVERY_START_DELAY := 2.0
const MAX_RECOVERY_PARTS := 3

const GROUND_TEX: Texture2D = preload("res://assets/level/terrain/ground.png")
const PLATFORM_TEX: Texture2D = preload("res://assets/level/terrain/platform.png")
const CRATE_TEX: Texture2D = preload("res://assets/level/terrain/crate.png")
const LADDER_TEX: Texture2D = preload("res://assets/level/terrain/ladder.png")

const GROUND_Y := 640.0
const WORLD_RIGHT := 3800.0

const GROUND_SEGMENTS := [
	Rect2(0, 640, 1150, 300),
	Rect2(1300, 640, 950, 300),
	Rect2(2350, 640, 1450, 300),
]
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
const LADDER_X := 1900.0
const LADDER_TOP := 400.0
const LADDER_BOTTOM := 640.0

var world_right := WORLD_RIGHT
var world_top := 0
var field := 0
var field_tint := Color.WHITE
var soil := DIRT_COLOR
var boss: CharacterBody2D
var recovery_timer := RECOVERY_START_DELAY
var was_recovering := false


func _ready() -> void:
	Game.transitioning = false
	Game.level_finished = Game.campaign_finished and not Game.replay_mode
	field = Campaign.chapter(Game.level_number)
	if Game.level_number == 1:
		_build_ground(GROUND_SEGMENTS)
		_build_platforms(SOLID_PLATFORMS, ONE_WAY_PLATFORMS)
		_build_crates()
		_build_ladder(LADDER_X, LADDER_TOP, LADDER_BOTTOM)
	else:
		_build_campaign()
	_build_bounds()
	$HUD.set_level_title(Game.level_number, Campaign.AREAS[field][0])
	if Game.level_finished:
		$HUD.show_complete()
	var player := $Player
	player.global_position = Game.checkpoint_pos
	_setup_camera(player)
	var shot_pos := OS.get_environment("KARDUS_SHOT_POS")
	if shot_pos != "":
		var parts := shot_pos.split(",")
		if parts.size() == 2:
			player.global_position = Vector2(float(parts[0]), float(parts[1]))
	player.reset_physics_interpolation()
	player.get_node("Camera2D").reset_smoothing()
	if Game.level_number == 1 and not Game.suit_ready:
		Game.message_requested.emit("Temukan lima bagian kostum kardus")
	if OS.get_environment("KARDUS_SHOT") == "1":
		_auto_screenshot()
	if OS.get_environment("KARDUS_TEST") == "1":
		_run_smoke_test()


func _build_campaign() -> void:
	for child in get_children():
		if str(child.name).begins_with("Shard") or child.name in ["Workbench", "FinalWorkbench", "BoxBot", "FinalBoxBot", "ParallaxBackground"]:
			remove_child(child)
			child.queue_free()

	var route := Campaign.build(Game.level_number)
	world_right = route.width
	field_tint = Color(Campaign.AREAS[field][3])
	soil = Color(Campaign.AREAS[field][4])
	var backdrop := CanvasLayer.new()
	backdrop.layer = -15
	var sky := TextureRect.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var base := Color(Campaign.AREAS[field][1])
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([base.darkened(.15 + (Game.level_number % 4) * .035), base.lightened(.27)])
	var tint := GradientTexture2D.new()
	tint.gradient = gradient
	tint.fill_to = Vector2(0, 1)
	sky.texture = tint
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(sky)
	add_child(backdrop)
	var scenery := Scenery.new()
	scenery.biome = field
	scenery.width = world_right
	scenery.z_index = -2
	scenery.level_seed = Game.level_number

	for segment: Rect2 in route.ground:
		world_top = mini(world_top, floori(segment.position.y - 455.0))
	scenery.camera_top = world_top
	add_child(scenery)
	_build_ground(route.ground)
	_build_platforms([], route.platforms)
	if not route.arena.is_empty():
		var arena := ArenaVisual.new()
		arena.position = route.arena.point
		arena.airy = route.arena.airy
		arena.tint = Color(Campaign.AREAS[field][3]) if field > 0 else Color("#eabb79")
		arena.z_index = -1
		add_child(arena)
	for ladder: Vector3 in route.ladders:
		_build_ladder(ladder.x, ladder.y, ladder.z)
	$Checkpoint.position = route.checkpoint
	$Exit.position = route.exit
	for entry in route.enemies:
		var enemy := Enemy.new()
		enemy.kind = entry.kind
		enemy.position = entry.position
		enemy.roam = entry.roam
		enemy.status.weak_to = entry.get("weak", -1)
		enemy.status.blocked = entry.get("blocked", 0)
		enemy.status.locked = entry.get("locked", false)
		if enemy.kind == Campaign.boss_kind(Game.level_number):
			if Game.level_finished:
				enemy.free()
				continue
			boss = enemy
			enemy.defeated.connect(_boss_defeated)
		add_child(enemy)


func _process(delta: float) -> void:
	if is_instance_valid(boss) and boss.health > 0 and absf(boss.global_position.x - $Player.global_position.x) < 690.0:
		$HUD.update_boss(boss.display_title, boss.health, boss.layer_hp, boss.layer_count, boss.phase, boss.attack_hint())
	else:
		$HUD.update_boss("", 0, 1, 1, 0, "")
	_update_recovery(delta)


## After the suit shatters, replacement parts appear around the player every
## few seconds until the set is complete. Spawning pauses during a boss fight,
## where stomping is the fallback attack.
func _update_recovery(delta: float) -> void:
	if Game.suit_ready:
		was_recovering = false
		for node in get_tree().get_nodes_in_group("recovery_part"):
			if is_instance_valid(node):
				node.queue_free()
		return
	if not Game.recovery_mode:
		return
	if not was_recovering:
		was_recovering = true
		recovery_timer = RECOVERY_START_DELAY
	if Game.level_finished or Game.part_count() >= Suit.PART_NAMES.size():
		return
	if is_instance_valid(boss) and boss.health > 0 and absf(boss.global_position.x - $Player.global_position.x) < 690.0:
		return
	recovery_timer -= delta
	if recovery_timer > 0.0:
		return
	recovery_timer = RECOVERY_INTERVAL
	if get_tree().get_nodes_in_group("recovery_part").size() >= MAX_RECOVERY_PARTS:
		return
	_spawn_recovery_part()


func _spawn_recovery_part() -> void:
	var missing: Array[int] = []
	for slot in Suit.PART_NAMES.size():
		if (Game.part_mask() & (1 << slot)) == 0:
			missing.append(slot)
	if missing.is_empty():
		return
	var slot: int = missing[randi() % missing.size()]
	var pickup_id := ""
	for key in Suit.PART_IDS:
		if int(Suit.PART_IDS[key]) == slot:
			pickup_id = key
			break
	if pickup_id.is_empty():
		return
	var player := $Player as CharacterBody2D
	var side := 1.0 if randf() < 0.5 else -1.0
	var x := clampf(player.global_position.x + side * randf_range(170.0, 420.0), 60.0, world_right - 60.0)
	var ground := _find_ground(x)
	if ground == Vector2.INF:
		return
	var shard := ShardScene.instantiate()
	shard.pickup_id = pickup_id
	shard.position = ground
	add_child(shard)
	shard.add_to_group("recovery_part")
	Game.message_requested.emit("Bagian kostum muncul di dekatmu!")


func _find_ground(x: float) -> Vector2:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, 40.0), Vector2(x, 900.0))
	query.exclude = [$Player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector2.INF
	return Vector2(x, hit.position.y)


func _boss_defeated() -> void:
	var id: int = Game.award_boss_skill()
	if id < 0:
		Game.message_requested.emit("Boss dikalahkan! Pintu keluar terbuka.")
		return
	var crest := RewardCrest.new()
	crest.kit = id
	crest.position = to_local(boss.global_position) - Vector2(0, 80)
	add_child(crest)


class RewardCrest extends Node2D:
	var kit := 0

	func _ready() -> void:
		z_index = 10
		scale = Vector2.ONE * 0.4
		var tween := create_tween().set_parallel()
		tween.tween_property(self, "scale", Vector2.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "position:y", position.y - 104.0, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "modulate:a", 0.0, .38).set_delay(1.12)
		tween.finished.connect(queue_free)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 43, Color(Skills.color(kit), .28), true, -1, true)
		draw_circle(Vector2.ZERO, 38, Skills.color(kit), false, 2, true)
		ElementIcon.draw_kit(self, kit, Vector2.ZERO, 2.35)


func exit_lock_reason() -> String:
	if Game.level_number == 1 and not Game.suit_ready:
		return "Rakit lima bagian kostum sebelum lanjut."
	if is_instance_valid(boss) and boss.health > 0:
		return "Kalahkan %s untuk membuka pintu." % boss.display_title
	return ""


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


func _check(name: String, ok: bool) -> bool:
	print("TEST %s %s" % ["PASS" if ok else "FAIL", name])
	return ok


func _run_smoke_test() -> void:
	var player := $Player
	var bot := $FinalBoxBot
	var failures := 0
	$BoxBot.queue_free()
	Game.shards = 0
	Game.collected_shards.clear()
	Game.suit_ready = false
	Game.element = Game.Suit.FIRE
	Game.level_finished = false
	Game.checkpoint_pos = Vector2(220, 640)
	await _wait_frames(10)

	await _press("element_power")
	if not _check("power locked on spawn", not player.try_power()):
		failures += 1

	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	await _wait_frames(12)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await _wait_frames(8)
	Input.action_release("move_left")
	if not _check("responsive run and reverse", player.global_position.x > start_x and player.velocity.x < -200.0 and player.facing == -1):
		failures += 1
	player.velocity = Vector2.ZERO

	var pickup_positions := [Vector2(360, 640), Vector2(700, 544), Vector2(1315, 625)]
	for index in pickup_positions.size():
		player.global_position = pickup_positions[index]
		await _wait_frames(8)
		if not _check("pickup %d" % (index + 1), Game.part_count() == index + 1):
			failures += 1

	player.global_position = Vector2(1400, 640)
	await _wait_frames(8)
	await _press("interact")
	if not _check("partial suit cannot activate", not Game.suit_ready and not player.try_power()):
		failures += 1
	if not _check("duplicate pickup ignored", not Game.collect_shard("shard_360_600") and Game.part_count() == 3):
		failures += 1

	player.global_position = Vector2(1900, 640)
	await _wait_frames(8)
	var y_before: float = player.global_position.y
	Input.action_press("move_up")
	await _wait_frames(45)
	Input.action_release("move_up")
	if not _check("ladder climb", y_before - player.global_position.y > 40.0):
		failures += 1

	for pickup in [Vector2(2200, 400), Vector2(2948, 544)]:
		player.global_position = pickup
		await _wait_frames(8)
	if not _check("five distinct slots", Game.part_mask() == Game.Suit.FULL):
		failures += 1

	player.global_position = Vector2(3100, 640)
	await _wait_frames(8)
	await _press("interact")
	if not _check("workbench activates all five pieces", Game.suit_ready and Game.element == Game.Suit.FIRE):
		failures += 1
	await _wait_frames(40)

	await _press("cycle_element")
	if not _check("new game can only equip Fire", Game.loadout == [0] and Game.element == Suit.FIRE):
		failures += 1
	# Load the first three kits to exercise their combat in the tutorial arena.
	Game.unlocked_kits.assign([0, 1, 2])
	Game.loadout.assign([0, 1, 2])
	bot.status.frost_limit = 1
	await _press("cycle_element")
	if not _check("ice selection", Game.element == Game.Suit.ICE):
		failures += 1
	player.facing = 1
	await _press("element_power")
	await _wait_frames(34)
	if not _check("first projectile damages and freezes Box Bot", is_instance_valid(bot) and bot.health == 1 and bot.status.frozen > 0.0):
		failures += 1
	await _wait_frames(10)
	await _press("cycle_element")
	await _press("cycle_element")
	await _press("element_power")
	await _wait_frames(34)
	if not _check("second projectile defeats Box Bot", Game.element == Game.Suit.FIRE and (not is_instance_valid(bot) or bot.defeated)):
		failures += 1

	await _press("cycle_element")
	await _press("cycle_element")
	await _press("element_power")
	var wind_worked: bool = Game.element == Game.Suit.WIND and player.velocity.y < -400.0
	if not _check("wind boosts player and cannot repeat immediately", wind_worked and not player.try_power()):
		failures += 1
	await _wait_frames(67)

	Game.suit_ready = false
	Game.collected_shards.clear()
	Game.load_game()
	if not _check("save restores parts and activated suit", Game.suit_ready and Game.part_count() == 5):
		failures += 1

	# The checkpoint must trigger when flying above the flag, not only on touch.
	Game.checkpoint_pos = Vector2(220, 640)
	player.global_position = Vector2(2380, 300)
	await _wait_frames(8)
	if not _check("checkpoint triggers above the flag", Game.checkpoint_pos.distance_to(Vector2(2380, 640)) < 4.0):
		failures += 1

	# Respawn needs a confirmation press.
	player.global_position = Vector2(2600, 640)
	await _wait_frames(4)
	Game._request_confirm("respawn")
	await _wait_frames(3)
	if not _check("respawn waits for confirmation", absf(player.global_position.x - 2600.0) < 12.0):
		failures += 1
	Game._request_confirm("respawn")
	await _wait_frames(3)
	if not _check("respawn confirmed returns to checkpoint", player.global_position.distance_to(Game.checkpoint_pos) < 6.0):
		failures += 1

	player.global_position = Vector2(3650, 640)
	await _wait_frames(8)
	if not _check("exit", Game.level_finished):
		failures += 1

	await get_tree().create_timer(0.45).timeout
	print("TEST SUMMARY failures=%d" % failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	get_tree().quit(1 if failures > 0 else 0)


func _setup_camera(player: Node) -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_right = int(world_right)
	camera.limit_top = world_top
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


func _tile(rect: Rect2, texture: Texture2D, tile: Vector2, surface_inset := 0.0) -> void:
	var y := rect.position.y
	while y < rect.position.y + rect.size.y:
		var x := rect.position.x
		while x < rect.position.x + rect.size.x:
			var sprite := Sprite2D.new()
			sprite.texture = texture
			var visible_tile := Vector2(minf(tile.x, rect.end.x - x), minf(tile.y, rect.end.y - y))
			sprite.region_enabled = true
			sprite.region_rect = Rect2(Vector2.ZERO, visible_tile)
			sprite.modulate = field_tint
			sprite.position = Vector2(x, y - surface_inset) + visible_tile * 0.5
			$Terrain.add_child(sprite)
			x += tile.x
		y += tile.y


func _build_ground(segments: Array) -> void:
	for rect: Rect2 in segments:
		_add_static(rect)
		# Grass cap tile row.
		_tile(Rect2(rect.position, Vector2(rect.size.x, 64)), GROUND_TEX, Vector2(64, 64))
		# Dirt body below the grass, with faint strata lines.
		var dirt := ColorRect.new()
		dirt.color = soil
		dirt.position = rect.position + Vector2(0, 56)
		dirt.size = Vector2(rect.size.x, rect.size.y - 56)
		$Terrain.add_child(dirt)
		var y: float = rect.position.y + 88.0
		while y < rect.position.y + rect.size.y:
			var line := ColorRect.new()
			line.color = soil.darkened(0.18)
			line.position = Vector2(rect.position.x, y)
			line.size = Vector2(rect.size.x, 3)
			$Terrain.add_child(line)
			y += 48.0


func _build_platforms(solid: Array, one_way: Array) -> void:
	for rect: Rect2 in solid:
		_add_static(rect)
		_tile(rect, PLATFORM_TEX, Vector2(64, 32), 4.0)
	for rect: Rect2 in one_way:
		var body := _add_static(rect)
		var collision := body.get_child(0) as CollisionShape2D
		collision.one_way_collision = true
		_tile(rect, PLATFORM_TEX, Vector2(64, 32), 4.0)


func _build_crates() -> void:
	for rect: Rect2 in CRATES:
		_add_static(rect)
		var sprite := Sprite2D.new()
		sprite.texture = CRATE_TEX
		sprite.region_enabled = true
		sprite.region_rect = Rect2(2, 2, 60, 60)
		sprite.scale = rect.size / sprite.region_rect.size
		sprite.position = rect.position + rect.size * 0.5
		$Terrain.add_child(sprite)


func _build_ladder(x: float, top: float, bottom: float) -> void:
	var y := top
	while y < bottom:
		var sprite := Sprite2D.new()
		sprite.texture = LADDER_TEX
		sprite.region_enabled = true
		var tile_height := minf(64.0, bottom - y)
		sprite.region_rect = Rect2(0, 0, 64, tile_height)
		sprite.position = Vector2(x, y + tile_height * .5)
		$Terrain.add_child(sprite)
		y += 64.0

	var area := Area2D.new()
	area.position = Vector2(x, (top + bottom) * 0.5 - 10.0)
	area.collision_layer = 0
	area.collision_mask = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(156, bottom - top + 60.0)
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
	_add_static(Rect2(-60, world_top - 150, 60, 1150 - world_top))
	_add_static(Rect2(world_right, world_top - 150, 60, 1150 - world_top))
