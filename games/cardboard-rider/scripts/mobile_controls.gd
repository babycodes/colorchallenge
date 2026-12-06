extends Control
## Multitouch buttons send the original actions, including release for short jumps.

var pads: Array[TouchScreenButton] = []
var arrows: Array[TouchScreenButton] = []
var craft: TouchScreenButton
var pause_panel: ColorRect
var pause_button: Button
var player: Node
var hud: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = get_parent()
	player = get_tree().get_first_node_in_group("player")
	_pad("‹", "move_left", Vector2(105, 105), Vector2(64, -142), false)
	_pad("›", "move_right", Vector2(105, 105), Vector2(183, -142), false)
	arrows.append(_pad("↑", "move_up", Vector2(86, 75), Vector2(75, -238), false))
	arrows.append(_pad("↓", "move_down", Vector2(86, 75), Vector2(194, -238), false))
	craft = _pad("Rakit", "interact", Vector2(112, 82), Vector2(-341, -132), true)
	_pad("↑  Lompat", "jump", Vector2(158, 112), Vector2(-211, -147), true)
	pause_button = _button("Jeda", _pause)
	add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -180
	pause_button.offset_right = -48
	pause_button.offset_top = 24
	pause_button.offset_bottom = 86
	_build_pause()
	_refresh()


func _pad(caption: String, action: String, size: Vector2, offset: Vector2,
		right: bool) -> TouchScreenButton:
	var anchor := Control.new()
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)
	anchor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
	anchor.position += offset
	var pad := TouchScreenButton.new()
	pad.action = action
	var shape := RectangleShape2D.new()
	shape.size = size
	pad.shape = shape
	pad.shape_centered = false
	# Without a texture the hit shape is centred on the node's origin.
	pad.position = size / 2
	anchor.add_child(pad)
	pads.append(pad)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = -size / 2
	panel.size = size
	panel.pivot_offset = size / 2
	panel.add_theme_stylebox_override("panel", _style(
		Color("#ca923eff") if action == "jump" else Color("#343027e3"), 26))
	pad.add_child(panel)
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 48 if caption.length() == 1 else 26)
	label.add_theme_color_override("font_color", Color("#fff6df"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.pressed.connect(func() -> void:
		panel.scale = Vector2.ONE * 0.91
		panel.modulate = Color(1.22, 1.17, 1.0))
	pad.released.connect(func() -> void:
		panel.scale = Vector2.ONE
		panel.modulate = Color.WHITE)
	return pad


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var playing := not Game.level_finished and not get_tree().paused
	var on_ladder: bool = playing and is_instance_valid(player) and not player.ladder_contacts.is_empty()
	for pad in pads:
		if pad == craft:
			pad.visible = playing and not hud.prompt_label.text.is_empty()
		elif pad in arrows:
			pad.visible = on_ladder
		else:
			pad.visible = playing
	pause_button.visible = playing


func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED) 			and is_instance_valid(pause_panel) and not Game.level_finished:
		_pause()


func _pause() -> void:
	if Game.level_finished or get_tree().paused:
		return
	get_tree().paused = true
	pause_panel.show()
	_refresh()


func _resume() -> void:
	pause_panel.hide()
	get_tree().paused = false
	_refresh()


func _build_pause() -> void:
	pause_panel = ColorRect.new()
	pause_panel.color = Color("#15120fd9")
	add_child(pause_panel)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	pause_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	center.add_child(stack)
	stack.add_child(_button("Lanjut bermain", _resume))
	stack.add_child(_button("Kembali ke checkpoint", func() -> void:
		_resume()
		if is_instance_valid(player):
			player.respawn(true)))
	stack.add_child(_button("Keluar ke Super Game", func() -> void: get_tree().quit()))
	pause_panel.hide()


func _button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 62)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_stylebox_override("normal", _style(Color("#3a3027"), 20))
	button.add_theme_stylebox_override("hover", _style(Color("#5c4736"), 20))
	button.add_theme_stylebox_override("pressed", _style(Color("#865b36"), 20))
	button.pressed.connect(action)
	return button


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#ffe1a27a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 22
	style.content_margin_right = 22
	return style
