extends SceneTree

const Aim := preload("res://scripts/boss_aim.gd")
const Layout := preload("res://scripts/campaign_layout.gd")
const Hazard := preload("res://scripts/campaign_hazard.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")

var game: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.preview_run = true
	game.permanent_double = false
	game.double_timer = 0.0
	game.max_hearts = 3
	game.portal_stacks = 0
	game.dragon_stacks = 0
	game.suit_ready = true
	game.campaign_finished = false
	for number in [10, 20]:
		game.level_number = number
		game.checkpoint_pos = Layout.SPAWN
		game.reset_health()
		change_scene_to_file("res://scenes/main.tscn")
		await scene_changed
		await _frames(5)
		await _test_aim(number)
		if number == 10:
			await _test_platform()
		await _test_layers(number)
	current_scene.queue_free()
	await create_timer(1.0).timeout
	print("BOSS TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _test_aim(number: int) -> void:
	var boss: CharacterBody2D = current_scene.boss
	var player: CharacterBody2D = current_scene.get_node("Player")
	player.set_physics_process(false)
	player.global_position = Vector2(boss.global_position.x - 157, 640)
	boss.attack_time = .02
	await _frames(9)
	_check("boss %d shows an unlocked warning" % number, boss.warning > 0 and not boss.aim_locked and not boss.shot_paths.is_empty())
	player.global_position.y = 598.0
	await _frames(7)
	var collider: CollisionShape2D = player.get_node("Collision")
	_check("boss %d follows the player's raised hitbox while aiming" % number, boss.locked_target.distance_to(collider.global_position) < 2.0)
	await _frames(23)
	_check("boss %d locks the warning before firing" % number, boss.warning > .06 and boss.aim_locked)
	var target: Vector2 = boss.locked_target
	var preview: Vector4 = boss.shot_paths[0]
	player.global_position.y = 640.0
	await _frames(2)
	_check("boss %d does not retarget after lock" % number, boss.locked_target == target and boss.shot_paths[0] == preview)

	var shot: Node2D = null
	for i in 25:
		await _frames(1)
		var shots := get_nodes_in_group("boss_hazard")
		if not shots.is_empty():
			shot = shots[0]
			break
	_check("boss %d projectile follows the displayed line to locked aim" % number,
		is_instance_valid(shot) and shot.speed.normalized().dot(Vector2(preview.z, preview.w)) > .999 and
		(target - Vector2(preview.x, preview.y)).normalized().dot(shot.speed.normalized()) > .998)
	if is_instance_valid(shot):
		shot.queue_free()

	fill_health(player)
	boss.attack_time = .01
	player.global_position.x = boss.global_position.x - 157
	player.global_position.y = 640.0
	await _frames(78)
	_check("boss %d hits Rider when Rider holds position" % number, game.armor == game.MAX_ARMOR - 1)
	player.set_physics_process(true)


func _test_platform() -> void:
	var boss: CharacterBody2D = current_scene.boss
	var player: CharacterBody2D = current_scene.get_node("Player")
	boss.pause = 8.0
	var layout := Layout.build(10)
	var deck: Rect2 = layout.platforms[0]
	player.global_position = Vector2(deck.get_center().x, 639)
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0
	await _frames(7)
	Input.action_press("jump")
	await _frames(58)
	Input.action_release("jump")
	_check("Rider jumps onto a real arena dodge deck", player.is_on_floor() and absf(player.global_position.y - deck.position.y) < 2.0)

	var canopy: Rect2 = layout.platforms[1]
	player.global_position = Vector2(canopy.get_center().x, 640.0)
	player.velocity = Vector2.ZERO
	fill_health(player)
	var rain := Hazard.new()
	rain.attack_move = Aim.Move.RAIN
	rain.speed = Vector2(0, 450)
	rain.position = Vector2(canopy.get_center().x, canopy.position.y - 70)
	current_scene.add_child(rain)
	await _frames(22)
	_check("arena deck intercepts a falling projectile before it reaches Rider",
		not is_instance_valid(rain) and game.armor == game.MAX_ARMOR)


func _test_layers(number: int) -> void:
	var boss: CharacterBody2D = current_scene.boss
	var player: CharacterBody2D = current_scene.get_node("Player")
	_check("boss %d starts with three full layers" % number, boss.layer_count == 3 and boss.layer_remaining() == boss.layer_hp)
	for i in boss.layer_hp:
		boss.invulnerability = 0
		boss.take_element_hit(Suit.FIRE)
	_check("boss %d remains alive and the exit stays locked after one layer" % number,
		boss.phase == 1 and boss.layer_remaining() == boss.layer_hp and not current_scene.exit_lock_reason().is_empty())
	player.global_position.y = boss.global_position.y
	_check("boss %d gains its second-phase special" % number,
		boss._next_attack() == (Aim.Move.FAN if boss.airborne else Aim.Move.WAVE))
	for i in boss.layer_hp:
		boss.invulnerability = 0
		boss.take_element_hit(Suit.FIRE)
	boss.attack_number = 1
	_check("boss %d final phase adds a marked rain attack" % number, boss.phase == 2 and boss._next_attack() == Aim.Move.RAIN)

	for projectile in get_nodes_in_group("boss_hazard"):
		projectile.queue_free()
	player.set_physics_process(false)
	player.global_position = Vector2(boss.global_position.x - 157, 640)
	boss.pause = 0.0
	boss.phase_pause = 0.0
	boss.attack_time = .01
	fill_health(player)
	await _frames(23)
	_check("boss %d telegraphs three rain lanes centered on Rider" % number,
		boss.attack_move == Aim.Move.RAIN and boss.shot_paths.size() == 3 and
		absf(boss.shot_paths[1].x - player.global_position.x) < 1.0)
	await _frames(43)
	var rain_shots := get_nodes_in_group("boss_hazard")
	var descending := not rain_shots.is_empty()
	for projectile in rain_shots:
		descending = descending and projectile.attack_move == Aim.Move.RAIN and projectile.speed.y > 0
	_check("boss %d fires falling shots after the rain warning" % number, descending)
	player.set_physics_process(true)


func fill_health(player: CharacterBody2D) -> void:
	game.reset_health()
	player.invulnerable = 0.0
	player.hurt_timer = 0.0


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool) -> void:
	if not passed:
		failures += 1
	print("BOSS %s %s" % ["PASS" if passed else "FAIL", label])
