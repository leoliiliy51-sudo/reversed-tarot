extends Node2D
## 점술사 (임시 그래픽: 후드 쓴 실루엣).
## 그림이 생기면 art/fortune_teller/stage_0.png ~ stage_3.png 를 넣으면 단계별로 그 그림을 쓴다.
## (상반신, 가로 600 기준, 이 노드의 원점 = 화면 가로 가운데, 위쪽 끝)

const EYE_COLORS := [Color("e8c46a"), Color("f2e6b0"), Color("b77bff"), Color("ff3355")]
const HOOD_COLORS := [Color("2a1838"), Color("2a1838"), Color("2e1640"), Color("1a0c22")]

var stage := 0
var t := 0.0
var flinch_offset := Vector2.ZERO
var textures := {}


func _ready() -> void:
	for i in 4:
		var p := "res://art/fortune_teller/stage_%d.png" % i
		if ResourceLoader.exists(p):
			textures[i] = load(p)


func set_stage(s: int) -> void:
	stage = s
	queue_redraw()


func flinch() -> void:
	var tw := create_tween()
	tw.tween_property(self, "flinch_offset", Vector2(0, -14), 0.08)
	tw.tween_property(self, "flinch_offset", Vector2.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	tw2.tween_property(self, "modulate", Color(1.6, 0.7, 0.7), 0.06)
	tw2.tween_property(self, "modulate", Color.WHITE, 0.4)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var breath := sin(t * 1.6) * 3.0
	var shake := Vector2.ZERO
	if stage >= 2:
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (stage - 1) * 0.8
	var o := Vector2(0, breath) + flinch_offset + shake
	if textures.has(stage):
		var tex: Texture2D = textures[stage]
		var w := 600.0
		var h := w * tex.get_height() / tex.get_width()
		draw_texture_rect(tex, Rect2(o.x - w / 2, o.y + 400 - h, w, h), false)
		return

	# 붕괴: 어깨에서 피어오르는 그림자
	if stage == 3:
		for i in 7:
			var x0 := -220 + i * 73
			var pts := PackedVector2Array()
			for k in 12:
				var y := 380 - k * 28
				pts.append(o + Vector2(x0 + sin(t * 2 + i + k * 0.6) * 18, y))
			draw_polyline(pts, Color(0.05, 0, 0.08, 0.55), 26 - i % 3 * 6)

	# 로브 몸통
	var robe := PackedVector2Array([
		o + Vector2(-250, 400), o + Vector2(-200, 300), o + Vector2(-110, 255),
		o + Vector2(110, 255), o + Vector2(200, 300), o + Vector2(250, 400)])
	draw_colored_polygon(robe, HOOD_COLORS[stage].darkened(0.15))
	draw_line(o + Vector2(0, 262), o + Vector2(0, 400), Color(0, 0, 0, 0.3), 3)
	# 브로치
	var b := o + Vector2(0, 300)
	draw_colored_polygon(PackedVector2Array([b + Vector2(0, -12), b + Vector2(9, 0), b + Vector2(0, 12), b + Vector2(-9, 0)]), Color("c9a24e"))
	draw_circle(b, 4, EYE_COLORS[stage])

	# 후드
	var hood := PackedVector2Array([
		o + Vector2(-100, 268), o + Vector2(-112, 175), o + Vector2(-88, 98), o + Vector2(-40, 58),
		o + Vector2(0, 48), o + Vector2(40, 58), o + Vector2(88, 98), o + Vector2(112, 175), o + Vector2(100, 268)])
	draw_colored_polygon(hood, HOOD_COLORS[stage])
	draw_polyline(hood, Color(0.75, 0.6, 0.3, 0.5), 2)
	# 얼굴 그림자
	draw_set_transform(o + Vector2(0, 180), 0, Vector2(1, 1.3))
	draw_circle(Vector2.ZERO, 58, Color("08060c"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	# 눈
	var eye_c: Color = EYE_COLORS[stage]
	var blink := 1.0 if fmod(t, 4.3) > 0.12 else 0.15
	var eye_h := 5.0 * blink + (2.0 if stage == 3 else 0.0)
	var eye_w := 10.0 + (3.0 if stage == 3 else 0.0)
	for sx in [-24, 24]:
		var e := o + Vector2(sx, 172)
		draw_circle(e, 16, Color(eye_c, 0.08 + 0.05 * stage))
		draw_set_transform(e, 0, Vector2(1, eye_h / eye_w))
		draw_circle(Vector2.ZERO, eye_w, eye_c)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# 입
	if stage == 3:
		draw_arc(o + Vector2(0, 205), 26, 0.3, PI - 0.3, 16, Color(1, 0.8, 0.85, 0.8), 2)
	elif stage >= 1:
		draw_line(o + Vector2(-12, 214), o + Vector2(12, 214 + (stage - 1) * 2), Color(1, 1, 1, 0.25), 2)
