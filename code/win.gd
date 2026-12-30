extends Control

@onready var title: Label = $Control/TextureRect/VBoxContainer/Label2
@onready var label5: Label = $Control/TextureRect/VBoxContainer/Label5
@onready var rank_label: Label = $Control/TextureRect/VBoxContainer/Rank
@onready var stats_label: Label = $Control/TextureRect/VBoxContainer/Stats
@onready var judges_label: Label = $Control/TextureRect/VBoxContainer/Judges
@onready var timing_label: Label = $Control/TextureRect/VBoxContainer/Timing
@onready var graph: Control = $Control/TextureRect/VBoxContainer/Graph
@onready var badge_label: Label = $Control/TextureRect/VBoxContainer/Badge

var hits := []
var length := 1.0


# uhhh go look at main.gd
func _ready() -> void:
	hide()
	process_mode = Node.PROCESS_MODE_ALWAYS
	graph.draw.connect(draw_graph)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("retry"):
		_on_restart_pressed()


func show_win(score: int, opp_score: int = -1, stats: Dictionary = {}) -> void:
	## debug print("[win] me: ", score, " opp: ", opp_score)
	if stats:
		fill(stats)
	var tail := "" if opp_score < 0 else " vs %d" % opp_score
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v): label5.text = str(int(v)) + tail, 0.0, float(score), 1.2)
	show()
	get_tree().paused = true


func fill(s: Dictionary) -> void:
	var j: Dictionary = s["judgements"]
	title.text = "Skill Issue" if s["failed"] else "Track Finished!"
	rank_label.text = s["rank"]
	stats_label.text = "accuracy %.1f%%\nmax combo %d   misses %d" % [s["acc"] * 100.0, s["combo"], s["misses"]]
	judges_label.text = "SICK! %d   baller %d\nnice %d   ok %d" % [j["SICK!"], j["baller"], j["nice"], j["ok"]]
	timing_label.text = "early %d   late %d" % [s["early"], s["late"]]

	var badges := []
	if s["full_combo"]:
		badges.append("FULL COMBO!")
	if s["place"] == 0:
		badges.append("NEW BEST!")
	elif s["place"] > 0:
		badges.append("#%d on your board" % (s["place"] + 1))
	badge_label.text = "  ".join(badges)

	hits = s["hits"]
	length = maxf(s["length"], 1.0)
	if hits.size() >= 10:
		var sum := 0.0
		for h in hits:
			sum += h.y
		timing_label.text += "   avg %+d ms" % roundi(sum / hits.size() * 1000.0)
	graph.visible = not hits.is_empty()
	graph.queue_redraw()


func draw_graph() -> void:
	var s := graph.size
	graph.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.35))
	graph.draw_line(Vector2(0, s.y / 2), Vector2(s.x, s.y / 2), Color(1, 1, 1, 0.4))
	for h in hits:
		var at := Vector2(h.x / length * s.x, s.y / 2 + clampf(h.y / 0.1, -1.0, 1.0) * (s.y / 2 - 3))
		graph.draw_circle(at, 2.0, Color(0.55, 0.75, 1.0) if h.y < 0.0 else Color(1.0, 0.65, 0.4))


func resume() -> void:
	get_tree().paused = false
	hide()


# online goes back to the lobby, offline just restarts
func _on_restart_pressed() -> void:
	resume()
	if Net.rcode != "":
		get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	else:
		get_tree().reload_current_scene()


func _on_mainmenu_pressed() -> void:
	resume()
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
