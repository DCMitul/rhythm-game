extends Control

signal countdown_finished

var step := 1.0

@onready var label: Label = $Label


func _ready() -> void:
	label.text = "3"
	await get_tree().create_timer(step).timeout

	label.text = "2"
	await get_tree().create_timer(step).timeout

	label.text = "1"
	await get_tree().create_timer(step).timeout

	label.text = "GO!"
	await get_tree().create_timer(step).timeout

	countdown_finished.emit()
	queue_free()

# YEAH NO I QUIT WHAT THE HELL IM NOT ADDING A COUNTDOWN I'VE BEEN TRYING FOR AN HOUR AND A HALF NOW
