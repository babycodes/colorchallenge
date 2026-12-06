extends Node
## Global run state: shards, armor stage, hearts, checkpoint, save/load.

signal shards_changed(total: int)
signal stage_changed(stage: int)
signal hearts_changed(hearts: int)
signal message_requested(text: String)
signal checkpoint_activated(position: Vector2)

const Routes := preload("res://scripts/routes.gd")
const SKILL_ICONS := ["dash", "slam", "shield"]
const SAVE_PATH := "user://save_kardus.json"
const STAGE_NAMES := ["Anak biasa", "Pelindung", "Armor dada", "Helm", "Kostum lengkap"]
const STAGE_THRESHOLDS := [0, 3, 6, 9, 12]
const MAX_STAGE := 4

var shards := 0
var collected_shards: Array[String] = []
var armor_stage := 0
var hearts := 3
var max_hearts := 3
var checkpoint_pos := Vector2(220, 640)
var level := 1
var selected_skill := 0
var level_finished := false
var spawn_pos := Vector2(220, 640)


func _ready() -> void:
	_register_inputs()
	load_game()


func _register_inputs() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_Z])
	_add_action("attack", [KEY_J])
	_add_action("skill", [KEY_K])
	_add_action("ultimate", [KEY_L])
	_add_action("interact", [KEY_E, KEY_ENTER])
	_add_action("respawn", [KEY_R])
	_add_action("restart_run", [KEY_F2])
	_add_action("toggle_fullscreen", [KEY_F11])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for keycode in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var mode := DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event.is_action_pressed("restart_run"):
		restart_run()


# ---------------------------------------------------------------------------
# Progression
# ---------------------------------------------------------------------------
func collect_shard(id := "") -> void:
	if id != "" and collected_shards.has(id):
		return
	if id != "":
		collected_shards.append(id)
	shards += 1
	shards_changed.emit(shards)
	message_requested.emit("Serpihan kardus: %d" % shards)
	save_game()


func is_shard_collected(id: String) -> bool:
	return collected_shards.has(id)


func next_threshold() -> int:
	if armor_stage >= MAX_STAGE:
		return -1
	return STAGE_THRESHOLDS[armor_stage + 1]


func can_advance() -> bool:
	return armor_stage < MAX_STAGE and shards >= STAGE_THRESHOLDS[armor_stage + 1]


func advance_stage() -> bool:
	if not can_advance():
		return false
	armor_stage += 1
	stage_changed.emit(armor_stage)
	message_requested.emit("Kostum naik: %s" % STAGE_NAMES[armor_stage])
	save_game()
	return true


func stage_name() -> String:
	return STAGE_NAMES[clampi(armor_stage, 0, MAX_STAGE)]


# ---------------------------------------------------------------------------
# Health / checkpoint
# ---------------------------------------------------------------------------
func damage_player(amount := 1) -> int:
	hearts = maxi(0, hearts - amount)
	hearts_changed.emit(hearts)
	return hearts


func reset_hearts() -> void:
	hearts = max_hearts
	hearts_changed.emit(hearts)


func activate_checkpoint(pos: Vector2) -> void:
	if checkpoint_pos.distance_to(pos) < 4.0:
		return
	checkpoint_pos = pos
	checkpoint_activated.emit(pos)
	message_requested.emit("Checkpoint aktif")
	save_game()


func finish_level() -> void:
	if level_finished:
		return
	level_finished = true
	save_game()


func next_level() -> void:
	if not level_finished or level >= Routes.MAX_LEVEL:
		return
	level += 1
	level_finished = false
	checkpoint_pos = spawn_pos
	collected_shards.clear()
	hearts = max_hearts
	save_game()
	get_tree().reload_current_scene()


# ---------------------------------------------------------------------------
# Save / load
# ---------------------------------------------------------------------------
func save_game() -> void:
	var data := {
		"level": level,
		"skill": selected_skill,
		"finished": level_finished,
		"shards": shards,
		"collected": collected_shards,
		"armor_stage": armor_stage,
		"checkpoint": [checkpoint_pos.x, checkpoint_pos.y],
	}
	var staging := SAVE_PATH + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.flush()
		var write_error := file.get_error()
		file.close()
		if write_error == OK:
			DirAccess.rename_absolute(staging, SAVE_PATH)


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	level = clampi(int(data.get("level", 1)), 1, Routes.MAX_LEVEL)
	selected_skill = clampi(int(data.get("skill", 0)), 0, SKILL_ICONS.size() - 1)
	level_finished = data.get("finished", false) == true
	shards = int(data.get("shards", 0))
	collected_shards.clear()
	var collected: Variant = data.get("collected", [])
	if typeof(collected) == TYPE_ARRAY:
		for id in collected:
			collected_shards.append(str(id))
	armor_stage = clampi(int(data.get("armor_stage", 0)), 0, MAX_STAGE)
	hearts = max_hearts
	var cp: Variant = data.get("checkpoint", [220, 640])
	if typeof(cp) == TYPE_ARRAY and cp.size() == 2:
		checkpoint_pos = Vector2(float(cp[0]), float(cp[1]))


func restart_run() -> void:
	level = 1
	selected_skill = 0
	shards = 0
	collected_shards.clear()
	armor_stage = 0
	hearts = max_hearts
	checkpoint_pos = spawn_pos
	level_finished = false
	shards_changed.emit(shards)
	stage_changed.emit(armor_stage)
	hearts_changed.emit(hearts)
	message_requested.emit("Mulai ulang")
	save_game()
	get_tree().reload_current_scene()
