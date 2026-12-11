extends Node2D
## 점술사와 플레이어 사이의 테이블 (1인칭 시점, 원근감 있는 사다리꼴).

const ART := "res://art/background/table.png"
var tex: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(ART):
		tex = load(ART)


func _draw() -> void:
	if tex:
		draw_texture_rect(tex, Rect2(0, 370, 1280, 350), false)
		return
	var cloth := PackedVector2Array([Vector2(200, 378), Vector2(1080, 378), Vector2(1480, 720), Vector2(-200, 720)])
	draw_colored_polygon(cloth, Color("2b0f24"))
	# 안쪽 무늬 (원형 스프레드 자리)
	draw_set_transform(Vector2(640, 520), 0, Vector2(1, 0.42))
	draw_arc(Vector2.ZERO, 300, 0, TAU, 96, Color(0.85, 0.65, 0.3, 0.18), 3)
	draw_arc(Vector2.ZERO, 280, 0, TAU, 96, Color(0.85, 0.65, 0.3, 0.10), 2)
	for i in 12:
		var a := TAU * i / 12.0
		draw_circle(Vector2(cos(a), sin(a)) * 290, 5, Color(0.85, 0.65, 0.3, 0.2))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# 금색 테두리
	draw_line(Vector2(200, 378), Vector2(1080, 378), Color("b8913f"), 4)
	draw_line(Vector2(200, 384), Vector2(1080, 384), Color(0.72, 0.57, 0.25, 0.35), 2)
	# 앞쪽 어둠 (플레이어 쪽)
	for i in 8:
		draw_rect(Rect2(0, 650 + i * 9, 1280, 9), Color(0, 0, 0, 0.06 * i))
