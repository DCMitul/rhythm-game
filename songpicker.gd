extends HBoxContainer

const CARD := Vector2(100, 300)
const MOVE := 90.0 
var selected: Button


func _ready() -> void:
	for btn in get_children():
		wrap_card(btn)
	await get_tree().process_frame
	var sc := get_parent() as ScrollContainer
	sc.position = Vector2.ZERO
	sc.size = Vector2(get_viewport_rect().size.x, CARD.y + MOVE + 30)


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


func slide(btn: Button, extra: float) -> void:
	var t := create_tween()
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(btn, "size:y", CARD.y + extra, 0.2)


func select(btn: Button) -> void:
	if selected:
		slide(selected, 0.0)
	selected = btn
	slide(btn, MOVE)


func unhover(btn: Button) -> void:
	if btn != selected:
		slide(btn, 0.0)
		
#debug i hate dimesnadniasofinasifbauibfuabfasdudfbnas
	await get_tree().process_frame
	var sc := get_parent() as ScrollContainer
	print("screen ", get_viewport_rect().size)
	print("scroll size ", sc.size, " pos ", sc.global_position)
	print("anchors ", sc.anchor_left, " ", sc.anchor_right)
