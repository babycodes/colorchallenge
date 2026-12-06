extends Node2D
## Distant silhouettes are seeded per level. A separate strip animates cloud and paper drift.

const Layout := preload("res://scripts/campaign_layout.gd")
const Drift := preload("res://scripts/scenery_drift.gd")

var biome := 0
var width := 0.0
var camera_top := 0.0
var level_seed := 1
var silhouettes: Array[Vector4] = []
var sun := Vector2.ZERO
var sun_radius := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 16301 + level_seed * 97681
	sun = Vector2(rng.randf_range(335, 885), rng.randf_range(145, 240))
	sun_radius = rng.randf_range(34, 72)
	var x := -600.0
	while x < width + 440.0:
		silhouettes.append(Vector4(x, rng.randf_range(-91, 57),
			rng.randf_range(.67, 1.34), rng.randi_range(0, 3)))
		x += rng.randf_range(170, 290)
	var drift := Drift.new()
	drift.phase_seed = rng.randi()
	drift.world_width = width
	drift.position.y = camera_top * .62
	drift.tint = Color(Layout.AREAS[biome][1]).lightened(.50)
	add_child(drift)


func _draw() -> void:
	var area: Array = Layout.AREAS[biome]
	var sky := Color(area[1])
	var ridge := Color(area[2])
	var horizon_shift := camera_top * .62
	draw_set_transform(Vector2(0, horizon_shift))
	draw_circle(sun, sun_radius, sky.lightened(.32), true, -1, true)
	for shape in silhouettes:
		draw_set_transform(Vector2(shape.x, horizon_shift), 0.0, Vector2(shape.z, 1.0))
		var rise := shape.y
		var variant := int(shape.w)
		var far := ridge.lerp(sky, .12 + variant * .12)
		draw_colored_polygon(PackedVector2Array([Vector2(-42, 730), Vector2(19, 461 + rise),
			Vector2(70 + variant * 24, 365 + rise), Vector2(170, 386 + rise),
			Vector2(246, 464 + rise), Vector2(385, 730)]), far)
	for shape in silhouettes:
		var rise := shape.y
		var variant := int(shape.w)
		draw_set_transform(Vector2(shape.x + 22.0, horizon_shift), 0.0, Vector2(shape.z, shape.z))
		match int(area[5]):
			0: _houses(rise, variant, ridge)
			1: _trees(rise, variant, ridge)
			2: _ruins(rise, variant, ridge)
			3: _island(rise, variant, ridge, sky)
			4: _cliff(rise, variant, ridge)
	draw_set_transform(Vector2.ZERO)


func _houses(rise: float, variant: int, ridge: Color) -> void:
	if variant == 3:
		draw_rect(Rect2(66, 572 + rise, 144, 6), ridge.darkened(.20))
		return
	var house := Rect2(94, 475 + rise - variant * 32, 100 + variant * 12, 154 + variant * 48)
	draw_rect(house, ridge.darkened(.22))
	draw_colored_polygon(PackedVector2Array([house.position - Vector2(15, 0),
		house.position + Vector2(house.size.x * .49, -43 - variant * 17),
		house.position + Vector2(house.size.x + 17, 0)]), ridge.darkened(.34))
	for i in variant + 1:
		draw_rect(Rect2(house.position + Vector2(20 + i * 33, 27), Vector2(15,30)), Color("#e2b674"))


func _trees(rise: float, variant: int, ridge: Color) -> void:
	var foot := Vector2(128, 650)
	var crown := foot - Vector2(0, 170 + rise * .45 + variant * 15)
	draw_line(foot, crown, ridge.darkened(.29), 17 + variant * 3, true)
	if variant % 2 == 0:
		for offset in [Vector2(-33, 13), Vector2(33, 5), Vector2(0, -37)]:
			draw_circle(crown + offset, 36 + variant * 7, ridge.lightened(.12), true, -1, true)
	else:
		for layer in 3:
			var branch := crown + Vector2(0, layer * 26)
			var spread := 29.0 + layer * 13.0
			draw_colored_polygon(PackedVector2Array([branch + Vector2(0,-51),
				branch + Vector2(spread, 30), branch + Vector2(-spread,30)]), ridge.lightened(.10 + layer * .025))


func _ruins(rise: float, variant: int, ridge: Color) -> void:
	for i in 2 + variant:
		var top := 475.0 + rise - i * 15.0 + (i % 2) * 28
		draw_rect(Rect2(52 + i * 44, top, 25 + variant * 5, 684 - top), ridge.lightened(.13))
		draw_rect(Rect2(48 + i * 44, top - 6, 33 + variant * 5, 10), ridge.darkened(.15))
	if variant % 2 == 0:
		draw_arc(Vector2(99, 502 + rise), 43, PI, TAU, 16, ridge.darkened(.1), 11.0, true)


func _island(rise: float, variant: int, ridge: Color, sky: Color) -> void:
	var cloud := Vector2(116, 344 + rise + variant * 20)
	for offset in [Vector2(-39, 9), Vector2(32, 8), Vector2(0, -9)]:
		draw_circle(cloud + offset, 22 + variant * 6, sky.lightened(.36), true, -1, true)
	draw_colored_polygon(PackedVector2Array([cloud + Vector2(-79, 28), cloud + Vector2(72, 28),
		cloud + Vector2(45, 61 + variant * 9), cloud + Vector2(-12, 91 - variant * 8)]), ridge.lightened(.13))


func _cliff(rise: float, variant: int, ridge: Color) -> void:
	var cliff := Vector2(28, 353 + rise)
	draw_colored_polygon(PackedVector2Array([cliff + Vector2(0, 379), cliff + Vector2(21, 105),
		cliff + Vector2(52, 18 + variant * 18), cliff + Vector2(129 + variant * 18, 53),
		cliff + Vector2(230, 379)]), ridge.darkened(.15))
	for i in 2 + variant:
		var shelf := cliff + Vector2(41 + i * 14, 114 + i * 49)
		draw_line(shelf, shelf + Vector2(109 - i * 11, -18), ridge.lightened(.19), 4.0, true)
