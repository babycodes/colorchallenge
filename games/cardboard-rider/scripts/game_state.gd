extends Node
const Campaign := preload("res://scripts/campaign_layout.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")
const Skills := preload("res://scripts/skill_catalog.gd")
const PickupScript := preload("res://scripts/pickup.gd")

signal shards_changed(total: int)
signal suit_changed
signal vitals_changed(half_hearts: int, armor: int)
signal message_requested(text: String)
signal checkpoint_activated(position: Vector2)
signal respawn_requested
signal confirm_requested(text: String)
signal confirm_cleared
signal buffs_changed
signal loadout_changed
signal skill_earned(id: int)

const DISPLAY_SETTINGS_PATH := "user://display.cfg"
const SAVE_PATH := "user://save_kardus.json"
const LAYOUT_VERSION := 3
const MAX_HEARTS := 3
const MAX_ARMOR := 5
const CONFIRM_WINDOW_MS := 2500
const ULTIMATE_COST := 5
const DRAGON_ULT_COST := 2
const VOID_COST := 20
const MAX_STACKS := 99
var shards := 0
var collected_shards: Array[String] = []
var suit_ready := false
var recovery_mode := false
var element := Suit.FIRE
var active_kit := 0
var unlocked_kits: Array[int] = [0]
var loadout: Array[int] = [0]
var half_hearts := MAX_HEARTS * 2
var max_hearts := MAX_HEARTS
var permanent_double := false
var double_timer := 0.0
var portal_stacks := 0
var dragon_stacks := 0
var armor := 0
var checkpoint_pos := Vector2(220, 640)
var level_finished := false
var level_number := 1
var campaign_finished := false
var replay_mode := false
var transitioning := false
var preview_run := false
var spawn_pos := Vector2(220, 640)
var save_path := SAVE_PATH
var pending_confirm := ""
var confirm_until := 0


func _ready() -> void:
	_register_inputs()
	if OS.has_feature("android"):
		# Render at the artwork's 1280×720 resolution on high-density phones.
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var settings := ConfigFile.new()
	settings.load(DISPLAY_SETTINGS_PATH)
	Engine.max_fps = 30 if settings.get_value("display", "fps", 60) == 30 else 60
	if OS.get_environment("KARDUS_TEST") == "1":
		save_path = "user://cardboard_rider_smoke_%d.json" % OS.get_process_id()
	var preview := OS.get_environment("KARDUS_PREVIEW_LEVEL")
	if preview.is_valid_int() and OS.get_environment("KARDUS_TEST") != "1":
		preview_run = true
		level_number = clampi(int(preview), 1, Campaign.LEVEL_COUNT)
		_restore_skills({}, false)
		if level_number > 1:
			collected_shards.assign(Suit.PART_IDS.keys())
			shards = collected_shards.size()
			suit_ready = true
			armor = MAX_ARMOR
		return
	load_game()


func toggle_frame_rate() -> void:
	Engine.max_fps = 30 if Engine.max_fps == 60 else 60
	var settings := ConfigFile.new()
	settings.set_value("display", "fps", Engine.max_fps)
	settings.save(DISPLAY_SETTINGS_PATH)


func _register_inputs() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_Z])
	_add_action("jump_up", [KEY_UP])
	_add_action("interact", [KEY_E, KEY_ENTER])
	_add_action("element_power", [KEY_J])
	_add_action("cycle_element", [KEY_U])
	_add_action("ultimate", [KEY_K])
	_add_action("stealth", [KEY_C])
	_add_action("void", [KEY_F])
	_add_action("blue_fox", [KEY_G])
	_add_action("dragon_pincer", [KEY_V])
	_add_mouse_action("primary_attack", MOUSE_BUTTON_LEFT)
	_add_action("respawn", [KEY_R])
	_add_action("restart_run", [KEY_F2])
	_add_action("toggle_fullscreen", [KEY_F11])


func _add_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for keycode in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo() and level_finished:
		advance_level()
	if event.is_action_pressed("toggle_fullscreen"):
		var mode := DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event.is_action_pressed("respawn"):
		_request_confirm("respawn")
	if event.is_action_pressed("restart_run"):
		_request_confirm("restart")


func _request_confirm(action: String) -> void:
	if pending_confirm == action and Time.get_ticks_msec() <= confirm_until:
		pending_confirm = ""
		confirm_cleared.emit()
		if action == "respawn":
			message_requested.emit("Kembali ke checkpoint")
			respawn_requested.emit()
		else:
			restart_run()
		return
	pending_confirm = action
	confirm_until = Time.get_ticks_msec() + CONFIRM_WINDOW_MS
	if action == "respawn":
		confirm_requested.emit("Tekan R sekali lagi untuk respawn ke checkpoint")
	else:
		confirm_requested.emit("Tekan F2 sekali lagi untuk mulai ulang (progres dihapus)")


func _process(delta: float) -> void:
	if pending_confirm != "" and Time.get_ticks_msec() > confirm_until:
		pending_confirm = ""
		confirm_cleared.emit()
	if double_timer > 0.0:
		double_timer = maxf(0.0, double_timer - delta)
		if double_timer == 0.0 and not permanent_double:
			buffs_changed.emit()


# ---------------------------------------------------------------------------
# Progression
# ---------------------------------------------------------------------------
func collect_shard(id: String) -> bool:
	if collected_shards.has(id):
		return false
	collected_shards.append(id)
	shards += 1
	shards_changed.emit(shards)
	suit_changed.emit()
	message_requested.emit("%s ditemukan" % Suit.PART_NAMES[Suit.PART_IDS[id]] if Suit.PART_IDS.has(id) else "Serpihan kardus ditemukan")
	if recovery_mode and part_mask() == Suit.FULL:
		recovery_mode = false
		suit_ready = true
		armor = MAX_ARMOR
		suit_changed.emit()
		vitals_changed.emit(half_hearts, armor)
		message_requested.emit("Kostum pulih! Skill dan ultimate siap dipakai.")
	save_game()
	return true


func is_shard_collected(id: String) -> bool:
	return collected_shards.has(id)


func part_mask() -> int:
	return Suit.mask(collected_shards)


func part_count() -> int:
	var count := 0
	for slot in Suit.PART_NAMES.size():
		if part_mask() & (1 << slot):
			count += 1
	return count


func assemble_suit() -> bool:
	if suit_ready or part_mask() != Suit.FULL:
		return false
	suit_ready = true
	recovery_mode = false
	armor = MAX_ARMOR
	suit_changed.emit()
	vitals_changed.emit(half_hearts, armor)
	message_requested.emit("Kostum lengkap! Skill Api dan ultimate siap dipakai.")
	save_game()
	return true


func cycle_element() -> void:
	if loadout.size() > 1:
		select_kit(loadout[(loadout.find(active_kit) + 1) % loadout.size()])


func select_kit(id: int) -> bool:
	if not loadout.has(id):
		return false
	if active_skill_id() == id and active_kit == id:
		return true
	_set_active_kit(id)
	message_requested.emit("Jurus %s aktif" % Skills.title(id))
	save_game()
	return true


func active_skill_id() -> int:
	return active_kit if Skills.element(active_kit) == element else Skills.legacy_id(element)


func set_kit_carried(id: int, carried: bool) -> bool:
	if not unlocked_kits.has(id) or loadout.has(id) == carried:
		return false
	if carried:
		if loadout.size() >= Skills.MAX_CARRIED:
			return false
		loadout.append(id)
	else:
		if loadout.size() <= 1:
			return false
		loadout.erase(id)
		if active_kit == id:
			_set_active_kit(loadout[0])
	loadout_changed.emit()
	save_game()
	return true


func award_boss_skill() -> int:
	if level_number % 10 != 0:
		return -1
	var id := level_number / 10
	if id < 1 or id > Skills.LAST_ID or unlocked_kits.has(id):
		return -1
	unlocked_kits.append(id)
	unlocked_kits.sort()
	if loadout.size() < Skills.MAX_CARRIED:
		loadout.append(id)
	loadout_changed.emit()
	save_game()
	skill_earned.emit(id)
	return id


func _set_active_kit(id: int) -> void:
	active_kit = id
	element = Skills.element(id)
	suit_changed.emit()


# ---------------------------------------------------------------------------
# Health / checkpoint
# ---------------------------------------------------------------------------
func damage_player() -> int:
	if armor > 0:
		armor -= 1
		if armor == 0 and suit_ready:
			_break_suit()
	else:
		half_hearts = maxi(0, half_hearts - 1)
	vitals_changed.emit(half_hearts, armor)
	return half_hearts


## The cardboard suit shatters: piece progress is lost and the player has to
## gather replacement parts (the stage spawns them over time).
func _break_suit() -> void:
	suit_ready = false
	recovery_mode = true
	collected_shards.clear()
	shards = 0
	max_hearts = MAX_HEARTS
	half_hearts = mini(half_hearts, max_hearts * 2)
	permanent_double = false
	double_timer = 0.0
	buffs_changed.emit()
	suit_changed.emit()
	shards_changed.emit(shards)
	message_requested.emit("Kostum kardus hancur! Kumpulkan bagiannya lagi")


func reset_health() -> void:
	half_hearts = max_hearts * 2
	armor = MAX_ARMOR if suit_ready else 0
	vitals_changed.emit(half_hearts, armor)


## One user half-heart is worth two cardboard plates. A heart pickup heals a
## half-heart; when health is full it converts into two armor plates instead.
func heal_player() -> void:
	if half_hearts < max_hearts * 2:
		half_hearts += 1
		vitals_changed.emit(half_hearts, armor)
		message_requested.emit("Nyawa bertambah")
	elif suit_ready and armor < MAX_ARMOR:
		var gained := mini(2, MAX_ARMOR - armor)
		armor += gained
		vitals_changed.emit(half_hearts, armor)
		message_requested.emit("Nyawa penuh: +%d pelindung" % gained)
	elif suit_ready:
		message_requested.emit("Nyawa dan pelindung sudah penuh")
	else:
		message_requested.emit("Nyawa sudah penuh")


func grant_rare_heart() -> void:
	max_hearts = mini(max_hearts + 1, 6)
	half_hearts = mini(max_hearts * 2, half_hearts + 2)
	vitals_changed.emit(half_hearts, armor)
	buffs_changed.emit()
	message_requested.emit("Hadiah bos: nyawa maksimal +1")


func grant_double(permanent: bool, seconds := 18.0) -> void:
	permanent_double = permanent_double or permanent
	double_timer = maxf(double_timer, seconds)
	buffs_changed.emit()
	message_requested.emit("Hadiah bos: tembakan ganda!" if permanent else "Tembakan ganda untuk sementara!")


func has_double_shot() -> bool:
	return permanent_double or double_timer > 0.0


## Kills feed the stack pool of the active Portal/Naga element.
func add_element_stack(amount := 1) -> void:
	if element == Suit.DRAGON:
		dragon_stacks = mini(MAX_STACKS, dragon_stacks + amount)
	elif element == Suit.PORTAL:
		portal_stacks = mini(MAX_STACKS, portal_stacks + amount)
	else:
		return
	buffs_changed.emit()


func can_use_ultimate() -> bool:
	return suit_ready and portal_stacks >= ULTIMATE_COST


func consume_ultimate() -> bool:
	if not can_use_ultimate():
		return false
	portal_stacks -= ULTIMATE_COST
	buffs_changed.emit()
	return true


func can_use_dragon_ult() -> bool:
	return suit_ready and dragon_stacks >= DRAGON_ULT_COST


func consume_dragon_ult() -> bool:
	if not can_use_dragon_ult():
		return false
	dragon_stacks -= DRAGON_ULT_COST
	buffs_changed.emit()
	return true


func can_use_void() -> bool:
	return suit_ready and portal_stacks >= VOID_COST


func consume_void() -> bool:
	if not can_use_void():
		return false
	portal_stacks -= VOID_COST
	buffs_changed.emit()
	return true


func drop_loot(world_position: Vector2, tier: String) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var kind := ""
	match tier:
		"boss":
			kind = "rare_heart" if randi() % 2 == 0 else "rare_double"
		"mini":
			kind = "double" if randi() % 2 == 0 else "heart"
		"tough":
			if randf() > 0.45:
				return
			kind = "double" if randi() % 2 == 0 else "heart"
		"basic":
			if randf() > 0.22:
				return
			kind = "double" if randi() % 2 == 0 else "heart"
		_:
			return
	var pickup = PickupScript.new()
	pickup.kind = kind
	pickup.position = world_position + Vector2(0, -36)
	scene.add_child(pickup)


func activate_checkpoint(pos: Vector2) -> void:
	if checkpoint_pos.distance_to(pos) < 4.0:
		return
	checkpoint_pos = pos
	reset_health()
	checkpoint_activated.emit(pos)
	message_requested.emit("Checkpoint aktif")
	save_game()


func finish_level() -> void:
	if level_finished:
		return
	level_finished = true
	if level_number == Campaign.LEVEL_COUNT:
		campaign_finished = true
		save_game()


func advance_level() -> bool:
	if transitioning or not level_finished or level_number >= Campaign.LEVEL_COUNT:
		return false
	transitioning = true
	level_number += 1
	pending_confirm = ""
	checkpoint_pos = spawn_pos
	save_game()
	get_tree().call_deferred("reload_current_scene")
	return true


func replay_level(target: int) -> bool:
	if not campaign_finished or transitioning or target < 1 or target > Campaign.LEVEL_COUNT:
		return false
	transitioning = true
	replay_mode = true
	level_finished = false
	level_number = target
	pending_confirm = ""
	checkpoint_pos = spawn_pos
	if not suit_ready:
		collected_shards.assign(Suit.PART_IDS.keys())
		shards = collected_shards.size()
		suit_ready = true
		recovery_mode = false
	reset_health()
	get_tree().paused = false
	save_game()
	get_tree().call_deferred("reload_current_scene")
	return true


# ---------------------------------------------------------------------------
# Save / load
# ---------------------------------------------------------------------------
func save_game() -> void:
	if preview_run:
		return
	var data := {
		"shards": shards,
		"collected": collected_shards,
		"suit_ready": suit_ready,
		"recovery": recovery_mode,
		"max_hearts": max_hearts,
		"permanent_double": permanent_double,
		"stacks": portal_stacks,
		"dragon_stacks": dragon_stacks,
		"element": element,
		"active_skill": active_kit,
		"unlocked_skills": unlocked_kits,
		"loadout": loadout,
		"replay_mode": replay_mode,
		"level": level_number,
		"campaign_finished": campaign_finished,
		"layout_version": LAYOUT_VERSION,
		"checkpoint": [checkpoint_pos.x, checkpoint_pos.y],
	}
	var staging := save_path + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.flush()
		var result := file.get_error()
		file.close()
		if result == OK:
			DirAccess.rename_absolute(staging, save_path)


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if data.has("armor_stage") and not data.has("layout_version"):
		_migrate_super_game_prototype(data)
		return
	shards = int(data.get("shards", 0))
	collected_shards.clear()
	var collected: Variant = data.get("collected", [])
	if typeof(collected) == TYPE_ARRAY:
		for id in collected:
			collected_shards.append(str(id))
	suit_ready = data.get("suit_ready", false) == true and part_mask() == Suit.FULL
	recovery_mode = data.get("recovery", false) == true and not suit_ready
	max_hearts = clampi(int(data.get("max_hearts", MAX_HEARTS)), MAX_HEARTS, 6) if suit_ready else MAX_HEARTS
	permanent_double = data.get("permanent_double", false) == true and suit_ready
	portal_stacks = clampi(int(data.get("stacks", 0)), 0, MAX_STACKS)
	dragon_stacks = clampi(int(data.get("dragon_stacks", 0)), 0, MAX_STACKS)
	double_timer = 0.0
	half_hearts = max_hearts * 2
	armor = MAX_ARMOR if suit_ready else 0
	level_number = clampi(int(data.get("level", 1)), 1, Campaign.LEVEL_COUNT)
	var completed: bool = data.get("campaign_finished", false) == true
	replay_mode = data.get("replay_mode", false) == true
	campaign_finished = completed and (level_number == Campaign.LEVEL_COUNT or replay_mode)
	replay_mode = replay_mode and campaign_finished
	# Older campaigns stopped at either level 20 or 25.
	if level_number in [20, 25] and completed and not replay_mode:
		level_number += 1
		checkpoint_pos = spawn_pos
		_restore_skills(data, false)
		return
	_restore_skills(data, campaign_finished)
	var saved_layout := int(data.get("layout_version", 1))
	if (level_number > 1 and saved_layout < 2) or (Campaign.is_outpost(level_number) and saved_layout < LAYOUT_VERSION):
		checkpoint_pos = spawn_pos
		return
	var cp: Variant = data.get("checkpoint", [spawn_pos.x, spawn_pos.y])
	if typeof(cp) == TYPE_ARRAY and cp.size() == 2:
		checkpoint_pos = Vector2(float(cp[0]), float(cp[1]))


func _restore_skills(data: Dictionary, completed: bool) -> void:
	var owned: Variant = data.get("unlocked_skills")
	unlocked_kits.assign([0])
	if owned is Array:
		for value in owned:
			if value is int or value is float:
				var id := int(value)
				if id >= 1 and id <= Skills.LAST_ID and not unlocked_kits.has(id):
					unlocked_kits.append(id)
	else:
		# Saves from before boss rewards get credit for bosses they already passed.
		var last := Skills.LAST_ID if completed else (level_number - 1) / 10
		for id in range(1, last + 1):
			unlocked_kits.append(id)
	unlocked_kits.sort()
	var selected := int(data.get("active_skill", Skills.legacy_id(int(data.get("element", Suit.FIRE)))))
	var saved_loadout: Variant = data.get("loadout")
	loadout.clear()
	if saved_loadout is Array:
		for value in saved_loadout:
			if loadout.size() >= Skills.MAX_CARRIED:
				break
			if value is int or value is float:
				var id := int(value)
				if unlocked_kits.has(id) and not loadout.has(id):
					loadout.append(id)
	if loadout.is_empty():
		if selected != 0 and unlocked_kits.has(selected):
			loadout.append(selected)
		for id in unlocked_kits:
			if loadout.size() >= Skills.MAX_CARRIED:
				break
			if not loadout.has(id):
				loadout.append(id)
	_set_active_kit(selected if loadout.has(selected) else loadout[0])
	loadout_changed.emit()


func _migrate_super_game_prototype(data: Dictionary) -> void:
	# The prototype used different maps and numbered armor. Carry the level,
	# but spawn at the start of its campaign route and rebuild the costume state.
	level_number = clampi(int(data.get("level", 1)), 1, Campaign.LEVEL_COUNT)
	checkpoint_pos = spawn_pos
	campaign_finished = false
	replay_mode = false
	level_finished = false
	collected_shards.clear()
	suit_ready = int(data.get("armor_stage", 0)) > 0
	if suit_ready:
		collected_shards.assign(Suit.PART_IDS.keys())
	elif level_number == 1 and data.get("collected") is Array:
		for piece in data.collected:
			if Suit.PART_IDS.has(piece) and not collected_shards.has(piece):
				collected_shards.append(piece)
	shards = collected_shards.size()
	recovery_mode = level_number > 1 and not suit_ready
	_restore_skills({}, false)
	reset_health()
	save_game()


func restart_run() -> void:
	shards = 0
	collected_shards.clear()
	suit_ready = false
	recovery_mode = false
	max_hearts = MAX_HEARTS
	permanent_double = false
	double_timer = 0.0
	portal_stacks = 0
	dragon_stacks = 0
	level_number = 1
	campaign_finished = false
	replay_mode = false
	_restore_skills({}, false)
	half_hearts = max_hearts * 2
	armor = MAX_ARMOR if suit_ready else 0
	checkpoint_pos = spawn_pos
	level_finished = false
	shards_changed.emit(shards)
	suit_changed.emit()
	vitals_changed.emit(half_hearts, armor)
	message_requested.emit("Mulai ulang")
	save_game()
	get_tree().reload_current_scene()
