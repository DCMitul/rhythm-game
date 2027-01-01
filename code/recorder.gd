extends Node

const Songs := preload("res://code/songs.gd")
const MIN_HOLD := 0.25

static var armed := false

var level
var notes := [{}, {}]
var down := {}


func _ready() -> void:
	level = get_parent()


func press(lane: int, side: int) -> void:
	var now: float = level.get_song_position()
	down[Vector2i(side, lane)] = now
	level.ghost_notes.append(level.make_note(now, lane, side, 0.0))


func release(lane: int, side: int) -> void:
	var key := Vector2i(side, lane)
	if not down.has(key):
		return
	add(lane, side, down[key], level.get_song_position())
	down.erase(key)


func add(lane: int, side: int, from: float, to: float) -> void:
	var start := snap(from)
	var hold := 0.0
	if to - from >= MIN_HOLD:
		hold = snap(to) - start
	var ms := maxi(roundi(start * 1000.0), 0)
	notes[side][Vector2i(ms, lane)] = [ms, lane, maxi(roundi(hold * 1000.0), 0)]


func snap(time: float) -> float:
	if level.bpm <= 0.0:
		return time
	var grid: float = 60.0 / level.bpm / 4.0
	return level.first_beat + roundf((time - level.first_beat) / grid) * grid


func count() -> int:
	return notes[0].size() + notes[1].size()


func save() -> String:
	for key in down.keys():
		release(key.y, key.x)
	var saved := []
	for side in 2:
		if notes[side].is_empty():
			continue
		var list: Array = notes[side].values()
		list.sort_custom(func(a, b): return a[0] < b[0])
		var path := free_path(side)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("couldnt write " + path)
			continue
		file.store_string(JSON.stringify({ "notes": list }))
		saved.append(path)
	return ", ".join(saved)


func free_path(side: int) -> String:
	var folder := "user://recordings"
	var base := "%s_p%d" % [level.song_id(), side + 1]
	if OS.has_feature("editor"):
		folder = "res://recordings"
		if level.scene_file_path == Songs.TEMPLATE and Songs.picked.has("folder"):
			folder = Songs.picked["folder"]
			base = "p%d" % (side + 1)
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join(base + ".json")
	var n := 2
	while FileAccess.file_exists(path):
		path = folder.path_join("%s_%d.json" % [base, n])
		n += 1
	return path
