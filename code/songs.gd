extends RefCounted

const LIST := [
        {
                "id": "megalovania", "title": "MEGALOVANIA", "artist": "Toby Fox">
                "art": "res://art/sansbg.jpg", "scene": "res://levels/megalovania>
        },
        {
                "id": "sugarcrash", "title": "SugarCrash!", "artist": "ElyOtto", >
                "art": "res://art/bg2.jpg", "scene": "res://levels/sugarcrash.tsc>
        },
        {
                "id": "idol", "title": "Idol", "artist": "YOASOBI", "difficulty":>
                "art": "res://art/bg1.jpg", "scene": "res://levels/idol.tscn",
        },
        {
                "id": "buzz", "title": "Buzz", "artist": "NIKI", "difficulty": "E>
                "art": "res://art/bg3.png", "scene": "res://levels/buzz.tscn",
        },
        {
                "id": "rickroll", "title": "Never Gonna Give You Up", "artist": ">
                "art": "res://art/bg4.png", "scene": "res://levels/rickroll.tscn",
        },
]

static func find(id: String) -> Dictionary:
	for s in LIST:
		if s["id"] == id:
			return s
	return []


