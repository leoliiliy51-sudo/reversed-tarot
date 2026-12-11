extends Node2D
## 테이블 위 작은 소품들: 장전 공개 패, 점술사 손패(뒷면), 남은 덱 더미.

const FONT = preload("res://fonts/NotoSansKR-Bold.ttf")

var rev := 0
var up := 0
var left_rev := 0
var left_up := 0
var counts_hidden := false
var opp_hand := 0
var deck_count := 0
var flash := 0.0


func set_state(p: Dictionary) -> void:
	for k in p:
		set(k, p[k])
	queue_redraw()


func pulse() -> void:
	flash = 1.0
	var tw := create_tween()
	tw.tween_method(func(v): flash = v; queue_redraw(), 1.0, 0.0, 0.8)


func _draw() -> void:
	# 장전 공개 패 (덱 왼쪽)
	var p := Rect2(392, 430, 130, 100)
	draw_rect(Rect2(p.position + Vector2(4, 5), p.size), Color(0, 0, 0, 0.4))
	draw_rect(p, Color("1d1626"))
	draw_rect(p.grow(-3), Color(0.79, 0.64, 0.3, 0.6 + 0.4 * flash), false, 1.5)
	draw_string(FONT, Vector2(p.position.x, p.position.y + 24), "이번 장전", HORIZONTAL_ALIGNMENT_CENTER, p.size.x, 13, Color(1, 1, 1, 0.55))
	if counts_hidden:
		draw_string(FONT, Vector2(p.position.x, p.position.y + 66), "? · ?", HORIZONTAL_ALIGNMENT_CENTER, p.size.x, 26, Color("ff5577"))
		draw_string(FONT, Vector2(p.position.x, p.position.y + 90), "그림자에 가려졌다", HORIZONTAL_ALIGNMENT_CENTER, p.size.x, 11, Color(1, 1, 1, 0.5))
	else:
		draw_string(FONT, Vector2(p.position.x + 8, p.position.y + 60), "역 %d" % rev, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ff5f7a"))
		draw_string(FONT, Vector2(p.position.x + 68, p.position.y + 60), "정 %d" % up, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffd27a"))
		draw_string(FONT, Vector2(p.position.x, p.position.y + 88), "남은: 역 %d · 정 %d" % [left_rev, left_up], HORIZONTAL_ALIGNMENT_CENTER, p.size.x, 12, Color(1, 1, 1, 0.6))
	# 덱 더미 (현재 카드 아래 쌓인 두께)
	for i in mini(deck_count - 1, 6):
		var r := Rect2(640 - 48 + 3 + i * 1.5, 480 - 75 + 4 + i * 2.5, 96, 150)
		draw_rect(r, Color("15122a"))
		draw_rect(r, Color(0.79, 0.64, 0.3, 0.35), false, 1)
	# 점술사 손패 (뒷면)
	for i in opp_hand:
		var r := Rect2(905 + i * 22, 336 + absf(i - (opp_hand - 1) / 2.0) * 3, 30, 46)
		draw_rect(r, Color("1b1730"))
		draw_rect(r.grow(-2), Color("c9a24e"), false, 1)
