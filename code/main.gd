extends Node2D

# refactoring everything.
# it starts here.

### ABDFSAYAVDFABSF THIS WAS SUCH PAIN 

const Songs := preload("res://code/songs.gd")
const Recorder := preload("res://code/recorder.gd")
const Practice := preload("res://code/practice.gd")

@onready var player = $AudioStreamPlayer

@export var charts_p1: Array[String]
@export var charts_p2: Array[String]
@export var song: AudioStream
@export var beat_prefab: PackedScene
@export var bpm := 0.0
@export var first_beat := 0.0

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
const LEAD_IN := 1.5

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
var holding = []
var recorder: Node
var practice: Node
var practiced = false
var tailless = false
var opp_combo = 0
var opp_misses = 0
var opp_got = 0
var opp_judged = 0
var hit_sfx := AudioStreamPlayer.new()
var miss_sfx := AudioStreamPlayer.new()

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
			var lane := int(entry[1])
			if m_mirror and not (online and side == 1):
				lane = 3 - lane
			var hold := float(entry[2]) / 1000.0 if entry.size() > 2 else 0.0
			var note = make_note(float(entry[0]) / 1000.0, lane, side, hold)
			note.chart_lane = int(entry[1])
			into.append(note)
			total_beats += 1
			fnote = minf(fnote, note.hit_time)
			lnote = maxf(lnote, note.hit_time + note.hold)


func make_note(time: float, lane: int, side: int, hold: float):
	var note = beat_prefab.instantiate()
	note.hit_time = time
	note.lane = lane
	note.chart_lane = lane
	note.side = side
	note.hold = hold
	dress_note(note)
	add_child(note)
	note.set_tail(hold * scroll)
	if hold > 0.0 and note.tail == null and not tailless:
		tailless = true
		push_warning("chart has hold notes but beat.tscn has no Tail node")
	return note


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
	if out.is_empty():
		out = charts_p1.duplicate()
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
	if scene_file_path == Songs.TEMPLATE and Songs.picked.has("folder"):
		load_folder(Songs.picked)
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
	load_sounds()
	if Recorder.armed and not online:
		recorder = Recorder.new()
		add_child(recorder)
		m_mirror = false
		m_autoplay = false
		m_no_fail = true
		player.pitch_scale = 1.0
	elif not online:
		practice = Practice.new()
		add_child(practice)
	Recorder.armed = false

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
		if not recorder:
			spawn_chart(charts_p1, 0, active_notes)
			if not singleplayer:
				spawn_chart(charts_p2, 1, active_notes)
			add_skhint()
			if total_beats == 0:
				$NotifSpawner.banner("no chart yet, F2 records one")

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
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F2 and not online:
		toggle_record()
		return
	if event.is_action_pressed("retry") and not online:
		Recorder.armed = recorder != null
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
			if recorder:
				if event.is_action_pressed(action):
					recorder.press(l, side)
				elif event.is_action_released(action):
					recorder.release(l, side)
			elif event.is_action_pressed(action) and not m_autoplay:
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

	if note.hold > 0.0:
		note.points = pts
		note.position.y = HIT_Y
		note.modulate.a = 1.0
		holding.append(note)
	else:
		note.queue_free()

	if hit_sfx.stream:
		hit_sfx.play()
	$NotifSpawner.spawn_notif(note.lane, note.side, pts)
	$NotifSpawner.show_verdict(note.side, verdict, timing)
	if combo % 50 == 0:
		$NotifSpawner.banner("%d COMBO!" % combo)
	counter(hvals[verdict])

	if online:
		Net.notes(note.chart_lane, true, SCORE)


func miss(i: int) -> void:
	var note = active_notes[i]
	active_notes.remove_at(i)
	note.queue_free()
	break_combo(note)


func break_combo(note) -> void:
	if online:
		Net.notes(note.chart_lane, false, SCORE)
	$NotifSpawner.show_verdict(note.side, "miss")
	if miss_sfx.stream:
		miss_sfx.play()
	if combo >= 10:
		shake()
	combo = 0
	misses += 1
	counter(dmg)


func end_hold(i: int, kept: bool) -> void:
	var note = holding[i]
	holding.remove_at(i)
	note.queue_free()
	if not kept:
		break_combo(note)
		return
	SCORE += note.points
	$NotifSpawner.spawn_notif(note.lane, note.side, note.points)
	if online:
		Net.notes(-1, true, SCORE)


# p2p updates
func _on_peer_note(_pid, _inst, lane, hit, score):
	var diff: int = (score - opp_score)
	opp_score = score
	if lane < 0:
		return
	track_opp(hit, diff)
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


func track_opp(hit: bool, diff: int) -> void:
	opp_judged += 1
	if not hit:
		opp_combo = 0
		opp_misses += 1
		return
	var base: float = diff / (1.0 + opp_combo / 25.0)
	var got := 500
	for v in BPOINTS:
		if absf(base - BPOINTS[v]) < absf(base - got):
			got = BPOINTS[v]
	opp_got += got
	opp_combo += 1


func _on_lobby_change(_code: String, _song: String, players: Array) -> void:
	if not opphere or players.size() >= 2 or finished:
		return
	opphere = false
	for g in ghost_notes:
		g.queue_free()
	ghost_notes.clear()
	$NotifSpawner.banner("they left :(")


func hud() -> String:
	if recorder:
		return "REC  %d notes\nF2 saves it" % recorder.count()
	var txt := "SCORE: %d   COMBO: %d" % [SCORE, combo]
	txt += "\nHP: %d" % int(hp)
	if judged() > 0:
		txt += "   %.1f%%   %s" % [accuracy() * 100.0, ranked()]
	if m_autoplay:
		txt += "   AUTO"
	if practice and practice.looping():
		txt += "   LOOP"
	if online:
		txt += "\nOPP: %d" % opp_score
		if opp_judged > 0:
			txt += "   x%d   %s" % [opp_combo, rank_of(opp_got / (opp_judged * 300.0), opp_misses)]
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

	for i in range(holding.size() - 1, -1, -1):
		var note = holding[i]
		var left: float = note.hit_time + note.hold - t
		note.set_tail(maxf(left, 0.0) * scroll)
		if left <= 0.0:
			end_hold(i, true)
		elif not m_autoplay and not Input.is_action_pressed("p%d_%d" % [note.side + 1, note.lane + 1]):
			end_hold(i, left <= HIT_WINDOW)
			if finished:
				return

	for i in range(ghost_notes.size() - 1, -1, -1):
		var g = ghost_notes[i]
		g.position.y = HIT_Y - ((g.hit_time - t) * scroll)
		if t > g.hit_time + g.hold + 1.0:
			ghost_notes.remove_at(i)
			g.queue_free()

# pls dont change this if you dont know what ur doing or else you'll be stuck in limbo
	if not finished and started:
		var looping = practice and practice.looping()
		var cleared = not looping and total_beats > 0 and t > lnote + 1.0 and active_notes.is_empty() and ghost_notes.is_empty() and holding.is_empty()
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
	return rank_of(accuracy(), misses)

func rank_of(ratio: float, missed: int) -> String:
	if ratio > 1.0:
		return "EX" if missed == 0 else "SP"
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
	if online or m_autoplay or practiced or failed or ded or judged() == 0:
		return -1
	var id := song_id()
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
	if recorder:
		stop_recording()
		return
	if practice and practice.looping():
		player.play()
		practice.again()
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


func load_sounds() -> void:
	for pair in [[hit_sfx, "res://assets/hit"], [miss_sfx, "res://assets/miss"]]:
		for ext in [".ogg", ".wav"]:
			if ResourceLoader.exists(pair[1] + ext):
				pair[0].stream = load(pair[1] + ext)
		pair[0].bus = "SFX"
		pair[0].max_polyphony = 8
		add_child(pair[0])


func load_folder(info: Dictionary) -> void:
	var stems := AudioStreamSynchronized.new()
	stems.stream_count = info["stems"].size()
	for i in info["stems"].size():
		stems.set_sync_stream(i, load(info["folder"].path_join(info["stems"][i])))
	song = stems
	charts_p1 = chart_paths(info, "p1")
	charts_p2 = chart_paths(info, "p2")
	bpm = info["bpm"]
	first_beat = info["first_beat"]
	var lbg = get_node_or_null("CanvasLayer/Lbg")
	if lbg:
		lbg.ssbg.texture = load(info["art"]) if ResourceLoader.exists(info["art"]) else load("res://assets/epng.png")


func chart_paths(info: Dictionary, key: String) -> Array[String]:
	var out: Array[String] = []
	for file in info[key]:
		var path: String = info["folder"].path_join(file)
		if FileAccess.file_exists(path):
			out.append(path)
	return out


func song_id() -> String:
	if scene_file_path == Songs.TEMPLATE and Songs.picked.has("id"):
		return Songs.picked["id"]
	return scene_file_path.get_file().get_basename()


func load_section(from: float, to: float) -> void:
	if judged() > 0:
		$NotifSpawner.banner("%.1f%%" % (accuracy() * 100.0))
	for note in active_notes + holding:
		note.queue_free()
	active_notes.clear()
	holding.clear()
	taken.clear()
	SCORE = 0
	combo = 0
	max_combo = 0
	misses = 0
	early = 0
	late = 0
	total_beats = 0
	hp = HP
	ded = false
	h_log.clear()
	for v in judgements:
		judgements[v] = 0
	spawn_chart(charts_p1, 0, active_notes)
	if not singleplayer:
		spawn_chart(charts_p2, 1, active_notes)
	for i in range(active_notes.size() - 1, -1, -1):
		var note = active_notes[i]
		if note.hit_time < from or note.hit_time > to:
			note.queue_free()
			active_notes.remove_at(i)
	remove_skhint()
	m_no_fail = true
	practiced = true
	player.seek(maxf(from - LEAD_IN, 0.0))


func toggle_record() -> void:
	if recorder:
		stop_recording()
		return
	Recorder.armed = true
	get_tree().reload_current_scene()


func stop_recording() -> void:
	finished = true
	player.stop()
	var saved: String = recorder.save()
	print("chart saved to: ", saved)
	$NotifSpawner.banner("chart saved!" if saved != "" else "nothing recorded")
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()
