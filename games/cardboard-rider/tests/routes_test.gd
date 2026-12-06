extends SceneTree

const Routes := preload("res://scripts/routes.gd")


func _initialize() -> void:
	var seen := {}
	for level in range(1, Routes.MAX_LEVEL + 1):
		var route := Routes.layout(level)
		var ground: Array = route.ground
		var signature := str(ground)
		if seen.has(signature):
			fail("Duplicate terrain at level %d" % level)
			return
		seen[signature] = true
		for i in range(1, ground.size()):
			var gap: float = ground[i].position.x - ground[i - 1].end.x
			if gap <= 0 or gap > 168:
				fail("Out-of-range gap at level %d: %s" % [level, gap])
				return
		if ground.back().end.x != route.right:
			fail("Missing exit ground at level %d" % level)
			return
	var first := Routes.layout(1)
	if first.ground != [Rect2(0, 640, 1150, 300), Rect2(1300, 640, 950, 300), Rect2(2350, 640, 1450, 300)]:
		fail("Level 1 must keep the original ground")
		return
	print("PASS: %d unique routes, bounded jumps, and original level 1" % seen.size())
	quit()


func fail(text: String) -> void:
	push_error(text)
	quit(1)
