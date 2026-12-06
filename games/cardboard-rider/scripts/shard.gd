extends Area2D
## Collectible cardboard shard. Bobs gently and disappears when touched.

const PartIcon := preload("res://scripts/part_icon.gd")
const Suit := preload("res://scripts/cardboard_suit.gd")

@export var pickup_id := ""
@onready var sprite: Sprite2D = $Sprite

var shard_id := ""
var base_y := 0.0
var time := 0.0


func _ready() -> void:
	shard_id = pickup_id if not pickup_id.is_empty() else str(name)
	if Game.is_shard_collected(shard_id):
		queue_free()
		return
	base_y = sprite.position.y
	queue_redraw()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	time += delta
	sprite.position.y = base_y + sin(time * 3.0) * 6.0
	sprite.rotation = sin(time * 2.0) * 0.12


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if Game.collect_shard(shard_id):
		Sfx.play("collect", -6.0)
	queue_free()

func _draw() -> void:
	if not Suit.PART_IDS.has(shard_id):
		return
	var slot: int = Suit.PART_IDS[shard_id]
	var point := Vector2(18, -12)
	draw_circle(point, 12, Color("#493238"), true, -1, true)
	PartIcon.paint(self, slot, point, Color("#ffe1a6"))
