extends RefCounted
## Original line icons, drawn at the same scale as the circular touch controls.


static func draw(canvas: CanvasItem, icon: String, origin: Vector2, size: float, color: Color) -> void:
	match icon:
		"attack":
			_line(canvas, origin, size, color, [
				Vector2(-.74, .55), Vector2(-.17, .15), Vector2(.69, -.65),
				Vector2(.58, -.12), Vector2(.05, .37), Vector2(-.74, .55)])
			_line(canvas, origin, size, color, [Vector2(-.49, -.04), Vector2(.08, .62)])
		"jump":
			_line(canvas, origin, size, color, [
				Vector2(-.61, .1), Vector2(0, -.61), Vector2(.61, .1)])
			_line(canvas, origin, size, color, [Vector2(0, -.55), Vector2(0, .48)])
			_line(canvas, origin, size, color, [Vector2(-.49, .69), Vector2(.49, .69)])
		"stealth":
			canvas.draw_arc(origin, size * .62, 0, TAU, 24, color, size * .13, true)
			_line(canvas, origin, size, color, [Vector2(-.74, .68), Vector2(.74, -.68)])
		"void":
			for ring in 3:
				canvas.draw_arc(origin, size * (.25 + ring * .25), PI - ring, TAU - ring + 1.7,
					26, color, size * .12, true)
		"blue_fox":
			_line(canvas, origin, size, color, [Vector2(-.72, -.72), Vector2(-.25, -.26),
				Vector2(.25, -.26), Vector2(.72, -.72), Vector2(.61, .24), Vector2(0, .64),
				Vector2(-.61, .24), Vector2(-.72, -.72)])
		"pincer":
			for direction in [-1.0, 1.0]:
				_line(canvas, origin, size, color, [Vector2(direction * .72, -.62),
					Vector2(direction * .32, -.12), Vector2(0, -.36)])
				_line(canvas, origin, size, color, [Vector2(direction * .65, .55), Vector2(0, .2)])
		"rain":
			for offset in [-.45, 0.0, .45]:
				_line(canvas, origin, size, color, [Vector2(offset, -.68), Vector2(offset, .48),
					Vector2(offset + .17, .23)])
		"cancel":
			for direction in [-1.0, 1.0]:
				_line(canvas, origin, size, color,
					[Vector2(-.59, direction * .59), Vector2(.59, -direction * .59)])
		"ultimate":
			var burst := PackedVector2Array()
			for index in 16:
				var angle := -PI / 2 + float(index) * TAU / 16
				var reach := .86 if index % 2 == 0 else .44
				burst.append(origin + Vector2.from_angle(angle) * reach * size)
			canvas.draw_colored_polygon(burst, color)
			canvas.draw_circle(origin, size * .23, Color("#3c2847"), true, -1.0, true)
		"craft":
			_line(canvas, origin, size, color, [Vector2(-.75, -.33), Vector2(0, -.67),
				Vector2(.75, -.33), Vector2(.75, .38), Vector2(0, .73),
				Vector2(-.75, .38), Vector2(-.75, -.33), Vector2(0, .03),
				Vector2(.75, -.33)])
			_line(canvas, origin, size, color, [Vector2(0, .03), Vector2(0, .73)])
		"pause":
			for offset in [-.29, .29]:
				_line(canvas, origin, size, color, [Vector2(offset, -.65), Vector2(offset, .65)])


static func _line(canvas: CanvasItem, origin: Vector2, size: float, color: Color, vertices: Array) -> void:
	var stroke := PackedVector2Array()
	for vertex: Vector2 in vertices:
		stroke.append(origin + vertex * size)
	canvas.draw_polyline(stroke, color, maxf(2.7, size * .15), true)
