extends Area2D
## Collectible cardboard shard. Bobs gently and disappears when touched.

@onready var sprite: Sprite2D = $Sprite

var shard_id := ""
var base_y := 0.0
var time := 0.0


func _ready() -> void:
	shard_id = "shard_%d_%d" % [roundi(global_position.x), roundi(global_position.y)]
	if Game.is_shard_collected(shard_id):
		queue_free()
		return
	base_y = sprite.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	time += delta
	sprite.position.y = base_y + sin(time * 3.0) * 6.0
	sprite.rotation = sin(time * 2.0) * 0.12


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	Game.collect_shard(shard_id)
	Sfx.play("collect", -6.0)
	queue_free()
