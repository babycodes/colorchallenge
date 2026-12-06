extends RefCounted

const FIRE := 0
const ICE := 1
const WIND := 2
const PORTAL := 3
const DRAGON := 4
const LIGHT := 5
const PART_NAMES := ["Tangan kiri", "Tangan kanan", "Kaki kiri", "Kaki kanan", "Kepala"]
const ELEMENT_NAMES := ["Api", "Es", "Angin", "Portal", "Naga", "Cahaya"]
const COLORS := [Color("#fa7856"), Color("#73dcfa"), Color("#a4e58d"), Color("#b18cff"), Color("#ffb347"), Color("#fff39a")]
const FULL := 0b11111

# Keep IDs tied to the existing save format. They are stable even when level art moves.
const PART_IDS := {
	"shard_360_600": 0,
	"shard_700_544": 1,
	"shard_1310_590": 2,
	"shard_2200_400": 4,
	"boot_right_yard": 3,
}


static func mask(ids: Array[String]) -> int:
	var result := 0
	for id in ids:
		if PART_IDS.has(id):
			result |= 1 << int(PART_IDS[id])
	return result
