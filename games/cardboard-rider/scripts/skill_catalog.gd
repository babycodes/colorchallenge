extends RefCounted

const Suit := preload("res://scripts/cardboard_suit.gd")
const LAST_ID := 100
const MAX_CARRIED := 5

enum Pattern { BOLT, FAN, RING, PILLAR, WAVE, GUARD, STRIKE, HALO, FIELD, DUET }

# Name, base combat element, hue, and the two names for each family's techniques.
const FAMILIES := [
	["Api", Suit.FIRE, "#fa7856", "Bola Api", "Kobaran Raja"],
	["Es", Suit.ICE, "#73dcfa", "Kristal Es", "Badai Beku"],
	["Angin", Suit.WIND, "#a4e58d", "Jurus Angin", "Pusaran Langit"],
	["Portal", Suit.PORTAL, "#b18cff", "Serangan Portal", "Gerbang Dimensi"],
	["Naga", Suit.DRAGON, "#ffb347", "Napas Naga", "Naga Besar"],
	["Cahaya", Suit.LIGHT, "#fff39a", "Sinar Surya", "Matahari Kedua"],
	["Batu", Suit.FIRE, "#dcac89", "Batu Lipat", "Runtuhan Karton"],
	["Petir", Suit.LIGHT, "#f5de70", "Kilat Rantai", "Badai Tegangan"],
	["Arus", Suit.ICE, "#68b3ef", "Arus Kertas", "Gelombang Pasang"],
	["Rimba", Suit.WIND, "#62d6a1", "Sulur Rimba", "Kanopi Berduri"],
	["Gema", Suit.PORTAL, "#ed8dcd", "Gema Lipatan", "Panggung Gema"],
]
const DISCIPLINES := [
	["Penembak", "Tembakan lurus", Pattern.BOLT],
	["Penyebar", "Serangan kipas", Pattern.FAN],
	["Pengendali", "Ledakan di sekitar pemain", Pattern.RING],
	["Pembidik", "Pilar di depan pemain", Pattern.PILLAR],
	["Pendorong", "Gelombang rendah dan lebar", Pattern.WAVE],
	["Pelindung", "Menahan satu serangan", Pattern.GUARD],
	["Penyergap", "Ledakan bulat di depan pemain", Pattern.STRIKE],
	["Penyokong", "Menyerang sambil memulihkan nyawa atau armor", Pattern.HALO],
	["Pengepung", "Zona yang menyerang berulang", Pattern.FIELD],
	["Serangan Ganda", "Dua serangan berurutan", Pattern.DUET],
]


static func family(id: int) -> int:
	return 0 if id == 0 else (id - 1) % 10 + 1


static func tier(id: int) -> int:
	return 0 if id == 0 else (id - 1) / 10


static func element(id: int) -> int:
	return FAMILIES[family(id)][1]


static func color(id: int) -> Color:
	return Color(FAMILIES[family(id)][2]).lightened(tier(id) * 0.025)


static func family_name(id: int) -> String:
	return FAMILIES[family(id)][0]


static func title(id: int) -> String:
	return _name(id, 3)


static func ultimate_name(id: int) -> String:
	return _name(id, 4)


static func _name(id: int, column: int) -> String:
	var name: String = FAMILIES[family(id)][column]
	return name if tier(id) == 0 else "%s · %s" % [name, specialty(id)]


static func specialty(id: int) -> String:
	if id <= Suit.LIGHT:
		return ["Penembak", "Pengendali", "Pendorong", "Penyergap", "Penyebar", "Pembidik"][id]
	return DISCIPLINES[_discipline(id)][0]


static func description(id: int, ultimate: bool) -> String:
	if ultimate and id == Suit.PORTAL:
		return "Tarik musuh ke dimensi lain · 5 stack Portal"
	if ultimate and id == Suit.DRAGON:
		return "Berubah jadi Naga Besar · 2 stack Naga"
	if not ultimate and id <= Suit.LIGHT:
		return ["Proyektil api", "Membekukan musuh", "Dorongan angin dan loncat tambahan",
			"Serang dari portal di depan", "Semburan Naga", "Sinar cahaya jarak jauh"][id]
	var action: String = DISCIPLINES[pattern(id, ultimate)][1]
	return action + " · jeda 14 detik" if ultimate else action


static func pattern(id: int, ultimate: bool) -> int:
	if not ultimate:
		return _discipline(id)
	return (3 * _discipline(id) + 2 * family(id) + 2) % DISCIPLINES.size()


static func _discipline(id: int) -> int:
	return (tier(id) + 3 * family(id)) % DISCIPLINES.size()


static func legacy_id(base_element: int) -> int:
	return clampi(base_element, Suit.FIRE, Suit.LIGHT)
