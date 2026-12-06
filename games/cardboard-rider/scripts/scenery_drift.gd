extends Node2D
## Cache each shape once and animate transforms instead of rebuilding draw calls at 25 Hz.

class DriftShape extends Node2D:
	var radius: float
	var tint: Color
	var cloud: bool

	func _draw() -> void:
		if cloud:
			for side in [-1, 0, 1]:
				draw_circle(Vector2(side * radius, absi(side) * 5), radius, tint, true, -1, true)
		else:
			var edge := Vector2(radius * .43, 3.0)
			draw_colored_polygon(PackedVector2Array([-edge, Vector2(0, -4), edge, Vector2(-1, 4)]), tint)


var phase_seed := 0
var world_width := 0.0
var tint := Color.WHITE
var particles: Array[Vector4] = []
var shapes: Array[DriftShape] = []
var phase := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = phase_seed
	var count := maxi(10, roundi(world_width / 230.0))
	for i in count:
		var particle := Vector4(rng.randf_range(-210.0, world_width + 190.0),
			rng.randf_range(132.0, 442.0), rng.randf_range(5.0, 37.0), rng.randf_range(0.0, TAU))
		particles.append(particle)
		var shape := DriftShape.new()
		shape.radius = particle.z
		shape.cloud = i % 3 == 0
		shape.tint = Color(tint, .40 if shape.cloud else .53)
		add_child(shape)
		shapes.append(shape)
	_process(0.0)


func _process(delta: float) -> void:
	phase += delta
	for i in particles.size():
		var particle := particles[i]
		var x := fposmod(particle.x + phase * (12.0 + particle.z * .42), world_width + 540.0) - 250.0
		var y := particle.y + sin(phase * .66 + particle.w) * 12.0
		var shape := shapes[i]
		shape.position = Vector2(x, y)
		if not shape.cloud:
			shape.rotation = sin(phase * 2.2 + particle.w) * 0.20
