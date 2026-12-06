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
		"dash":
			for offset in [-.36, .34]:
				_line(canvas, origin, size, color, [Vector2(offset - .32, -.56),
					Vector2(offset + .25, 0), Vector2(offset - .32, .56)])
		"slam":
			_line(canvas, origin, size, color, [Vector2(0, -.76), Vector2(0, .21)])
			_line(canvas, origin, size, color, [
				Vector2(-.42, -.11), Vector2(0, .28), Vector2(.42, -.11)])
			_line(canvas, origin, size, color, [
				Vector2(-.8, .54), Vector2(-.35, .4), Vector2(0, .68), Vector2(.35, .4), Vector2(.8, .54)])
		"shield":
			_line(canvas, origin, size, color, [Vector2(0, -.77), Vector2(.64, -.52),
				Vector2(.51, .22), Vector2(0, .73), Vector2(-.51, .22),
				Vector2(-.64, -.52), Vector2(0, -.77)])
			_line(canvas, origin, size, color, [Vector2(-.26, -.04), Vector2(-.04, .21), Vector2(.3, -.19)])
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
