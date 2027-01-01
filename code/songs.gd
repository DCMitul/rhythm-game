extends RefCounted

const LIST := [
	{
		"id": "megalovania", "title": "MEGALOVANIA", "artist": "Toby Fox", "difficulty": "Hard",
		"art": "res://art/sansbg.jpg", "scene": "res://levels/megalovania.tscn",
	},
	{
		"id": "sugarcrash", "title": "SugarCrash!", "artist": "ElyOtto", "difficulty": "Medium",
		"art": "res://art/bg2.jpg", "scene": "res://levels/sugarcrash.tscn",
	},
	{
		"id": "idol", "title": "Idol", "artist": "YOASOBI", "difficulty": "Medium",
		"art": "res://art/bg1.jpg", "scene": "res://levels/idol.tscn",
	},
	{
		"id": "buzz", "title": "Buzz", "artist": "NIKI", "difficulty": "Easy",
		"art": "res://art/bg3.png", "scene": "res://levels/buzz.tscn",
	},
	{
		"id": "rickroll", "title": "Never Gonna Give You Up", "artist": "Rick Astley", "difficulty": "Easy",
		"art": "res://art/bg4.png", "scene": "res://levels/rickroll.tscn",
	},
]

const FOLDER := "res://musik"
const TEMPLATE := "res://levels/custom.tscn"

static var picked := {}


static func list_all() -> Array:
	var extra := scan()
	if extra and not ResourceLoader.exists(TEMPLATE):
		push_warning("custom songs need " + TEMPLATE)
		return LIST
	return LIST + extra


static func scan() -> Array:
	var out := []
	for dir in DirAccess.get_directories_at(FOLDER):
		var path := FOLDER.path_join(dir)
		if not FileAccess.file_exists(path.path_join("info.json")):
			continue
		var info = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("info.json")))
		if not info is Dictionary:
			push_warning("broken info.json in " + path)
			continue
		out.append({
			"id": info.get("id", dir.to_lower().replace(" ", "_")),
			"title": info.get("title", dir),
			"artist": info.get("artist", "?"),
			"difficulty": info.get("difficulty", "Medium"),
			"art": path.path_join(info.get("art", "cover.png")),
			"scene": TEMPLATE,
			"folder": path,
			"bpm": float(info.get("bpm", 0.0)),
			"first_beat": float(info.get("first_beat", 0.0)),
			"p1": info.get("p1", ["p1.json"]),
			"p2": info.get("p2", ["p2.json"]),
			"stems": info.get("stems", stems_in(path)),
		})
	return out


static func stems_in(path: String) -> Array:
	var out := []
	for file in DirAccess.get_files_at(path):
		var stem: String = file.trim_suffix(".import")
		if stem.get_extension().to_lower() in ["ogg", "mp3", "wav"] and stem not in out:
			out.append(stem)
	return out


static func find(id: String) -> Dictionary:
	for entry in list_all():
		if entry["id"] == id:
			return entry
	return {}
