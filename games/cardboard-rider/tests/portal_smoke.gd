extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")

var game: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.preview_run = true
	game.level_number = 1
	game.checkpoint_pos = Layout.SPAWN
	game.collected_shards.assign(Suit.PART_IDS.keys())
	game.shards = Suit.PART_IDS.size()
	game.suit_ready = true
	game.recovery_mode = false
	game.max_hearts = 3
	game.half_hearts = 6
	game.armor = game.MAX_ARMOR
	game.portal_stacks = 0
	game.dragon_stacks = 0
	var enemy_script: Script = load("res://scripts/campaign_enemy.gd")
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(4)

	var player: CharacterBody2D = current_scene.get_node("Player")
	player.facing = 1
	player.power_cooldown = 0.0
	game.element = Suit.PORTAL
	game.suit_changed.emit()

	var enemy = enemy_script.new()
	enemy.kind = "sprout"
	enemy.position = player.global_position + Vector2(200, 0)
	current_scene.add_child(enemy)
	enemy.pause = 999.0
	_no_guard(enemy)
	await _frames(4)
	var health_before: int = enemy.health
	var cast: bool = player.try_power()
	await _frames(3)
	_check("portal cast spawns sword rain", cast and get_nodes_in_group("portal_strike").size() == 1)
	await create_timer(0.7).timeout
	_check("sword rain hurts the enemy ahead",
		not is_instance_valid(enemy) or enemy.health < health_before)
	_check("kills grant a portal stack", game.portal_stacks >= 1, "stacks=%d" % game.portal_stacks)

	# No auto-aim: the rain lands 230 px ahead, not on an enemy behind.
	player.power_cooldown = 0.0
	var behind = enemy_script.new()
	behind.kind = "sprout"
	behind.position = player.global_position + Vector2(-200, 0)
	current_scene.add_child(behind)
	behind.pause = 999.0
	_no_guard(behind)
	await _frames(3)
	player.try_power()
	await create_timer(0.7).timeout
	_check("rain ignores an enemy behind the rider", is_instance_valid(behind))

	# Armored enemies resist portal damage.
	var guard_enemy = enemy_script.new()
	guard_enemy.kind = "shield"
	guard_enemy.position = player.global_position + Vector2(230, 0)
	current_scene.add_child(guard_enemy)
	guard_enemy.pause = 999.0
	guard_enemy.portal_guard = true
	guard_enemy.status.blocked |= 1 << Suit.PORTAL
	await _frames(3)
	var guard_hp: int = guard_enemy.health
	player.power_cooldown = 0.0
	player.try_power()
	await create_timer(0.7).timeout
	_check("portal-guard enemies resist the rain",
		is_instance_valid(guard_enemy) and guard_enemy.health == guard_hp)

	var tank = enemy_script.new()
	tank.kind = "sprout"
	tank.position = player.global_position + Vector2(-120, 0)
	current_scene.add_child(tank)
	tank.pause = 999.0
	_no_guard(tank)
	await _frames(3)
	player.facing = -1
	player.power_cooldown = 0.0
	var tank_hp: int = tank.health
	var cast_ok: bool = player.try_power()
	var strikes_now := get_nodes_in_group("portal_strike").size()
	await create_timer(0.7).timeout
	_check("sword rain damages an unarmored target",
		not is_instance_valid(tank) or tank.health < tank_hp,
		"valid=%s hp=%s before=%d" % [
			str(is_instance_valid(tank)),
			str(tank.health) if is_instance_valid(tank) else "-", tank_hp])
	player.facing = 1

	# C vanishes the rider and blocks damage (Portal element only).
	game.element = Suit.FIRE
	_check("stealth needs the portal element", not player.use_stealth())
	game.element = Suit.PORTAL
	var hearts_before: int = game.half_hearts
	var armor_before: int = game.armor
	var stealthed: bool = player.use_stealth()
	player.take_damage(player.global_position + Vector2(50, 0))
	_check("C makes the rider vanish and immune",
		stealthed and player.stealth_timer > 0.0 and
		game.half_hearts == hearts_before and game.armor == armor_before)
	_check("stealth has a cooldown", not player.use_stealth())

	# Ultimate: five stacks banish every nearby regular enemy (Portal only).
	game.element = Suit.FIRE
	game.portal_stacks = 5
	_check("Fire ultimate does not consume Portal stacks", player.use_ultimate() and game.portal_stacks == 5)
	await create_timer(.5).timeout
	game.element = Suit.PORTAL
	var summoned: Array = []
	for i in 2:
		var extra = enemy_script.new()
		extra.kind = "sprout"
		extra.position = player.global_position + Vector2(100 + i * 70, 0)
		current_scene.add_child(extra)
		extra.pause = 999.0
		_no_guard(extra)
		summoned.append(extra)
	await _frames(3)
	var used: bool = player.use_ultimate()
	_check("ultimate consumes five stacks", used)
	await create_timer(0.6).timeout
	var banished := true
	for node in summoned:
		if is_instance_valid(node):
			banished = false
	_check("ultimate banishes nearby enemies", banished, "stacks=%d" % game.portal_stacks)
	_check("ultimate kills refund one stack each", game.portal_stacks >= 2, "stacks=%d" % game.portal_stacks)

	# Void: fifty stacks and the Portal element.
	_check("void needs twenty stacks", not player.use_void())
	game.element = Suit.FIRE
	game.portal_stacks = 20
	_check("void needs the portal element", not player.use_void())
	game.element = Suit.PORTAL
	var swallowed = enemy_script.new()
	swallowed.kind = "sprout"
	swallowed.position = player.global_position + Vector2(90, 0)
	current_scene.add_child(swallowed)
	swallowed.pause = 999.0
	_no_guard(swallowed)
	await _frames(3)
	var void_used: bool = player.use_void()
	_check("void consumes twenty stacks", void_used)
	await create_timer(0.7).timeout
	_check("void swallows nearby enemies", not is_instance_valid(swallowed))
	_check("void refunds stacks from kills", game.portal_stacks >= 1, "stacks=%d" % game.portal_stacks)

	current_scene.queue_free()
	await create_timer(0.4).timeout
	print("PORTAL TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _no_guard(enemy: Node) -> void:
	enemy.portal_guard = false
	enemy.status.blocked &= ~(1 << Suit.PORTAL)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("PORTAL %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
