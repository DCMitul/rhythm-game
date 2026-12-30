extends Control


func playpressed() -> void:
	await get_tree().create_timer(0.3).timeout
	get_tree().change_scene_to_file("res://testscene.tscn")

func settingspressed() -> void:
	await get_tree().create_timer(0.3).timeout
	Settings.back_to = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file("res://scenes/settings.tscn")

func quitpressed() -> void:
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
