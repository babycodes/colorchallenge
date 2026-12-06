extends CharacterBody2D
## Kardus Rider controller: Grounded / Airborne / Climbing states.

const Combat := preload("res://scripts/rider_combat.gd")

enum State { GROUNDED, AIRBORNE, CLIMBING }

const GRAVITY := 1500.0
const MAX_FALL := 950.0
const RUN_SPEED := 300.0
const CLIMB_SPEED := 130.0
const CLIMB_SIDE_SPEED := 60.0
const JUMP_VELOCITY := -610.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12

const SPRITE_SCALE := 0.55
const SPRITE_FOOT_OFFSET := -218.0 * SPRITE_SCALE

const ANIM_FRAMES := {
	"idle": [1, 7, 13, 19, 25],
	"walk": [1, 5, 9, 13, 17],
	"run": [1, 3, 5, 7, 9, 11],
	"jump": [1, 5, 9, 13, 17],
	"land": [1, 4, 7, 10],
	"climb": [1, 5, 9, 13, 17],
	"unlock": [1, 7, 13, 19, 25],
}
const ANIM_ACTION := {
	"idle": "Idle",
	"walk": "Walk",
	"run": "Run",
	"jump": "Jump",
	"land": "Land",
	"climb": "Climb",
	"unlock": "Unlock",
}
const ANIM_FPS := {
	"idle": 6.0,
	"walk": 10.0,
	"run": 14.0,
	"jump": 8.0,
	"land": 10.0,
	"climb": 8.0,
	"unlock": 8.0,
}
const ANIM_LOOP := {
	"idle": true,
	"walk": true,
	"run": true,
	"jump": true,
	"land": false,
	"climb": true,
	"unlock": false,
}

@onready var sprite: AnimatedSprite2D = $Sprite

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
var current_stage := -1
var combat := Combat.new()


func _ready() -> void:
	add_to_group("player")
	add_child(combat)
	Game.stage_changed.connect(_on_stage_changed)
	current_stage = Game.armor_stage
	sprite.sprite_frames = _build_frames(current_stage)
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sprite.position = Vector2(0, SPRITE_FOOT_OFFSET)
	sprite.play("idle")


func _build_frames(stage: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in ANIM_FRAMES:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, ANIM_LOOP[anim])
		frames.set_animation_speed(anim, ANIM_FPS[anim])
		for frame_no in ANIM_FRAMES[anim]:
			var path := "res://assets/sprites/rider/Kardus_Rider_S%d_%s_%03d.png" % [stage, ANIM_ACTION[anim], frame_no]
			var tex: Texture2D = load(path)
			if tex:
				frames.add_frame(anim, tex)
	return frames


func _on_stage_changed(stage: int) -> void:
	current_stage = stage
	sprite.sprite_frames = _build_frames(stage)
	sprite.play("idle")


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
	unlock_timer = 1.3
	velocity = Vector2.ZERO
	_play("unlock")


func _physics_process(delta: float) -> void:
	combat.tick(delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	unlock_timer = maxf(0.0, unlock_timer - delta)
	land_timer = maxf(0.0, land_timer - delta)

	if Game.level_finished:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		_play("idle")
		return

	if Input.is_action_just_pressed("respawn"):
		respawn(true)
		return
	if global_position.y > 880.0:
		respawn(false)
		return

	if hurt_timer > 0.0 or unlock_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		_update_animation()
		return

	if Input.is_action_just_pressed("attack"):
		combat.use("attack")
	if Input.is_action_just_pressed("skill"):
		combat.use(Game.SKILL_ICONS[Game.selected_skill])
	if Input.is_action_just_pressed("ultimate"):
		combat.use("ultimate")

	if state == State.CLIMBING:
		_climb(delta)
		return

	var input_x := Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.1:
		facing = 1 if input_x > 0.0 else -1
		sprite.flip_h = facing < 0
	velocity.x = move_toward(velocity.x, input_x * RUN_SPEED, 2600.0 * delta)
	if is_zero_approx(input_x):
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)

	if combat.dash_left > 0.0:
		velocity.x = combat.dash_direction * 590.0
		combat.dash_hit()

	# Enter ladders with up/down while touching one.
	if not ladder_contacts.is_empty() and (Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down")):
		_enter_climb()
		return

	var on_floor := is_on_floor()
	coyote = COYOTE_TIME if on_floor else maxf(0.0, coyote - delta)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	if jump_buffer > 0.0 and coyote > 0.0:
		_jump()
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.55

	_apply_gravity(delta)
	move_and_slide()

	if is_on_floor():
		combat.land()
		if was_airborne:
			land_timer = 0.18
			if absf(velocity.x) < RUN_SPEED * 0.8:
				Sfx.play("land", -12.0)
		state = State.GROUNDED
		was_airborne = false
	else:
		state = State.AIRBORNE
		was_airborne = true

	_update_animation()
	_blink()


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
		velocity.y = JUMP_VELOCITY * 0.85
		was_airborne = true
	elif ladder_contacts.is_empty():
		state = State.AIRBORNE
		was_airborne = true

	_update_animation()
	if sprite.animation == "climb":
		sprite.speed_scale = 1.0 if absf(y) > 0.1 else 0.0


func _update_animation() -> void:
	var target := "idle"
	if unlock_timer > 0.0:
		target = "unlock"
	elif state == State.CLIMBING:
		target = "climb"
	elif not is_on_floor():
		target = "jump"
	elif land_timer > 0.0:
		target = "land"
	elif absf(velocity.x) > 25.0:
		target = "run"
	_play(target)


func _play(anim: String) -> void:
	if sprite.animation != anim:
		sprite.speed_scale = 1.0
		sprite.play(anim)


func _blink() -> void:
	if invulnerable > 0.0:
		sprite.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.02))
	else:
		sprite.modulate.a = 1.0


func take_damage(source_position: Vector2) -> void:
	if invulnerable > 0.0 or unlock_timer > 0.0 or Game.level_finished or combat.block_hit():
		return
	var remaining := Game.damage_player(1)
	invulnerable = 1.2
	hurt_timer = 0.3
	facing = -1 if source_position.x > global_position.x else 1
	sprite.flip_h = facing < 0
	velocity = Vector2(facing * 260.0, -300.0)
	Sfx.play("hit", -6.0)
	Game.message_requested.emit("Aduh! Kardusnya penyok")
	if remaining <= 0:
		respawn(true)


func respawn(reset_hearts: bool) -> void:
	combat.reset_motion()
	global_position = Game.checkpoint_pos
	velocity = Vector2.ZERO
	state = State.GROUNDED
	was_airborne = false
	hurt_timer = 0.0
	unlock_timer = 0.0
	land_timer = 0.0
	invulnerable = 1.0
	if reset_hearts:
		Game.reset_hearts()
	_up_step_out_of_geometry()


func _up_step_out_of_geometry() -> void:
	# Nudge upward so a respawn inside a slope/corner settles cleanly.
	global_position.y -= 2.0
