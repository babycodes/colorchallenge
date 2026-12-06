extends RefCounted
## Ten variations per section yield 1,000 routes using the original terrain and props.

const MAX_LEVEL := 1000

static func layout(level: int) -> Dictionary:
	var route := clampi(level, 1, MAX_LEVEL) - 1
	var yard := route % 10
	var workshop := (route / 10) % 10
	var finish := route / 100
	var first_end := 1150.0 + yard * 18.0
	var second_start := first_end + 150.0 + yard * 2.0
	var middle_shift := second_start - 1300.0
	var second_end := 2250.0 + middle_shift + workshop * 18.0
	var third_start := second_end + 100.0 + workshop * 6.0
	var last_shift := third_start - 2350.0
	var right := 3800.0 + last_shift + finish * 75.0
	return {
		"ground": [
			Rect2(0, 640, first_end, 300),
			Rect2(second_start, 640, second_end - second_start, 300),
			Rect2(third_start, 640, right - third_start, 300),
		],
		"middle_shift": middle_shift,
		"last_shift": last_shift,
		"right": right,
		"yard": yard,
		"workshop": workshop,
		"finish": finish,
	}
