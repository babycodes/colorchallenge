extends ColorRect

const Skills := preload("res://scripts/skill_catalog.gd")
const ElementIcon := preload("res://scripts/element_icon.gd")
const CREAM := Color("#fff0d0")
const MUTED := Color("#c8b2ac")
const MINT := Color("#a0dbca")
const PANEL := Color("#30252e")

var paused_before := false
var selected := 0
var level_page := 0
var body: VBoxContainer
var slots_label: Label
var slots: HBoxContainer
var filter: OptionButton
var order: OptionButton
var list: ItemList
var empty: Label
var detail: VBoxContainer
var page_label: Label
var level_grid: GridContainer
var previous: Button
var next: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#211926fa")


func open_collection() -> void:
	_open("Koleksi Skill")
	selected = Game.active_kit
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 8)
	body.add_child(status)
	slots_label = _label("", 19, CREAM)
	slots_label.custom_minimum_size.x = 130
	status.add_child(slots_label)
	slots = HBoxContainer.new()
	slots.size_flags_horizontal = SIZE_EXPAND_FILL
	slots.add_theme_constant_override("separation", 8)
	status.add_child(slots)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	body.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 500
	left.add_theme_constant_override("separation", 9)
	columns.add_child(left)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	left.add_child(filters)
	filter = _select("Semua warna", filters)
	for family_id in Skills.FAMILIES.size():
		filter.add_item(Skills.family_name(family_id))
	order = _select("Urutkan level", filters)
	order.add_item("Urutkan spesialisasi")
	filter.item_selected.connect(func(_index: int) -> void: _refresh_list())
	order.item_selected.connect(func(_index: int) -> void: _refresh_list())

	list = ItemList.new()
	list.size_flags_vertical = SIZE_EXPAND_FILL
	list.add_theme_font_size_override("font_size", 21)
	list.add_theme_constant_override("v_separation", 15)
	list.add_theme_stylebox_override("panel", _style(PANEL))
	left.add_child(list)
	list.item_selected.connect(func(index: int) -> void: _select_skill(list.get_item_metadata(index)))
	empty = _label("Belum ada skill untuk warna ini.", 18, MUTED)
	left.add_child(empty)
	detail = VBoxContainer.new()
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 9)
	columns.add_child(detail)
	_refresh_collection()


func open_levels() -> void:
	if not Game.campaign_finished:
		return
	_open("Pilih Level")
	level_page = (Game.level_number - 1) / 100
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 18)
	body.add_child(controls)
	previous = _button("‹  100 level", func() -> void: _show_level_page(level_page - 1))
	controls.add_child(previous)
	page_label = _label("", 22, CREAM)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.custom_minimum_size.x = 245
	controls.add_child(page_label)
	next = _button("100 level  ›", func() -> void: _show_level_page(level_page + 1))
	controls.add_child(next)
	level_grid = GridContainer.new()
	level_grid.columns = 10
	level_grid.add_theme_constant_override("h_separation", 7)
	level_grid.add_theme_constant_override("v_separation", 5)
	body.add_child(level_grid)
	_show_level_page(level_page)


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = paused_before


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _open(title: String) -> void:
	if not visible:
		paused_before = get_tree().paused
	get_tree().paused = true
	_clear(self)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 50
	margin.offset_right = -50
	margin.offset_top = 28
	margin.offset_bottom = -28
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	margin.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var heading := _label(title, 40, CREAM)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(heading)
	header.add_child(_button("Tutup", close))
	show()


func _show_level_page(page: int) -> void:
	level_page = clampi(page, 0, (Game.Campaign.LEVEL_COUNT - 1) / 100)
	var first := level_page * 100 + 1
	var last := mini(first + 99, Game.Campaign.LEVEL_COUNT)
	page_label.text = "Level %d–%d" % [first, last]
	previous.disabled = first == 1
	next.disabled = last == Game.Campaign.LEVEL_COUNT
	_clear(level_grid)
	for target in range(first, last + 1):
		var button := _button(str(target), func() -> void: Game.replay_level(target),
			MINT if target % 10 == 0 else CREAM)
		button.custom_minimum_size = Vector2(0, 42)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		level_grid.add_child(button)


func _refresh_collection() -> void:
	_clear(slots)
	slots_label.text = "Dibawa  %d/%d" % [Game.loadout.size(), Skills.MAX_CARRIED]
	for id in Game.loadout:
		var caption := Skills.family_name(id)
		if Skills.tier(id) > 0:
			caption += " %d" % Skills.tier(id)
		if Game.active_kit == id:
			caption = "✓ " + caption
		var change := _button(caption, func() -> void: _select_skill(id), Skills.color(id))
		change.size_flags_horizontal = SIZE_EXPAND_FILL
		slots.add_child(change)
	for _slot in range(Game.loadout.size(), Skills.MAX_CARRIED):
		var vacant := _label("—", 22, MUTED)
		vacant.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vacant.size_flags_horizontal = SIZE_EXPAND_FILL
		slots.add_child(vacant)
	_refresh_list()
	_refresh_detail()


func _refresh_list() -> void:
	list.clear()
	var entries: Array[int] = Game.unlocked_kits.duplicate()
	if order.selected == 1:
		entries.sort_custom(func(a: int, b: int) -> bool:
			return Skills.specialty(a).naturalnocasecmp_to(Skills.specialty(b)) < 0)
	for id in entries:
		if filter.selected > 0 and Skills.family(id) != filter.selected - 1:
			continue
		var text := Skills.title(id)
		if order.selected == 1:
			text = "%s  ·  %s" % [Skills.specialty(id), Skills.family_name(id)]
			if Skills.tier(id) > 0:
				text += " %d" % Skills.tier(id)
		var index := list.add_item(("✓  " if Game.loadout.has(id) else "     ") + text)
		list.set_item_metadata(index, id)
		list.set_item_custom_fg_color(index, Skills.color(id))
		if id == selected:
			list.select(index)
	empty.visible = list.item_count == 0


func _select_skill(id: int) -> void:
	selected = id
	for index in list.item_count:
		if list.get_item_metadata(index) == selected:
			list.select(index)
			break
	_refresh_detail()


func _refresh_detail() -> void:
	_clear(detail)
	var tint := Skills.color(selected)
	var count := _label("Terkoleksi %d/%d" % [Game.unlocked_kits.size(), Skills.LAST_ID + 1], 19, MUTED)
	detail.add_child(count)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	detail.add_child(heading)
	var icon := ElementIcon.new()
	icon.kit = selected
	icon.custom_minimum_size = Vector2(36, 36)
	heading.add_child(icon)
	heading.add_child(_label(Skills.title(selected), 30, tint))
	detail.add_child(_label("%s  ·  %s" % [Skills.specialty(selected),
		"Bawaan" if selected == 0 else "Boss level %d" % (selected * 10)], 19, MUTED))
	detail.add_child(_label(Skills.description(selected, false), 21, CREAM))
	detail.add_child(_label("Ultimate  ·  " + Skills.ultimate_name(selected), 24, tint))
	detail.add_child(_label(Skills.description(selected, true), 21, CREAM))

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 9)
	detail.add_child(tools)
	var carried: bool = Game.loadout.has(selected)
	var id := selected
	var toggle := _button("Simpan ke koleksi" if carried else "Bawa skill", func() -> void:
		if Game.set_kit_carried(id, not carried):
			_refresh_collection())
	toggle.disabled = Game.loadout.size() == (1 if carried else Skills.MAX_CARRIED)
	tools.add_child(toggle)
	if carried:
		var activate := _button("Aktifkan", func() -> void:
			if Game.select_kit(id):
				_refresh_collection(), tint)
		activate.disabled = id == Game.active_kit
		tools.add_child(activate)


func _select(caption: String, row: HBoxContainer) -> OptionButton:
	var option := OptionButton.new()
	option.add_item(caption)
	option.custom_minimum_size.y = 45
	option.size_flags_horizontal = SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", 18)
	option.add_theme_stylebox_override("normal", _style(PANEL))
	option.get_popup().add_theme_font_size_override("font_size", 20)
	option.get_popup().add_theme_constant_override("v_separation", 14)
	row.add_child(option)
	return option


func _button(caption: String, action: Callable, tint := CREAM) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(94, 48)
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_stylebox_override("normal", _style(PANEL))
	button.add_theme_stylebox_override("hover", _style(Color("#4d3c48")))
	button.add_theme_stylebox_override("pressed", _style(Color("#604a55")))
	button.pressed.connect(action)
	return button


func _label(caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


func _style(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


func _clear(group: Node) -> void:
	for child in group.get_children():
		group.remove_child(child)
		child.queue_free()
