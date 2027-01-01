extends Node

const FILE = "user://settings.json"
const ACTIONS = ["p1_1", "p1_2", "p1_3", "p1_4", "p2_1", "p2_2", "p2_3", "p2_4", "retry", "skip"]

var opts = {
	"speed": 1.0,
	"offset": 0.0,
	"volume": 1.0,
	"sfx": 1.0,
	"dim": 0.6,
	"shake": true,
	"fullscreen": false,
}

var mods = {
	"two_player": false,
	"mirror": false,
	"hidden": false,
	"no_fail": false,
	"fast": false,
	"auto": false,
}
var keys = {}
var bests = {}
var back_to = "res://scenes/title_screen.tscn"

func _ready() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	add_missing_actions()
	load_save()
	apply()


func add_missing_actions() -> void:
	for action in ["retry", "skip"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			bind(action, KEY_R if action == "retry" else KEY_SPACE)

func load_save() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not data is Dictionary:
		return
	opts.merge(data.get("opts", {}), true)
	mods.merge(data.get("mods", {}), true)
	keys = data.get("keys", {})
	bests = data.get("bests", {})

func save() -> void:
	var file = FileAccess.open(FILE, FileAccess.WRITE)
	if file == null:
		push_error("couldn't save :<(")
		return
	file.store_string(JSON.stringify({ "opts": opts, "mods": mods, "keys": keys, "bests": bests }, "\t"))

func apply() -> void:
	AudioServer.set_bus_volume_linear(0, opts["volume"])
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("SFX"), opts["sfx"])
	var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if opts["fullscreen"] != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opts["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
	for action in keys:
		bind(action, int(keys[action]))
	
func bind(action: String, code: int) -> void:
	var ev = InputEventKey.new()
	ev.physical_keycode = code
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, ev)

func key_of(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return ev.physical_keycode if ev.physical_keycode else ev.keycode
	return 0

func key_name(action: String) -> String:
	return OS.get_keycode_string(key_of(action))

func rebind(action: String, code: int) -> void:
	var old = key_of(action)
	for other in ACTIONS:
		if other != action and key_of(other) == code:
			keys[other] = old
			bind(other, old)
	keys[action] = code
	bind(action, code)
	save()

func reset_keys() -> void:
	keys = {}
	InputMap.load_from_project_settings()
	add_missing_actions()
	save()

func best(song: String) -> Dictionary:
	var list: Array = bests.get(song, [])
	return {} if list.is_empty() else list[0]

func add_run(song: String, run: Dictionary) -> int:
	var list: Array = bests.get(song, [])
	var place = 0
	while place < list.size() and list[place]["score"] >= run["score"]:
		place += 1
	if place >= 5:
		return -1
	list.insert(place, run)
	if list.size() > 5:
		list.resize(5)
	bests[song] = list
	save()
	return place
