extends Control

const Songs := preload("res://code/songs.gd")
const MODS := ["two_player", "mirror", "hidden", "no_fail", "fast", "auto"]

@export var bar_scene: PackedScene
@export var default_art: Texture2D

var picked := {}
var group := ButtonGroup.new()

@onready var bars := part("bars")
@onready var art := part("art")
@onready var title_label := part("title")
@onready var info_label := part("info")
@onready var board := part("board")


func part(node_name: String) -> Node:
	return find_child(node_name, true, false)


func _ready() -> void:
	var settings_button := part("settings")
	if settings_button:
		settings_button.pressed.connect(open_settings)
	var back_button := part("back")
	if back_button:
		back_button.pressed.connect(go_back)
	for mod in MODS:
		setup_mod(mod)

	if bars == null or bar_scene == null:
		push_error("picker needs a node called bars and a bar_scene")
		return
	var list := Songs.list_all()
	var start: String = Songs.picked.get("id", list[0]["id"])
	for entry in list:
		var bar := add_bar(entry)
		if entry["id"] == start:
			picked = entry
			bar.button_pressed = true
			bar.grab_focus.call_deferred()
	show_info()


func setup_mod(mod: String) -> void:
	var toggle := part(mod) as BaseButton
	if toggle == null:
		return
	toggle.toggle_mode = true
	toggle.set_pressed_no_signal(Settings.mods[mod])
	toggle.toggled.connect(func(on: bool):
		Settings.mods[mod] = on
		Settings.save()
		show_board())


func add_bar(entry: Dictionary) -> Button:
	var bar: Button = bar_scene.instantiate()
	bars.add_child(bar)
	bar.toggle_mode = true
	bar.button_group = group
	var label := bar.find_child("Title", true, false)
	if label:
		label.text = entry["title"]
	else:
		bar.text = entry["title"]
	var cover := bar.find_child("Art", true, false)
	if cover:
		cover.texture = art_of(entry)
	for child in bar.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.pressed.connect(choose.bind(entry))
	return bar


func art_of(entry: Dictionary) -> Texture2D:
	if ResourceLoader.exists(entry["art"]):
		return load(entry["art"])
	return default_art


func choose(entry: Dictionary) -> void:
	if picked.get("id") == entry["id"]:
		play()
		return
	picked = entry
	show_info()


func play() -> void:
	Songs.picked = picked
	get_tree().change_scene_to_file(picked["scene"])


func show_info() -> void:
	if picked.is_empty():
		return
	if art:
		art.texture = art_of(picked)
	if title_label:
		title_label.text = picked["title"]
	if info_label:
		info_label.text = "%s\n%s" % [picked["artist"], picked["difficulty"]]
	show_board()


func show_board() -> void:
	if board == null or picked.is_empty():
		return
	var id: String = picked["id"]
	if Settings.mods["two_player"]:
		id += " 2p"
	var lines := PackedStringArray()
	for run in Settings.bests.get(id, []):
		var fc := "  FC" if run["fc"] else ""
		lines.append("%d.  %d   %s   %.1f%%%s" % [lines.size() + 1, run["score"], run["rank"], run["acc"] * 100.0, fc])
	board.text = "no runs yet" if lines.is_empty() else "\n".join(lines)


func open_settings() -> void:
	Settings.back_to = scene_file_path
	get_tree().change_scene_to_file("res://scenes/settings.tscn")


func go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("esc"):
		go_back()
