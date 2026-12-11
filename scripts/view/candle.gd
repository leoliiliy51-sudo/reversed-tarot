extends Node2D
## 촛불 하나 = 생명 하나. 꺼질 때 연기가 피어오른다.

var lit := true
var t := 0.0
var smoke := 0.0
var pop := 0.0


func _ready() -> void:
	t = randf() * 10.0


func set_lit(v: bool) -> void:
	lit = v
	queue_redraw()


func extinguish() -> void:
	if not lit:
		return
	lit = false
	smoke = 1.0
	create_tween().tween_property(self, "smoke", 0.0, 1.2)


func relight() -> void:
	lit = true
	pop = 1.0
	create_tween().tween_property(self, "pop", 0.0, 0.5)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	# 받침과 초
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 4), Vector2(20, 4), Vector2(14, -4), Vector2(-14, -4)]), Color("8a6a2e"))
	draw_rect(Rect2(-8, -52, 16, 50), Color("e9dfc9"))
	draw_rect(Rect2(-8, -52, 5, 50), Color(1, 1, 1, 0.25))
	draw_line(Vector2(5, -52), Vector2(5, -40), Color("d8ccb2"), 3)
	draw_line(Vector2(0, -52), Vector2(0, -58), Color("2b2018"), 2)
	if lit:
		var flick := 1.0 + sin(t * 13.0) * 0.08 + sin(t * 7.3) * 0.06 + pop * 0.6
		var top := Vector2(sin(t * 5.0) * 1.5, -58 - 22 * flick)
		for i in 4:
			draw_circle(Vector2(0, -64), 34 - i * 7, Color(1.0, 0.7, 0.3, 0.05))
		var flame := PackedVector2Array([Vector2(0, -56), Vector2(6, -62), Vector2(5, -70), top, Vector2(-5, -70), Vector2(-6, -62)])
		draw_colored_polygon(flame, Color("ffb347"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -57), Vector2(3, -62), Vector2(0, -70), Vector2(-3, -62)]), Color("fff2c0"))
	if smoke > 0.0:
		for i in 5:
			var k := 1.0 - smoke
			draw_circle(Vector2(sin(i * 1.7 + k * 4) * 8 * k, -60 - k * 70 - i * 10), 4 + i * 2 * k, Color(0.7, 0.7, 0.75, 0.25 * smoke))
