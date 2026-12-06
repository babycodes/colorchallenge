extends RefCounted

const Suit := preload("res://scripts/cardboard_suit.gd")
enum Wind { GUST, VORTEX, BLADE }

var weak_to := -1
var blocked := 0
var locked := false
var frost_limit := 1
var frost := 0
var frozen := 0.0
var slow := 0.0
var push := 0.0
var block_flash := 0.0
var boss := false


func configure(is_boss: bool, outpost: bool = false) -> void:
	boss = is_boss
	frost_limit = (4 if outpost else 5) if boss else randi_range(1, 3)


func strike(element: int, wind: int, direction: int) -> int:
	if blocked & (1 << element):
		block_flash = .26
		return 0
	if element == Suit.ICE and frozen <= 0.0:
		frost += 1
		if frost >= frost_limit:
			frozen = 1.25 if boss else 2.2
	elif element == Suit.WIND:
		match wind:
			Wind.GUST: push = direction * (100.0 if boss else 275.0)
			Wind.VORTEX: slow = 0.6 if boss else 1.3
	return 2 if element == weak_to else 1


func tick(delta: float) -> void:
	if frozen > 0.0:
		frozen = maxf(0.0, frozen - delta)
		if frozen <= 0.0:
			frost = 0
	slow = maxf(0.0, slow - delta)
	push = move_toward(push, 0.0, 760.0 * delta)
	block_flash = maxf(0.0, block_flash - delta)


func paint_marks(canvas: CanvasItem, top: float) -> void:
	if frost > 0:
		var scale := 0.85 if boss else 0.6
		for i in frost:
			var p := Vector2((i - (frost_limit - 1) / 2.0) * 11.0, top + 31.0 - (i % 2) * 6.0)
			var diamond := PackedVector2Array([p + Vector2(0,-9)*scale, p + Vector2(5,0)*scale,
				p + Vector2(0,7)*scale, p + Vector2(-5,0)*scale])
			canvas.draw_colored_polygon(diamond, Color("#e3f9ff") if frozen > 0.0 else Color("#96dbf5"))
		if boss:
			var width := float(frost_limit) * 11.0
			canvas.draw_rect(Rect2(-width / 2.0 - 2.0, top - 1.0, width + 4.0, 7.0), Color("#3f4968"))
			canvas.draw_rect(Rect2(-width / 2.0, top + 1.0, frost * 11.0, 3.0), Color("#a3ecfe"))

	if weak_to < 0 and blocked == 0:
		return
	var font := ThemeDB.fallback_font
	var y := top - 24.0
	if weak_to >= 0:
		var text := "%s %s" % ["Wajib" if locked else "Lemah", Suit.ELEMENT_NAMES[weak_to]]
		_badge(canvas, font, y, text, Suit.COLORS[weak_to])
		y -= 17.0
	if blocked != 0:
		var names := PackedStringArray()
		for i in Suit.ELEMENT_NAMES.size():
			if blocked & (1 << i):
				names.append(Suit.ELEMENT_NAMES[i])
		_badge(canvas, font, y, "Tahan " + "/".join(names), Color("#fff0cd") if block_flash > 0.0 else Color("#d2c8c4"))


func _badge(canvas: CanvasItem, font: Font, y: float, text: String, tint: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
	canvas.draw_rect(Rect2(-width / 2.0, y - 13.0, width, 16.0), Color("#3f2b38"))
	canvas.draw_string(font, Vector2(-width / 2.0 + 6.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tint)
