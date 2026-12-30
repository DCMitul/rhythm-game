extends Sprite2D

var hit_time:float
var lane:int
var chart_lane:int
var side:int

func _ready() -> void:
	position.x = 136 + lane * 100 + side * 600

func _process(delta: float) -> void:
	pass
