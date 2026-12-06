extends SceneTree

const Layout := preload("res://scripts/campaign_layout.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")
const EffectScript := preload("res://scripts/element_effect.gd")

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
	game.level_number = 1
	game.checkpoint_pos = Layout.SPAWN
	game.collected_shards.assign(Suit.PART_IDS.keys())
	game.shards = Suit.PART_IDS.size()
	game.suit_ready = true
	game.recovery_mode = false
	game.max_hearts = 3
	game.permanent_double = false
	game.double_timer = 0.0
	game.half_hearts = 6
	game.armor = 0

	# Full health converts a heart pickup into two cardboard plates.
	game.heal_player()
	_check("full health converts to two armor plates", game.armor == 2 and game.half_hearts == 6)
	game.half_hearts = 5
	game.armor = 0
	game.heal_player()
	_check("missing health heals a half-heart", game.half_hearts == 6 and game.armor == 0)

	# Rare heart raises the maximum; losing the suit resets it.
	game.grant_rare_heart()
	_check("rare heart raises max hearts", game.max_hearts == 4 and game.half_hearts == 8)
	game.permanent_double = true
	game.armor = 1
	game.damage_player()
	_check("suit break resets rare perks",
		game.max_hearts == 3 and game.half_hearts == 6 and not game.permanent_double)

	# Double shot fires two projectiles.
	game.suit_ready = true
	game.recovery_mode = false
	game.collected_shards.assign(Suit.PART_IDS.keys())
	game.half_hearts = 6
	game.armor = game.MAX_ARMOR
	game.permanent_double = true
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(4)
	var player: CharacterBody2D = current_scene.get_node("Player")
	game.element = Suit.FIRE
	game.suit_changed.emit()
	player.power_cooldown = 0.0
	player.hurt_timer = 0.0
	player.unlock_timer = 0.0
	player.crouched = false
	var before := _count_effects()
	player.try_power()
	var after := _count_effects()
	_check("double shot fires two projectiles", after - before == 2, "delta=%d" % (after - before))

	var hud: Node = current_scene.get_node("HUD")
	_check("HUD shows the element emblem", hud.element_icon.element == game.element and hud.element_icon.enabled, "icon=%s game=%s enabled=%s" % [str(hud.element_icon.element), str(game.element), str(hud.element_icon.enabled)])

	# Moving to the next level keeps current hearts and armor.
	game.level_finished = true
	game.armor = 2
	game.half_hearts = 4
	game.advance_level()
	await scene_changed
	await _frames(3)
	_check("level transition keeps hearts and armor",
		game.level_number == 2 and game.armor == 2 and game.half_hearts == 4)

	# Bosses drop rare loot; mini-bosses drop common loot.
	game.drop_loot(Vector2(400, 640), "boss")
	var picks := get_nodes_in_group("pickup")
	_check("boss drops a rare pickup",
		picks.size() == 1 and str(picks[0].kind).begins_with("rare"))
	game.drop_loot(Vector2(420, 640), "mini")
	picks = get_nodes_in_group("pickup")
	_check("mini-boss drops common loot", picks.size() == 2 and str(picks[1].kind) in ["heart", "double"])

	current_scene.queue_free()
	await create_timer(0.4).timeout
	print("LOOT TEST SUMMARY failures=%d" % failures)
	quit(1 if failures > 0 else 0)


func _count_effects() -> int:
	var total := 0
	for child in current_scene.get_children():
		if child.get_script() == EffectScript:
			total += 1
	return total


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(name: String, ok: bool, detail := "") -> bool:
	print("LOOT %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1
	return ok
