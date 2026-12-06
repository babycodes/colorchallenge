extends Control

const PartIcon := preload("res://scripts/part_icon.gd")
const HEART: Texture2D = preload("res://assets/level/ui/heart.png")

var is_inventory := false
var parts_mask := 0
var half_hearts := 6
var armor := 0
var show_armor := false


func _draw() -> void:
	if is_inventory:
		for slot in 5:
			var offset := Vector2(slot * 29.0, 0)
			var owned := bool(parts_mask & (1 << slot))
			draw_rect(Rect2(offset + Vector2(0, 1), Vector2(25, 25)), Color("#725043") if owned else Color("#4e3e3e"))
			PartIcon.paint(self, slot, offset + Vector2(12.5, 13.5), Color("#f4c581") if owned else Color("#887577"))
		return

	for i in Game.max_hearts:
		var full := Rect2(i * 35, 0, 32, 28)
		var amount := clampi(half_hearts - 2 * i, 0, 2)
		draw_texture_rect(HEART, full, false, Color("#584651") if amount < 2 else Color.WHITE)
		if amount == 1:
			var left := Rect2(full.position, Vector2(full.size.x * .5, full.size.y))
			var source := Rect2(Vector2.ZERO, Vector2(HEART.get_width() * .5, HEART.get_height()))
			draw_texture_rect_region(HEART, left, source)
	if show_armor:
		for i in Game.MAX_ARMOR:
			var point := Vector2(8 + i * 22, 40)
			var tile := PackedVector2Array([point + Vector2(-7, -8), point + Vector2(7, -8),
				point + Vector2(7, 2), point + Vector2(0, 8), point + Vector2(-7, 2)])
			draw_colored_polygon(tile, Color("#e6ae70") if i < armor else Color("#6b564f"))
			tile.append(tile[0])
			draw_polyline(tile, Color("#af845d"), 1.2, true)
