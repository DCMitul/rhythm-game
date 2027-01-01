extends Sprite2D

var hit_time:float
var lane:int
var chart_lane:int
var side:int
var hold := 0.0
var points := 0

@onready var tail: Control = get_node_or_null("Tail")

func _ready() -> void:
	position.x = 136 + lane * 100 + side * 600

func _process(delta: float) -> void:
	pass

func set_tail(length: float) -> void:
	if tail == null:
		return
	tail.visible = length > 0.0
	tail.show_behind_parent = true
	tail.size.y = length / scale.y
	tail.position = Vector2(-tail.size.x / 2.0, -tail.size.y)
