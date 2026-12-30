extends Node2D

@export var hit_notif_0: PackedScene
@export var hit_notif_1: PackedScene

@export var color0: Color
@export var color1: Color

const VCOLORS := {
	"SICK!": Color(1.0, 0.85, 0.25),
	"baller": Color(0.35, 0.85, 1.0),
	"nice": Color(0.5, 1.0, 0.5),
	"ok": Color(0.85, 0.85, 0.85),
	"miss": Color(1.0, 0.35, 0.35),
}
const TCOLORS := { "early": Color(0.55, 0.75, 1.0), "late": Color(1.0, 0.65, 0.4) }

var verdicts := []
var tweens := [null, null]


func _ready() -> void:
	for side in 2:
		var label := big_label(Vector2(286 + side * 600, 360), 44)
		label.modulate.a = 0.0
		var timing := big_label(Vector2.ZERO, 24)
		timing.reparent(label, false)
		timing.position = Vector2(0, 48)
		verdicts.append(label)


func big_label(at: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 10
	add_child(l)
	l.size = Vector2(500, 56)
	l.position = at - l.size / 2
	l.pivot_offset = l.size / 2
	return l


func show_verdict(side: int, verdict: String, timing := "") -> void:
	var label: Label = verdicts[side]
	var sub: Label = label.get_child(0)
	label.text = verdict
	label.add_theme_color_override("font_color", VCOLORS[verdict])
	sub.text = timing
	if timing != "":
		sub.add_theme_color_override("font_color", TCOLORS[timing])

	if tweens[side]:
		tweens[side].kill()
	label.modulate.a = 1.0
	label.scale = Vector2(1.3, 1.3)
	var t := create_tween()
	t.tween_property(label, "scale", Vector2.ONE, 0.1)
	t.tween_interval(0.35)
	t.tween_property(label, "modulate:a", 0.0, 0.2)
	tweens[side] = t


func banner(text: String) -> void:
	var l := big_label(Vector2(576, 220), 56)
	l.text = text
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 40, 1.4)
	t.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(l.queue_free)


func spawn_notif(lane:int, side:int, score:int):
	var pos = Node2D.new()
	pos.position = Vector2(136 + lane * 100 + side * 600, 440)
	pos.z_index = 10
	var hit
	if(side == 0):
		hit = hit_notif_0.instantiate()
	else:
		hit = hit_notif_1.instantiate()
	hit.text = "+ " + str(score)
	hit.add_theme_font_size_override("font_size", 28)
	hit.add_theme_color_override("font_outline_color", Color.BLACK)
	hit.add_theme_constant_override("outline_size", 8)
	var width: float = hit.get_theme_font("font").get_string_size(hit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	pos.position.x -= width / 2
	pos.add_child(hit)
	add_child(pos)
	hit._play(side)

	await hit.get_child(0).animation_finished
	pos.queue_free()
