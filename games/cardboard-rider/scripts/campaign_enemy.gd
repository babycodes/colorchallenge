extends CharacterBody2D

signal defeated

const Aim := preload("res://scripts/boss_aim.gd")
const Layout := preload("res://scripts/campaign_layout.gd")
const Shot := preload("res://scripts/campaign_hazard.gd")
const Status := preload("res://scripts/element_status.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")
const SPECS := {
	"sprout": ["Pot Bot", Color("#88ae6e"), Vector2(61, 54), 2, 62.0],
	"beetle": ["Kumbang Lipat", Color("#aa6a58"), Vector2(92, 55), 3, 116.0],
	"hopper": ["Kelinci Pegas", Color("#eabb76"), Vector2(58, 76), 2, 87.0],
	"kite": ["Pari Layang", Color("#a4c9dc"), Vector2(84, 50), 2, 95.0],
	"shield": ["Penjaga Perisai", Color("#b97d66"), Vector2(79, 71), 3, 77.0],
	"dart": ["Kometa Kertas", Color("#ccba7b"), Vector2(76, 47), 2, 121.0],
}
const INK := Color("#473344")

var kind := "sprout"
var roam := 150.0
var status := Status.new()
var home := Vector2.ZERO
var player: CharacterBody2D
var hitbox: Area2D
var size := Vector2.ZERO
var stride_speed := 0.0
var base_paint := Color.WHITE
var royal_profile: Array = []
var chapter_index := -1
var outpost := false
var health := 0
var maximum := 0
var display_title := ""
var airborne := false
var boss := false
var mini_boss := false
var portal_guard := false
var direction := -1.0
var age := 0.0
var pause := 0.0
var invulnerability := 0.0
var attack_time := 1.5
var warning := 0.0
var layer_count := 1
var layer_hp := 0
var phase := 0
var phase_pause := 0.0
var attack_number := 0
var attack_move := Aim.Move.AIM
var locked_target := Vector2.ZERO
var aim_locked := false
var shot_paths: Array[Vector4] = []
var hop_time := 0.8


func _ready() -> void:
	chapter_index = Layout.boss_index(kind)
	if chapter_index < 0:
		chapter_index = Layout.outpost_index(kind)
		outpost = chapter_index >= 0
	airborne = Layout.is_airborne(kind)
	if chapter_index >= 0:
		royal_profile = Layout.OUTPOSTS[chapter_index] if outpost else Layout.BOSSES[chapter_index]
		boss = kind == royal_profile[0]
		mini_boss = not boss
		display_title = royal_profile[1] if boss else royal_profile[2]
		base_paint = Color(royal_profile[3])
		size = (Vector2(154, 102) if airborne else Vector2(150, 149)) if boss else (Vector2(87, 61) if airborne else Vector2(82, 82))
		if boss:
			layer_count = 2 if outpost else 3
			layer_hp = (5 if outpost else 6) + chapter_index / 2
			maximum = layer_count * layer_hp
		else:
			maximum = 3
		stride_speed = (108.0 if airborne else 102.0) + chapter_index * 3.5 if boss else (93.0 if airborne else 83.0)
	else:
		var spec: Array = SPECS[kind]
		display_title = spec[0]
		base_paint = spec[1]
		size = spec[2]
		maximum = spec[3]
		stride_speed = spec[4]
	health = maximum
	status.configure(boss, outpost)
	# Some enemies randomly shrug portal damage off.
	if not boss and randf() < (0.6 if mini_boss else 0.3):
		portal_guard = true
		status.blocked |= 1 << Suit.PORTAL
	home = global_position
	add_to_group("enemy")
	var center := Vector2(0, -size.y * .5)
	_attach_rectangle(self, center, size)
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 1
	_attach_rectangle(hitbox, center, size + Vector2(12, 18))
	add_child(hitbox)
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D


func _attach_rectangle(node: CollisionObject2D, center: Vector2, extent: Vector2) -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = extent
	collision.shape = shape
	collision.position = center
	node.add_child(collision)


func _physics_process(delta: float) -> void:
	age += delta
	invulnerability = maxf(invulnerability - delta, 0.0)
	pause = maxf(pause - delta, 0.0)
	phase_pause = maxf(phase_pause - delta, 0.0)
	status.tick(delta)
	var active := is_instance_valid(player) and absf(player.global_position.x - global_position.x) < 700.0
	if (boss or mini_boss) and is_instance_valid(player) and (active or warning > 0.0) and not _immobile():
		_update_attack(delta)
	_move(delta, active)
	if is_instance_valid(player) and hitbox.overlaps_body(player):
		var player_on_top := player.global_position.y < global_position.y - size.y + 12.0
		if player_on_top and player.velocity.y > 45.0:
			# Stomping always works, even on "Wajib" enemies and bosses, so a
			# rider without a suit can still fight.
			_hit(1)
			player.bounce()
		elif not player_on_top and not _immobile():
			player.take_damage(global_position)
	queue_redraw()


func _immobile() -> bool:
	return pause > 0.0 or phase_pause > 0.0 or status.frozen > 0.0


func _move(delta: float, active: bool) -> void:
	if absf(global_position.x - home.x) >= roam:
		direction = -signf(global_position.x - home.x)
	var speed := stride_speed
	if kind == "beetle" and active:
		speed *= 1.35
	elif kind == "dart":
		speed *= 1.0 + 0.38 * sin(age * 4.7)
	if status.slow > 0.0:
		speed *= .45
	var patrol_speed := direction * speed if active and not _immobile() and warning <= 0.0 else 0.0
	velocity.x = patrol_speed + status.push
	if airborne:
		var hover := sin(age * (1.2 if boss else 3.0)) * (33.0 if boss else 26.0)
		velocity.y = (home.y + hover - global_position.y) * 5.0 if not _immobile() and warning <= 0.0 else 0.0
	else:
		velocity.y = minf(velocity.y + 1500.0 * delta, 900)
		if kind == "hopper" and active and not _immobile():
			hop_time -= delta
			if hop_time <= 0.0 and is_on_floor():
				velocity.y = -390.0
				hop_time = 1.15
	var moving := not is_zero_approx(velocity.x)
	move_and_slide()
	if is_on_wall() and moving:
		direction *= -1


func _update_attack(delta: float) -> void:
	if warning > 0.0:
		warning -= delta
		if not aim_locked:
			_refresh_aim()
			aim_locked = warning <= Aim.LOCK_WINDOW
		if warning <= 0.0:
			warning = 0.0
			_fire()
		return

	attack_time -= delta
	if attack_time > 0.0:
		return
	attack_move = _next_attack()
	aim_locked = false
	warning = .83 if attack_move == Aim.Move.AIM else 1.05
	_refresh_aim()


func _next_attack() -> int:
	if mini_boss or phase == 0 or attack_number % 3 == 2:
		return Aim.Move.AIM
	if phase >= 2 and attack_number % 3 == 1:
		return Aim.Move.RAIN
	if not airborne and absf(player.global_position.y - global_position.y) < 74.0:
		return Aim.Move.WAVE
	return Aim.Move.FAN


func _refresh_aim() -> void:
	var collider := player.get_node("Collision") as CollisionShape2D
	locked_target = collider.global_position
	var muzzle := global_position - Vector2(0, size.y * .56)
	var burst_count: int = maxi(3, int(royal_profile[4]) | 1)
	shot_paths = Aim.plan(attack_move, global_position, muzzle, locked_target, burst_count, phase)


func _fire() -> void:
	attack_number += 1
	var rhythm: float = royal_profile[6]
	var speed: float = royal_profile[5]
	attack_time = 3.3 if mini_boss else rhythm * (1.0 - phase * .15)
	if mini_boss:
		speed = 330.0
	elif attack_move == Aim.Move.WAVE:
		speed *= .88
	for path in shot_paths:
		var shot := Shot.new()
		shot.speed = Vector2(path.z, path.w) * speed
		shot.originator = self
		shot.sky = airborne or attack_move == Aim.Move.RAIN
		shot.attack_move = attack_move
		if boss:
			shot.add_to_group("boss_hazard")
		get_parent().add_child(shot)
		shot.global_position = Vector2(path.x, path.y)
	shot_paths.clear()


func layer_remaining() -> int:
	return maxi(0, health - (layer_count - phase - 1) * layer_hp)


func attack_hint() -> String:
	if phase_pause > 0.0:
		return "Lapisan pecah · Fase berikutnya"
	if warning > 0.0:
		return "%s · %s" % [Aim.name_of(attack_move), "Terkunci" if aim_locked else "Membidik"]
	return ""


func take_element_hit(element: int, wind := Status.Wind.GUST, travel_direction := 1, bonus := 0) -> void:
	if health <= 0 or invulnerability > 0.0:
		return
	var damage := status.strike(element, wind, travel_direction)
	if damage > 0:
		_hit(damage + bonus)
	queue_redraw()


func take_portal_hit(amount: int) -> bool:
	if health <= 0 or invulnerability > 0.0:
		return false
	if portal_guard:
		status.block_flash = 0.26
		queue_redraw()
		return false
	return _hit(amount)


func _hit(amount: int) -> bool:
	if health <= 0 or invulnerability > 0.0:
		return false
	health = maxi(0, health - amount)
	invulnerability = 0.26
	if boss and health > 0 and health <= maximum - (phase + 1) * layer_hp:
		phase = mini((maximum - health) / layer_hp, layer_count - 1)
		phase_pause = .58
		warning = 0.0
		aim_locked = false
		shot_paths.clear()
		attack_time = .82
		attack_number = 0
	Sfx.play("hit", -8.0)
	if health == 0:
		defeated.emit()
		Game.add_element_stack(2 if boss else 1)
		if boss:
			Game.drop_loot(global_position, "boss")
		elif mini_boss:
			Game.drop_loot(global_position, "mini")
		elif maximum >= 3:
			Game.drop_loot(global_position, "tough")
		elif maximum >= 2:
			Game.drop_loot(global_position, "basic")
		queue_free()
	return true


func _draw() -> void:
	var paint := base_paint
	if status.frost > 0:
		var coat := 0.8 if status.frozen > 0.0 else (float(status.frost) / status.frost_limit) * .64
		paint = paint.lerp(Color("#b3ecff"), coat)
	if status.slow > 0.0:
		draw_arc(Vector2(0, -size.y * .44), size.x * .55, age * 6.0, age * 6.0 + 2.8, 17, Color("#c7e4ad"), 2.6, true)
	if invulnerability > 0.0 or warning > 0.0:
		paint = paint.lerp(Color("#ffdeb4"), 0.42 if invulnerability > 0.0 else 0.32 + 0.18 * sin(age * 38.0))
	var w := size.x * .46
	var h := size.y
	var center := Vector2(0, -h * .52)
	var leg := sin(age * 16.0) * 4.0 if absf(velocity.x) > 0.0 else 0.0
	if boss or mini_boss:
		_draw_royal(paint, w, h, center, leg)
	else:
		_draw_creature(paint, leg)
	if not boss:
		for i in maximum:
			var pip := Vector2((i - (maximum - 1) * .5) * 11.0, -h - 12.0)
			_disc(pip, 3.8, Color("#f9d68d") if i < health else Color("#7a6878"))
	status.paint_marks(self, -h - 24.0)
	if boss and warning > 0.0:
		_draw_warning()


func _draw_warning() -> void:
	var color: Color = Aim.COLORS[attack_move]
	var pulse := 0.5 + 0.5 * sin(age * 16.0)
	color.a = 0.95 if aim_locked else 0.45 + 0.4 * pulse
	var target := to_local(locked_target)
	# A single blinking pointer instead of dashed aim lines.
	var pointer := PackedVector2Array([
		target + Vector2(0, -8),
		target + Vector2(-9, -20),
		target + Vector2(9, -20),
	])
	draw_colored_polygon(pointer, color)
	draw_circle(target, 15.0 + 4.0 * pulse, color, false, 2.2, true)
	if aim_locked:
		draw_circle(target, 4.0, color, true, -1, true)


func _draw_creature(paint: Color, leg: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(direction, 1))
	var shine := paint.lightened(.28)
	var dark := paint.darkened(.28)
	match kind:
		"sprout":
			_feet(13.0, leg, dark)
			draw_line(Vector2(0, -35), Vector2(0, -55), dark, 4.5, true)
			_oval(Vector2(-9, -50), Vector2(11, 5), shine, -.55)
			_oval(Vector2(9, -55), Vector2(12, 5), shine, -.42)
			_shape([Vector2(-22, -36), Vector2(22, -36), Vector2(16, -8), Vector2(-15, -8)], paint)
			_shape([Vector2(-24, -39), Vector2(24, -39), Vector2(23, -31), Vector2(-23, -31)], shine)
			_face(Vector2(5, -24), 7, 3.3)
		"beetle":
			for x in [-23, -5, 16]:
				draw_polyline(PackedVector2Array([Vector2(x, -24), Vector2(x-7, -12), Vector2(x+leg, -4)]), INK, 4.5, true)
			_oval(Vector2(-12, -28), Vector2(29, 22), paint)
			draw_arc(Vector2(-29, -27), 18, -1.13, .94, 14, dark, 2.6, true)
			_oval(Vector2(21, -28), Vector2(16, 14), dark)
			draw_polyline(PackedVector2Array([Vector2(28,-22), Vector2(43,-22), Vector2(49,-30),
				Vector2(44,-37)]), shine, 4.4, true)
			draw_line(Vector2(23,-36), Vector2(34,-48), INK, 2.8, true)
			_face(Vector2(26,-30), 5.5, 3.1)
		"hopper":
			_disc(Vector2(-24,-25), 8, shine)
			_oval(Vector2(-5,-10), Vector2(19,7), dark)
			draw_polyline(PackedVector2Array([Vector2(-5,-32),Vector2(5,-27),Vector2(-14,-19),
				Vector2(5,-14),Vector2(-5,-8)]), INK, 4.5, true)
			_oval(Vector2(-9,-60), Vector2(6,17), paint, -.32)
			_oval(Vector2(7,-65), Vector2(6,18), shine, .12)
			_oval(Vector2(5,-36), Vector2(23,19), paint)
			_oval(Vector2(16,-31), Vector2(12,9), shine)
			_face(Vector2(9,-41), 7.5, 3.4)
		"kite":
			var flap := sin(age * 16.0) * 5.0
			_shape([Vector2(-38,-31), Vector2(-70,-24 + flap), Vector2(-46,-32),
				Vector2(-37,-39)], shine)
			_shape([Vector2(41,-27), Vector2(-5,-53), Vector2(-42,-29), Vector2(-5,-9)], paint)
			_shape([Vector2(-5,-53), Vector2(-5,-9), Vector2(41,-27)], shine)
			draw_line(Vector2(-8,-48), Vector2(-8,-15), dark, 2.3, true)
			_face(Vector2(12,-30), 7.2, 3.4)
		"shield":
			_feet(17.0, leg, dark)
			_shape([Vector2(-18,-48), Vector2(19,-48), Vector2(24,-12), Vector2(-21,-12)], paint)
			_oval(Vector2(-4,-58), Vector2(21,14), shine)
			_shape([Vector2(-20,-61),Vector2(13,-61),Vector2(13,-49),Vector2(-19,-49)], dark)
			draw_line(Vector2(-15,-55), Vector2(8,-55), Color("#ffecaa"), 2.8, true)
			_shape([Vector2(4,-41), Vector2(32,-45), Vector2(35,-20), Vector2(21,-9),
				Vector2(8,-17)], Color("#f0c787"))
			draw_line(Vector2(19,-33), Vector2(23,-19), dark, 3.0, true)
		"dart":
			var flap := sin(age * 24.0) * 6.0
			_shape([Vector2(-36,-25), Vector2(39,-28), Vector2(15,-12), Vector2(-3,-18)], paint)
			_shape([Vector2(-35,-23), Vector2(-15,-38 + flap), Vector2(39,-28), Vector2(2,-24)], shine)
			_shape([Vector2(-15,-38 + flap), Vector2(-23,-46), Vector2(8,-37)], paint)
			draw_circle(Vector2(18,-28), 3.1, INK, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _draw_royal(paint: Color, w: float, h: float, center: Vector2, leg: float) -> void:
	var shine := paint.lightened(.28)
	var dark := paint.darkened(.23)
	var crest: int = royal_profile[7]
	var top := -h + 24.0
	if airborne:
		var flap := sin(age * 19.0) * 13.0
		for side in [-1, 1]:
			_shape([center + Vector2(side * w * .37, 7), center + Vector2(side * w, -22 - flap),
				center + Vector2(side * w * .92, 8), center + Vector2(side * w * .65, 12),
				center + Vector2(side * w * .69, 20), center + Vector2(side * w * .36, 26)], shine)
			draw_line(center + Vector2(side * w * .82, -9 - flap * .45),
				center + Vector2(side * w * .52, 12), dark, 2.6, true)
	else:
		_feet(w * .44, leg, dark, 10.0 if boss else 6.5)
		for side in [-1, 1]:
			var point := Vector2(side * w * .78, -h * .42)
			draw_line(Vector2(side * w * .60, -h * .62), point, INK, 8.0 if boss else 5.0, true)
			_disc(point + Vector2(side * w * .10, 5), w * .21, shine)
	_shape([Vector2(-w * .62, top), Vector2(w * .62, top), Vector2(w * .79, top + 12),
		Vector2(w * .70, -15), Vector2(-w * .69, -15), Vector2(-w * .79, top + 12)], paint)
	var face_at := Vector2(0, lerpf(top, -15, .50))
	_oval(face_at, Vector2(w * .60, maxf(11.0, h * .20)), dark)
	_face(face_at, w * .23, 6.5 if boss else 4.0)
	var peaks := 3 + crest % 4
	var crown: Array[Vector2] = [Vector2(-w * .62, top + 5)]
	for i in peaks * 2 + 1:
		var x := lerpf(-w * .62, w * .62, float(i) / (peaks * 2))
		var y := top - (6.0 if i % 2 == 0 else 20.0 + crest % 3 * 3.0)
		crown.append(Vector2(x, y))
	crown.append(Vector2(w * .62, top + 5))
	_shape(crown, Color("#f0c77c").lerp(shine, minf(.75, crest * .05)))
	var gem := Vector2(0, top - 4)
	_shape([gem + Vector2(0,-6), gem + Vector2(6,0), gem + Vector2(0,6), gem + Vector2(-6,0)], shine)


func _face(at: Vector2, space: float, eye_radius: float) -> void:
	for side in [-1, 1]:
		var eye := at + Vector2(side * space, 0)
		_disc(eye, eye_radius, Color("#fff1c6"))
		draw_circle(eye + Vector2(eye_radius * .28, 0), eye_radius * .48, INK, true, -1, true)
	draw_arc(at + Vector2(0, 5), eye_radius, .24, 2.9, 9, INK, 1.5, true)


func _feet(spread: float, leg: float, paint: Color, radius := 7.0) -> void:
	for side in [-1, 1]:
		var center := Vector2(side * (spread + leg), -radius * .72)
		_oval(center, Vector2(radius * 1.35, radius * .7), paint)


func _oval(center: Vector2, radii: Vector2, paint: Color, tilt := 0.0) -> void:
	var points: Array[Vector2] = []
	for i in 22:
		var point := Vector2.from_angle(i * TAU / 22.0) * radii
		points.append(center + point.rotated(tilt))
	_shape(points, paint)


func _disc(at: Vector2, radius: float, fill: Color) -> void:
	draw_circle(at, radius, fill, true, -1, true)
	draw_circle(at, radius, INK, false, 2.4, true)


func _shape(points: Array[Vector2], fill: Color) -> void:
	var polygon := PackedVector2Array(points)
	draw_colored_polygon(polygon, fill)
	polygon.append(polygon[0])
	draw_polyline(polygon, INK, 2.6, true)
