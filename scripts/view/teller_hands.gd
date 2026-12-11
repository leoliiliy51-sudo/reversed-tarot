extends Node2D
## 테이블 위에 올려진 점술사의 두 손. 균열부터 떨리고, 반칙 단서가 나올 때 덱 쪽으로 움직인다.

var stage := 0
var t := 0.0
var reach := 0.0


func reach_for_deck() -> void:
	var tw := create_tween()
	tw.tween_property(self, "reach", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.25)
	tw.tween_property(self, "reach", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	for side in [-1, 1]:
		var base := Vector2(640 + side * 150, 396)
		if side == 1:
			base = base.lerp(Vector2(700, 440), reach)
		if stage >= 1:
			base += Vector2(sin(t * 31 + side) , cos(t * 27)) * stage * 0.9
		# 소매
		var sleeve := PackedVector2Array([
			base + Vector2(-side * 70, -30), base + Vector2(-side * 10, -26),
			base + Vector2(-side * 4, 10), base + Vector2(-side * 80, 14)])
		draw_colored_polygon(sleeve, Color("231432"))
		draw_polyline(sleeve, Color(0.75, 0.6, 0.3, 0.4), 1.5)
		# 손
		draw_set_transform(base + Vector2(side * 22, -8), side * 0.25, Vector2(1, 0.55))
		draw_circle(Vector2.ZERO, 26, Color("cdbcd0"))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		for f in 4:
			var fp := base + Vector2(side * (34 + f * 2), -18 + f * 7)
			draw_line(fp, fp + Vector2(side * 18, 2), Color("cdbcd0"), 6)
		if stage == 3:
			draw_line(base + Vector2(side * 52, -16), base + Vector2(side * 60, -14), Color("2a0a14"), 4)
