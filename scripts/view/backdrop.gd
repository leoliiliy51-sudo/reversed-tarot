extends Node2D
## 살롱의 뒷벽 (점술사 뒤). 그림이 생기면 art/background/wall.png 를 넣으면 그 그림을 쓴다.

const ART := "res://art/background/wall.png"
var tex: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(ART):
		tex = load(ART)


func _draw() -> void:
	if tex:
		draw_texture_rect(tex, Rect2(0, 0, 1280, 720), false)
		return
	draw_rect(Rect2(0, 0, 1280, 720), Color("120d19"))
	# 벽 판넬
	for i in 9:
		var x := 80 + i * 140
		draw_rect(Rect2(x, 40, 2, 340), Color(1, 1, 1, 0.025))
	# 아치형 창과 그믐달
	var c := Vector2(640, 150)
	draw_circle(c, 150, Color("1a1326"))
	draw_arc(c, 150, PI, TAU, 48, Color("3b2a4a"), 3)
	draw_rect(Rect2(490, 150, 300, 230), Color("1a1326"))
	draw_line(Vector2(490, 150), Vector2(490, 380), Color("3b2a4a"), 3)
	draw_line(Vector2(790, 150), Vector2(790, 380), Color("3b2a4a"), 3)
	for k in 40:
		var star := Vector2(510 + (k * 97) % 260, 30 + (k * 53) % 300)
		if star.distance_to(c) < 145 or (star.x > 495 and star.x < 785 and star.y > 150):
			draw_circle(star, 1.2, Color(1, 1, 1, 0.25))
	draw_circle(Vector2(700, 110), 34, Color("0d0a12"))
	draw_arc(Vector2(700, 110), 34, -1.2, 1.2, 24, Color(0.85, 0.8, 1.0, 0.5), 2)
	# 커튼
	for side in [-1, 1]:
		var x0: float = 0.0 if side == -1 else 1280.0
		var pts := PackedVector2Array([
			Vector2(x0, 0), Vector2(x0 - side * 300, 0), Vector2(x0 - side * 230, 120),
			Vector2(x0 - side * 170, 260), Vector2(x0 - side * 150, 400), Vector2(x0, 400)])
		draw_colored_polygon(pts, Color("3d0f22"))
		for f in 5:
			var fx: float = x0 - side * (40 + f * 50)
			draw_line(Vector2(fx, 0), Vector2(fx + side * 20, 400), Color(0, 0, 0, 0.25), 6)
		draw_line(Vector2(x0 - side * 300, 6), Vector2(x0, 6), Color("8a6a2e"), 4)
	# 촛불이 벽에 비치는 빛
	for i in 6:
		draw_circle(Vector2(640, 330), 380 - i * 50, Color(1.0, 0.65, 0.3, 0.015))
