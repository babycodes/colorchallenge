extends Node2D

const Catalog := preload("res://scripts/skill_catalog.gd")
const Status := preload("res://scripts/element_status.gd")
const Pattern := Catalog.Pattern

var kit := 0
var ultimate := false
var facing := 1
var pattern := Pattern.BOLT
var color := Color.WHITE
var extent := 1.0
var age := 0.0
var wave := 0
var waves := 1
var element := 0


func _ready() -> void:
	pattern = Catalog.pattern(kit, ultimate)
	color = Catalog.color(kit)
	element = Catalog.element(kit)
	extent = (1.0 + Catalog.tier(kit) * 0.025) * (1.35 if ultimate else 1.0)
	waves = 3 if pattern == Pattern.FIELD else (2 if pattern == Pattern.DUET else 1)
	z_index = 4


func _physics_process(delta: float) -> void:
	age += delta
	var next_strike := 0.14 + 0.34 * wave
	if wave < waves and age >= next_strike:
		_strike()
		wave += 1
	if wave == waves and age >= 0.46 + 0.34 * (waves - 1):
		queue_free()
	else:
		queue_redraw()


func _strike() -> void:
	var bounds := _bounds(wave)
	var force := Status.Wind.VORTEX if pattern in [Pattern.FIELD, Pattern.RING] else Status.Wind.GUST
	var bonus := 1 if ultimate and waves > 1 else (3 if ultimate else 0)
	for enemy: Node2D in get_tree().get_nodes_in_group("enemy"):
		var target := to_local(enemy.global_position - Vector2(0, 49))
		target.x *= facing
		if not bounds.grow(18.0).has_point(target):
			continue
		if pattern == Pattern.FAN and absf(target.y) > 18.0 + target.x * .52:
			continue
		if _radial() and ((target - bounds.get_center()) / (bounds.size * 0.5 + Vector2(18, 18))).length_squared() > 1.0:
			continue
		enemy.take_element_hit(element, force, facing, bonus)


func _radial() -> bool:
	return pattern in [Pattern.RING, Pattern.GUARD, Pattern.STRIKE, Pattern.HALO, Pattern.FIELD]


func _bounds(index: int) -> Rect2:
	var area: Rect2
	match pattern:
		Pattern.FAN: area = Rect2(0, -130, 258, 260)
		Pattern.RING: area = Rect2(-150, -130, 300, 260)
		Pattern.PILLAR: area = Rect2(225, -240, 108, 300)
		Pattern.WAVE: area = Rect2(0, -46, 420, 105)
		Pattern.GUARD: area = Rect2(-105, -90, 210, 180)
		Pattern.STRIKE: area = Rect2(155, -108, 198, 216)
		Pattern.HALO: area = Rect2(-125, -115, 250, 230)
		Pattern.FIELD: area = Rect2(105, -135, 245, 270)
		Pattern.DUET: area = Rect2(25 + 145 * index, -80, 195, 160)
		_: area = Rect2(15, -48, 362, 96)
	return Rect2(area.position * extent, area.size * extent)


func _draw() -> void:
	var index := clampi(floori(age / .34), 0, waves - 1)
	var frame := age - index * .34
	var glow := clampf(1.0 - absf(frame - .14) / .33, 0.0, 1.0)
	var area := _bounds(index)
	var edge := Color(color.lightened(.32), glow * .9)
	var fill := Color(color, glow * (.29 if ultimate else .16))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	if _radial():
		draw_set_transform(area.get_center() * Vector2(facing, 1), 0.0, Vector2(1, area.size.y / area.size.x))
		draw_circle(Vector2.ZERO, area.size.x * .5, fill, true, -1, true)
		draw_arc(Vector2.ZERO, area.size.x * .5, frame * 2.0, TAU + frame * 2.0, 44, edge, 2.8, true)
		draw_arc(Vector2.ZERO, area.size.x * (.12 + frame * .55), -frame * 3.0, TAU - frame * 3.0, 36, edge, 2.0, true)
	elif pattern == Pattern.FAN:
		var points := PackedVector2Array([Vector2.ZERO, Vector2(area.end.x, area.position.y),
			Vector2(area.end.x, area.end.y)])
		draw_colored_polygon(points, fill)
		points.append(Vector2.ZERO)
		draw_polyline(points, edge, 2.5, true)
	else:
		draw_rect(area, fill)
		draw_rect(area, edge, false, 2.5, true)
		if pattern == Pattern.PILLAR:
			draw_line(Vector2(area.get_center().x, area.position.y), Vector2(area.get_center().x, area.end.y), edge, 9 * glow, true)
		else:
			draw_line(Vector2(area.position.x, area.get_center().y), Vector2(area.end.x, area.get_center().y), edge, 9 * glow, true)
