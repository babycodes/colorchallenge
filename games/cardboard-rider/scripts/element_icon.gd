extends Control
## Small element emblem: flame, snowflake, or wind swirl.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Skills := preload("res://scripts/skill_catalog.gd")

var element := 0
var kit := -1
var enabled := true


func _ready() -> void:
	custom_minimum_size = Vector2(30, 30)
	tooltip_text = "J: pakai jurus · U: ganti elemen"
	queue_redraw()


func _draw() -> void:
	if kit < 0:
		draw_emblem(self, element, size * 0.5, 1.0, enabled)
	else:
		draw_kit(self, kit, size * 0.5, 1.0, enabled)


static func draw_kit(canvas: CanvasItem, id: int, origin: Vector2, scale_factor: float, active := true) -> void:
	draw_emblem(canvas, Skills.family(id), origin, scale_factor, active, Skills.color(id))
	var tier := Skills.tier(id)
	if tier > 0 and active:
		var badge := origin + Vector2(9, 10) * scale_factor
		var font_size := ceili(9.5 * scale_factor)
		canvas.draw_circle(badge, 5.7 * scale_factor, Color("#28201a"), true, -1, true)
		canvas.draw_string(ThemeDB.fallback_font, badge + Vector2(-2.6, 3.3) * scale_factor, str(tier),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color("#fff6e0"))


static func draw_emblem(canvas: CanvasItem, element_id: int, origin: Vector2, scale_factor: float, active := true, tint := Color.TRANSPARENT) -> void:
	canvas.draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
	var center := Vector2.ZERO
	var color: Color = Suit.COLORS[element_id] if tint == Color.TRANSPARENT else tint
	if not active:
		color.a = 0.3
	canvas.draw_circle(center, 13.0, Color(0.16, 0.12, 0.10, 0.9))
	canvas.draw_circle(center, 13.0, color, false, 2.0, true)
	if not active:
		canvas.draw_line(center + Vector2(-8, 8), center + Vector2(8, -8), Color(1, 1, 1, 0.35), 1.5, true)

	match element_id:
		0:  # Api
			var flame := PackedVector2Array([
				center + Vector2(0, -9),
				center + Vector2(6, -1),
				center + Vector2(3, 7),
				center + Vector2(-3, 7),
				center + Vector2(-6, -1),
			])
			canvas.draw_colored_polygon(flame, color)
			canvas.draw_circle(center + Vector2(0, 4), 3.0, Color(1.0, 0.92, 0.6, 0.85 if active else 0.3))
		1:  # Es
			for i in 6:
				var angle := TAU * i / 6.0
				var tip := center + Vector2(cos(angle), sin(angle)) * 8.5
				canvas.draw_line(center, tip, color, 2.0, true)
				var branch := center + Vector2(cos(angle), sin(angle)) * 5.5
				var side := angle + PI * 0.5
				canvas.draw_line(branch, branch + Vector2(cos(side), sin(side)) * 2.5, color, 1.4, true)
				canvas.draw_line(branch, branch - Vector2(cos(side), sin(side)) * 2.5, color, 1.4, true)
			canvas.draw_circle(center, 2.2, color)
		2:  # Angin
			canvas.draw_arc(center + Vector2(0, 3), 7.0, 0.15, 3.35, 14, color, 2.2, true)
			canvas.draw_arc(center + Vector2(3.5, -3.5), 4.5, 2.5, 6.1, 12, color, 1.8, true)
		3:  # Portal
			for i in 3:
				canvas.draw_arc(center, 3.0 + i * 3.2, 0.4 + i * 0.9, 4.4 + i * 0.9, 16, color, 1.7, true)
			canvas.draw_circle(center, 1.8, color)
		4:  # Naga
			var head := PackedVector2Array([
				center + Vector2(-8, -4), center + Vector2(9, 0), center + Vector2(-8, 6),
			])
			canvas.draw_colored_polygon(head, color)
			canvas.draw_line(center + Vector2(-3, -5), center + Vector2(2, -11), color, 1.8, true)
			canvas.draw_circle(center + Vector2(2, -1), 1.6, Color(1.0, 0.95, 0.75, 0.95 if active else 0.35))
		5:  # Cahaya
			canvas.draw_circle(center, 4.2, color)
			for i in 8:
				var angle := TAU * i / 8.0
				canvas.draw_line(center + Vector2(cos(angle), sin(angle)) * 6.0,
					center + Vector2(cos(angle), sin(angle)) * 10.5, color, 1.7, true)
		6:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-9, 5), Vector2(-7, -3),
				Vector2(0, -9), Vector2(8, -3), Vector2(9, 5), Vector2(1, 9)]), color)
			canvas.draw_line(Vector2(-5, -2), Vector2(3, 4), Color("#66473c"), 1.5, true)
		7:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -11), Vector2(-8, 2),
				Vector2(-1, 1), Vector2(-3, 11), Vector2(8, -3), Vector2(1, -2)]), color)
		8:
			for y in [-4, 0, 4]:
				canvas.draw_polyline(PackedVector2Array([Vector2(-9, y + 1), Vector2(-4, y - 2),
					Vector2(1, y + 1), Vector2(5, y), Vector2(9, y - 2)]), color, 1.8, true)
		9:
			canvas.draw_set_transform(origin, -.6, Vector2(scale_factor, scale_factor * .52))
			canvas.draw_circle(Vector2.ZERO, 9, color, true, -1, true)
			canvas.draw_line(Vector2(-9, 0), Vector2(7, 0), Color("#2b5a51"), 1.5, true)
		10:
			for radius in [3, 6, 9]:
				canvas.draw_arc(Vector2(0, 1), radius, -2.7, -.43, 17, color, 1.5, true)
			canvas.draw_circle(Vector2(0, 4), 2, color)
	canvas.draw_set_transform(Vector2.ZERO)
