extends HBoxContainer

const CARD := Vector2(100, 300)
const MOVE := 90.0 
const SONGS := {
	"megalovania": "res://levels/megalovania.tscn",
	"sugarcrash": "res://levels/sugarcrash.tscn",
	"idol": "res://levels/idol.tscn",
	"buzz": "res://levels/buzz.tscn",
	"rickroll": "res://levels/rickroll.tscn",
}
var art_bg := TextureRect.new()
const ART := {
	"megalovania": "res://art/sansbg.jpg",
	"idol": "res://art/bg1.jpg",
	"sugarcrash": "res://art/bg2.jpg",
	"buzz": "res://art/bg3.png",
	"rickroll": "res://art/bg4.png"
}

var selected: Button

func _ready() -> void:
	for btn in get_children():
		wrap_card(btn)
	await get_tree().process_frame
	var sc := get_parent() as ScrollContainer
	sc.position = Vector2.ZERO
	sc.size = Vector2(get_viewport_rect().size.x, CARD.y + MOVE + 30)
	var root := sc.get_parent()
	art_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_bg.modulate = Color(0.45, 0.45, 0.45)
	root.add_child(art_bg)
	root.move_child(art_bg, 0)
	art_bg.size = get_viewport_rect().size

func wrap_card(btn: Button) -> void:
	var slot := Control.new()
	slot.custom_minimum_size = CARD + Vector2(0, MOVE)
	add_child(slot)
	btn.reparent(slot, false)
	btn.clip_text = true
	btn.position = Vector2.ZERO
	btn.size = CARD
	btn.pressed.connect(select.bind(btn))
	btn.mouse_entered.connect(slide.bind(btn, MOVE))
	btn.mouse_exited.connect(unhover.bind(btn))
	btn.mouse_entered.connect(show_art.bind(btn.name))


func slide(btn: Button, extra: float) -> void:
	var t := create_tween()
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(btn, "size:y", CARD.y + extra, 0.2)


func select(btn: Button) -> void:
	if btn == selected:
		if SONGS.has(btn.name):
			get_tree().change_scene_to_file(SONGS[btn.name])
			return
	if selected:
		slide(selected, 0.0)
	selected = btn
	slide(btn, MOVE)


func unhover(btn: Button) -> void:
	show_art(selected.name if selected else "")
	if btn != selected:
		slide(btn, 0.0)
		
#debug i hate dimesnadniasofinasifbauibfuabfasdudfbnas
	await get_tree().process_frame
	var sc := get_parent() as ScrollContainer
	print("screen ", get_viewport_rect().size)
	print("scroll size ", sc.size, " pos ", sc.global_position)
	print("anchors ", sc.anchor_left, " ", sc.anchor_right)

func show_art(song: String) -> void:
	if ART.has(song) and ResourceLoader.exists(ART[song]):
		
		art_bg.texture = load(ART[song])
	else:
		art_bg.texture = null
