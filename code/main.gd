extends Node2D

# refactoring everything.
# it starts here.

@onready var player = $AudioStreamPlayer

@export var charts_p1: Array[String]
@export var charts_p2: Array[String]
@export var song: AudioStream
@export var beat_prefab: PackedScene

# what is what
const INST_KEYS := {
	"drums": ["drums"],
	"bass": ["bass"],
	"synth": ["synth", "melody"],
}
const BPOINTS := { "SICK!": 500, "baller": 300, "nice": 100, "ok": 50 }
const HP := 100.0
const hvals = { "SICK!": 10.0, "baller": 5.0, "nice": 2.5, "ok": 0.0 }
const dmg = -2.5
const RANKS := [[1.0, "SSS"], [0.9, "S"], [0.8, "A"], [0.69, "B"], [0.5, "C"]]
const HIT_Y := 550.0
const SCROLL := 500.0
const HIT_WINDOW := 0.1

var taken := {}
var active_notes = [] # <- these you hit
var ghost_notes = [] # <- these you don't
var SCORE = 0
var opp_score = 0
var total_beats = 0
var online = false # <- becomes true if join from lobby
var finished = false
var started = false
var win_menu: Control
var my_notes = 0
var misses = 0
var combo = 0
var max_combo = 0
var judgements = { "SICK!": 0, "baller": 0, "nice": 0, "ok": 0 }
var outlatency = 0.0
var otherpsucks = false
var hp = HP

# gimmicks
var singleplayer = true
var m_hidden = false
var m_mirror = false
var m_no_fail = false
var m_autoplay = false
var scroll = SCROLL
var s_offset = 0.0
var hitmarkers = [[], []]
var early = 0
var late = 0
var h_log = []
var failed = false
var ded = false
var fnote = INF
var lnote = 0.0
var opphere = false
var bad_con = false
var skhint: Label

# notes (each entry is [time, lane, 0], respectively. the last digit represents the hold time of the note.)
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
			var spot := Vector3i(side, int(entry[1]), int(entry[0]))
			if taken.has(spot):
				continue
			taken[spot] = true
			var note = beat_prefab.instantiate()
			note.hit_time = float(entry[0]) / 1000.0
			note.chart_lane = int(entry[1])
			note.lane = note.chart_lane
			if m_mirror and not (online and side == 1):
				note.lane = 3 - note.chart_lane
			note.side = side
			dress_note(note)
			add_child(note)
			into.append(note)
			total_beats += 1
			fnote = minf(fnote, note.hit_time)
			lnote = maxf(lnote, note.hit_time)


func dress_note(note: Sprite2D) -> void:
	if note.lane >= hitmarkers[note.side].size():
		return
	var hitmarker: Sprite2D = hitmarkers[note.side][note.lane]
	note.texture = hitmarker.texture
	note.scale = hitmarker.scale
	note.texture_filter = hitmarker.get_parent().texture_filter


func loc_hitmarkers() -> Array:
	var out := [[], []]
	for side in 2:
		var holder := get_node_or_null("Hitmarkers %d" % (side + 1))
		if holder == null:
			continue
		for hitmarker in holder.get_children():
			out[side].append(hitmarker)
	return out


func shake() -> void:
	if not Settings.opts["shake"]:
		return
	var t := create_tween()
	for i in 4:
		t.tween_property(self, "position", Vector2(randf_range(-9, 9), randf_range(-6, 6)), 0.03)
	t.tween_property(self, "position", Vector2.ZERO, 0.03)


#health
func counter(exh: float) -> void:
	if otherpsucks and exh > 0.0:
		return
	hp = clampf(hp + exh, 0.0, HP)
	if hp <= 0.0:
		ded = true
		if not m_no_fail:
			_on_skill_issue()

func _on_skill_issue() -> void:
	if finished:
		return
	failed = true
	player.stop()
	print("bro you suck")
	_finish()


# chart seperation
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
	var since_mix = AudioServer.get_time_since_last_mix() - outlatency - s_offset
	return player.get_playback_position() + since_mix * player.pitch_scale


func m_reader() -> void:
	singleplayer = not Settings.mods["two_player"]
	m_hidden = Settings.mods["hidden"]
	m_mirror = Settings.mods["mirror"]
	m_no_fail = Settings.mods["no_fail"] and not online
	m_autoplay = Settings.mods["auto"] and not online
	if Settings.mods["fast"] and not online:
		player.pitch_scale = 1.25
	scroll = SCROLL * Settings.opts["speed"]
	s_offset = Settings.opts["offset"] / 1000.0


func _ready() -> void:
	player.stream = song
	outlatency = AudioServer.get_output_latency()
	#every stem (vocals + uncharted instruments too) always plays in the bg
	if song is AudioStreamSynchronized:
		for i in song.stream_count:
			song.set_sync_stream_volume(i, 0.0)
	SCORE = 0
	online = Net.rcode != ""
	m_reader()
	hitmarkers = loc_hitmarkers()

# if online the chart on the left is yours. this will change later.

	if online:
		spawn_chart(paths_for(Net.my_instrument()), 0, active_notes)
		var opp := Net.opp_instrument()
		if opp != "":
			spawn_chart(paths_for(opp), 1, ghost_notes)
		opphere = opp != ""
		Net.noterec.connect(_on_peer_note)
		Net.lobby_updated.connect(_on_lobby_change)
		var wait := (Net.start_at_msec - Time.get_ticks_msec()) / 1000.0
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
	else: # -- this just normal local 2player
		spawn_chart(charts_p1, 0, active_notes)
		if not singleplayer:
			spawn_chart(charts_p2, 1, active_notes)
		add_skhint()

	win_menu = find_win()
	win_menu.hide()
	player.finished.connect(_finish)
	player.play()
	started = true

# "bye"
func _exit_tree() -> void:
	if online and Net.noterec.is_connected(_on_peer_note):
		Net.noterec.disconnect(_on_peer_note)
	if online and Net.lobby_updated.is_connected(_on_lobby_change):
		Net.lobby_updated.disconnect(_on_lobby_change)


func add_skhint() -> void:
	if fnote == INF or fnote < 6.0:
		return
	skhint = Label.new()
	skhint.text = "%s to skip intro" % Settings.key_name("skip")
	skhint.add_theme_font_size_override("font_size", 28)
	skhint.add_theme_color_override("font_outline_color", Color.BLACK)
	skhint.add_theme_constant_override("outline_size", 8)
	skhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skhint.position = Vector2(376, 150)
	skhint.size = Vector2(400, 40)
	$CanvasLayer.add_child(skhint)


func remove_skhint() -> void:
	if skhint:
		skhint.queue_free()
		skhint = null


func skip_intro() -> void:
	if skhint == null or get_song_position() > fnote - 3.0:
		return
	player.seek(fnote - 2.0)
	remove_skhint()


func _input(event):
	if finished or not started:
		return
	if event.is_action_pressed("retry") and not online:
		get_tree().reload_current_scene()
		return
	if event.is_action_pressed("skip"):
		skip_intro()
		return
	for l in 4:
		for side in 2:
			if side == 1 and (online or singleplayer):
				continue
			var action := "p%d_%d" % [side + 1, l + 1]
			if event.is_action_pressed(action) and not m_autoplay:
				hit_note(l, side)


func hit_note(lane: int, side: int):
	var song_time = get_song_position()

	var closest_note = null
	var closest_difference = HIT_WINDOW

	for i in active_notes.size():
		var note = active_notes[i]
		if note.lane != lane or note.side != side:
			continue

		var difference = abs(note.hit_time - song_time)
		if difference <= closest_difference:
			closest_difference = difference
			closest_note = i

	if closest_note != null:
		score_hit(closest_note, song_time - active_notes[closest_note].hit_time)


func score_hit(i: int, off: float) -> void:
	var note = active_notes[i]
	active_notes.remove_at(i)
	note.queue_free()

	var verdict := judge(abs(off))
	var pts := int(BPOINTS[verdict] * (1.0 + combo / 25.0))
	SCORE += pts
	combo += 1
	max_combo = maxi(max_combo, combo)
	judgements[verdict] += 1

	var timing := ""
	if verdict != "SICK!":
		if off < 0.0:
			early += 1
			timing = "early"
		else:
			late += 1
			timing = "late"
	if not m_autoplay:
		h_log.append(Vector2(note.hit_time, off))

	$NotifSpawner.spawn_notif(note.lane, note.side, pts)
	$NotifSpawner.show_verdict(note.side, verdict, timing)
	if combo % 50 == 0:
		$NotifSpawner.banner("%d COMBO!" % combo)
	counter(hvals[verdict])

	if online:
		Net.notes(note.chart_lane, true, SCORE)


func miss(i: int) -> void:
	var note = active_notes[i]
	if online:
		Net.notes(note.chart_lane, false, SCORE)
	$NotifSpawner.show_verdict(note.side, "miss")
	active_notes.remove_at(i)
	note.queue_free()
	if combo >= 10:
		shake()
	combo = 0
	misses += 1
	counter(dmg)


# p2p updates
func _on_peer_note(_pid, _inst, lane, hit, score):
	var diff: int = (score - opp_score)
	opp_score = score
	if not hit:
		$NotifSpawner.show_verdict(1, "miss")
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


func _on_lobby_change(_code: String, _song: String, players: Array) -> void:
	if not opphere or players.size() >= 2 or finished:
		return
	opphere = false
	for g in ghost_notes:
		g.queue_free()
	ghost_notes.clear()
	$NotifSpawner.banner("they left :(")


func hud() -> String:
	var txt := "SCORE: %d   COMBO: %d" % [SCORE, combo]
	if online:
		txt += "   OPP: %d" % opp_score
	txt += "\nHP: %d" % int(hp)
	if judged() > 0:
		txt += "   %.1f%%   %s" % [accuracy() * 100.0, ranked()]
	if m_autoplay:
		txt += "   AUTO"
	return txt


func _process(_delta: float) -> void:
	$CanvasLayer/SCORE.text = hud()

	if online and not bad_con and not Net.connected:
		bad_con = true
		$NotifSpawner.banner("connection lost")

	var t = get_song_position()

	if skhint and t > fnote - 3.0:
		remove_skhint()

	if m_autoplay and started:
		for i in range(active_notes.size() - 1, -1, -1):
			var note = active_notes[i]
			if t >= note.hit_time:
				score_hit(i, 0.0)

	for i in range(active_notes.size() - 1, -1, -1):
		var note = active_notes[i]
		var seconds_left: float = note.hit_time - t
		note.position.y = HIT_Y - seconds_left * scroll
		if m_hidden:
			note.modulate.a = clampf((seconds_left - 0.3) / 0.5, 0.0, 1.0)
		if seconds_left < -HIT_WINDOW:
			miss(i)
			if finished:
				return

	for i in range(ghost_notes.size() - 1, -1, -1):
		var g = ghost_notes[i]
		g.position.y = HIT_Y - ((g.hit_time - t) * scroll)
		if t > g.hit_time + 1.0:
			ghost_notes.remove_at(i)
			g.queue_free()

# pls dont change this if you dont know what ur doing or else you'll be stuck in limbo
	if not finished and started:
		var cleared = t > lnote + 1.0 and active_notes.is_empty() and ghost_notes.is_empty()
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

func judged() -> int:
	var total = misses
	for v in judgements:
		total += judgements[v]
	return total

func accuracy() -> float:
	if judged() == 0:
		return 0.0
	var got := 0.0
	for v in judgements:
		got += judgements[v] * BPOINTS[v]
	return got / (judged() * 300.0)

# ranks
func ranked() -> String:
	if judged() == 0:
		return "-"
	var ratio := accuracy()
	if ratio > 1.0:
		return "EX" if misses == 0 else "SP"
	if is_equal_approx(ratio, 0.69):
		return "noice."
	for r in RANKS:
		if ratio >= r[0]:
			return r[1]
	return "krill issue"


func find_win() -> Control:
	for c in $CanvasLayer2.get_children():
		if c.has_method("show_win"):
			return c
	var w = preload("res://scenes/winmenu.tscn").instantiate()
	$CanvasLayer2.add_child(w)
	w.name = "pausemenu2"
	return w


func save_run() -> int:
	if online or m_autoplay or failed or ded or judged() == 0:
		return -1
	var id := scene_file_path.get_file().get_basename()
	if not singleplayer:
		id += " 2p"
	return Settings.add_run(id, {
		"score": SCORE,
		"rank": ranked(),
		"acc": accuracy(),
		"combo": max_combo,
		"fc": misses == 0 and active_notes.is_empty(),
	})


func _finish() -> void:
	if finished:
		return
	finished = true
	remove_skhint()
	Net.final_score = SCORE
	Net.opp_final_score = opp_score
	if online:
		Net.finish()
	win_menu.show_win(SCORE, opp_score if online else -1, {
		"rank": "F" if failed else ranked(),
		"acc": accuracy(),
		"combo": max_combo,
		"misses": misses,
		"judgements": judgements,
		"early": early,
		"late": late,
		"failed": failed,
		"full_combo": misses == 0 and judged() > 0 and active_notes.is_empty(),
		"hits": h_log,
		"length": lnote,
		"place": save_run(),
	})
