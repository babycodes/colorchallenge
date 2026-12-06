extends CanvasLayer
const Suit := preload("res://scripts/cardboard_suit.gd")

const RiderIcons := preload("res://scripts/rider_hud_icons.gd")
const ElementIcon := preload("res://scripts/element_icon.gd")
const SkillLibrary := preload("res://scripts/skill_library.gd")
const Skills := preload("res://scripts/skill_catalog.gd")

var element_icon: Control
var buff_label: Label
var stack_label: Label
var naga_stack_label: Label
var collection_icons: Control
var vitals_icons: Control
var hint_label: Label
var message_label: Label
var prompt_label: Label
var confirm_label: Label
var complete_panel: Control
var complete_title: Label
var complete_subtitle: Label
var continue_button: Button
var replay_button: Button
var skill_library: ColorRect
var level_label: Label
var touch_interact := false
var mobile_controls: Control
var boss_label: Label
var boss_bars: Array[ProgressBar] = []
var boss_hint: Label
var message_tween: Tween


func _ready() -> void:
	add_to_group("hud")
	_build()
	Game.suit_changed.connect(_on_suit_changed)
	Game.vitals_changed.connect(_on_vitals_changed)
	Game.buffs_changed.connect(_on_buffs_changed)
	Game.message_requested.connect(flash_message)
	Game.skill_earned.connect(_show_skill_reward)
	Game.confirm_requested.connect(show_confirm)
	Game.confirm_cleared.connect(clear_confirm)
	refresh()
	if _uses_touch():
		mobile_controls = preload("res://scripts/touch_controls.gd").new()
		add_child(mobile_controls)
	skill_library = SkillLibrary.new()
	add_child(skill_library)


func _uses_touch() -> bool:
	return OS.has_feature("android") or OS.has_feature("web") or OS.get_environment("KARDUS_TOUCH") == "1"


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

	level_label = _label("", 21)
	column.add_child(level_label)
	collection_icons = RiderIcons.new()
	collection_icons.is_inventory = true
	collection_icons.tooltip_text = "Pelindung tangan kiri dan kanan, kaki kiri dan kanan, serta helm."
	collection_icons.custom_minimum_size = Vector2(145, 26)
	column.add_child(collection_icons)
	var element_row := HBoxContainer.new()
	element_row.add_theme_constant_override("separation", 8)
	column.add_child(element_row)
	element_icon = ElementIcon.new()
	element_icon.custom_minimum_size = Vector2(30, 30)
	element_row.add_child(element_icon)
	buff_label = _label("", 17)
	buff_label.add_theme_color_override("font_color", Color("#ffd66e"))
	element_row.add_child(buff_label)
	stack_label = _label("", 16)
	stack_label.add_theme_color_override("font_color", Color("#c9a6ff"))
	element_row.add_child(stack_label)
	naga_stack_label = _label("", 16)
	naga_stack_label.add_theme_color_override("font_color", Color("#ffcf7a"))
	element_row.add_child(naga_stack_label)
	vitals_icons = RiderIcons.new()
	vitals_icons.custom_minimum_size = Vector2(110, 28)
	column.add_child(vitals_icons)

	var boss_panel := VBoxContainer.new()
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -210.0
	boss_panel.offset_right = 210.0
	boss_panel.offset_top = 22.0
	root.add_child(boss_panel)
	boss_label = _label("", 23)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_panel.add_child(boss_label)
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 5)
	boss_panel.add_child(bars)
	for i in 3:
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 16.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = [Color("#df846f"), Color("#efb468"), Color("#c594d3")][i]
		fill.set_corner_radius_all(3)
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("#4d3541")
		frame.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", frame)
		bars.add_child(bar)
		boss_bars.append(bar)
		bar.hide()
	boss_hint = _label("", 17)
	boss_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_panel.add_child(boss_hint)
	boss_label.hide()
	boss_hint.hide()

	hint_label = _label("A/D gerak · Space lompat · ↓ tunduk · W/S tangga · E rakit · J jurus · U elemen · K ultimate · C skil · F void · G rubah · V jepit · B koleksi · R respawn · F2 ulang", 15)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -42
	hint_label.offset_bottom = -12
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.modulate = Color(1, 1, 1, 0.85)
	root.add_child(hint_label)
	hint_label.visible = not _uses_touch()

	prompt_label = _label("", 22)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_label.offset_top = -92
	prompt_label.offset_bottom = -52
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.modulate = Color(1.0, 0.92, 0.6, 1.0)
	root.add_child(prompt_label)

	confirm_label = _label("", 20)
	confirm_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	confirm_label.offset_top = -134
	confirm_label.offset_bottom = -98
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_label.modulate = Color(1.0, 0.72, 0.35, 1.0)
	confirm_label.visible = false
	root.add_child(confirm_label)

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
	var column2 := VBoxContainer.new()
	column2.add_theme_constant_override("separation", 20)
	center.add_child(column2)

	complete_title = _label("", 64)
	complete_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column2.add_child(complete_title)
	complete_subtitle = _label("", 24)
	complete_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column2.add_child(complete_subtitle)
	replay_button = Button.new()
	replay_button.text = "Pilih level"
	replay_button.custom_minimum_size = Vector2(300, 62)
	replay_button.add_theme_font_size_override("font_size", 25)
	replay_button.pressed.connect(open_level_picker)
	column2.add_child(replay_button)
	var library_button := Button.new()
	library_button.text = "Koleksi Skill"
	library_button.custom_minimum_size = Vector2(300, 62)
	library_button.add_theme_font_size_override("font_size", 23)
	library_button.pressed.connect(open_skill_library)
	column2.add_child(library_button)
	if _uses_touch():
		continue_button = Button.new()
		continue_button.text = "Lanjut level"
		continue_button.custom_minimum_size = Vector2(300, 62)
		continue_button.add_theme_font_size_override("font_size", 25)
		continue_button.pressed.connect(Game.advance_level)
		column2.add_child(continue_button)
		var exit_button := Button.new()
		exit_button.text = "Kembali ke Super Game" if OS.has_feature("android") else "Keluar"
		exit_button.custom_minimum_size = Vector2(300, 62)
		exit_button.add_theme_font_size_override("font_size", 23)
		exit_button.pressed.connect(func() -> void: get_tree().quit())
		column2.add_child(exit_button)


func set_level_title(number: int, area: String) -> void:
	level_label.text = "Level %02d  ·  %s" % [number, area]


func update_boss(title: String, total: int, layer_hp: int, layers: int, phase: int, attack: String) -> void:
	boss_label.text = "%s  ·  Fase %d/%d" % [title, phase + 1, layers]
	boss_label.visible = total > 0
	boss_hint.text = attack
	boss_hint.visible = total > 0 and not attack.is_empty()
	for i in boss_bars.size():
		var bar := boss_bars[i]
		bar.visible = total > 0 and i < layers
		bar.max_value = layer_hp
		bar.value = clampi(total - layer_hp * (layers - 1 - i), 0, layer_hp)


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
	_on_suit_changed()
	_on_vitals_changed(Game.half_hearts, Game.armor)
	_on_buffs_changed()


func _on_suit_changed() -> void:
	collection_icons.parts_mask = Game.part_mask()
	collection_icons.queue_redraw()
	element_icon.element = Game.element
	element_icon.kit = Game.active_skill_id()
	element_icon.enabled = Game.suit_ready
	element_icon.queue_redraw()


func _on_buffs_changed() -> void:
	buff_label.text = "TEMBAKAN 2×" if Game.has_double_shot() else ""
	stack_label.text = "P %d/%d" % [Game.portal_stacks, Game.VOID_COST]
	naga_stack_label.text = "N %d/%d" % [Game.dragon_stacks, Game.DRAGON_ULT_COST]


func _on_vitals_changed(half_hearts: int, armor: int) -> void:
	vitals_icons.half_hearts = half_hearts
	vitals_icons.armor = armor
	vitals_icons.show_armor = Game.suit_ready
	vitals_icons.custom_minimum_size = Vector2(35.0 * Game.max_hearts + 6.0, 50.0 if Game.suit_ready else 28.0)
	vitals_icons.queue_redraw()


func show_prompt(text: String) -> void:
	touch_interact = text.begins_with("[E]")
	prompt_label.text = text.trim_prefix("[E] ").trim_prefix("[E]") if _uses_touch() else text


func flash_message(text: String) -> void:
	if text.is_empty():
		return
	message_label.remove_theme_color_override("font_color")
	message_label.text = text
	message_label.modulate.a = 1.0
	if message_tween and message_tween.is_valid():
		message_tween.kill()
	message_tween = create_tween()
	message_tween.tween_interval(1.4)
	message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func show_confirm(text: String) -> void:
	confirm_label.text = text
	confirm_label.visible = true


func clear_confirm() -> void:
	confirm_label.visible = false


func show_complete() -> void:
	var last: bool = Game.level_number == Game.Campaign.LEVEL_COUNT
	complete_title.text = "KAMPANYE SELESAI!" if last else "LEVEL %02d SELESAI!" % Game.level_number
	if last:
		complete_subtitle.text = "Pilih level mana saja dan bawa koleksi skillmu."
	elif _uses_touch():
		complete_subtitle.text = ""
	else:
		complete_subtitle.text = "Tekan E untuk lanjut ke level %02d" % (Game.level_number + 1)
	if is_instance_valid(continue_button):
		continue_button.visible = not last
	replay_button.visible = Game.campaign_finished
	complete_panel.visible = true
	prompt_label.text = ""
	message_label.modulate.a = 0.0
	clear_confirm()


func open_skill_library() -> void:
	skill_library.open_collection()


func open_level_picker() -> void:
	skill_library.open_levels()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		get_viewport().set_input_as_handled()
		open_skill_library()


func _show_skill_reward(id: int) -> void:
	flash_message("Paket skill masuk koleksi\n%s  +  %s" % [Skills.title(id), Skills.ultimate_name(id)])
	message_tween.kill()
	message_label.add_theme_color_override("font_color", Skills.color(id))
	message_tween = create_tween()
	message_tween.tween_interval(3.3)
	message_tween.tween_property(message_label, "modulate:a", 0.0, .6)
