extends Control


#change these
@export var minsize: Vector2 = Vector2(230, 390)
var hoverscale: float = 1.3
var lesshoverscale: float = 1.15
var hoverspeed: float = 0.2
@export var scene:String

#dont chaneg stuff below
## i changed stuff below - aki

#dont chaneg stuff below

var tween: Tween
var opening := false          
var press_pos := Vector2.ZERO 


func _ready() -> void:
	custom_minimum_size = minsize

	mouse_entered.connect(enter)
	mouse_exited.connect(exited)


func _gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_pos = event.global_position
		elif event.global_position.distance_to(press_pos) < 8.0:
			click()


func enter():
	if opening:
		return
	resize_card(minsize * hoverscale)


func exited():
	if opening:
		return
	resize_card(minsize)


func click():
	if opening:
		return
	opening = true

	await resize_card(minsize * lesshoverscale).finished
	await resize_card(minsize * hoverscale).finished

	get_tree().change_scene_to_file(scene)


func resize_card(target_size: Vector2) -> Tween:
	if tween:
		tween.kill()

	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "custom_minimum_size", target_size, hoverspeed)
	return tween
