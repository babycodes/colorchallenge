extends SceneTree

const Status := preload("res://scripts/element_status.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")
const Layout := preload("res://scripts/campaign_layout.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_status_rules()
	var game := root.get_node("Game")
	game.preview_run = true
	game.permanent_double = false
	game.double_timer = 0.0
	game.max_hearts = 3
	game.portal_stacks = 0
	game.dragon_stacks = 0
	game.suit_ready = true
	game.campaign_finished = false
	game.level_number = 1
	game.checkpoint_pos = Layout.SPAWN
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _wait_frames(5)
	await _wind_projectiles(game)
	await _ice_finisher()
	current_scene.queue_free()
	await create_timer(1.1).timeout
	print("ELEMENT TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _status_rules() -> void:
	seed(873432)
	var rolled := {}
	for i in 50:
		var target := Status.new()
		target.configure(false)
		rolled[target.frost_limit] = true
	_check("ordinary enemies roll all three thresholds", rolled.size() == 3)
	for limit in [1, 2, 3]:
		var target := Status.new()
		target.frost_limit = limit
		for hit in range(1, limit + 1):
			var damage := target.strike(Suit.ICE, Status.Wind.GUST, 1)
			_check("ice roll %d hit %d does damage and observes freeze threshold" % [limit, hit],
				damage == 1 and (target.frozen > 0.0) == (hit == limit))
		target.tick(2.3)
		_check("thaw clears frost", target.frozen == 0.0 and target.frost == 0)
	var marked := false
	var unmarked := false
	for enemy in Layout.build(7).enemies:
		if enemy.has("locked"):
			var target := Status.new()
			target.weak_to = enemy.weak
			target.blocked = enemy.blocked
			target.locked = enemy.locked
			marked = target.locked and target.weak_to == Suit.ICE
			_check("ward only accepts its marked element",
				target.strike(Suit.FIRE, Status.Wind.GUST, 1) == 0 and
				target.strike(Suit.WIND, Status.Wind.VORTEX, 1) == 0 and target.slow == 0.0 and
				target.strike(Suit.ICE, Status.Wind.GUST, 1) == 2)
		else:
			unmarked = true
	_check("ward appears beside ordinary enemies", marked and unmarked)


func _wind_projectiles(game: Node) -> void:
	var enemy_script := load("res://scripts/campaign_enemy.gd")
	var first: CharacterBody2D = enemy_script.new()
	var second: CharacterBody2D = enemy_script.new()
	for enemy in [first, second]:
		enemy.kind = "beetle"
		enemy.pause = 8.0
		enemy.position = Vector2(410.0 if enemy == first else 538.0, 640.0)
		current_scene.add_child(enemy)
	var player: CharacterBody2D = current_scene.get_node("Player")
	game.element = Suit.WIND
	_check("first wind shot casts", player.try_power())
	_check("first wind shot also lifts Rider", player.velocity.y < -600.0)
	await _wait_frames(23)
	_check("gust damages and pushes first target", first.health == 2 and first.position.x > 415.0 and second.health == 3)
	first.position = Vector2(410, 640)
	first.status.push = 0.0
	player.global_position = Vector2(220, 640)
	player.velocity = Vector2.ZERO
	player.wind_used = true
	player.power_cooldown = 0.0
	_check("wind can shoot during the same airtime without repeating lift", player.try_power() and player.velocity.y == 0.0)
	await _wait_frames(30)
	_check("vortex damages and slows the target", first.health == 1 and first.status.slow > 0.0 and second.health == 3)
	player.power_cooldown = 0.0
	_check("third wind shot casts", player.try_power())
	await _wait_frames(32)
	_check("blade passes through the first target and damages the second", not is_instance_valid(first) and second.health == 2)


func _ice_finisher() -> void:
	var enemy_script := load("res://scripts/campaign_enemy.gd")
	var enemy: CharacterBody2D = enemy_script.new()
	enemy.kind = "sprout"
	enemy.position = Vector2(470, 640)
	current_scene.add_child(enemy)
	enemy.status.frost_limit = 1
	enemy.take_element_hit(Suit.ICE)
	_check("a two-hit enemy freezes on the first hit and stays at one HP", enemy.health == 1 and enemy.status.frozen > 0.0)
	await _wait_frames(18)
	enemy.take_element_hit(Suit.ICE)
	await _wait_frames(3)
	_check("ice kills a frozen enemy on the last HP", not is_instance_valid(enemy))

	var last: CharacterBody2D = enemy_script.new()
	last.kind = "sprout"
	last.position = Vector2(470, 640)
	current_scene.add_child(last)
	last.health = 1
	last.status.frost_limit = 1
	last.take_element_hit(Suit.ICE)
	await _wait_frames(3)
	_check("a lethal first ice hit does not leave a living frozen enemy", not is_instance_valid(last))


func _wait_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool) -> void:
	print("ELEMENT %s %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failures += 1
