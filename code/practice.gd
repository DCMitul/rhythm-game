extends Node

var level
var from := -1.0
var to := -1.0
var rewound := false


func _ready() -> void:
	level = get_parent()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or level.finished or not level.started:
		return
	var now: float = level.get_song_position()
	match event.physical_keycode:
		KEY_BRACKETLEFT:
			from = maxf(now, 0.0)
			to = -1.0
			say("loop start")
		KEY_BRACKETRIGHT:
			if from >= 0.0 and now > from + 1.0:
				to = now
				again()
		KEY_BACKSLASH:
			from = -1.0
			if looping():
				to = -1.0
				level.load_section(now + level.LEAD_IN, INF)
				say("loop off")


func _process(_delta: float) -> void:
	if not looping() or level.finished:
		return
	var now: float = level.get_song_position()
	if now < to - 0.5:
		rewound = true
	elif rewound and now >= to:
		again()


func looping() -> bool:
	return to >= 0.0


func again() -> void:
	rewound = false
	level.load_section(from, to)


func say(text: String) -> void:
	level.get_node("NotifSpawner").banner(text)
