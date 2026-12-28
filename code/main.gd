extends Node2D

@onready var player = $AudioStreamPlayer2D

@export var charts_p1: Array[String]
@export var charts_p2: Array[String]
@export var song: AudioStream
@export var beat_prefab: PackedScene
@export var singleplayer := true
@export var hidden_mod := false

# what belongs to what (fyi sans song calls synth "melody" for some reason)
const INST_KEYS := {
	"drums": ["drums"],
	"bass": ["bass"],
	"synth": ["synth", "melody"],
}
const BPOINTS := { "SICK!": 500, "baller": 300, "nice": 100, "ok": 50 }
const HP := 100.0
const hvals = { "SICK!": 10.0, "baller": 5.0, "nice": 2.5, "ok": 0.0 }
const dmg = -2.5

var active_notes = [] # u hit these
var ghost_notes = [] # you DONT hit these (just for show. for now, that is)
var SCORE = 0 
var opp_score = 0
var total_beats = 0
var online := false # ts becomes true if u joined frm a lobby
var finished := false
var started := false # also becomes true if you actually.. yk.. start
var win_menu: Control
var my_notes := 0
var misses := 0
var combo := 0
var max_combo := 0
var judgements := { "SICK!": 0, "baller": 0, "nice": 0, "ok": 0 }
var outlatency = 0
var otherpsucks = false
var hp = HP

# singleplayer code
	
# yeah uh
#too lazy(TM)
# i do it later 
# ignore ts for now 

# actually makes the notes (also, p.s: each entry should be [time (ms), lane, 0 (the zero only for now, it represents hold notes and im too lazy to make them right now)])
func spawn_chart(paths, side: int, into: Array) -> void:
	for path in paths:
		var file = FileAccess.open(path, FileAccess.READ)
		if file == null:
			push_error("Chart not found: " + str(path))
			continue

		var data = JSON.parse_string(file.get_as_text())
		if data == null:
			push_error("Invalid chart JSON: " + str(path))
			continue

		for entry in data["notes"]:
			var note = beat_prefab.instantiate()
			note.hit_time = float(entry[0]) / 1000.0
			note.lane = int(entry[1])
			note.side = side
			add_child(note)
			into.append(note)
			total_beats += 1

# health
func counter(exh: float) -> void:
	if otherpsucks and exh > 0.0:
		return
	hp = clampf(hp + exh, 0.0, HP)
	if hp <= 0.0:
		_on_skill_issue()

func _on_skill_issue() -> void:
	if finished:
		return
	player.stop()
	print("bro you suck")
	_finish()


# seperates charts for each instrument
func paths_for(inst: String) -> Array:
	var out := []
	var all := []
	for p in charts_p1:
		all.append(p)
	for p in charts_p2:
		all.append(p)
	for p in all:
		var fname: String = p.get_file().to_lower()
		for key in INST_KEYS.get(inst, []):
			if key in fname:
				out.append(p)
				break
	return out

# sync
func get_song_position():
	return (player.get_playback_position() + AudioServer.get_time_since_last_mix()) - outlatency
	@warning_ignore("unreachable_code")
	print(outlatency) ## debug 

func _ready() -> void:
	player.stream = song
	outlatency = AudioServer.get_output_latency()
	#every stem (vocals + uncharted instruments too) always plays in the bg
	if song is AudioStreamSynchronized:
		for i in song.stream_count:
			song.set_sync_stream_volume(i, 0.0)
	SCORE = 0
	online = Net.rcode != ""

# IF YOU'RE ONLINE YOU'RE USING THE CHART ON THE LEFT. THE LEFT.

	if online:
		spawn_chart(paths_for(Net.my_instrument()), 0, active_notes)
		var opp := Net.opp_instrument()
		if opp != "":
			spawn_chart(paths_for(opp), 1, ghost_notes)
		Net.noterec.connect(_on_peer_note)
		var wait := (Net.start_at_msec - Time.get_ticks_msec()) / 1000.0
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
	else: # -- this just normal local 2player
		spawn_chart(charts_p1, 0, active_notes)
		if not singleplayer:
			spawn_chart(charts_p2, 1, active_notes)

	win_menu = find_win()
	win_menu.hide()
	player.finished.connect(_finish)
	player.play()
	started = true

# "bye"
func _exit_tree() -> void:
	if online and Net.noterec.is_connected(_on_peer_note):
		Net.noterec.disconnect(_on_peer_note)


func _input(event):
	if finished:
		return
	for l in 4:
		if event.is_action_pressed("p1_%d" % (l + 1)):
			hit_note(l, 0)
		if not online and not singleplayer and event.is_action_pressed("p2_%d" % (l + 1)):
			hit_note(l, 1)


func hit_note(lane: int, side: int):
	var song_time = get_song_position()

	var closest_note = null
	var closest_difference = 0.1

	for i in active_notes.size():
		var note = active_notes[i]
		if note.lane != lane or note.side != side:
			continue

		var difference = abs(note.hit_time - song_time)
		if difference <= closest_difference:
			closest_difference = difference
			closest_note = i

	if closest_note != null:
		active_notes[closest_note].queue_free()
		active_notes.remove_at(closest_note)

		var verdict := judge(closest_difference)
		var pts := int(BPOINTS[verdict] * (1.0 + combo / 25.0))
		SCORE += pts
		combo += 1
		max_combo = maxi(max_combo, combo)
		judgements[verdict] += 1
		$NotifSpawner.spawn_notif(lane, side, pts)
		counter(hvals[verdict])

		if online:
			Net.notes(lane, true, SCORE)


# p2p updates
func _on_peer_note(_pid, _inst, lane, hit, score):
	var diff: int = (score - opp_score)
	opp_score = score
	if not hit:
		$NotifSpawner.spawn_notif(lane, 1, 0)
		return
	var t = get_song_position()
	var best = -1
	var best_diff = 0.3
	for i in ghost_notes.size():
		var g = ghost_notes[i]
		if g.lane != lane:
			continue
		var d = abs(g.hit_time - t)
		if d <= best_diff:
			best_diff = d
			best = i
	if best != -1:
		ghost_notes[best].queue_free()
		ghost_notes.remove_at(best)
	$NotifSpawner.spawn_notif(lane, 1, diff)


func _process(_delta: float) -> void:
	var txt = "SCORE: " + str(SCORE) + " | COMBO: " + str(combo) + " | HP: " + str(int(hp))
	if online:
		txt += "  |  OPP: " + str(opp_score)
	$CanvasLayer/SCORE.text = txt

	var t = get_song_position()

	for i in range(active_notes.size() - 1, -1, -1):
		var note = active_notes[i]
		note.position.y = 550 - ((note.hit_time - t) * 500)
		if hidden_mod:
			var seconds_left: float = note.hit_time - t
			node.modulate.a = clampf((seconds_left - 0.3) / 0.5, 0.0, 1.0)
		if t > note.hit_time + 1.0:
			if online:
				Net.notes(note.lane, false, SCORE)
			active_notes.remove_at(i)
			note.queue_free()
			combo = 0
			misses += 1
			counter(dmg)

	for i in range(ghost_notes.size() - 1, -1, -1):
		var g = ghost_notes[i]
		g.position.y = 550 - ((g.hit_time - t) * 500)
		if t > g.hit_time + 1.0:
			ghost_notes.remove_at(i)
			g.queue_free()

# pls dont change this if you dont know what ur doing or else you'll be stuck in limbo
	if not finished and started:
		var cleared = t > 1.0 and active_notes.is_empty() and ghost_notes.is_empty()
		if cleared or not player.playing:
			_finish()

# judgement here -> smaller diff = better. change the numbers if you wanna make stuff easier/harder
func judge(difference: float) -> String:
	if difference <= 0.01:
		return "SICK!"
	elif difference <= 0.03:
		return "baller"
	elif difference <= 0.06:
		return "nice"
	return "ok"

# ranks
func ranked() -> String:
	var b: int = judgements["baller"]
	var n: int = judgements["nice"]
	var o: int = judgements["ok"]
	var s: int = judgements["SICK!"]
	var total := s + b + n + o + misses
	var ratio := (s * 500.0 + b * 300.0 + n * 100.0 + o * 50.0) / (total * 300.0)
	if total == 0:
		return "-"
	elif ratio > 1.0 and misses == 0:
		return "EX"
	elif ratio > 1.0:
		return "SP"
	elif ratio == 1.0:
		return "SSS"
	elif ratio >= 0.9:
		return "S"
	elif ratio >= 0.8:
		return "A"
	elif ratio == 0.69:
		return "noice."
	elif ratio >= 0.69:
		return "B"
	elif ratio >= 0.5:
		return "c"
	return "krill issue"


func find_win() -> Control:
	for c in $CanvasLayer2.get_children():
		if c.has_method("show_win"):
			return c
	var w = preload("res://scenes/winmenu.tscn").instantiate()
	$CanvasLayer2.add_child(w)
	w.name = "pausemenu2"
	return w


func _finish() -> void:
	if finished:
		return
	finished = true
	# right now these are wired to output hav to wire to results panel once im done w everything
	print("rank", ranked(), " | max combo ", max_combo, " | misses ", misses, " | ", judgements)
	Net.final_score = SCORE
	Net.opp_final_score = opp_score
	if online:
		Net.finish()
	win_menu.show_win(SCORE, opp_score if online else -1)
