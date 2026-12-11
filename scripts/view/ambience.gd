extends Node2D
## 점집 분위기 소품: 천장에 매달린 부적(달·별·눈), 구슬 발, 향로와 향 연기, 떠다니는 금빛 먼지.
## layer = "back"이면 점술사 뒤(부적, 구슬 발), "front"면 맨 앞(향로, 연기, 먼지).

var layer := "back"
var t := 0.0
var motes: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 34:
		motes.append([rng.randf_range(0, 1280), rng.randf_range(0, 720), rng.randf_range(0.5, 2.0), rng.randf_range(6, 18), rng.randf() * TAU])


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if layer == "back":
		_draw_beads()
		_draw_charms()
	else:
		_draw_incense()
		_draw_motes()


func _draw_beads() -> void:
	for side in [-1, 1]:
		for k in 4:
			var x: float = 640 + side * (330 + k * 16)
			var sway := sin(t * 0.8 + k) * 2.0
			draw_line(Vector2(x, 0), Vector2(x + sway, 250 - k * 22), Color(0.8, 0.62, 0.3, 0.35), 1)
			for b in range(14, 250 - k * 22, 18):
				var p := Vector2(x + sway * b / 250.0, b)
				draw_circle(p, 3.2, Color(0.55, 0.15, 0.25, 0.8) if (b / 18 + k) % 3 == 0 else Color(0.85, 0.66, 0.32, 0.8))


func _draw_charms() -> void:
	var charms := [[430, 120, "moon"], [520, 70, "star"], [760, 80, "eye"], [850, 130, "star"]]
	for i in charms.size():
		var c: Array = charms[i]
		var top: Vector2 = Vector2(c[0], 0)
		var ang := sin(t * 1.1 + i * 1.7) * 0.06
		var end: Vector2 = top + Vector2(sin(ang), cos(ang)) * c[1]
		draw_line(top, end, Color(0.8, 0.62, 0.3, 0.45), 1)
		var gold := Color("d4aa58")
		match c[2]:
			"moon":
				draw_circle(end + Vector2(0, 14), 13, gold)
				draw_circle(end + Vector2(6, 10), 12, Color("120d19"))
			"star":
				var pts := PackedVector2Array()
				for k in 10:
					var a := -PI / 2 + k * PI / 5
					var r := 12.0 if k % 2 == 0 else 5.0
					pts.append(end + Vector2(0, 12) + Vector2(cos(a), sin(a)) * r)
				draw_colored_polygon(pts, gold)
			"eye":
				var e: Vector2 = end + Vector2(0, 14)
				draw_set_transform(e, 0, Vector2(1, 0.55))
				draw_circle(Vector2.ZERO, 14, gold)
				draw_circle(Vector2.ZERO, 9, Color("1d1530"))
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
				draw_circle(e, 4, Color("8fd3ff"))
				draw_circle(e, 2, Color("0b0812"))
		draw_circle(end + Vector2(0, 2), 2, gold)


func _draw_incense() -> void:
	var base := Vector2(262, 452)
	# 연기 (위로 꼬불꼬불)
	for w in 3:
		var pts := PackedVector2Array()
		for k in 26:
			var y := base.y - 18 - k * 9
			var x := base.x + sin(t * 1.3 + k * 0.35 + w * 2.1) * (3 + k * 0.9) + w * 3
			pts.append(Vector2(x, y))
		for k in pts.size() - 1:
			var a := 0.22 * (1.0 - float(k) / pts.size())
			draw_line(pts[k], pts[k + 1], Color(0.85, 0.82, 0.9, a), 3.0 + k * 0.25)
	# 향로
	draw_colored_polygon(PackedVector2Array([base + Vector2(-26, -6), base + Vector2(26, -6), base + Vector2(18, 14), base + Vector2(-18, 14)]), Color("8a6a2e"))
	draw_rect(Rect2(base + Vector2(-30, -10), Vector2(60, 6)), Color("c9a24e"))
	draw_rect(Rect2(base + Vector2(-14, 14), Vector2(28, 5)), Color("6e5224"))
	for k in 3:
		draw_line(base + Vector2(-8 + k * 8, -10), base + Vector2(-8 + k * 8, -24), Color("3a2a18"), 2)
		draw_circle(base + Vector2(-8 + k * 8, -24), 1.8, Color(1, 0.5, 0.2, 0.6 + 0.4 * sin(t * 3 + k)))


func _draw_motes() -> void:
	for m in motes:
		var y: float = fposmod(m[1] - t * m[3], 720.0)
		var x: float = m[0] + sin(t * 0.5 + m[4]) * 14
		var a := 0.25 + 0.25 * sin(t * 2 + m[4])
		draw_circle(Vector2(x, y), m[2], Color(1, 0.85, 0.5, a))
