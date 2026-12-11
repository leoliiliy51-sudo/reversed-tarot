extends Control
## 플레이어 손패의 마이너 아르카나 한 장. 마우스를 올리면 떠오르고, 누르면 사용한다.

signal used(index: int)
signal hovered(index: int, on: bool)

const FONT = preload("res://fonts/NotoSerifKR-SemiBold.ttf")
const SUIT_COLORS := {"swords": Color("5b7fa8"), "cups": Color("a83a4f"), "wands": Color("4f8a4a"), "pentacles": Color("c9a24e")}

var index := 0
var item_id := ""
var title := ""
var enabled := true
var lift := 0.0


func setup(i: int, id: String, p_title: String) -> void:
	index = i
	item_id = id
	title = p_title
	custom_minimum_size = Vector2(78, 120)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func():
		create_tween().tween_property(self, "lift", 1.0, 0.12)
		hovered.emit(index, true))
	mouse_exited.connect(func():
		create_tween().tween_property(self, "lift", 0.0, 0.12)
		hovered.emit(index, false))


func _gui_input(e: InputEvent) -> void:
	if enabled and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		used.emit(index)


func _process(_d: float) -> void:
	queue_redraw()


func _suit() -> String:
	for s in SUIT_COLORS:
		if item_id.ends_with(s):
			return s
	return "swords"


func _draw() -> void:
	var r := Rect2(4, 10 - lift * 18, 70, 104)
	var suit_c: Color = SUIT_COLORS[_suit()]
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4))
	draw_rect(r, Color("eadfc4") if enabled else Color("8f887a"))
	draw_rect(r.grow(-3), suit_c, false, 2)
	if lift > 0.01 and enabled:
		draw_rect(r.grow(3), Color(1.0, 0.85, 0.45, 0.6 * lift), false, 2)
	var c := r.get_center() + Vector2(0, -10)
	match _suit():
		"swords":
			draw_line(c + Vector2(0, -20), c + Vector2(0, 16), suit_c, 4)
			draw_line(c + Vector2(-9, 8), c + Vector2(9, 8), suit_c, 4)
		"cups":
			draw_arc(c + Vector2(0, -6), 12, 0, PI, 12, suit_c, 4)
			draw_line(c + Vector2(0, 6), c + Vector2(0, 16), suit_c, 3)
			draw_line(c + Vector2(-7, 16), c + Vector2(7, 16), suit_c, 3)
		"wands":
			draw_line(c + Vector2(-10, 16), c + Vector2(10, -18), suit_c, 5)
			draw_circle(c + Vector2(10, -18), 4, suit_c)
		"pentacles":
			draw_arc(c, 14, 0, TAU, 24, suit_c, 3)
			for i in 5:
				var a := -PI / 2 + TAU * i / 5.0
				var b := -PI / 2 + TAU * ((i + 2) % 5) / 5.0
				draw_line(c + Vector2(cos(a), sin(a)) * 12, c + Vector2(cos(b), sin(b)) * 12, suit_c, 1.5)
	var lines := 1 if FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x < r.size.x - 6 else 2
	draw_multiline_string(FONT, Vector2(r.position.x + 3, r.end.y - 10 - (lines - 1) * 14), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 6, 12, 2, Color("3a2a18"))
