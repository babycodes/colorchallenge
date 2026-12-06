extends CanvasLayer
## HUD: shards, armor stage, hearts, prompts, messages, and the level-complete panel.

const MobileControls := preload("res://scripts/mobile_controls.gd")
const HEART_TEXTURE: Texture2D = preload("res://assets/level/ui/heart.png")

var shards_label: Label
var stage_label: Label
var hearts_row: HBoxContainer
var heart_icons: Array[TextureRect] = []
var hint_label: Label
var message_label: Label
var prompt_label: Label
var complete_panel: Control
var message_tween: Tween


func _ready() -> void:
	add_to_group("hud")
	_build()
	Game.shards_changed.connect(_on_shards_changed)
	Game.stage_changed.connect(_on_stage_changed)
	Game.hearts_changed.connect(_on_hearts_changed)
	Game.message_requested.connect(flash_message)
	refresh()
	if OS.has_feature("android"):
		add_child(MobileControls.new())


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(24, 20)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.10, 0.07, 0.78)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	shards_label = _label("Serpihan: 0", 22)
	stage_label = _label("Tahap 0 — Anak biasa", 22)
	column.add_child(shards_label)
	column.add_child(stage_label)

	hearts_row = HBoxContainer.new()
	hearts_row.add_theme_constant_override("separation", 4)
	column.add_child(hearts_row)
	for i in Game.max_hearts:
		var icon := TextureRect.new()
		icon.texture = HEART_TEXTURE
		icon.custom_minimum_size = Vector2(34, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hearts_row.add_child(icon)
		heart_icons.append(icon)

	hint_label = _label("A/D jalan · Space lompat · W/S tangga · E rakit · J serang · K skill · L ultimate · R respawn", 17)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -42
	hint_label.offset_bottom = -12
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.modulate = Color(1, 1, 1, 0.85)
	root.add_child(hint_label)
	hint_label.visible = not OS.has_feature("android")

	prompt_label = _label("", 22)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_label.offset_top = -106
	prompt_label.offset_bottom = -66
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.modulate = Color(1.0, 0.92, 0.6, 1.0)
	root.add_child(prompt_label)

	message_label = _label("", 28)
	message_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message_label.offset_top = 120
	message_label.offset_bottom = 170
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.modulate = Color(1, 1, 1, 0)
	root.add_child(message_label)

	complete_panel = ColorRect.new()
	complete_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	complete_panel.color = Color(0.05, 0.03, 0.02, 0.62)
	complete_panel.visible = false
	root.add_child(complete_panel)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	complete_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column2 := VBoxContainer.new()
	column2.add_theme_constant_override("separation", 20)
	center.add_child(column2)

	var title := _label("LEVEL SELESAI!", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column2.add_child(title)

	var done := Game.level >= Game.Routes.MAX_LEVEL
	var sub := _label("1.000 level selesai!" if done else "Rute %d selesai" % Game.level, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column2.add_child(sub)
	if not done:
		_complete_action(column2, "Lanjut level %d  ›" % (Game.level + 1), Game.next_level)
	_complete_action(column2, "Keluar ke Super Game", func() -> void: get_tree().quit())


func _complete_action(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(320, 62)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(callback)
	parent.add_child(button)


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func refresh() -> void:
	_on_shards_changed(Game.shards)
	_on_stage_changed(Game.armor_stage)
	_on_hearts_changed(Game.hearts)


func _on_shards_changed(total: int) -> void:
	shards_label.text = "Level %d / 1000   ·   Serpihan: %d" % [Game.level, total]


func _on_stage_changed(stage: int) -> void:
	stage_label.text = "Tahap %d — %s" % [stage, Game.stage_name()]


func _on_hearts_changed(hearts: int) -> void:
	for i in heart_icons.size():
		heart_icons[i].modulate = Color(1, 1, 1, 1) if i < hearts else Color(0.2, 0.2, 0.2, 0.75)


func show_prompt(text: String) -> void:
	prompt_label.text = text


func flash_message(text: String) -> void:
	if text.is_empty():
		return
	message_label.text = text
	message_label.modulate.a = 1.0
	if message_tween and message_tween.is_valid():
		message_tween.kill()
	message_tween = create_tween()
	message_tween.tween_interval(1.4)
	message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func show_complete() -> void:
	complete_panel.visible = true
	prompt_label.text = ""
	message_label.modulate.a = 0.0
