extends Control
## Each finger owns its control until release, even while the skill wheel is open.

const Glyphs := preload("res://scripts/control_glyphs.gd")
const HOLD_TIME := 0.34
const WHEEL_RADIUS := 136.0
const STICK_RADIUS := 62.0
const RADII := {"attack": 45.0, "jump": 38.0, "skill": 36.0, "ultimate": 36.0,
	"craft": 32.0, "pause": 27.0}
const INK := Color("#1e1813b8")
const CREAM := Color("#fff0c8")
const GOLD := Color("#efbb72")
const MINT := Color("#a0dbca")
const LILAC := Color("#e4afff")

var pause_panel: ColorRect
var player: Node
var hud: Node
var fingers := {}
var movement: Array[String] = []
var stick := Vector2.ZERO
var skill_time := 0.0
var wheel_open := false
var skill_point := Vector2.ZERO
var focused_skill := -1
var selected_flash := 0.0
var playing := false
var on_ladder := false
var can_craft := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = get_parent()
	player = get_tree().get_first_node_in_group("player")
	_build_pause()
	_refresh()


func center(control: String) -> Vector2:
	var bottom := get_viewport_rect().size
	match control:
		"move": return Vector2(106, bottom.y - 102)
		"attack": return bottom - Vector2(108, 100)
		"jump": return bottom - Vector2(212, 73)
		"skill": return bottom - Vector2(87, 214)
		"ultimate": return bottom - Vector2(187, 178)
		"craft": return bottom - Vector2(290, 139)
		"pause": return Vector2(bottom.x - 68, 53)
	return Vector2.ZERO


func wheel_point(index: int) -> Vector2:
	var angle := lerpf(PI + 0.13, TAU - PI / 2.0 - 0.12,
		float(index) / (Game.SKILL_ICONS.size() - 1))
	return center("skill") + Vector2.from_angle(angle) * WHEEL_RADIUS


func _process(delta: float) -> void:
	_refresh()
	if "skill" in fingers.values():
		skill_time += delta
		if skill_time >= HOLD_TIME and not wheel_open:
			_open_wheel()
	selected_flash = maxf(0.0, selected_flash - delta)
	queue_redraw()


func _refresh() -> void:
	var active := is_instance_valid(player) and not Game.level_finished and not get_tree().paused
	if playing and not active:
		_release_all()
	playing = active
	var near_ladder: bool = playing and not player.ladder_contacts.is_empty()
	if on_ladder != near_ladder:
		on_ladder = near_ladder
		_update_move_actions()
	can_craft = playing and not hud.prompt_label.text.is_empty()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		elif fingers.has(event.index):
			_release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		match fingers[event.index]:
			"move": _update_stick(event.position)
			"skill":
				skill_point = event.position
				if wheel_open:
					_select_at(skill_point)
		get_viewport().set_input_as_handled()


func _press(finger: int, point: Vector2) -> void:
	if not fingers.has(finger) and "move" not in fingers.values() 			and point.distance_to(center("move")) <= STICK_RADIUS + 12:
		fingers[finger] = "move"
		_update_stick(point)
		get_viewport().set_input_as_handled()
		return
	if wheel_open or fingers.has(finger):
		return
	for control in RADII:
		if (control == "craft" and not can_craft) or control in fingers.values():
			continue
		var hit_radius := 42.0 if control == "pause" else float(RADII[control]) + 7.0
		if point.distance_to(center(control)) > hit_radius:
			continue
		fingers[finger] = control
		get_viewport().set_input_as_handled()
		match control:
			"jump": Input.action_press("jump")
			"craft": Input.action_press("interact")
			"attack", "ultimate": player.combat.use(control)
			"skill":
				skill_time = 0.0
				skill_point = point
			"pause": _pause()
		return


func _release(finger: int, point: Vector2, canceled: bool) -> void:
	var control: String = fingers[finger]
	fingers.erase(finger)
	match control:
		"move":
			stick = Vector2.ZERO
			_update_move_actions()
		"jump": Input.action_release("jump")
		"craft": Input.action_release("interact")
		"skill":
			if wheel_open and not canceled:
				_select_at(point)
				if focused_skill >= 0:
					Game.selected_skill = focused_skill
					Game.save_game()
					selected_flash = 0.4
			elif not canceled and point.distance_to(center("skill")) <= float(RADII.skill) + 14.0:
				player.combat.use(Game.SKILL_ICONS[Game.selected_skill])
			_close_wheel()
	get_viewport().set_input_as_handled()


func _update_stick(point: Vector2) -> void:
	stick = (point - center("move")).limit_length(STICK_RADIUS)
	_update_move_actions()


func _update_move_actions() -> void:
	var next: Array[String] = []
	if absf(stick.x) >= 16.0:
		next.append("move_left" if stick.x < 0 else "move_right")
	if on_ladder and absf(stick.y) >= 17.0:
		next.append("move_up" if stick.y < 0 else "move_down")
	for action in movement:
		if action not in next:
			Input.action_release(action)
	for action in next:
		if action not in movement:
			Input.action_press(action)
	movement = next


func _open_wheel() -> void:
	wheel_open = true
	_select_at(skill_point)
	queue_redraw()


func _close_wheel() -> void:
	wheel_open = false
	focused_skill = -1
	skill_time = 0.0


func _select_at(point: Vector2) -> void:
	var delta := point - center("skill")
	focused_skill = -1
	if delta.length() < 46.0 or delta.length() > WHEEL_RADIUS + 54.0:
		return
	var closest := 0.34
	for index in Game.SKILL_ICONS.size():
		var target := wheel_point(index) - center("skill")
		var angle := absf(delta.angle_to(target))
		if angle < closest:
			focused_skill = index
			closest = angle


func _release_all() -> void:
	if "jump" in fingers.values():
		Input.action_release("jump")
	if "craft" in fingers.values():
		Input.action_release("interact")
	fingers.clear()
	stick = Vector2.ZERO
	_update_move_actions()
	_close_wheel()


func _exit_tree() -> void:
	_release_all()


func _draw() -> void:
	if not playing:
		return
	var origin := center("move")
	draw_circle(origin, STICK_RADIUS + 2, Color("#140e0b5d"), true, -1.0, true)
	draw_circle(origin, STICK_RADIUS, Color("#2f261973"), true, -1.0, true)
	draw_arc(origin, STICK_RADIUS, 0, TAU, 48, Color("#deb98390"), 2, true)
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if direction.y == 0 or on_ladder:
			var tip: Vector2 = origin + direction * 51
			var side: Vector2 = direction.orthogonal() * 4
			draw_colored_polygon(PackedVector2Array([tip, tip - direction * 7 + side,
				tip - direction * 7 - side]), MINT if direction.y != 0 else CREAM)
	var knob := origin + stick * 0.57
	draw_circle(knob + Vector2(0, 3), 25, Color("#1b1514a8"), true, -1.0, true)
	draw_circle(knob, 23, Color("#b88d60d9"), true, -1.0, true)
	draw_arc(knob, 22, 0, TAU, 28, Color("#fff0c88c"), 2, true)

	if wheel_open:
		_draw_wheel()
		return
	_draw_button("jump", "jump", CREAM)
	_draw_button("attack", "attack", GOLD, player.combat.cooldown_fraction("attack"))
	_draw_button("skill", Game.SKILL_ICONS[Game.selected_skill], MINT,
		player.combat.cooldown_fraction(Game.SKILL_ICONS[Game.selected_skill]))
	_draw_button("ultimate", "ultimate", LILAC, player.combat.cooldown_fraction("ultimate"))
	if can_craft:
		_draw_button("craft", "craft", CREAM)
	_draw_button("pause", "pause", CREAM)
	if selected_flash > 0:
		var alpha := selected_flash / 0.4
		draw_arc(center("skill"), 36.0 + (1.0 - alpha) * 13.0, 0, TAU, 40, Color(MINT, alpha), 3, true)


func _draw_button(control: String, glyph: String, accent: Color, cooling := 0.0) -> void:
	var at := center(control)
	var radius: float = RADII[control]
	if control in fingers.values():
		radius *= 0.91
	_disc(at, radius, accent)
	Glyphs.draw(self, glyph, at, radius * 0.49, accent)
	if cooling > 0.0:
		draw_circle(at, radius - 4, Color("#18141183"), true, -1.0, true)
		draw_arc(at, radius - 3, -PI / 2, -PI / 2 + TAU * cooling, 36, accent, 3, true)


func _draw_wheel() -> void:
	var origin := center("skill")
	var reveal := clampf((skill_time - HOLD_TIME) / 0.12, 0.0, 1.0)
	draw_arc(origin, WHEEL_RADIUS, PI + 0.13, TAU - PI / 2.0 - 0.12,
		35, Color("#a0dbca78"), 5, true)
	for index in Game.SKILL_ICONS.size():
		var spot := origin.lerp(wheel_point(index), ease(reveal, 0.45))
		var selected := index == focused_skill
		var color := MINT if selected or index == Game.selected_skill else CREAM
		if selected:
			draw_line(origin, spot, Color("#a0dbca8a"), 4, true)
		_disc(spot, 43 if selected else 36, color, Color("#355343ee") if selected else INK)
		Glyphs.draw(self, Game.SKILL_ICONS[index], spot, 21, color)
	_disc(origin, 31, MINT)
	Glyphs.draw(self, Game.SKILL_ICONS[Game.selected_skill], origin, 15, MINT)


func _disc(at: Vector2, radius: float, accent: Color, fill := INK) -> void:
	draw_circle(at + Vector2(0, 3), radius + 1, Color("#170f0a58"), true, -1.0, true)
	draw_circle(at, radius, fill, true, -1.0, true)
	draw_arc(at, radius - 1, 0, TAU, 44, Color(accent, 0.75), 2, true)


func _notification(what: int) -> void:
	if not is_instance_valid(pause_panel):
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if Game.level_finished:
			get_tree().quit()
		elif get_tree().paused:
			_resume()
		else:
			_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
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
