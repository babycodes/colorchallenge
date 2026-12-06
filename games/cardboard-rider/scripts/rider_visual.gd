extends Node2D
## Procedural cutout poses. The origin stays at the player's feet.

const OUTLINE := Color("#3d2932")
const SKIN := Color("#ffc587")
const HAIR := Color("#533339")
const GREEN := Color("#6d9657")
const PANTS := Color("#554954")
const KRAFT := Color("#e2a56b")
const TAPE := Color("#ffda91")
const SHOE_CENTER := Vector2(2, 7)
const SHOE_RADII := Vector2(10.5, 6.8)
const SHOE_EDGE := 1.35
const TOE_GROUND := -0.35

var facing := 1
var parts := 0
var tint := Color("#8cba67")
var phase := 0.0
var stride := 0.0
var stretch := Vector2.ONE
var lean := 0.0
var motion := ""
var blink := 0.0
var air_speed := 0.0
var spark := 0.0
var planted := false
var visual_sole_y := 0.0
var root_transform := Transform2D.IDENTITY
var body_transform := Transform2D.IDENTITY
var leg_angles := Vector2.ZERO

const NEAR_LEG := Vector2(-8, -29)
const FAR_LEG := Vector2(9, -29)


func pose(delta: float, action: String, speed: Vector2, direction: int, grounded: bool) -> void:
	facing = direction
	planted = grounded and action != "climb"
	if motion != action:
		if action in ["land", "unlock", "cast", "hurt"]:
			phase = 0.0
		motion = action
	var running := action == "run"
	var climbing := action == "climb"
	phase += delta * (lerpf(0.0, 3.4, clampf(absf(speed.y) / 130.0, 0.0, 1.0)) if climbing else (2.8 + absf(speed.x) / 330.0 if running else 1.0))
	blink = fmod(blink + delta, 3.5)
	var effort := absf(speed.y) / 130.0 if climbing else (absf(speed.x) / 270.0 if running else 0.0)
	stride = lerpf(stride, clampf(effort, 0.0, 1.0), 1.0 - exp(-delta * 20.0))
	air_speed = lerpf(air_speed, speed.y, 1.0 - exp(-delta * 16.0))
	var landing := (1.0 - clampf(phase / 0.16, 0.0, 1.0)) if action == "land" else 0.0
	var rising := clampf(-air_speed / 620.0, 0.0, 1.0) if action == "jump" else 0.0
	stretch = Vector2(1.0 + 0.17 * landing - 0.07 * rising, 1.0 - 0.20 * landing + 0.10 * rising)
	if action == "crouch":
		stretch = Vector2(1.10, .64)
	lean = lerpf(lean, 0.16 * stride if running else (-0.13 if action == "hurt" else 0.0), 1.0 - exp(-delta * 20.0))
	spark = 1.0 - clampf(phase / 0.55, 0.0, 1.0) if action == "unlock" else 0.0
	_update_body()
	queue_redraw()


func _update_body() -> void:
	var cycle := phase * TAU
	var moving := motion in ["run", "climb"]
	var bob := (-absf(cos(cycle)) * 4.0 - 2.0) * stride if moving else sin(cycle * 0.55) * 1.3
	root_transform = Transform2D(0.0, Vector2(facing * stretch.x, stretch.y), 0.0, Vector2.ZERO)
	body_transform = root_transform * Transform2D(lean, Vector2(0, bob))
	leg_angles = Vector2(0.45, -0.70 if air_speed < 0 else -0.22) if motion == "jump" else Vector2(1, -1) * sin(cycle) * .78 * stride
	if motion == "crouch":
		leg_angles = Vector2(.43, -.72)
	if planted:
		body_transform.origin.y += TOE_GROUND - _lowest_sole()
	visual_sole_y = _lowest_sole()


func _lowest_sole() -> float:
	var far_foot := _limb_tip(body_transform, FAR_LEG, leg_angles.x, _knee(leg_angles.x), 12.0)
	var near_foot := _limb_tip(body_transform, NEAR_LEG, leg_angles.y, _knee(leg_angles.y), 12.0)
	return maxf(_sole_bottom(far_foot), _sole_bottom(near_foot))


func _draw() -> void:
	var cycle := phase * TAU
	var cast := motion == "cast"
	var hurt := motion == "hurt"
	var body := body_transform
	var hood := Vector2(0, -55)
	var arm_angles := -leg_angles * 0.70
	if motion == "jump":
		arm_angles = Vector2(-0.9, 1.0)
	elif cast:
		arm_angles = Vector2(0.32, -1.56)
	elif motion == "crouch":
		arm_angles = Vector2(.55, -.67)
	elif hurt:
		arm_angles = Vector2(-1.0, 0.8)
	elif motion == "unlock":
		arm_angles = Vector2(-1.65, 1.65) * spark
	# Far limbs sit behind the hoodie. Each limb has two pivots.
	_limb(body, Vector2(9, -52), arm_angles.x, -0.27, false, 2, GREEN.darkened(0.2))
	_limb(body, FAR_LEG, leg_angles.x, _knee(leg_angles.x), true, 8, PANTS.darkened(0.15))
	_limb(body, NEAR_LEG, leg_angles.y, _knee(leg_angles.y), true, 4, PANTS)
	draw_set_transform_matrix(body)
	_oval(hood + Vector2(-18, 4), Vector2(11, 10), GREEN.darkened(0.17))
	_poly([Vector2(-16, -58), Vector2(13, -57), Vector2(20, -43), Vector2(16, -29), Vector2(-12, -29), Vector2(-19, -41)], GREEN)
	draw_arc(Vector2(4, -48), 11, 0.16, 2.9, 18, GREEN.lightened(0.32), 2, true)
	draw_line(Vector2(7, -45), Vector2(5, -39), TAPE, 2, true)
	draw_line(Vector2(13, -44), Vector2(12, -39), TAPE, 2, true)
	_limb(body, Vector2(-11, -50), arm_angles.y, -0.30 if not cast else 0.08, false, 1, GREEN)
	_head(body, sin(cycle) * 0.06 * stride - (0.06 if cast else 0.0), hurt)
	draw_set_transform_matrix(root_transform)
	if spark > 0.0:
		for i in 6:
			var angle := i * TAU / 6.0 + phase * 2.2
			var point := Vector2(0, -61) + Vector2.from_angle(angle) * (68.0 - spark * 18.0)
			draw_circle(point, 5 * spark, tint, true, -1, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _knee(angle: float) -> float:
	return maxf(0.0, -angle) * .85


func _limb_tip(base: Transform2D, point: Vector2, angle: float, bend: float, length: float) -> Transform2D:
	return base * Transform2D(angle, point) * Transform2D(bend, Vector2(0, length))


func _sole_bottom(foot: Transform2D) -> float:
	var radius := Vector2(foot.x.y * SHOE_RADII.x, foot.y.y * SHOE_RADII.y).length()
	return (foot * SHOE_CENTER).y + radius + SHOE_EDGE


func _limb(base: Transform2D, point: Vector2, angle: float, bend: float, boot: bool, bit: int, cloth: Color) -> void:
	var length := 12.0 if boot else 10.0
	var upper := base * Transform2D(angle, point)
	draw_set_transform_matrix(upper)
	_oval(Vector2(0, length * 0.48), Vector2(7.1, length * 0.69), cloth)
	var lower := _limb_tip(base, point, angle, bend, length)
	draw_set_transform_matrix(lower)
	if boot:
		_oval(SHOE_CENTER, SHOE_RADII, OUTLINE.lightened(0.14))
		draw_line(Vector2(-4, 9), Vector2(8, 9), Color("#fff0cb"), 2, true)
	else:
		_oval(Vector2(0, 8), Vector2(6.5, 6.5), SKIN)
	if parts & bit:
		var width := 9.0 if boot else 7.0
		_poly([Vector2(-width, -3), Vector2(width - 1, -2), Vector2(width + 3, 9), Vector2(-width + 1, 11)], KRAFT)
		draw_line(Vector2(-width + 2, 6), Vector2(width, 5), tint, 3.3, true)
		draw_line(Vector2(-width + 3, 1), Vector2(-1, 1), TAPE, 2.2, true)


func _head(base: Transform2D, tilt: float, hurt: bool) -> void:
	var head := base * Transform2D(tilt, Vector2(2, -76))
	draw_set_transform_matrix(head)
	_oval(Vector2(-5, -3), Vector2(25, 24), HAIR)
	_oval(Vector2(6, 1), Vector2(24, 21), SKIN)
	_oval(Vector2(-15, 6), Vector2(7, 8), SKIN)
	_poly([Vector2(-27, -5), Vector2(-29, -20), Vector2(-16, -28), Vector2(2, -29), Vector2(19, -22), Vector2(25, -12), Vector2(17, -14), Vector2(9, -7), Vector2(9, -16), Vector2(-1, -9), Vector2(-5, -16), Vector2(-13, -5), Vector2(-22, 3)], HAIR)
	draw_arc(Vector2(-7, -21), 13, 3.8, 5.3, 14, Color("#ae694e"), 2.8, true)
	for point in [Vector2(5, 0), Vector2(22, -1)]:
		if blink > 3.38 or hurt:
			draw_arc(point + Vector2(0, 3), 4, 3.2, 6.1, 10, OUTLINE, 2.1, true)
		else:
			_oval(point, Vector2(6, 8), Color("#fff6e1"))
			_oval(point + Vector2(2, 1), Vector2(3.4, 5.3), HAIR, false)
			draw_circle(point + Vector2(3, -2), 1.55, Color.WHITE, true, -1, true)
	_oval(Vector2(0, 10), Vector2(4.6, 2.0), Color("#ed8576"), false)
	_oval(Vector2(25, 8), Vector2(3.5, 1.8), Color("#ed8576"), false)
	draw_arc(Vector2(15, 9), 5, 0.25, 2.8, 14, OUTLINE, 2, true)
	if parts & 16:
		_poly([Vector2(-30, -19), Vector2(-23, -31), Vector2(-10, -36), Vector2(13, -35), Vector2(26, -25), Vector2(30, -13), Vector2(7, -10), Vector2(-10, -12), Vector2(-19, -5), Vector2(-29, -5)], KRAFT)
		_oval(Vector2(10, -22), Vector2(11, 7.5), tint.darkened(0.22))
		draw_line(Vector2(4, -23), Vector2(12, -25), tint.lightened(0.35), 2.8, true)
		for x in [-17, -3]:
			draw_line(Vector2(x, -34), Vector2(x - 4, -43), OUTLINE, 4.0, true)
			draw_circle(Vector2(x - 4, -43), 3.0, tint, true, -1, true)
		draw_line(Vector2(-23, -22), Vector2(-17, -26), TAPE, 3.8, true)


func _oval(point: Vector2, radius: Vector2, color: Color, outline := true) -> void:
	var points := PackedVector2Array()
	for i in 26:
		points.append(point + Vector2.from_angle(i * TAU / 26.0) * radius)
	draw_colored_polygon(points, color)
	if outline:
		points.append(points[0])
		draw_polyline(points, OUTLINE, 2.7, true)


func _poly(vertices: Array[Vector2], color: Color) -> void:
	var points := PackedVector2Array(vertices)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, OUTLINE, 3.0, true)
