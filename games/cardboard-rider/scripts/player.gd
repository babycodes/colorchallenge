extends CharacterBody2D
## Character movement and hand-off to the separately animated visual.

enum State { GROUNDED, AIRBORNE, CLIMBING }

const GRAVITY := 1500.0
const MAX_FALL := 950.0
const RUN_SPEED := 300.0
const CLIMB_SPEED := 130.0
const CLIMB_SIDE_SPEED := 60.0
const JUMP_VELOCITY := -610.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12
const CROUCH_HEIGHT := 58.0
const CROUCH_SPEED := 112.0

const Suit := preload("res://scripts/cardboard_suit.gd")
const ElementStatus := preload("res://scripts/element_status.gd")
const ElementEffect := preload("res://scripts/element_effect.gd")
const PortalStrike := preload("res://scripts/portal_strike.gd")
const UltimatePortal := preload("res://scripts/ultimate_portal.gd")
const VoidSkill := preload("res://scripts/void_skill.gd")
const BlueFox := preload("res://scripts/blue_fox.gd")
const DragonBreath := preload("res://scripts/dragon_breath.gd")
const DragonSwipe := preload("res://scripts/dragon_swipe.gd")
const DragonPincer := preload("res://scripts/dragon_pincer.gd")
const SolarBeam := preload("res://scripts/solar_beam.gd")
const VoidRain := preload("res://scripts/void_rain.gd")
const LightSpear := preload("res://scripts/light_spear.gd")
const SpearHeld := preload("res://scripts/light_spear_held.gd")
const SkillCast := preload("res://scripts/skill_cast.gd")
const Skills := preload("res://scripts/skill_catalog.gd")

@onready var sprite: Node2D = $Sprite
@onready var collider: CollisionShape2D = $Collision

var state := State.GROUNDED
var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var was_airborne := false
var land_timer := 0.0
var invulnerable := 0.0
var hurt_timer := 0.0
var unlock_timer := 0.0
var ladder_contacts: Array[Area2D] = []
var power_cooldown := 0.0
var ultimate_cooldown := 0.0
var skill_guard := 0.0
var cast_timer := 0.0
var wind_used := false
var next_wind: int = ElementStatus.Wind.GUST
var crouched := false
var standing_shape: RectangleShape2D
var crouching_shape: RectangleShape2D
var headroom_shape: RectangleShape2D
var ladder_lock := 0.0
var stealth_timer := 0.0
var stealth_cooldown := 0.0
var fox_cooldown := 0.0
var dragon_form_timer := 0.0
var swipe_cooldown := 0.0
var pincer_cooldown := 0.0
var void_rain_cooldown := 0.0
var spear_cooldown := 0.0
var held_spear: Node2D


func _ready() -> void:
	add_to_group("player")
	standing_shape = collider.shape as RectangleShape2D
	crouching_shape = RectangleShape2D.new()
	crouching_shape.size = Vector2(standing_shape.size.x, CROUCH_HEIGHT)
	headroom_shape = RectangleShape2D.new()
	headroom_shape.size = Vector2(standing_shape.size.x - .6, standing_shape.size.y - CROUCH_HEIGHT - .6)
	Game.suit_changed.connect(_sync_visual)
	Game.respawn_requested.connect(_on_respawn_requested)
	held_spear = SpearHeld.new()
	held_spear.z_index = 1
	add_child(held_spear)
	_sync_visual()


func _on_respawn_requested() -> void:
	respawn(true)


func _sync_visual() -> void:
	sprite.parts = Game.part_mask()
	sprite.tint = Suit.COLORS[Game.element] if Game.suit_ready else Color("#93b46d")
	if not Game.suit_ready and dragon_form_timer > 0.0:
		_end_dragon_form()


func add_ladder(area: Area2D) -> void:
	if not ladder_contacts.has(area):
		ladder_contacts.append(area)


func remove_ladder(area: Area2D) -> void:
	ladder_contacts.erase(area)
	if state == State.CLIMBING and ladder_contacts.is_empty():
		state = State.AIRBORNE
		was_airborne = true


func bounce() -> void:
	velocity.y = -430.0
	state = State.AIRBORNE
	was_airborne = true


func play_unlock() -> void:
	unlock_timer = 0.55
	velocity = Vector2.ZERO


func _update_crouch(wanted: bool) -> void:
	if wanted == crouched:
		return
	if not wanted:
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = headroom_shape
		query.transform = Transform2D(0.0, global_position - Vector2(0, (standing_shape.size.y + CROUCH_HEIGHT) * .5))
		query.exclude = [get_rid()]
		query.collision_mask = collision_mask
		if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return
	_set_crouch(wanted)


func _set_crouch(enabled: bool) -> void:
	crouched = enabled
	collider.shape = crouching_shape if crouched else standing_shape
	collider.position.y = -collider.shape.size.y * .5


func _physics_process(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	unlock_timer = maxf(0.0, unlock_timer - delta)
	land_timer = maxf(0.0, land_timer - delta)
	power_cooldown = maxf(0.0, power_cooldown - delta)
	skill_guard = maxf(0.0, skill_guard - delta)
	if ultimate_cooldown > 0.0:
		ultimate_cooldown = maxf(0.0, ultimate_cooldown - delta)
		if ultimate_cooldown == 0.0:
			Game.buffs_changed.emit()
	cast_timer = maxf(0.0, cast_timer - delta)
	ladder_lock = maxf(0.0, ladder_lock - delta)
	stealth_timer = maxf(0.0, stealth_timer - delta)
	stealth_cooldown = maxf(0.0, stealth_cooldown - delta)
	fox_cooldown = maxf(0.0, fox_cooldown - delta)
	swipe_cooldown = maxf(0.0, swipe_cooldown - delta)
	pincer_cooldown = maxf(0.0, pincer_cooldown - delta)
	void_rain_cooldown = maxf(0.0, void_rain_cooldown - delta)
	spear_cooldown = maxf(0.0, spear_cooldown - delta)
	_update_held_spear()
	if dragon_form_timer > 0.0:
		dragon_form_timer = maxf(0.0, dragon_form_timer - delta)
		if dragon_form_timer == 0.0:
			_end_dragon_form()
	_blink()

	if Game.level_finished:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		sprite.pose(delta, "idle", velocity, facing, is_on_floor())
		return

	if global_position.y > 880.0:
		respawn(false)
		return

	if hurt_timer > 0.0 or unlock_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		_update_animation(delta)
		return

	if state == State.CLIMBING:
		_climb(delta)
		return

	var input_x := Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.1:
		facing = 1 if input_x > 0.0 else -1

	var ladder_intent := ladder_lock <= 0.0 and not ladder_contacts.is_empty() and (
		Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down"))
	var jump_pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("jump_up")
	_update_crouch(is_on_floor() and Input.is_action_pressed("move_down") and not ladder_intent)
	if ladder_intent and not crouched:
		_enter_climb()
		return

	var acceleration := 4400.0 if input_x * velocity.x < 0.0 else 3300.0
	if is_zero_approx(input_x):
		acceleration = 3700.0 if is_on_floor() else 1050.0
	var max_speed := CROUCH_SPEED if crouched else RUN_SPEED
	velocity.x = move_toward(velocity.x, input_x * max_speed, acceleration * delta)

	if Input.is_action_just_pressed("cycle_element"):
		Game.cycle_element()
	if Input.is_action_just_pressed("element_power"):
		try_power()
	if Input.is_action_just_pressed("ultimate"):
		use_ultimate()
	if Input.is_action_just_pressed("stealth"):
		if Game.element == Suit.LIGHT:
			use_void_rain()
		else:
			use_stealth()
	if Input.is_action_just_pressed("void"):
		use_void()
	if Input.is_action_just_pressed("blue_fox"):
		use_blue_fox()
	if Input.is_action_just_pressed("primary_attack"):
		_try_primary_attack()
	if Input.is_action_just_pressed("dragon_pincer"):
		use_dragon_pincer()

	var on_floor := is_on_floor()
	coyote = COYOTE_TIME if on_floor else maxf(0.0, coyote - delta)
	jump_buffer = JUMP_BUFFER if jump_pressed and not crouched else maxf(0.0, jump_buffer - delta)
	if jump_buffer > 0.0 and coyote > 0.0 and not crouched:
		_jump()
	var jump_released := Input.is_action_just_released("jump") or Input.is_action_just_released("jump_up")
	if jump_released and not Input.is_action_pressed("jump") and not Input.is_action_pressed("jump_up") and velocity.y < 0.0:
		velocity.y *= 0.55

	_apply_gravity(delta)
	move_and_slide()

	if is_on_floor():
		wind_used = false
		if was_airborne:
			land_timer = 0.16
			if absf(velocity.x) < RUN_SPEED * 0.8:
				Sfx.play("land", -12.0)
		state = State.GROUNDED
		was_airborne = false
	else:
		state = State.AIRBORNE
		was_airborne = true

	_update_animation(delta)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)


func _jump() -> void:
	velocity.y = JUMP_VELOCITY
	coyote = 0.0
	jump_buffer = 0.0
	state = State.AIRBORNE
	was_airborne = true
	Sfx.play("jump", -10.0)


func _enter_climb() -> void:
	state = State.CLIMBING
	velocity = Vector2.ZERO
	if not ladder_contacts.is_empty():
		global_position.x = ladder_contacts[0].global_position.x
	Sfx.play("jump", -18.0)


func _climb(delta: float) -> void:
	var y := Input.get_axis("move_up", "move_down")
	var x := Input.get_axis("move_left", "move_right")
	velocity.y = y * CLIMB_SPEED
	velocity.x = x * CLIMB_SIDE_SPEED
	move_and_slide()

	if Input.is_action_just_pressed("jump"):
		state = State.AIRBORNE
		ladder_lock = .3
		velocity.y = JUMP_VELOCITY * 0.85
		was_airborne = true
	elif ladder_contacts.is_empty():
		state = State.AIRBORNE
		was_airborne = true

	_update_animation(delta)


func try_power() -> bool:
	if not Game.suit_ready or Game.level_finished or power_cooldown > 0.0 or state == State.CLIMBING or hurt_timer > 0.0 or unlock_timer > 0.0:
		return false
	if Game.active_skill_id() > Suit.LIGHT:
		return _cast_kit(false)
	if Game.element == Suit.PORTAL:
		return _cast_portal()
	if Game.element == Suit.DRAGON:
		return _cast_dragon_breath()
	if Game.element == Suit.LIGHT:
		return _cast_solar_beam()
	if Game.element == Suit.WIND and not wind_used and not crouched:
		wind_used = true
		velocity.y = -705.0
		coyote = 0.0
		jump_buffer = 0.0
		state = State.AIRBORNE
		was_airborne = true
		Sfx.play("jump", -7.0)
	else:
		Sfx.play("collect", -13.0)

	var muzzle := global_position + Vector2(facing * 27, -33 if crouched else -50)
	var shots := 2 if Game.has_double_shot() else 1
	for i in shots:
		var effect := ElementEffect.new()
		effect.element = Game.element
		effect.direction = facing
		effect.shooter = self
		if Game.element == Suit.WIND:
			effect.wind = next_wind
			next_wind = (next_wind + 1) % ElementStatus.Wind.size()
		get_parent().add_child(effect)
		effect.global_position = muzzle + Vector2(0, -13.0 * i)
	power_cooldown = 0.44 if Game.element == Suit.FIRE else 0.65
	cast_timer = 0.19
	return true


func _cast_solar_beam() -> bool:
	var beam := SolarBeam.new()
	get_parent().add_child(beam)
	beam.global_position = global_position + Vector2(0, -58)
	beam.facing = facing
	Sfx.play("unlock", -10.0)
	power_cooldown = 0.95
	cast_timer = 0.25
	return true


func use_void_rain() -> bool:
	if not Game.suit_ready or Game.element != Suit.LIGHT:
		Game.message_requested.emit("Hujan Void khusus elemen Cahaya (U)")
		return false
	if void_rain_cooldown > 0.0:
		Game.message_requested.emit("Hujan Void cooldown %d detik" % ceili(void_rain_cooldown))
		return false
	var rain := VoidRain.new()
	get_parent().add_child(rain)
	rain.global_position = global_position + Vector2(facing * 230.0, 0)
	void_rain_cooldown = 6.0
	Sfx.play("unlock", -12.0)
	Game.message_requested.emit("Hujan Void!")
	return true


func _try_primary_attack() -> void:
	if dragon_form_timer > 0.0:
		_try_dragon_swipe()
	elif Game.suit_ready and Game.element == Suit.LIGHT:
		_try_light_spear()


func _try_light_spear() -> void:
	if not Game.suit_ready or Game.element != Suit.LIGHT or spear_cooldown > 0.0 or Game.level_finished:
		return
	spear_cooldown = 0.35
	var spear := LightSpear.new()
	get_parent().add_child(spear)
	spear.global_position = global_position
	spear.facing = facing
	Sfx.play("hit", -10.0)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var forward: float = (enemy.global_position.x - global_position.x) * facing
		var dy := absf(enemy.global_position.y - global_position.y)
		if forward < -8.0 or forward > 190.0 or dy > 95.0:
			continue
		enemy.invulnerability = 0.0
		if enemy.has_method("_hit"):
			enemy._hit(3)
		elif enemy.has_method("take_element_hit"):
			enemy.take_element_hit(Suit.LIGHT, 0, facing)


func _update_held_spear() -> void:
	if not is_instance_valid(held_spear):
		return
	held_spear.visible = Game.suit_ready and Game.element == Suit.LIGHT and not Game.level_finished
	if held_spear.visible:
		held_spear.position = Vector2(facing * 10.0, -58.0)
		held_spear.scale.x = float(facing)


func _cast_dragon_breath() -> bool:
	var breath := DragonBreath.new()
	get_parent().add_child(breath)
	breath.global_position = global_position + Vector2(0, -92)
	breath.facing = facing
	Sfx.play("hit", -14.0)
	power_cooldown = 0.9
	cast_timer = 0.25
	return true


func _cast_portal() -> bool:
	var strike := PortalStrike.new()
	get_parent().add_child(strike)
	strike.global_position = global_position + Vector2(facing * 230.0, 0)
	Sfx.play("unlock", -14.0)
	power_cooldown = 0.85
	cast_timer = 0.19
	return true


func use_blue_fox() -> bool:
	if not Game.suit_ready or Game.element != Suit.PORTAL:
		Game.message_requested.emit("Rubah Api Biru khusus elemen Portal (U)")
		return false
	if fox_cooldown > 0.0 or get_tree().get_first_node_in_group("blue_fox") != null:
		return false
	var fox := BlueFox.new()
	get_parent().add_child(fox)
	fox_cooldown = 15.0
	Sfx.play("unlock", -8.0)
	return true


func use_void() -> bool:
	if not Game.suit_ready or Game.element != Suit.PORTAL:
		Game.message_requested.emit("Void khusus elemen Portal (U)")
		return false
	if not Game.consume_void():
		Game.message_requested.emit("Void butuh %d stack (punya %d)" % [Game.VOID_COST, Game.portal_stacks])
		return false
	var void_skill := VoidSkill.new()
	get_parent().add_child(void_skill)
	void_skill.global_position = global_position
	Sfx.play("unlock", -2.0)
	Game.message_requested.emit("VOID! Semua musuh di sekitar tersedot.")
	return true


func use_stealth() -> bool:
	if not Game.suit_ready or Game.element != Suit.PORTAL:
		Game.message_requested.emit("Menghilang khusus elemen Portal (U)")
		return false
	if stealth_cooldown > 0.0 or Game.level_finished:
		return false
	stealth_timer = 4.0
	stealth_cooldown = 10.0
	Sfx.play("collect", -12.0)
	Game.message_requested.emit("Menghilang! (4 detik)")
	return true


func use_ultimate() -> bool:
	if Game.level_finished:
		return false
	if not Game.suit_ready:
		Game.message_requested.emit("Ultimate butuh kostum")
		return false
	var kit: int = Game.active_skill_id()
	if kit == Suit.DRAGON:
		if not Game.consume_dragon_ult():
			Game.message_requested.emit("Naga Besar butuh %d stack naga (punya %d)" % [
				Game.DRAGON_ULT_COST, Game.dragon_stacks])
			return false
		_enter_dragon_form()
		return true
	if kit != Suit.PORTAL:
		if ultimate_cooldown > 0.0:
			Game.message_requested.emit("Ultimate siap dalam %d detik" % ceili(ultimate_cooldown))
			return false
		return _cast_kit(true)
	if not Game.consume_ultimate():
		Game.message_requested.emit("Stack belum cukup: %d/%d" % [Game.portal_stacks, Game.ULTIMATE_COST])
		return false
	var portal := UltimatePortal.new()
	get_parent().add_child(portal)
	portal.global_position = global_position
	Sfx.play("unlock", -4.0)
	Game.message_requested.emit("Ultimate Portal: musuh dibawa ke alam lain!")
	return true


func ultimate_ready() -> bool:
	match Game.active_skill_id():
		Suit.PORTAL: return Game.can_use_ultimate()
		Suit.DRAGON: return Game.can_use_dragon_ult()
	return ultimate_cooldown <= 0.0


func _cast_kit(ultimate: bool) -> bool:
	var id: int = Game.active_skill_id()
	var pattern := Skills.pattern(id, ultimate)
	var cast := SkillCast.new()
	cast.kit = id
	cast.ultimate = ultimate
	cast.facing = facing
	get_parent().add_child(cast)
	cast.global_position = global_position - Vector2(0, 52)
	if pattern == Skills.Pattern.GUARD:
		skill_guard = 4.0 if ultimate else 1.5
	elif pattern == Skills.Pattern.HALO:
		Game.heal_player()
	if ultimate:
		ultimate_cooldown = 14.0
		Game.buffs_changed.emit()
		Game.message_requested.emit(Skills.ultimate_name(id))
	else:
		power_cooldown = 2.8 if pattern in [Skills.Pattern.GUARD, Skills.Pattern.HALO] else 0.72
	cast_timer = 0.24
	Sfx.play("unlock", -7.0 if ultimate else -16.0)
	return true


func use_dragon_pincer() -> bool:
	if not Game.suit_ready or Game.element != Suit.DRAGON:
		Game.message_requested.emit("Skill V khusus elemen Naga (U)")
		return false
	if pincer_cooldown > 0.0:
		Game.message_requested.emit("Skill V cooldown %d detik" % ceili(pincer_cooldown))
		return false
	var target := _nearest_enemy_node(800.0)
	if target == null:
		Game.message_requested.emit("Tidak ada musuh untuk dijepit")
		return false
	var pincer := DragonPincer.new()
	pincer.target = target
	get_parent().add_child(pincer)
	pincer.global_position = target.global_position
	pincer_cooldown = 60.0
	Sfx.play("unlock", -6.0)
	Game.message_requested.emit("Dua naga menjepit musuh!")
	return true


func _nearest_enemy_node(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_dist := max_dist
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if absf(enemy.global_position.y - global_position.y) > 320.0:
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


func _enter_dragon_form() -> void:
	dragon_form_timer = 5.0
	sprite.scale = Vector2(1.65, 1.65)
	sprite.modulate = Color(1.0, 0.86, 0.45, 1.0)
	Sfx.play("unlock", -4.0)
	Game.message_requested.emit("Naga Besar! Klik kiri (M1) untuk mencakar (5 detik)")


func _end_dragon_form() -> void:
	dragon_form_timer = 0.0
	sprite.scale = Vector2.ONE
	sprite.modulate = Color.WHITE


func _try_dragon_swipe() -> void:
	if dragon_form_timer <= 0.0 or swipe_cooldown > 0.0 or Game.level_finished:
		return
	swipe_cooldown = 0.4
	var swipe := DragonSwipe.new()
	get_parent().add_child(swipe)
	swipe.global_position = global_position
	swipe.facing = facing
	Sfx.play("hit", -8.0)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var forward: float = (enemy.global_position.x - global_position.x) * facing
		var dy := absf(enemy.global_position.y - global_position.y)
		if forward < -10.0 or forward > 150.0 or dy > 95.0:
			continue
		enemy.invulnerability = 0.0
		if enemy.has_method("_hit"):
			enemy._hit(2)
		elif enemy.has_method("take_element_hit"):
			enemy.take_element_hit(Suit.DRAGON, 0, facing)


func _update_animation(delta: float) -> void:
	var target := "idle"
	if unlock_timer > 0.0:
		target = "unlock"
	elif hurt_timer > 0.0:
		target = "hurt"
	elif cast_timer > 0.0:
		target = "cast"
	elif state == State.CLIMBING:
		target = "climb"
	elif not is_on_floor():
		target = "jump"
	elif crouched:
		target = "crouch"
	elif land_timer > 0.0:
		target = "land"
	elif absf(velocity.x) > 20.0:
		target = "run"
	sprite.pose(delta, target, velocity, facing, is_on_floor())


func _blink() -> void:
	if stealth_timer > 0.0:
		sprite.modulate.a = 0.14 + 0.06 * absf(sin(Time.get_ticks_msec() * 0.008))
	elif invulnerable > 0.0:
		sprite.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.02))
	else:
		sprite.modulate.a = 1.0


func take_damage(source_position: Vector2) -> void:
	if invulnerable > 0.0 or unlock_timer > 0.0 or Game.level_finished or stealth_timer > 0.0:
		return
	if skill_guard > 0.0:
		skill_guard = 0.0
		invulnerable = 0.3
		Game.message_requested.emit("Serangan tertahan!")
		return
	var had_armor := Game.armor > 0
	var had_suit := Game.suit_ready
	var remaining := Game.damage_player()
	invulnerable = 1.2
	hurt_timer = 0.3
	facing = -1 if source_position.x > global_position.x else 1
	velocity = Vector2(facing * 260.0, -300.0)
	Sfx.play("hit", -6.0)
	if had_suit and not Game.suit_ready:
		pass  # The suit-break message comes from Game._break_suit().
	elif had_armor:
		Game.message_requested.emit("Pelindung kardus penyok!")
	else:
		Game.message_requested.emit("Aduh! Rider terkena hit")
	if remaining <= 0:
		respawn(true)


func respawn(reset_hearts: bool) -> void:
	_end_dragon_form()
	skill_guard = 0.0
	_set_crouch(false)
	global_position = Game.checkpoint_pos
	velocity = Vector2.ZERO
	state = State.GROUNDED
	was_airborne = false
	hurt_timer = 0.0
	unlock_timer = 0.0
	land_timer = 0.0
	cast_timer = 0.0
	power_cooldown = 0.0
	wind_used = false
	coyote = 0.0
	jump_buffer = 0.0
	ladder_contacts.clear()
	invulnerable = 1.0
	if reset_hearts:
		Game.reset_health()
	_up_step_out_of_geometry()
	reset_physics_interpolation()
	$Camera2D.reset_smoothing()


func _up_step_out_of_geometry() -> void:
	# Nudge upward so a respawn inside a slope/corner settles cleanly.
	global_position.y -= 2.0
