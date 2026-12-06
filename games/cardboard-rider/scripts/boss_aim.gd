extends RefCounted

enum Move { AIM, FAN, WAVE, RAIN }

const LOCK_WINDOW := .27
const GROUND_NAMES := ["Tembakan Bidik", "Rentetan", "Gelombang Tanah"]
const COLORS := [Color("#ffd38b"), Color("#f6a282"), Color("#ffbe66"), Color("#e4b7ff")]


static func name_of(move: int) -> String:
	return "Hujan Kardus" if move == Move.RAIN else GROUND_NAMES[move]


static func plan(move: int, feet: Vector2, muzzle: Vector2, target: Vector2, count: int, phase: int) -> Array[Vector4]:
	var paths: Array[Vector4] = []
	var heading := muzzle.direction_to(target)
	if heading.is_zero_approx():
		heading = Vector2.RIGHT
	var side := -1.0 if target.x < feet.x else 1.0
	match move:
		Move.WAVE:
			var levels := 2 if phase >= 2 else 1
			for i in levels:
				paths.append(_path(feet + Vector2(side * 44, -26 - i * 39), Vector2(side, 0)))
		Move.RAIN:
			for i in range(-1, 2):
				var origin := target + Vector2(i * 86, -178 - absi(i) * 26)
				paths.append(_path(origin, Vector2.DOWN))
		Move.FAN:
			var spread := 0.32 + phase * .06
			var half := count / 2
			for i in range(-half, half + 1):
				paths.append(_path(muzzle, heading.rotated(spread * float(i) / half)))
		_:
			paths.append(_path(muzzle, heading))
	return paths


static func _path(origin: Vector2, heading: Vector2) -> Vector4:
	return Vector4(origin.x, origin.y, heading.x, heading.y)
