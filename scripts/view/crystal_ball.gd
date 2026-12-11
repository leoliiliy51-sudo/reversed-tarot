extends Node2D
## 점술사의 평정을 보여주는 수정구. 둘레의 금빛 고리 = 평정 수치, 금 = 단계.

const GLOW := [Color("e8c46a"), Color("d8d0ff"), Color("b77bff"), Color("ff3355")]
const CRACKS := [
	[Vector2(-10, -30), Vector2(-2, -14), Vector2(-12, 0), Vector2(-4, 12)],
	[Vector2(18, -26), Vector2(8, -10), Vector2(20, 4)],
	[Vector2(-30, 6), Vector2(-14, 10), Vector2(-6, 26)],
	[Vector2(4, 30), Vector2(10, 12), Vector2(28, 14)],
	[Vector2(-24, -20), Vector2(-8, -24)],
	[Vector2(30, -8), Vector2(14, -2), Vector2(4, -4)],
]
const CRACKS_PER_STAGE := [0, 1, 3, 6]

var composure := 100.0
var stage := 0
var t := 0.0


func set_composure(v: float, s: int) -> void:
	stage = s
	create_tween().tween_property(self, "composure", v, 0.6)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	# 받침
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 44), Vector2(34, 44), Vector2(22, 28), Vector2(-22, 28)]), Color("6e5224"))
	draw_rect(Rect2(-38, 44, 76, 6), Color("8a6a2e"))
	# 구체
	var g: Color = GLOW[stage]
	var pulse := 0.5 + 0.5 * sin(t * 2.0)
	draw_circle(Vector2.ZERO, 46, Color(0.12, 0.1, 0.2))
	for i in 5:
		draw_circle(Vector2(0, 4), 40 - i * 7, Color(g, 0.06 + 0.03 * pulse))
	draw_circle(Vector2(-14, -16), 9, Color(1, 1, 1, 0.25))
	draw_arc(Vector2.ZERO, 46, 0, TAU, 48, Color(1, 1, 1, 0.15), 2)
	# 금
	for i in CRACKS_PER_STAGE[stage]:
		draw_polyline(PackedVector2Array(CRACKS[i]), Color(1, 1, 1, 0.7), 1.5)
	# 평정 고리
	draw_arc(Vector2.ZERO, 56, -PI / 2, -PI / 2 + TAU, 64, Color(1, 1, 1, 0.08), 4)
	draw_arc(Vector2.ZERO, 56, -PI / 2, -PI / 2 + TAU * composure / 100.0, 64, g, 4)
