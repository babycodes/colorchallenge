extends Node2D

const DURATIONS := {"attack": 0.55, "dash": 3.0, "slam": 5.0, "shield": 8.0, "ultimate": 18.0}
const COLORS := {"attack": Color("#ffe5a7"), "dash": Color("#ffe5a7"), "slam": Color("#ffc266"),
	"shield": Color("#80cfbe"), "ultimate": Color("#e4afff")}

var rider: CharacterBody2D
var cooldowns := {}
var dash_left := 0.0
var dash_direction := 1
var shield_left := 0.0
var slam_pending := false
var effect := ""
var effect_left := 0.0
var effect_direction := 1


func _ready() -> void:
	rider = get_parent()


func tick(delta: float) -> void:
	for ability in cooldowns:
		cooldowns[ability] = maxf(0.0, float(cooldowns[ability]) - delta)
	dash_left = maxf(0.0, dash_left - delta)
	if shield_left > 0.0 or effect_left > 0.0:
		shield_left = maxf(0.0, shield_left - delta)
		effect_left = maxf(0.0, effect_left - delta)
		queue_redraw()


func cooldown_fraction(ability: String) -> float:
	return float(cooldowns.get(ability, 0.0)) / float(DURATIONS[ability])


func use(ability: String) -> bool:
	if Game.level_finished or get_tree().paused or rider.hurt_timer > 0.0 			or rider.unlock_timer > 0.0 or not DURATIONS.has(ability) or cooldown_fraction(ability) > 0.0:
		return false
	if ability in ["dash", "slam"] and (rider.state == rider.State.CLIMBING or slam_pending or dash_left > 0):
		return false
	cooldowns[ability] = DURATIONS[ability]
	match ability:
		"attack":
			_burst(112.0, rider.facing)
		"dash":
			dash_direction = rider.facing
			dash_left = 0.23
			_burst(105.0, dash_direction)
		"slam":
			if not rider.is_on_floor():
				slam_pending = true
				rider.velocity.y = 790.0
			else:
				_burst(145.0)
		"shield":
			shield_left = 2.4
		"ultimate":
			_burst(260.0)
	_flash(ability)
	return true


func dash_hit() -> void:
	_burst(93.0, dash_direction)


func land() -> void:
	if slam_pending:
		slam_pending = false
		_burst(145.0)
		_flash("slam")


func block_hit() -> bool:
	if shield_left <= 0.0:
		return false
	shield_left = 0.0
	_flash("shield")
	return true


func reset_motion() -> void:
	dash_left = 0.0
	shield_left = 0.0
	slam_pending = false
	effect_left = 0.0
	queue_redraw()


func _burst(reach: float, direction := 0) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.has_method("hit_by_attack"):
			continue
		var offset: Vector2 = enemy.global_position - rider.global_position
		if absf(offset.y) <= 95.0 and absf(offset.x) <= reach and offset.x * direction >= -12.0:
			enemy.hit_by_attack()


func _flash(ability: String) -> void:
	effect = ability
	effect_direction = rider.facing
	effect_left = 0.32
	Sfx.play("unlock" if ability == "ultimate" else "hit", -14.0)
	queue_redraw()


func _draw() -> void:
	if shield_left > 0.0:
		draw_arc(Vector2(0, -73), 62, 0, TAU, 40, Color("#80cfbeac"), 4.0, true)
	if effect_left <= 0.0:
		return
	var speed := 1.0 - effect_left / 0.32
	var color: Color = COLORS[effect]
	color.a = 1.0 - speed
	match effect:
		"attack", "dash":
			var angle := 0.0 if effect_direction > 0 else PI
			draw_arc(Vector2(0, -63), 38 + 67 * speed, angle - 0.85, angle + 0.85, 20, color, 5, true)
		"ultimate", "slam", "shield":
			var reach := 260.0 if effect == "ultimate" else 145.0
			draw_arc(Vector2(0, -43), 24 + reach * speed, 0, TAU, 48, color, 6, true)
