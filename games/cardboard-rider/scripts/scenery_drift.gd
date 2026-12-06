extends Node2D

var phase_seed := 0
var world_width := 0.0
var tint := Color.WHITE
var particles: Array[Vector4] = []
var phase := 0.0
var next_frame := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = phase_seed
	var count := maxi(10, roundi(world_width / 230.0))
	for i in count:
		particles.append(Vector4(rng.randf_range(-210.0, world_width + 190.0),
			rng.randf_range(132.0, 442.0), rng.randf_range(5.0, 37.0), rng.randf_range(0.0, TAU)))


func _process(delta: float) -> void:
	phase += delta
	next_frame += delta
	if next_frame >= 1.0 / 25.0:
		next_frame = 0.0
		queue_redraw()


func _draw() -> void:
	for i in particles.size():
		var p := particles[i]
		var x := fposmod(p.x + phase * (12.0 + p.z * .42), world_width + 540.0) - 250.0
		var y := p.y + sin(phase * .66 + p.w) * 12.0
		var point := Vector2(x, y)
		var color := tint
		if i % 3 == 0:
			color.a = .40
			for side in [-1, 0, 1]:
				draw_circle(point + Vector2(side * p.z, absi(side) * 5.0), p.z, color, true, -1, true)
		else:
			color.a = .53
			var wing := Vector2(p.z * .43, 3.0 + sin(phase * 2.2 + p.w) * 3.0)
			draw_colored_polygon(PackedVector2Array([point - wing, point + Vector2(0,-4), point + wing, point + Vector2(-1,4)]), color)
