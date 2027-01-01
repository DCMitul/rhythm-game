extends Control

const RANGES := {
	"speed": [0.5, 2.0, 0.05],
	"offset": [-200.0, 200.0, 1.0],
	"volume": [0.0, 1.0, 0.05],
	"sfx": [0.0, 1.0, 0.05],
	"dim": [0.0, 0.9, 0.05],
}
const CHECKS := ["shake", "fullscreen"]
const TAPS := 16

@export var click: AudioStream
@export var click_bpm := 120.0

var clicker := AudioStreamPlayer.new()
var key_buttons := {}
var waiting := ""
var taps := []
var calibrating := false


func part(node_name: String) -> Node:
	return find_child(node_name, true, false)


func _ready() -> void:
	for key in RANGES:
		setup_slider(key)
	for key in CHECKS:
		setup_check(key)
	for action in Settings.ACTIONS:
		var button := part(action) as Button
		if button:
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(wait_for_key.bind(action))
			key_buttons[action] = button
	on_press("reset_keys", reset_keys)
	on_press("calibrate", start_calibration)
	on_press("back", go_back)
	clicker.stream = click
	add_child(clicker)
	refresh()


func on_press(node_name: String, what: Callable) -> void:
	var button := part(node_name) as BaseButton
	if button:
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(what)


func setup_slider(key: String) -> void:
	var slider := part(key) as Slider
	if slider == null:
		return
	slider.min_value = RANGES[key][0]
	slider.max_value = RANGES[key][1]
	slider.step = RANGES[key][2]
	slider.value = Settings.opts[key]
	var readout := slider.find_child("Value", true, false)
	if readout:
		readout.text = shown(key, slider.value)
	slider.value_changed.connect(func(v: float):
		Settings.opts[key] = v
		if readout:
			readout.text = shown(key, v)
		Settings.apply())
	slider.drag_ended.connect(func(_changed: bool): Settings.save())


func shown(key: String, value: float) -> String:
	match key:
		"speed":
			return "%.2fx" % value
		"offset":
			return "%+d ms" % roundi(value)
	return "%d%%" % roundi(value * 100.0)


func setup_check(key: String) -> void:
	var check := part(key) as BaseButton
	if check == null:
		return
	check.toggle_mode = true
	check.set_pressed_no_signal(Settings.opts[key])
	check.toggled.connect(func(on: bool):
		Settings.opts[key] = on
		Settings.apply()
		Settings.save())


func refresh() -> void:
	for action in key_buttons:
		key_buttons[action].text = "press a key..." if waiting == action else Settings.key_name(action)


func wait_for_key(action: String) -> void:
	stop_calibration()
	waiting = action
	refresh()


func reset_keys() -> void:
	waiting = ""
	Settings.reset_keys()
	refresh()


func say(text: String) -> void:
	var label := part("calibrate_label")
	if label:
		label.text = text


func start_calibration() -> void:
	if click == null:
		say("no click sound set")
		return
	waiting = ""
	refresh()
	taps.clear()
	calibrating = true
	clicker.play()
	say("tap SPACE on every click  (0/%d)" % TAPS)


func stop_calibration() -> void:
	if not calibrating:
		return
	calibrating = false
	clicker.stop()
	say("calibration cancelled")


func tap() -> void:
	var beat := 60.0 / click_bpm
	var t := clicker.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var off := fposmod(t, beat)
	if off > beat / 2.0:
		off -= beat
	taps.append(off * 1000.0)
	say("tap SPACE on every click  (%d/%d)" % [taps.size(), TAPS])
	if taps.size() < TAPS:
		return
	calibrating = false
	clicker.stop()
	taps.sort()
	var middle := taps.size() >> 1
	var result := clampf(roundf((taps[middle - 1] + taps[middle]) / 2.0), -200.0, 200.0)
	Settings.opts["offset"] = result
	var slider := part("offset") as Slider
	if slider:
		slider.value = result
	Settings.save()
	say("offset set to %+d ms" % roundi(result))


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if waiting != "":
		get_viewport().set_input_as_handled()
		if event.physical_keycode != KEY_ESCAPE:
			Settings.rebind(waiting, event.physical_keycode)
		waiting = ""
		refresh()
	elif calibrating:
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_ESCAPE:
			stop_calibration()
		elif event.physical_keycode == KEY_SPACE:
			tap()
	elif event.is_action_pressed("esc"):
		go_back()


func go_back() -> void:
	Settings.save()
	get_tree().change_scene_to_file(Settings.back_to)
