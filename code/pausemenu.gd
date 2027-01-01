extends Control

const COUNTDOWN := preload("res://scenes/countdown.tscn")


var counting := false


func resume():
	if counting:
		return
	counting = true
	hide()
	var count := COUNTDOWN.instantiate()
	count.step = 0.5
	get_parent().add_child(count)
	await count.countdown_finished
	counting = false
	get_tree().paused = false

func pause():
	get_tree().paused = true
	visible = true

func getesc():
	if counting or get_tree().current_scene.get("finished"):
		return
	if Input.is_action_just_pressed("esc") and get_tree().paused == false:
		pause()
	elif Input.is_action_just_pressed("esc") and get_tree().paused == true:
		resume()




func _on_resume_pressed() -> void:
	resume()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	if Net.rcode != "":
		get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	else:
		get_tree().reload_current_scene()

func _on_mainmenu_pressed() -> void:
	get_tree().paused = false
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")



func _process(delta):
	getesc()

func _ready() -> void:
	visible = false
