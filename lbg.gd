extends CanvasLayer

@export var sbg: Texture2D = null
@onready var ssbg: TextureRect = $TextureRect

func _ready() -> void:
	if sbg != null:
		ssbg.texture = sbg
