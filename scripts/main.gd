extends Control
## 프로토타입 화면. 그림 없이 글자와 버튼만으로 규칙을 시험한다.
## 나중에 아트가 들어오면 이 파일만 갈아엎고 game.gd / ai.gd는 그대로 쓴다.

const Game = preload("res://scripts/game.gd")
const AI = preload("res://scripts/ai.gd")
const AI_STEP_DELAY := 0.9
const BOLD_FONT = preload("res://fonts/NotoSansKR-Bold.ttf")

var game
var ai
var ai_running := false

var opp_label: Label
var composure_bar: ProgressBar
var stage_label: Label
var prediction_label: Label
var deck_label: Label
var card_label: RichTextLabel
var log_box: RichTextLabel
var turn_label: Label
var player_label: Label
var hand_box: HFlowContainer
var self_btn: Button
var opp_btn: Button
var accuse_btn: Button
var overlay: PanelContainer
var overlay_text: RichTextLabel
var overlay_buttons: HBoxContainer


func _ready() -> void:
	_build_ui()
	_new_game()


func _new_game() -> void:
	log_box.clear()
	game = Game.new()
	ai = AI.new(game.rng)
	game.log_added.connect(_on_log)
	game.changed.connect(_on_changed)
	game.start_game()
	_on_changed()


# ── UI 만들기 ─────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("16121c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# 점술사 영역
	var opp_row := HBoxContainer.new()
	opp_row.add_theme_constant_override("separation", 16)
	root.add_child(opp_row)
	opp_label = _label(opp_row, "", 20)
	composure_bar = ProgressBar.new()
	composure_bar.custom_minimum_size = Vector2(240, 22)
	composure_bar.max_value = 100
	composure_bar.show_percentage = false
	opp_row.add_child(composure_bar)
	stage_label = _label(opp_row, "", 18)
	prediction_label = _label(root, "", 16)
	prediction_label.modulate = Color("c9a0ff")

	# 테이블
	deck_label = _label(root, "", 18)
	card_label = RichTextLabel.new()
	card_label.bbcode_enabled = true
	card_label.add_theme_font_override("bold_font", BOLD_FONT)
	card_label.fit_content = true
	card_label.add_theme_font_size_override("normal_font_size", 20)
	card_label.add_theme_font_size_override("bold_font_size", 20)
	root.add_child(card_label)

	# 기록
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.add_theme_font_override("bold_font", BOLD_FONT)
	log_box.scroll_following = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 15)
	log_box.add_theme_font_size_override("bold_font_size", 15)
	root.add_child(log_box)

	# 플레이어 영역
	turn_label = _label(root, "", 20)
	player_label = _label(root, "", 20)
	hand_box = HFlowContainer.new()
	root.add_child(hand_box)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	root.add_child(actions)
	self_btn = _button(actions, "나의 운명으로 펼치기", func(): game.unfold("player", true))
	opp_btn = _button(actions, "점술사의 운명으로 펼치기", func(): game.unfold("player", false))
	accuse_btn = _button(actions, "지적하기", func(): game.accuse())
	accuse_btn.tooltip_text = "동요 단계부터. 반칙이 있었다면 무효로 만들고 점술사 촛불 −1, 없었다면 내 촛불 −1."

	# 라운드 종료 / 엔딩 오버레이
	overlay = PanelContainer.new()
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	overlay.offset_left = -300
	overlay.offset_right = 300
	overlay.offset_top = -150
	overlay.offset_bottom = 150
	add_child(overlay)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 16)
	overlay.add_child(ov)
	overlay_text = RichTextLabel.new()
	overlay_text.bbcode_enabled = true
	overlay_text.add_theme_font_override("bold_font", BOLD_FONT)
	overlay_text.fit_content = true
	overlay_text.custom_minimum_size = Vector2(520, 0)
	overlay_text.add_theme_font_size_override("normal_font_size", 18)
	overlay_text.add_theme_font_size_override("bold_font_size", 24)
	ov.add_child(overlay_text)
	overlay_buttons = HBoxContainer.new()
	overlay_buttons.add_theme_constant_override("separation", 12)
	ov.add_child(overlay_buttons)
	overlay.hide()


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ── 갱신 ──────────────────────────────────────────

func _on_log(text: String) -> void:
	log_box.append_text(text + "\n")


func _on_changed() -> void:
	_refresh()
	if game.phase == "playing" and game.turn == "opp" and not ai_running:
		_run_ai()


func _run_ai() -> void:
	ai_running = true
	_refresh()
	while game.can_act("opp"):
		await get_tree().create_timer(AI_STEP_DELAY).timeout
		var action: Dictionary = ai.next_action(game)
		if action.is_empty():
			break
		AI.apply(game, action)
	ai_running = false
	_refresh()


func _candles(n: int, m: int) -> String:
	return "●".repeat(n) + "○".repeat(maxi(0, m - n))


func _refresh() -> void:
	var g = game
	var st: int = g.stage()
	opp_label.text = "점술사  촛불 %s   손패 %d장" % [_candles(g.hp.opp, g.max_hp), g.hands.opp.size()]
	composure_bar.value = g.composure
	stage_label.text = "평정 %d · %s" % [g.composure, Game.STAGE_NAMES[st]]
	if g.prediction >= 0:
		prediction_label.text = "예언: 이번 장전이 끝날 때 당신의 촛불은 %d개 줄어 있을 것" % g.prediction
	else:
		prediction_label.text = "예언 없음"

	if st == Game.STAGE_COLLAPSE:
		deck_label.text = "%d라운드 · 남은 카드 %d장 · 정/역 장수는 그림자에 가려 보이지 않는다" % [g.round_idx + 1, g.deck.size()]
	else:
		var left: Dictionary = g.public_left()
		deck_label.text = "%d라운드 · 장전 공개: 역 %d · 정 %d   |   남은 카드 %d장 (공개 기준 역 %d · 정 %d)" % [
			g.round_idx + 1, g.announced.rev, g.announced.up, g.deck.size(), left.rev, left.up]

	var card_text := ""
	var c = g.top()
	if c != null:
		card_text = "테이블 위: [b][ 덮인 카드 ][/b]"
		if g.known.player.has(c):
			card_text += "   — 당신이 본 방향: [b]%s[/b]" % Game.orient(g.known.player[c])
		if g.tell_visible():
			card_text += "\n[color=#ffd27a]점술사의 손끝이 이 카드 위에서 잠시 멈칫했다…[/color]"
	card_label.text = card_text

	var my_turn: bool = g.can_act("player") and not ai_running
	turn_label.text = "▶ 당신의 차례" if my_turn else ("점술사의 차례…" if g.phase == "playing" else "")
	var extra := ""
	if g.items_locked:
		extra = "   (이번 차례 아이템 사용 불가)"
	player_label.text = "당신  촛불 %s%s" % [_candles(g.hp.player, g.max_hp), extra]

	for child in hand_box.get_children():
		child.queue_free()
	for i in g.hands.player.size():
		var id: String = g.hands.player[i]
		var b := Button.new()
		b.text = Game.ITEMS[id].name
		b.tooltip_text = Game.ITEMS[id].desc
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not my_turn or g.items_locked
		var idx: int = i
		b.pressed.connect(func(): game.use_item("player", idx))
		hand_box.add_child(b)

	self_btn.disabled = not my_turn
	opp_btn.disabled = not my_turn
	accuse_btn.visible = st >= Game.STAGE_SHAKEN
	accuse_btn.disabled = not (my_turn and g.can_accuse())

	_refresh_overlay()


func _refresh_overlay() -> void:
	for child in overlay_buttons.get_children():
		child.queue_free()
	match game.phase:
		"round_won":
			overlay_text.text = "[b]%d라운드 승리[/b]\n\n점술사가 새 촛불에 불을 붙인다. \"아직 끝나지 않았어요.\"" % (game.round_idx + 1)
			_button(overlay_buttons, "다음 라운드", func(): game.next_round())
			overlay.show()
		"lost":
			_show_ending()
			_button(overlay_buttons, "이 라운드 다시 도전", func(): game.retry_round())
			_button(overlay_buttons, "처음부터", _new_game)
			overlay.show()
		"ended":
			_show_ending()
			_button(overlay_buttons, "처음부터", _new_game)
			overlay.show()
		_:
			overlay.hide()


func _show_ending() -> void:
	var e: Dictionary = Game.ENDINGS[game.ending]
	overlay_text.text = "[b]%s 엔딩[/b]\n\n%s\n\n[color=#888888]최종 평정 %d · 컵의 6 사용 %d회[/color]" % [
		e.name, e.text, game.composure, game.cups6_used]
