extends Control
## Touch controls and a hold-to-open, tap-to-select ability menu.

const Suit := preload("res://scripts/cardboard_suit.gd")
const Skills := preload("res://scripts/skill_catalog.gd")
const ElementIcon := preload("res://scripts/element_icon.gd")
const Glyphs := preload("res://scripts/control_glyphs.gd")
const HOLD_TIME := 0.34
const WHEEL_RADIUS := 156.0
const WHEEL_OPTION_RADIUS := 33.0
const STICK_RADIUS := 62.0
const RADII := {"attack": 45.0, "jump": 38.0, "skill": 36.0, "ultimate": 36.0,
	"craft": 32.0, "special": 33.0, "pause": 27.0}
const INK := Color("#1e1813b8")
const CREAM := Color("#fff0c8")
const GOLD := Color("#efbb72")
const MINT := Color("#a0dbca")

var pause_panel: ColorRect
var player: Node
var hud: Node
var fingers := {}
var movement: Array[String] = []
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var skill_time := 0.0
var wheel_open := false
var wheel_reveal := 0.0
var wheel_control := ""
var pulses := {}
var focused_skill := -1
var selected_flash := 0.0
var playing := false
var on_ladder := false
var can_craft := false
var can_attack := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = get_parent()
	player = get_tree().get_first_node_in_group("player")
	_build_pause()
	Game.suit_changed.connect(queue_redraw)
	Game.buffs_changed.connect(queue_redraw)
	Game.loadout_changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	_refresh()


func center(control: String) -> Vector2:
	var bottom := get_viewport_rect().size
	match control:
		"attack": return bottom - Vector2(108, 100)
		"jump": return bottom - Vector2(212, 73)
		"skill": return bottom - Vector2(87, 214)
		"ultimate": return bottom - Vector2(187, 178)
		"craft": return bottom - Vector2(291, 106)
		"special": return bottom - Vector2(184, 270)
		"pause": return Vector2(bottom.x - 68, 53)
	return Vector2.ZERO


func wheel_point(index: int) -> Vector2:
	var count := Game.loadout.size() if wheel_control == "skill" else _specials().size()
	var angle := lerpf(PI - 0.20, 1.5 * PI + 0.1, float(index) / maxi(1, count - 1))
	var radius := WHEEL_RADIUS + 36.0 if wheel_control == "skill" else WHEEL_RADIUS
	return center(wheel_control) + Vector2.from_angle(angle) * radius


func _specials() -> Array[String]:
	match Game.element:
		Suit.PORTAL: return ["stealth", "void", "blue_fox"]
		Suit.DRAGON: return ["dragon_pincer"]
		Suit.LIGHT: return ["stealth"]
	return []


func _process(delta: float) -> void:
	_refresh()
	if wheel_open:
		if not _available(wheel_control):
			_close_wheel()
		elif wheel_reveal < 1.0:
			wheel_reveal = minf(1.0, wheel_reveal + delta / 0.12)
			queue_redraw()
	elif not wheel_control.is_empty() and wheel_control in fingers.values():
		skill_time += delta
		if skill_time >= HOLD_TIME and (Game.loadout.size() > 1 if wheel_control == "skill" else _specials().size() > 1):
			_open_wheel()
	if selected_flash > 0.0:
		selected_flash = maxf(0.0, selected_flash - delta)
		queue_redraw()


func _physics_process(_delta: float) -> void:
	# Keep short taps active across a physics tick, even on a busy renderer.
	for action in pulses.keys():
		pulses[action] -= 1
		if pulses[action] == 0:
			Input.action_release(action)
			pulses.erase(action)


func _pulse(action: String) -> void:
	if not pulses.has(action):
		Input.action_press(action)
		pulses[action] = 2


func _refresh() -> void:
	var active := is_instance_valid(player) and not Game.level_finished and not get_tree().paused
	var near_ladder: bool = active and not player.ladder_contacts.is_empty()
	var craft_ready: bool = active and hud.touch_interact
	var attack_ready: bool = active and _available("attack")
	if active != playing or on_ladder != near_ladder or craft_ready != can_craft or attack_ready != can_attack:
		queue_redraw()
	if playing and not active:
		_release_all()
	playing = active
	if on_ladder != near_ladder:
		on_ladder = near_ladder
		_update_move_actions()
	can_craft = craft_ready
	can_attack = attack_ready


func _input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		elif fingers.has(event.index):
			_release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		_drag(event.index, event.position)
	elif OS.has_feature("web") and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1, event.position)
		elif fingers.has(-1):
			_release(-1, event.position, false)
	elif OS.has_feature("web") and event is InputEventMouseMotion and fingers.has(-1):
		_drag(-1, event.position)


func _drag(finger: int, point: Vector2) -> void:
	if fingers[finger] == "move":
		_update_stick(point)
	get_viewport().set_input_as_handled()


func _available(control: String) -> bool:
	match control:
		"craft": return can_craft
		"attack": return Game.suit_ready and (Game.element == Suit.LIGHT or player.dragon_form_timer > 0.0)
		"skill": return Game.suit_ready
		"special": return Game.suit_ready and not _specials().is_empty()
		"ultimate": return Game.suit_ready
	return true


func _press(finger: int, point: Vector2) -> void:
	if fingers.has(finger):
		return
	if point.x < get_viewport_rect().size.x * 0.5:
		if "move" not in fingers.values():
			fingers[finger] = "move"
			stick_origin = point
			_update_stick(point)
		get_viewport().set_input_as_handled()
		return
	if wheel_open:
		get_viewport().set_input_as_handled()
		if wheel_control not in fingers.values() and "wheel_option" not in fingers.values():
			focused_skill = _option_at(point)
			if focused_skill < 0:
				_close_wheel()
			else:
				fingers[finger] = "wheel_option"
				queue_redraw()
		return
	for control in RADII:
		if not _available(control) or control in fingers.values():
			continue
		if control in ["skill", "special"] and not wheel_control.is_empty():
			continue
		var hit_radius := 42.0 if control == "pause" else float(RADII[control]) + 7.0
		if point.distance_to(center(control)) > hit_radius:
			continue
		fingers[finger] = control
		get_viewport().set_input_as_handled()
		match control:
			"jump": Input.action_press("jump")
			"craft": _pulse("interact")
			"attack": _pulse("primary_attack")
			"ultimate": _pulse("ultimate")
			"skill", "special":
				wheel_control = control
				skill_time = 0.0
			"pause": _pause()
		queue_redraw()
		return


func _release(finger: int, point: Vector2, canceled: bool) -> void:
	var control: String = fingers[finger]
	fingers.erase(finger)
	match control:
		"move":
			stick = Vector2.ZERO
			_update_move_actions()
		"jump": Input.action_release("jump")
		"skill", "special":
			if canceled or not _available(control):
				_close_wheel()
			elif not wheel_open:
				if point.distance_to(center(control)) <= float(RADII[control]) + 14.0:
					_pulse("element_power" if control == "skill" else _specials()[0])
				_close_wheel()
		"wheel_option":
			if wheel_open and not canceled and _available(wheel_control) \
					and focused_skill >= 0 and focused_skill == _option_at(point):
				if wheel_control == "skill":
					Game.select_kit(Game.loadout[focused_skill])
					selected_flash = 0.4
				else:
					_pulse(_specials()[focused_skill])
				_close_wheel()
			focused_skill = -1
	queue_redraw()
	get_viewport().set_input_as_handled()


func _update_stick(point: Vector2) -> void:
	stick = (point - stick_origin).limit_length(STICK_RADIUS)
	_update_move_actions()
	queue_redraw()


func _update_move_actions() -> void:
	var next: Array[String] = []
	if absf(stick.x) >= 16.0:
		next.append("move_left" if stick.x < 0 else "move_right")
	if stick.y >= 20.0:
		next.append("move_down")
	elif on_ladder and stick.y <= -17.0:
		next.append("move_up")
	for action in movement:
		if action not in next:
			Input.action_release(action)
	for action in next:
		if action not in movement:
			Input.action_press(action)
	movement = next


func _open_wheel() -> void:
	wheel_open = true
	wheel_reveal = 0.0
	queue_redraw()


func _close_wheel() -> void:
	wheel_open = false
	wheel_reveal = 0.0
	wheel_control = ""
	focused_skill = -1
	skill_time = 0.0
	queue_redraw()


func _option_at(point: Vector2) -> int:
	var count := Game.loadout.size() if wheel_control == "skill" else _specials().size()
	var closest := WHEEL_OPTION_RADIUS + 4
	var option := -1
	for index in count:
		var distance := point.distance_to(_visible_wheel_point(index))
		if distance < closest:
			closest = distance
			option = index
	return option


func _visible_wheel_point(index: int) -> Vector2:
	var origin := center(wheel_control)
	return origin.lerp(wheel_point(index), ease(wheel_reveal, 0.45))


func _release_all() -> void:
	if "jump" in fingers.values():
		Input.action_release("jump")
	for action in pulses:
		Input.action_release(action)
	pulses.clear()
	fingers.clear()
	stick = Vector2.ZERO
	_update_move_actions()
	_close_wheel()


func _exit_tree() -> void:
	_release_all()


func _draw() -> void:
	if not playing:
		return
	if "move" in fingers.values():
		_draw_stick()
	if wheel_open:
		_draw_wheel()
		return
	_draw_button("jump", "jump", CREAM)
	if can_attack:
		_draw_button("attack", "attack", GOLD)
	if _available("skill"):
		_draw_button("skill", "element", Skills.color(Game.active_skill_id()))
	if _available("ultimate"):
		var tint: Color = Skills.color(Game.active_skill_id())
		_draw_button("ultimate", "ultimate", tint if player.ultimate_ready() else Color(tint, 0.43))
	if _available("special"):
		_draw_button("special", _icon_for(_specials()[0]), MINT)
	if can_craft:
		_draw_button("craft", "craft", CREAM)
	_draw_button("pause", "pause", CREAM)
	if selected_flash > 0:
		var alpha := selected_flash / 0.4
		draw_arc(center("skill"), 36.0 + (1.0 - alpha) * 13.0, 0, TAU, 40, Color(MINT, alpha), 3, true)


func _draw_stick() -> void:
	draw_circle(stick_origin, STICK_RADIUS + 2, Color("#140e0b5d"), true, -1.0, true)
	draw_circle(stick_origin, STICK_RADIUS, Color("#2f261973"), true, -1.0, true)
	draw_arc(stick_origin, STICK_RADIUS, 0, TAU, 48, Color("#deb98390"), 2, true)
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if direction.y >= 0 or on_ladder:
			var tip: Vector2 = stick_origin + direction * 51
			var side: Vector2 = direction.orthogonal() * 4
			draw_colored_polygon(PackedVector2Array([tip, tip - direction * 7 + side,
				tip - direction * 7 - side]), MINT if direction.y != 0 else CREAM)
	var knob := stick_origin + stick * 0.57
	draw_circle(knob + Vector2(0, 3), 25, Color("#1b1514a8"), true, -1.0, true)
	draw_circle(knob, 23, Color("#b88d60d9"), true, -1.0, true)
	draw_arc(knob, 22, 0, TAU, 28, Color("#fff0c88c"), 2, true)


func _draw_button(control: String, glyph: String, accent: Color) -> void:
	var at := center(control)
	var radius: float = RADII[control]
	if control in fingers.values():
		radius *= 0.91
	_disc(at, radius, accent)
	if glyph == "element":
		ElementIcon.draw_kit(self, Game.active_skill_id(), at, 1.58)
	else:
		Glyphs.draw(self, glyph, at, radius * 0.49, accent)


func _icon_for(action: String) -> String:
	match action:
		"stealth": return "rain" if Game.element == Suit.LIGHT else "stealth"
		"dragon_pincer": return "pincer"
	return action


func _draw_wheel() -> void:
	var origin := center(wheel_control)
	var count := Game.loadout.size() if wheel_control == "skill" else _specials().size()
	var radius := origin.distance_to(wheel_point(0))
	draw_arc(origin, radius, PI - 0.20, 1.5 * PI + 0.1, 36, Color("#a0dbca78"), 3, true)
	for index in count:
		var spot := _visible_wheel_point(index)
		var selected := index == focused_skill
		var equipped: bool = wheel_control == "skill" and Game.loadout[index] == Game.active_skill_id()
		var tint := Skills.color(Game.loadout[index]) if wheel_control == "skill" else CREAM
		var color := MINT if selected or equipped else tint
		var size := WHEEL_OPTION_RADIUS + 3.0 if selected else WHEEL_OPTION_RADIUS
		if selected:
			draw_line(origin, spot, Color("#a0dbca8a"), 3, true)
		_disc(spot, size, color, Color("#355343f4") if selected or equipped else Color("#28201af2"))
		if equipped:
			draw_arc(spot, size - 3, 0, TAU, 38, MINT, 2, true)
		if wheel_control == "skill":
			ElementIcon.draw_kit(self, Game.loadout[index], spot, 1.75)
		else:
			Glyphs.draw(self, _icon_for(_specials()[index]), spot, 18, color)
	_disc(origin, 26, MINT)
	Glyphs.draw(self, "cancel", origin, 14, MINT)


func _disc(at: Vector2, radius: float, accent: Color, fill := INK) -> void:
	draw_circle(at + Vector2(0, 3), radius + 1, Color("#170f0a58"), true, -1.0, true)
	draw_circle(at, radius, fill, true, -1.0, true)
	draw_arc(at, radius - 1, 0, TAU, 44, Color(accent, 0.75), 2, true)


func _notification(what: int) -> void:
	if not is_instance_valid(pause_panel):
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(hud.skill_library) and hud.skill_library.visible:
			hud.skill_library.close()
		elif Game.level_finished:
			get_tree().quit()
		elif get_tree().paused:
			_resume()
		elif wheel_open:
			_close_wheel()
		else:
			_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing:
		_release_all()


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
	stack.add_child(_button("Koleksi skill", func() -> void: hud.open_skill_library()))
	if Game.campaign_finished:
		stack.add_child(_button("Pilih level", func() -> void: hud.open_level_picker()))
	var frame_rate := _button("", Game.toggle_frame_rate)
	frame_rate.pressed.connect(func() -> void: frame_rate.text = _frame_rate_label())
	frame_rate.text = _frame_rate_label()
	stack.add_child(frame_rate)
	stack.add_child(_button("Kembali ke checkpoint", func() -> void:
		_resume()
		if is_instance_valid(player):
			player.respawn(true)))
	stack.add_child(_button("Keluar ke Super Game", func() -> void: get_tree().quit()))
	pause_panel.hide()


func _frame_rate_label() -> String:
	return "Tampilan: Hemat · 30 FPS" if Engine.max_fps == 30 else "Tampilan: Mulus · 60 FPS"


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
