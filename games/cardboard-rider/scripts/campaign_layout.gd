extends RefCounted

const SOURCE_LEVEL_COUNT := 100
const LEVEL_COUNT := 1000
const SPAWN := Vector2(220, 640)
const AREAS := [
	["Halaman Bengkel", "eccfa1", "8d9c70", "ffffff", "76503b", 0],
	["Hutan Lipatan", "adcbb1", "527984", "94c99f", "514954", 1],
	["Reruntuhan Kardus", "eab789", "a76361", "ffd3a5", "794d44", 2],
	["Kepulauan Awan", "a7cade", "7c98c2", "c4d8ff", "565779", 3],
	["Tebing Selotip", "f3c894", "b47e79", "ffcea3", "79534d", 4],
	["Taman Lampion", "b4c3bb", "597589", "d7c794", "554d61", 1],
	["Tambang Karton", "bd997e", "796078", "d4c5ba", "655162", 4],
	["Menara Angin", "bacaf0", "8c87b8", "c9c6ff", "595383", 3],
	["Benteng Lipatan", "efb5a2", "987390", "e9b4a9", "784f62", 2],
	["Puncak Imajinasi", "c8a9e1", "8273b1", "e8c8ff", "574a78", 3],
]
# ID, name, mini name, color, number of bolts, speed, attack rhythm, crest.
# Each chapter ends with a ground or air encounter. The next route gains its mini.
const BOSSES := [
	["box_king", "Raja Kardus", "Raja Mini", "bf6555", 2, 505.0, 2.25, 0],
	["sky_queen", "Ratu Layang", "Ratu Mini", "ae95df", 3, 435.0, 2.25, 1],
	["fold_golem", "Golem Lipatan", "Golem Mini", "9e724f", 3, 428.0, 2.38, 2],
	["cloud_whale", "Paus Awan", "Paus Mini", "7fa7cb", 4, 375.0, 2.5, 3],
	["tape_guard", "Jawara Selotip", "Jawara Mini", "ca895e", 4, 450.0, 2.28, 4],
	["lantern_moth", "Ngengat Lampion", "Lampion Mini", "db9b63", 5, 365.0, 2.40, 5],
	["mine_mole", "Tikus Tanah Karton", "Tikus Mini", "a581a3", 3, 555.0, 1.96, 6],
	["wind_dragon", "Naga Layang", "Naga Mini", "86b3a4", 5, 415.0, 2.17, 7],
	["fold_knight", "Ksatria Benteng", "Ksatria Mini", "b97c88", 4, 530.0, 2.20, 8],
	["imagination_owl", "Burung Hantu Imajinasi", "Hantu Mini", "ba91e3", 6, 395.0, 2.35, 9],
]
const OUTPOSTS := [
	["spring_foreman", "Mandor Pegas", "Mandor Mini", "dbad67", 2, 370.0, 2.65, 10],
	["bark_beetle", "Kumbang Penjaga", "Kumbang Mini", "86ad6d", 2, 390.0, 2.60, 11],
	["ruin_bat", "Kelelawar Reruntuhan", "Kelelawar Mini", "bd8d83", 3, 335.0, 2.55, 12],
	["cloud_crab", "Kepiting Awan", "Kepiting Mini", "a6bce3", 3, 390.0, 2.55, 13],
	["cliff_hawk", "Elang Tebing", "Elang Mini", "cb9271", 3, 370.0, 2.48, 14],
	["lantern_turtle", "Kura-Kura Lampion", "Kura-Kura Mini", "cbae67", 3, 421.0, 2.48, 15],
	["mine_owl", "Burung Hantu Tambang", "Burung Hantu Mini", "bb9eb5", 4, 356.0, 2.45, 16],
	["tower_bull", "Banteng Menara", "Banteng Mini", "91b0b1", 3, 460.0, 2.40, 17],
	["paper_wasp", "Tawon Benteng", "Tawon Mini", "d9a96f", 4, 379.0, 2.35, 18],
	["crest_lion", "Singa Puncak", "Singa Mini", "d1a0df", 4, 454.0, 2.32, 19],
]
const GROUND_ROSTER := ["sprout", "beetle", "hopper"]
const FLIGHT_OFFSETS := {"kite": 104.0, "dart": 92.0}


static func chapter(level: int) -> int:
	return ((clampi(level, 1, LEVEL_COUNT) - 1) % SOURCE_LEVEL_COUNT) / 10


static func boss_kind(level: int) -> String:
	if level <= 0 or level > LEVEL_COUNT or level % 5 != 0:
		return ""
	return BOSSES[chapter(level)][0] if level % 10 == 0 else OUTPOSTS[chapter(level)][0]


static func is_outpost(level: int) -> bool:
	return level % 10 == 5 and not boss_kind(level).is_empty()


static func mini_kind(boss: String) -> String:
	match boss:
		"box_king": return "mini_king"
		"sky_queen": return "mini_queen"
	return "mini_" + boss


static func boss_index(kind: String) -> int:
	for i in BOSSES.size():
		var id: String = BOSSES[i][0]
		if kind == id or kind == mini_kind(id):
			return i
	return -1


static func outpost_index(kind: String) -> int:
	for i in OUTPOSTS.size():
		var id: String = OUTPOSTS[i][0]
		if kind == id or kind == mini_kind(id):
			return i
	return -1


static func is_airborne(kind: String) -> bool:
	var index := boss_index(kind)
	var outpost := outpost_index(kind)
	return FLIGHT_OFFSETS.has(kind) or (index >= 0 and index % 2 == 1) or (outpost > 0 and outpost % 2 == 0)


static func build(level: int) -> Dictionary:
	var block := chapter(level)
	if level % 10 == 0:
		return _arena(block, (level - 1) / SOURCE_LEVEL_COUNT)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9647 + level * 9091
	var ground: Array[Rect2] = []
	var platforms: Array[Rect2] = []
	var ladders: Array[Vector3] = []
	var enemies: Array[Dictionary] = []
	var roster := _roster(level)
	var steps := _heights(level)
	var x := 0.0
	var checkpoint := SPAWN
	for section in steps.size():
		var width := float(rng.randi_range(13, 17) * 64)
		var top: float = steps[section]
		if section > 0 and top < ground[-1].position.y - 78.0:
			var previous := ground[-1]
			ladders.append(Vector3(lerpf(previous.end.x, x, .46), top - 30.0, previous.position.y))
		ground.append(Rect2(x, top, width, 940 - top))
		var platform_y := top - rng.randi_range(5, 6) * 16.0
		var platform_x := x + rng.randi_range(3, 5) * 64.0
		platforms.append(Rect2(platform_x, platform_y, 192 + (section % 3) * 48, 32))
		if level >= 14 and section % 2 == 0:
			platforms.append(Rect2(platform_x + 225, platform_y - 76, 176, 32))
		if section > 0 and section < steps.size() - 1:
			var kind: String = roster[(section + level) % roster.size()]
			if section == 1 and not boss_kind(level - 1).is_empty():
				kind = mini_kind(boss_kind(level - 1))
			elif level == 11 and section == 2:
				kind = "shield"
			elif level == 21 and section == 2:
				kind = "dart"
			var offset: float = FLIGHT_OFFSETS.get(kind, 110.0 if is_airborne(kind) else 0.0)
			var encounter := _enemy(kind, x + width * 0.66, top - offset, 105.0)
			if level >= 7 and section == 2 and level % 5 != 1:
				var weak := level % 3
				encounter["weak"] = weak
				encounter["locked"] = level % 4 == 3
				encounter["blocked"] = (0b111 ^ (1 << weak)) if encounter.locked else (1 << ((weak + 1) % 3))
			enemies.append(encounter)
		if section == steps.size() / 2:
			checkpoint = Vector2(x + 120, top)
		x += width
		if section < steps.size() - 1:
			x += rng.randi_range(70, 105)
	var arena := {}
	if is_outpost(level):
		var floor_y := steps[-1]
		var guard := boss_kind(level)
		var last := ground[-1]
		last.size.x += 1536.0
		ground[-1] = last
		checkpoint = Vector2(x + 118.0, floor_y)
		var arena_air := is_airborne(guard)
		arena = {"point": Vector2(x + 720.0, floor_y), "airy": arena_air}
		platforms.append_array(_dodge_decks(arena.point, arena_air))
		enemies.append(_enemy(guard, x + 720.0, floor_y - (138.0 if arena_air else 0.0), 210.0))
		x += 1536.0
	return {"width": x, "ground": ground, "platforms": platforms, "ladders": ladders,
		"enemies": enemies, "checkpoint": checkpoint, "exit": Vector2(x - 210, steps[-1]), "arena": arena}


static func _heights(level: int) -> Array[float]:
	var delta := float((level / 10) % 3) * 12.0
	match level % 10:
		2, 6: return [640.0, 592.0, 532.0, 468.0 - delta * .5, 410.0 - delta, 360.0 - delta]
		3, 7: return [640.0, 586.0, 524.0, 464.0, 520.0 + delta, 565.0 + delta, 506.0 + delta]
		4, 8: return [640.0, 590.0, 370.0 - delta, 314.0 - delta, 120.0 - delta, 170.0 - delta]
		5, 9: return [640.0, 690.0, 637.0, 575.0, 525.0 - delta, 565.0 - delta, 509.0 - delta]
		_: return [640.0, 576.0, 520.0, 325.0 - delta, 265.0 - delta, 308.0 - delta]


static func _roster(level: int) -> Array:
	var block := chapter(level)
	var roster := GROUND_ROSTER.duplicate()
	roster.append("kite")
	if block >= 1:
		roster.append("shield")
	if block >= 2:
		roster.append("dart")
	for previous in range(maxi(0, block - 2), block):
		roster.append(mini_kind(BOSSES[previous][0]))
	if level % 10 >= 6:
		roster.append(mini_kind(OUTPOSTS[block][0]))
	return roster


static func _arena(block: int, chapter_cycle: int) -> Dictionary:
	var airy := block % 2 == 1
	var extension := 64.0 * chapter_cycle
	var center := Vector2(3080 + extension, 640)
	var decks := _dodge_decks(center, airy)
	if block >= 2:
		decks.append(Rect2(1830, 544, 218, 32))
		decks.append(Rect2(3860 + extension, 534 - block * 2.0, 208, 32))
	return {
		"width": 4800.0 + extension, "ground": [Rect2(0, 640, 4800 + extension, 300)], "platforms": decks, "ladders": [],
		"enemies": [_enemy("beetle", 1050, 640, 180), _enemy("kite", 1700, 548, 150),
			_enemy(BOSSES[block][0], center.x, 500 if airy else 640, 390)],
		"checkpoint": Vector2(2320 + extension, 640), "exit": Vector2(4580 + extension, 640),
		"arena": {"point": center, "airy": airy},
	}


static func _dodge_decks(center: Vector2, airy: bool) -> Array[Rect2]:
	var decks: Array[Rect2] = []
	var lift := 83.0 if airy else 73.0
	for side in [-1.0, 1.0]:
		# Low steps evade a floor wave. The side decks give a height and cover choice.
		decks.append(Rect2(center + Vector2(side * 290.0 - 70.0, -lift), Vector2(140, 24)))
		decks.append(Rect2(center + Vector2(side * 397.0 - 80.0, -lift - 64.0), Vector2(160, 24)))
		decks.append(Rect2(center + Vector2(side * 495.0 - 70.0, -lift - 112.0), Vector2(140, 24)))
	return decks


static func _enemy(kind: String, x: float, y: float, roam: float) -> Dictionary:
	return {"kind": kind, "position": Vector2(x, y), "roam": roam}
