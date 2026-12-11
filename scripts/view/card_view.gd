extends Node2D
## 테이블 위 메이저 아르카나 카드. 원점 = 카드 가운데.
## 그림이 생기면 art/cards/<id>.png (앞면, 정방향 기준)와 art/cards/back.png 를 넣으면 그 그림을 쓴다.

const W := 96.0
const H := 150.0
const FONT = preload("res://fonts/NotoSerifKR-SemiBold.ttf")
const I18N = preload("res://scripts/i18n.gd")

var card = null
var face_up := false
var highlight := false
var tag := ""
var tag_color := Color.WHITE
var glow := 0.0
var t := 0.0
static var _tex_cache := {}


static func _tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var p := "res://art/cards/%s.png" % name
		_tex_cache[name] = load(p) if ResourceLoader.exists(p) else null
	return _tex_cache[name]


func _process(delta: float) -> void:
	t += delta
	if highlight or glow > 0.0:
		queue_redraw()


## 뒤집기 애니메이션 (가로로 접혔다 펴짐). 역방향이면 펼친 뒤 180도 돈다.
func flip_up() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	await tw.finished
	face_up = true
	queue_redraw()
	var tw2 := create_tween()
	tw2.tween_property(self, "scale:x", scale.y, 0.14).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	if card != null and card.reversed:
		var tw3 := create_tween()
		tw3.tween_property(self, "rotation", PI, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw3.finished


func _draw() -> void:
	var r := Rect2(-W / 2, -H / 2, W, H)
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.45))
	if glow > 0.0:
		for i in 4:
			draw_rect(r.grow(4 + i * 4), Color(1.0, 0.15, 0.25, 0.12 * glow))
	if highlight:
		var a := 0.35 + 0.25 * sin(t * 4.0)
		draw_rect(r.grow(6), Color(1.0, 0.85, 0.45, a), false, 3)
	if face_up and card != null:
		_draw_face(r)
	else:
		_draw_back(r)
	if tag != "":
		var tr := Rect2(-W / 2, H / 2 + 8, W, 24)
		draw_rect(tr, Color(0, 0, 0, 0.7))
		draw_string(FONT, Vector2(-W / 2, H / 2 + 26), tag, HORIZONTAL_ALIGNMENT_CENTER, W, 14, tag_color)


func _draw_back(r: Rect2) -> void:
	var tex := _tex("back")
	if tex:
		draw_texture_rect(tex, r, false)
		return
	draw_rect(r, Color("1b1730"))
	draw_rect(r.grow(-5), Color("c9a24e"), false, 2)
	draw_rect(r.grow(-10), Color(0.79, 0.64, 0.3, 0.4), false, 1)
	draw_circle(Vector2.ZERO, 22, Color("2a2448"))
	draw_arc(Vector2.ZERO, 22, 0, TAU, 32, Color("c9a24e"), 1.5)
	for i in 8:
		var a := TAU * i / 8.0
		draw_line(Vector2(cos(a), sin(a)) * 26, Vector2(cos(a), sin(a)) * 40, Color(0.79, 0.64, 0.3, 0.7), 1.5)
	draw_circle(Vector2(6, -4), 10, Color("1b1730"))
	draw_arc(Vector2(0, 0), 12, PI * 0.35, PI * 1.65, 16, Color("e8d9a8"), 2)


func _draw_face(r: Rect2) -> void:
	var tex := _tex(card.id)
	if tex:
		draw_texture_rect(tex, r, false)
	else:
		draw_rect(r, Color("eadfc4"))
		draw_rect(r.grow(-4), Color("8a6a2e"), false, 2)
		draw_string(FONT, Vector2(-W / 2, -H / 2 + 22), card.numeral, HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color("3a2a18"))
		_draw_symbol(card.id)
		var ttl := I18N.t(card.title)
		var nl := 1 if FONT.get_string_size(ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x < W - 10 else 2
		draw_multiline_string(FONT, Vector2(-W / 2 + 5, H / 2 - 12 - (nl - 1) * 14), ttl, HORIZONTAL_ALIGNMENT_CENTER, W - 10, 13, 2, Color("3a2a18"))
	if card.reversed:
		# 역방향 표시: 붉은 테두리
		draw_rect(r.grow(1), Color("d0263f"), false, 3)


func _draw_symbol(id: String) -> void:
	var ink := Color("4a2f6a")
	var gold := Color("b8862e")
	match id:
		"fool":
			draw_circle(Vector2(0, 0), 20, gold)
			draw_line(Vector2(-26, 22), Vector2(26, 22), ink, 3)
		"magician":
			draw_arc(Vector2(-10, 0), 10, 0, TAU, 20, ink, 3)
			draw_arc(Vector2(10, 0), 10, 0, TAU, 20, ink, 3)
		"priestess":
			draw_circle(Vector2(0, 0), 20, ink)
			draw_circle(Vector2(8, -4), 18, Color("eadfc4"))
		"wheel":
			draw_arc(Vector2.ZERO, 24, 0, TAU, 32, gold, 3)
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 24, gold, 2)
		"death":
			draw_line(Vector2(-4, -26), Vector2(-4, 26), ink, 3)
			draw_arc(Vector2(-4, -26), 26, 0, PI * 0.45, 12, ink, 3)
		"tower":
			draw_rect(Rect2(-10, -20, 20, 44), ink)
			draw_polyline(PackedVector2Array([Vector2(16, -30), Vector2(6, -14), Vector2(14, -12), Vector2(2, 4)]), gold, 3)
		"moon":
			draw_circle(Vector2(0, 0), 22, gold)
			draw_circle(Vector2(10, -6), 20, Color("eadfc4"))
		"sun":
			draw_circle(Vector2.ZERO, 14, gold)
			for i in 12:
				var a := TAU * i / 12.0
				draw_line(Vector2(cos(a), sin(a)) * 18, Vector2(cos(a), sin(a)) * 28, gold, 2)
