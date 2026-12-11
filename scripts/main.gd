extends Node2D
## 게임 화면. 1인칭으로 점술사와 테이블을 마주 본다.
## 규칙은 game.gd, AI는 ai.gd에 있고, 이 파일은 그 결과를 연출로 보여주기만 한다.
## game.gd가 보내는 event 신호를 큐에 쌓고, 하나씩 애니메이션으로 재생한다.

const Game = preload("res://scripts/game.gd")
const AI = preload("res://scripts/ai.gd")
const Backdrop = preload("res://scripts/view/backdrop.gd")
const Table = preload("res://scripts/view/table.gd")
const Teller = preload("res://scripts/view/fortune_teller.gd")
const TellerHands = preload("res://scripts/view/teller_hands.gd")
const Candle = preload("res://scripts/view/candle.gd")
const CrystalBall = preload("res://scripts/view/crystal_ball.gd")
const CardView = preload("res://scripts/view/card_view.gd")
const HandCard = preload("res://scripts/view/hand_card.gd")
const TableProps = preload("res://scripts/view/table_props.gd")
const Ambience = preload("res://scripts/view/ambience.gd")
const UI_DIR := "res://art/ui/"
const FONT_REG = preload("res://fonts/NotoSansKR-Regular.ttf")
const FONT_BOLD = preload("res://fonts/NotoSansKR-Bold.ttf")
const FONT_SERIF = preload("res://fonts/NotoSerifKR-SemiBold.ttf")
const FONT_JP_REG = preload("res://fonts/NotoSansJP-Regular.ttf")
const FONT_JP_BOLD = preload("res://fonts/NotoSansJP-Bold.ttf")
const FONT_JP_SERIF = preload("res://fonts/NotoSerifJP-SemiBold.ttf")
const I18N = preload("res://scripts/i18n.gd")

const DECK_POS := Vector2(640, 480)
const TO_OPP_POS := Vector2(640, 300)
const TO_ME_POS := Vector2(640, 610)
const STAGE_TINT := [Color(1, 0.97, 0.92), Color(0.94, 0.94, 1.0), Color(0.88, 0.8, 1.0), Color(1.0, 0.72, 0.76)]
const STAGE_SPEECH := [
	"…다시 운명대로 흘러가네요.",
	"…이상하네요. 당신의 운명만 흐릿해요.",
	"어째서 읽히지 않는 거죠? 당신은, 당신만은…!",
	"예언 따위 이제 필요 없어요. 당신은 제 거예요.",
]
const AI_DELAY := 0.75


var game
var ai

# 세계
var world: Node2D
var tint: CanvasModulate
var teller
var teller_hands
var props
var crystal
var current_card
var opp_candles: Array = []
var my_candles: Array = []

# UI
var caption: Label
var caption_panel: PanelContainer
var speech_panel: PanelContainer
var speech_label: Label
var round_label: Label
var turn_label: Label
var btn_opp: Button
var btn_me: Button
var btn_accuse: Button
var hand_box: HBoxContainer
var tooltip: PanelContainer
var tooltip_label: Label
var flash_rect: ColorRect
var overlay: Control
var overlay_title: Label
var overlay_body: Label
var overlay_buttons: HBoxContainer

var rules_layer: CanvasLayer
var rules_title: Label
var rules_body: RichTextLabel
var rules_page_label: Label
var rules_prev: Button
var rules_next: Button
var rules_skip: Button
var rules_page := 0
## first: 처음 시작 전 / menu: 메인 메뉴에서 / pause: 게임 중 메뉴에서
var rules_mode := "first"
var in_game := false
var gen := 0
var menu_layer: CanvasLayer
var menu_root: Control
var endings_panel: PanelContainer
var endings_box: VBoxContainer
var pause_layer: CanvasLayer
var menu_btn: Button
const SAVE_PATH := "user://save.cfg"
const ENDING_ORDER := ["seal", "release", "reversed", "resonance"]
const ENDING_HINTS := {
	"seal": "한 라운드라도 지면…",
	"release": "평정을 지켜 준 채로 이기면…",
	"reversed": "그녀를 끝까지 무너뜨리고 이기면…",
	"resonance": "그녀를 여러 번 달래며 이기면…",
}

var queue: Array = []
var draining := false
var ai_busy := false
var speech_token := 0
var caption_token := 0


func _ready() -> void:
	var saved_lang = _load_save().get_value("settings", "lang", "")
	I18N.lang = saved_lang if saved_lang in I18N.LANGS else I18N.detect()
	_setup_fonts()
	_build_world()
	_build_ui()
	_build_rules()
	_build_pause()
	_build_menu()
	_reset_world()
	_show_menu()


## 한글 폰트에 일본어 폰트를 대체(fallback)로 붙인다. 한글에 없는 가나·한자는 일본어 폰트로 그린다.
func _setup_fonts() -> void:
	var pairs := [[FONT_REG, FONT_JP_REG], [FONT_BOLD, FONT_JP_BOLD], [FONT_SERIF, FONT_JP_SERIF]]
	for pair in pairs:
		var f: Font = pair[0]
		f.fallbacks = [pair[1]]


## 언어를 바꾸면 UI를 통째로 다시 만든다 (메인 메뉴에서만 바꿀 수 있음).
func _set_lang(l: String) -> void:
	if l == I18N.lang:
		return
	I18N.lang = l
	var cfg := _load_save()
	cfg.set_value("settings", "lang", l)
	cfg.save(SAVE_PATH)
	for ch in get_children():
		if ch is CanvasLayer:
			remove_child(ch)
			ch.queue_free()
	_build_ui()
	_build_rules()
	_build_pause()
	_build_menu()
	_reset_world()
	_show_menu()


func _new_game() -> void:
	gen += 1
	draining = false
	ai_busy = false
	queue.clear()
	game = Game.new()
	ai = AI.new(game.rng)
	game.event.connect(_on_event)
	game.changed.connect(_on_changed)
	overlay.hide()
	game.start_game()
	_speak(I18N.t("어서 오세요. 당신은 오늘 밤, 제게 지게 될 거예요."))


# ── 화면 구성 ─────────────────────────────────────

func _build_world() -> void:
	world = Node2D.new()
	add_child(world)
	tint = CanvasModulate.new()
	tint.color = STAGE_TINT[0]
	add_child(tint)
	world.add_child(Backdrop.new())
	var amb_back = Ambience.new()
	amb_back.layer = "back"
	world.add_child(amb_back)
	teller = Teller.new()
	teller.position = Vector2(640, 0)
	world.add_child(teller)
	world.add_child(Table.new())
	for i in 5:
		var c = Candle.new()
		c.position = Vector2(300 + i * 34, 372)
		c.scale = Vector2(0.75, 0.75)
		c.visible = false
		world.add_child(c)
		opp_candles.append(c)
	teller_hands = TellerHands.new()
	world.add_child(teller_hands)
	crystal = CrystalBall.new()
	crystal.position = Vector2(1010, 470)
	world.add_child(crystal)
	props = TableProps.new()
	world.add_child(props)
	current_card = CardView.new()
	current_card.visible = false
	current_card.position = DECK_POS
	world.add_child(current_card)
	for i in 5:
		var c = Candle.new()
		c.position = Vector2(70 + i * 48, 690)
		c.scale = Vector2(1.15, 1.15)
		c.visible = false
		world.add_child(c)
		my_candles.append(c)
	var amb_front = Ambience.new()
	amb_front.layer = "front"
	world.add_child(amb_front)


func _style(bg: Color, border: Color, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## art/ui 의 장식 테두리 그림으로 9분할 스타일을 만든다.
func _tex_style(file: String, margin: float, pad_x: float, pad_y: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + file)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _frame(pad_x := 34.0, pad_y := 28.0) -> StyleBoxTexture:
	return _tex_style("panel.png", 30, pad_x, pad_y)


func _button(text: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_font_override("font", FONT_SERIF)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _tex_style("btn_normal.png", 16, 22, 8))
	b.add_theme_stylebox_override("hover", _tex_style("btn_hover.png", 16, 22, 8))
	b.add_theme_stylebox_override("pressed", _tex_style("btn_pressed.png", 16, 22, 8))
	b.add_theme_stylebox_override("disabled", _tex_style("btn_disabled.png", 16, 22, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color("f3e7c8"))
	b.add_theme_color_override("font_hover_color", Color("fff4d6"))
	b.add_theme_color_override("font_disabled_color", Color(0.9, 0.85, 0.7, 0.35))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	var fx := CanvasLayer.new()
	fx.layer = 1
	add_child(fx)
	var vignette := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0))
	grad.set_color(1, Color(0, 0, 0, 0.75))
	grad.add_point(0.55, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 256
	gt.height = 256
	vignette.texture = gt
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.position = Vector2.ZERO
	vignette.size = Vector2(1280, 720)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(vignette)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0.8, 0.05, 0.1, 0)
	flash_rect.size = Vector2(1280, 720)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(flash_rect)

	var ui := CanvasLayer.new()
	ui.layer = 2
	add_child(ui)

	round_label = Label.new()
	round_label.position = Vector2(24, 18)
	round_label.add_theme_font_override("font", FONT_SERIF)
	round_label.add_theme_font_size_override("font_size", 18)
	round_label.add_theme_color_override("font_color", Color("c9a24e"))
	ui.add_child(round_label)

	caption_panel = PanelContainer.new()
	var cap_style := _style(Color(0.04, 0.02, 0.06, 0.78), Color("c9a24e"), 0)
	cap_style.border_width_left = 0
	cap_style.border_width_right = 0
	cap_style.border_width_top = 1
	cap_style.border_width_bottom = 1
	caption_panel.add_theme_stylebox_override("panel", cap_style)
	caption_panel.position = Vector2(340, 18)
	caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caption_panel)
	caption = Label.new()
	caption.add_theme_font_override("font", FONT_SERIF)
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Color("f3e7c8"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.custom_minimum_size = Vector2(600, 0)
	caption_panel.add_child(caption)
	caption_panel.modulate.a = 0

	speech_panel = PanelContainer.new()
	speech_panel.add_theme_stylebox_override("panel", _tex_style("bubble.png", 30, 30, 20))
	speech_panel.position = Vector2(784, 100)
	speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(speech_panel)
	speech_label = Label.new()
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_label.custom_minimum_size = Vector2(300, 0)
	speech_label.add_theme_font_override("font", FONT_SERIF)
	speech_label.add_theme_font_size_override("font_size", 19)
	speech_label.add_theme_color_override("font_color", Color("f3e7c8"))
	speech_panel.add_child(speech_label)
	speech_panel.modulate.a = 0

	btn_opp = _button(I18N.t("▲  그녀의 운명으로"), Vector2(530, 382), Vector2(220, 40), func(): _player_unfold(false))
	ui.add_child(btn_opp)
	btn_me = _button(I18N.t("▼  나의 운명으로"), Vector2(530, 562), Vector2(220, 40), func(): _player_unfold(true))
	ui.add_child(btn_me)
	btn_accuse = _button(I18N.t("☝  반칙이다!"), Vector2(1086, 452), Vector2(170, 44), func(): _player_accuse())
	btn_accuse.tooltip_text = I18N.t("반칙을 봤다면 지적한다. 맞으면 반칙 무효 + 그녀의 촛불 −1, 틀리면 내 촛불 −1.")
	ui.add_child(btn_accuse)
	btn_opp.visible = false
	btn_me.visible = false
	btn_accuse.visible = false

	turn_label = Label.new()
	turn_label.position = Vector2(1092, 408)
	turn_label.add_theme_font_override("font", FONT_SERIF)
	turn_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(turn_label)

	hand_box = HBoxContainer.new()
	hand_box.position = Vector2(780, 600)
	hand_box.add_theme_constant_override("separation", 4)
	ui.add_child(hand_box)

	tooltip = PanelContainer.new()
	tooltip.add_theme_stylebox_override("panel", _frame(28, 20))
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_label = Label.new()
	tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tooltip_label.custom_minimum_size = Vector2(280, 0)
	tooltip_label.add_theme_font_size_override("font_size", 15)
	tooltip.add_child(tooltip_label)
	tooltip.hide()
	ui.add_child(tooltip)

	overlay = Control.new()
	overlay.size = Vector2(1280, 720)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.size = Vector2(1280, 720)
	overlay.add_child(dim)
	var ov_panel := PanelContainer.new()
	ov_panel.add_theme_stylebox_override("panel", _frame(48, 36))
	ov_panel.position = Vector2(250, 170)
	ov_panel.custom_minimum_size = Vector2(780, 0)
	overlay.add_child(ov_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	ov_panel.add_child(box)
	overlay_title = Label.new()
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_override("font", FONT_SERIF)
	overlay_title.add_theme_font_size_override("font_size", 44)
	overlay_title.add_theme_color_override("font_color", Color("ffd27a"))
	box.add_child(overlay_title)
	box.add_child(Orn.new())
	overlay_body = Label.new()
	overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_body.add_theme_font_size_override("font_size", 19)
	box.add_child(overlay_body)
	overlay_buttons = HBoxContainer.new()
	overlay_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay_buttons.add_theme_constant_override("separation", 16)
	box.add_child(overlay_buttons)
	ui.add_child(overlay)
	overlay.hide()

	menu_btn = _button(I18N.t("≡  메뉴"), Vector2(1110, 14), Vector2(156, 42), func(): _open_pause())
	ui.add_child(menu_btn)
	menu_btn.visible = false


# ── 말풍선 · 자막 ─────────────────────────────────

func _speak(text: String, hold := 3.2) -> void:
	speech_token += 1
	var my := speech_token
	speech_label.text = text
	speech_label.visible_ratio = 0.0
	speech_panel.modulate.a = 1.0
	create_tween().tween_property(speech_label, "visible_ratio", 1.0, 0.025 * text.length())
	await get_tree().create_timer(hold + 0.025 * text.length(), false).timeout
	if my == speech_token:
		create_tween().tween_property(speech_panel, "modulate:a", 0.0, 0.4)


func _caption(text: String, hold := 2.2) -> void:
	caption_token += 1
	var my := caption_token
	caption.text = text
	caption_panel.modulate.a = 1.0
	await get_tree().create_timer(hold, false).timeout
	if my == caption_token:
		create_tween().tween_property(caption_panel, "modulate:a", 0.0, 0.4)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func _shake(strength := 10.0) -> void:
	var tw := create_tween()
	for i in 6:
		tw.tween_property(world, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * (1.0 - i / 6.0), 0.04)
	tw.tween_property(world, "position", Vector2.ZERO, 0.05)


func _red_flash() -> void:
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.35, 0.06)
	tw.tween_property(flash_rect, "color:a", 0.0, 0.5)


# ── 입력 ──────────────────────────────────────────

func _busy() -> bool:
	return draining or ai_busy or not queue.is_empty()


func _player_unfold(on_self: bool) -> void:
	if _busy() or not game.can_act("player"):
		return
	game.unfold("player", on_self)


func _player_accuse() -> void:
	if _busy() or not game.can_accuse():
		return
	game.accuse()


func _player_item(i: int) -> void:
	if _busy() or not game.can_act("player") or game.items_locked:
		return
	tooltip.hide()
	game.use_item("player", i)


func _on_hand_hover(i: int, on: bool) -> void:
	if not on or i >= game.hands.player.size():
		tooltip.hide()
		return
	var id: String = game.hands.player[i]
	tooltip_label.text = "%s\n%s" % [I18N.t(Game.ITEMS[id].name), I18N.t(Game.ITEMS[id].desc)]
	tooltip.position = Vector2(440, 616)
	tooltip.show()


# ── 이벤트 큐 ─────────────────────────────────────

func _on_event(kind: String, data: Dictionary) -> void:
	queue.append([kind, data])
	if not draining:
		_drain()


func _on_changed() -> void:
	if in_game and not draining and queue.is_empty():
		_sync()
		_after_idle()


func _drain() -> void:
	if not in_game:
		queue.clear()
		return
	var my_gen := gen
	draining = true
	_sync_controls()
	while not queue.is_empty():
		var e: Array = queue.pop_front()
		await _play(e[0], e[1])
		if my_gen != gen:
			return
	draining = false
	_sync()
	_after_idle()


func _after_idle() -> void:
	if not in_game:
		return
	if game.phase != "playing":
		_show_overlay()
		return
	if game.turn == "opp" and not ai_busy:
		_ai_step()


func _ai_step() -> void:
	ai_busy = true
	var my_gen := gen
	_sync_controls()
	await _wait(AI_DELAY)
	if my_gen != gen or not in_game:
		return
	var action: Dictionary = ai.next_action(game)
	ai_busy = false
	if action.is_empty():
		_sync()
		return
	AI.apply(game, action)
	if queue.is_empty() and not draining:
		_sync()
		_after_idle()


func _play(kind: String, d: Dictionary) -> void:
	match kind:
		"load":
			_sync_board()
			props.pulse()
			current_card.position = DECK_POS + Vector2(0, -40)
			current_card.modulate.a = 0.0
			var tw := create_tween().set_parallel()
			tw.tween_property(current_card, "position", DECK_POS, 0.35).set_trans(Tween.TRANS_BACK)
			tw.tween_property(current_card, "modulate:a", 1.0, 0.25)
			_caption(I18N.t("새 장전 — 역방향 %d · 정방향 %d") % [d.rev, d.up])
			if d.prediction >= 0:
				_speak(I18N.t("이번 장전이 끝날 때, 당신의 촛불은 %d개 줄어 있을 거예요.") % d.prediction)
			await _wait(1.1)
		"deal":
			if d.actor == "player":
				_sync_hand()
			else:
				props.set_state({"opp_hand": game.hands.opp.size()})
			await _wait(0.2)
		"item":
			var item: Dictionary = Game.ITEMS[d.id]
			if d.actor == "opp":
				props.set_state({"opp_hand": game.hands.opp.size()})
				teller_hands.reach_for_deck()
				_caption(I18N.t("그녀가 「%s」를 쓴다 — %s") % [I18N.t(item.name), I18N.t(item.desc)], 2.6)
				await _wait(1.0)
			else:
				_sync_hand()
				_caption("「%s」 — %s" % [I18N.t(item.name), I18N.t(item.desc)], 2.6)
				if d.id == "ace_swords":
					current_card.tag = I18N.t("본 방향: %s") % I18N.t(Game.orient(d.reversed))
					current_card.tag_color = Color("ff5f7a") if d.reversed else Color("ffd27a")
					current_card.queue_redraw()
				await _wait(0.6)
		"discard":
			current_card.card = d.card
			await current_card.flip_up()
			await _wait(0.5)
			var tw := create_tween().set_parallel()
			tw.tween_property(current_card, "position", DECK_POS + Vector2(260, 30), 0.35)
			tw.tween_property(current_card, "modulate:a", 0.0, 0.35)
			await tw.finished
			_reset_current_card()
		"foresee":
			_caption(I18N.t("앞날이 보인다 — 위에서 %d번째 카드는 %s") % [d.index + 1, I18N.t(Game.orient(d.reversed))], 3.0)
			await _wait(0.6)
		"reveal":
			await _play_reveal(d)
		"damage":
			var arr: Array = my_candles if d.target == "player" else opp_candles
			for k in d.amount:
				for i in range(arr.size() - 1, -1, -1):
					if arr[i].visible and arr[i].lit:
						arr[i].extinguish()
						break
				if d.target == "player":
					_shake(12)
					_red_flash()
				else:
					teller.flinch()
					_shake(4)
				await _wait(0.35)
			await _wait(0.25)
		"heal":
			var arr: Array = my_candles if d.target == "player" else opp_candles
			for c in arr:
				if c.visible and not c.lit:
					c.relight()
					break
			await _wait(0.4)
		"composure":
			crystal.set_composure(game.composure, game.stage())
		"stage":
			var s: int = d.stage
			create_tween().tween_property(tint, "color", STAGE_TINT[s], 1.2)
			teller.set_stage(s)
			teller_hands.stage = s
			crystal.set_composure(game.composure, s)
			_shake(6 + s * 3)
			_caption("〈%s〉 %s" % [I18N.t(Game.STAGE_NAMES[s]), I18N.t(Game.STAGE_LINES[s])], 3.5)
			_speak(I18N.t(STAGE_SPEECH[s]))
			await _wait(1.6)
		"prediction":
			if d.hit:
				_speak(I18N.t("역시… 운명대로네요."))
			else:
				_speak(I18N.t("…어째서? 예언이 빗나갔어요."))
				teller.flinch()
			await _wait(1.2)
		"skip":
			_caption(I18N.t("「검의 8」 — %s의 차례가 묶였다") % (I18N.t("당신") if d.actor == "player" else I18N.t("그녀")))
			await _wait(0.9)
		"wheel":
			_caption(I18N.t("운명의 수레바퀴가 돈다 — 남은 카드가 다시 섞인다"), 2.6)
			_shake(5)
			await _wait(0.8)
		"keep_turn":
			if d.actor == "player":
				_caption(I18N.t("무사하다 — 한 번 더"))
				_speak(I18N.t("…대담하시네요."), 1.6)
			else:
				_caption(I18N.t("그녀는 무사하다 — 그녀의 차례가 이어진다"))
			await _wait(0.5)
		"cheat":
			if d.tell:
				teller_hands.reach_for_deck()
				if d.kind == "flip":
					_caption(I18N.t("…방금, 그녀의 손가락이 덱 위를 스쳤다?"), 3.0)
				else:
					_caption(I18N.t("…손패가 한 장 줄어든 것 같은데?"), 3.0)
				_sync_hand()
				await _wait(1.0)
		"accuse":
			if d.correct:
				_speak(I18N.t("…들켰네요."))
				_caption(I18N.t("지적 성공 — 반칙이 무효가 된다"))
			else:
				_speak(I18N.t("의심이 많으시네요. 그 대가는 치르셔야죠."))
				_caption(I18N.t("반칙은 없었다"))
			_sync_hand()
			await _wait(0.8)


func _play_reveal(d: Dictionary) -> void:
	var c = d.card
	current_card.card = c
	current_card.tag = ""
	current_card.highlight = false
	current_card.modulate.a = 1.0
	var to_opp: bool = d.target == "opp"
	var dest: Vector2 = TO_OPP_POS if to_opp else TO_ME_POS
	var sc := 0.85 if to_opp else 1.2
	var tw := create_tween().set_parallel()
	tw.tween_property(current_card, "position", dest, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(current_card, "scale", Vector2(sc, sc), 0.35)
	await tw.finished
	await _wait(0.25)
	await current_card.flip_up()
	if c.reversed:
		current_card.glow = 1.0
		create_tween().tween_property(current_card, "glow", 0.0, 1.2)
		if to_opp:
			teller.flinch()
	var line := "%s — %s" % ["%s %s" % [c.numeral, I18N.t(c.title)], I18N.t(Game.orient(c.reversed))]
	if c.id == "death" and c.reversed:
		line += I18N.t(" · 피해 2")
	elif c.id == "sun" and not c.reversed:
		line += I18N.t(" · 촛불 하나가 다시 켜진다")
	_caption(line, 1.8)
	await _wait(0.9)
	var tw2 := create_tween()
	tw2.tween_property(current_card, "modulate:a", 0.0, 0.3)
	await tw2.finished
	_reset_current_card()


func _reset_current_card() -> void:
	current_card.card = null
	current_card.face_up = false
	current_card.rotation = 0
	current_card.scale = Vector2.ONE
	current_card.glow = 0.0
	current_card.tag = ""
	current_card.position = DECK_POS
	current_card.modulate.a = 1.0 if not game.deck.is_empty() else 0.0
	current_card.queue_redraw()


# ── 상태를 화면에 반영 ────────────────────────────

func _sync() -> void:
	_sync_board()
	_sync_hand()
	_sync_controls()


func _sync_board() -> void:
	var g = game
	for i in 5:
		opp_candles[i].visible = i < g.max_hp
		opp_candles[i].set_lit(i < g.hp.opp)
		my_candles[i].visible = i < g.max_hp
		my_candles[i].set_lit(i < g.hp.player)
	var left: Dictionary = g.public_left()
	props.set_state({
		"rev": g.announced.rev, "up": g.announced.up,
		"left_rev": left.rev, "left_up": left.up,
		"counts_hidden": g.stage() == Game.STAGE_COLLAPSE,
		"opp_hand": g.hands.opp.size(),
		"deck_count": g.deck.size(),
	})
	crystal.set_composure(g.composure, g.stage())
	teller.set_stage(g.stage())
	teller_hands.stage = g.stage()
	tint.color = STAGE_TINT[g.stage()]
	var c = g.top()
	current_card.visible = c != null
	if c != null and current_card.card == null:
		current_card.tag = ""
		if g.known.player.has(c):
			var rv: bool = g.known.player[c]
			current_card.tag = I18N.t("본 방향: %s") % I18N.t(Game.orient(rv))
			current_card.tag_color = Color("ff5f7a") if rv else Color("ffd27a")
		elif g.tell_visible():
			current_card.tag = I18N.t("그녀의 손끝이 멈칫했다")
			current_card.tag_color = Color("d8d0ff")
		current_card.queue_redraw()
	round_label.text = I18N.t("%d / 3 라운드") % (g.round_idx + 1)


func _sync_hand() -> void:
	for ch in hand_box.get_children():
		hand_box.remove_child(ch)
		ch.queue_free()
	for i in game.hands.player.size():
		var id: String = game.hands.player[i]
		var hc = HandCard.new()
		hc.setup(i, id, I18N.t(Game.ITEMS[id].name))
		hc.used.connect(_player_item)
		hc.hovered.connect(_on_hand_hover)
		hand_box.add_child(hc)
	_sync_controls()


func _sync_controls() -> void:
	var my_turn: bool = game.can_act("player") and not _busy()
	btn_opp.visible = my_turn
	btn_me.visible = my_turn
	btn_accuse.visible = game.phase == "playing" and game.stage() >= Game.STAGE_SHAKEN
	btn_accuse.disabled = not (my_turn and game.can_accuse())
	current_card.highlight = my_turn
	for hc in hand_box.get_children():
		hc.enabled = my_turn and not game.items_locked
	if game.phase != "playing":
		turn_label.text = ""
	elif game.turn == "player":
		turn_label.text = I18N.t("당신의 차례") if not game.items_locked else I18N.t("당신의 차례\n(아이템 봉인)")
		turn_label.add_theme_color_override("font_color", Color("ffd27a"))
	else:
		turn_label.text = I18N.t("그녀의 차례…")
		turn_label.add_theme_color_override("font_color", Color("b77bff"))


func _show_overlay() -> void:
	if overlay.visible:
		return
	for ch in overlay_buttons.get_children():
		overlay_buttons.remove_child(ch)
		ch.queue_free()
	match game.phase:
		"round_won":
			overlay_title.text = I18N.t("%d라운드 승리") % (game.round_idx + 1)
			overlay_body.text = I18N.t("그녀가 새 촛불에 불을 붙인다.\n\"아직 끝나지 않았어요.\"")
			overlay_buttons.add_child(_button(I18N.t("다음 라운드"), Vector2.ZERO, Vector2(200, 48), func():
				overlay.hide()
				game.next_round()))
		"lost":
			_fill_ending()
			overlay_buttons.add_child(_button(I18N.t("이 라운드 다시"), Vector2.ZERO, Vector2(200, 48), func():
				overlay.hide()
				game.retry_round()))
			overlay_buttons.add_child(_button(I18N.t("처음부터"), Vector2.ZERO, Vector2(200, 48), _new_game))
			overlay_buttons.add_child(_button(I18N.t("메인 메뉴"), Vector2.ZERO, Vector2(200, 48), _to_menu))
			_record_ending(game.ending)
		"ended":
			_fill_ending()
			overlay_buttons.add_child(_button(I18N.t("처음부터"), Vector2.ZERO, Vector2(200, 48), _new_game))
			overlay_buttons.add_child(_button(I18N.t("메인 메뉴"), Vector2.ZERO, Vector2(200, 48), _to_menu))
			_record_ending(game.ending)
	overlay.modulate.a = 0.0
	overlay.show()
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6)


func _fill_ending() -> void:
	var e: Dictionary = Game.ENDINGS[game.ending]
	overlay_title.text = "— %s —" % I18N.t(e.name)
	overlay_body.text = I18N.t("%s\n\n최종 평정 %d · 컵의 6 사용 %d회") % [I18N.t(e.text), game.composure, game.cups6_used]


# ── 시작 전 설명 ──────────────────────────────────

func _build_rules() -> void:
	rules_layer = CanvasLayer.new()
	rules_layer.layer = 3
	rules_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(rules_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.86)
	dim.size = Vector2(1280, 720)
	rules_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame(40, 26))
	panel.position = Vector2(240, 30)
	panel.custom_minimum_size = Vector2(800, 660)
	rules_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	rules_title = Label.new()
	rules_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_title.add_theme_font_override("font", FONT_SERIF)
	rules_title.add_theme_font_size_override("font_size", 34)
	rules_title.add_theme_color_override("font_color", Color("ffd27a"))
	box.add_child(rules_title)
	box.add_child(Orn.new())
	rules_body = RichTextLabel.new()
	rules_body.bbcode_enabled = true
	rules_body.custom_minimum_size = Vector2(720, 446)
	rules_body.scroll_active = true
	rules_body.add_theme_font_override("bold_font", FONT_BOLD)
	rules_body.add_theme_font_size_override("normal_font_size", 17)
	rules_body.add_theme_font_size_override("bold_font_size", 17)
	rules_body.add_theme_constant_override("line_separation", 6)
	box.add_child(rules_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	rules_skip = _button(I18N.t("건너뛰기"), Vector2.ZERO, Vector2(130, 44), func(): _close_rules())
	row.add_child(rules_skip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	rules_page_label = Label.new()
	rules_page_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	rules_page_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rules_page_label)
	rules_prev = _button(I18N.t("◀ 이전"), Vector2.ZERO, Vector2(120, 44), func(): _show_rule_page(rules_page - 1))
	row.add_child(rules_prev)
	rules_next = _button(I18N.t("다음 ▶"), Vector2.ZERO, Vector2(150, 44), func(): _next_rule_page())
	row.add_child(rules_next)
	rules_layer.hide()


func _open_rules(mode: String) -> void:
	rules_mode = mode
	tooltip.hide()
	rules_layer.show()
	_show_rule_page(0)


func _show_rule_page(i: int) -> void:
	rules_page = clampi(i, 0, I18N.rules().size() - 1)
	var page: Array = I18N.rules()[rules_page]
	rules_title.text = page[0]
	rules_body.text = page[1]
	rules_page_label.text = "%d / %d" % [rules_page + 1, I18N.rules().size()]
	rules_prev.disabled = rules_page == 0
	var last := rules_page == I18N.rules().size() - 1
	if last:
		rules_next.text = I18N.t("게임 시작") if rules_mode == "first" else I18N.t("돌아가기")
	else:
		rules_next.text = I18N.t("다음 ▶")
	rules_skip.text = I18N.t("건너뛰기") if rules_mode == "first" else I18N.t("닫기")


func _next_rule_page() -> void:
	if rules_page == I18N.rules().size() - 1:
		_close_rules()
	else:
		_show_rule_page(rules_page + 1)


func _close_rules() -> void:
	rules_layer.hide()
	match rules_mode:
		"first":
			var cfg := _load_save()
			cfg.set_value("progress", "seen_rules", true)
			cfg.save(SAVE_PATH)
			_begin_game()
		"menu":
			_show_menu()
		"pause":
			pause_layer.show()


# ── 저장 (본 엔딩, 규칙 본 적 있는지) ─────────────

func _load_save() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	return cfg


func _record_ending(id: String) -> void:
	var cfg := _load_save()
	var seen: Array = cfg.get_value("progress", "endings", [])
	if not seen.has(id):
		seen.append(id)
		cfg.set_value("progress", "endings", seen)
		cfg.save(SAVE_PATH)


# ── 메인 메뉴 ─────────────────────────────────────

func _menu_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := _button(text, Vector2.ZERO, Vector2(280, 54), cb)
	b.add_theme_font_size_override("font_size", 21)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(b)
	return b


func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 3
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.size = Vector2(1280, 720)
	menu_layer.add_child(menu_root)
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.01, 0.04, 0.92))
	grad.set_color(1, Color(0.02, 0.01, 0.04, 0.0))
	grad.add_point(0.45, Color(0.02, 0.01, 0.04, 0.75))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(shade)

	var title := Label.new()
	title.text = I18N.t("역위치")
	title.position = Vector2(86, 120)
	title.add_theme_font_override("font", FONT_SERIF)
	title.add_theme_font_size_override("font_size", 84 if I18N.lang != "en" else 72)
	title.add_theme_color_override("font_color", Color("ffd27a"))
	title.add_theme_color_override("font_shadow_color", Color(0.8, 0.2, 0.3, 0.5))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	menu_root.add_child(title)
	var phases := MoonPhases.new()
	phases.position = Vector2(92, 96)
	menu_root.add_child(phases)
	var sub := Label.new()
	sub.text = I18N.t("REVERSED  ·  그믐 살롱의 타로 룰렛")
	sub.position = Vector2(92, 232)
	sub.add_theme_font_override("font", FONT_SERIF)
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.7))
	menu_root.add_child(sub)

	var col := VBoxContainer.new()
	col.position = Vector2(86, 320)
	col.add_theme_constant_override("separation", 14)
	menu_root.add_child(col)
	_menu_button(col, I18N.t("▶  시작하기"), _on_menu_start)
	_menu_button(col, I18N.t("◇  규칙 보기"), func():
		menu_root.hide()
		_open_rules("menu"))
	_menu_button(col, I18N.t("★  엔딩 목록"), _open_endings)
	if not OS.has_feature("web"):
		_menu_button(col, I18N.t("×  종료"), func(): get_tree().quit())

	var lang_row := HBoxContainer.new()
	lang_row.position = Vector2(86, 600)
	lang_row.add_theme_constant_override("separation", 8)
	menu_root.add_child(lang_row)
	for l in I18N.LANGS:
		var lb := _button(I18N.LANG_NAMES[l], Vector2.ZERO, Vector2(100, 38), func(): _set_lang(l))
		lb.add_theme_font_size_override("font_size", 16)
		if l == I18N.lang:
			lb.add_theme_stylebox_override("normal", _style(Color(0.3, 0.2, 0.12, 0.95), Color("ffd27a")))
		lang_row.add_child(lb)

	var ver := Label.new()
	ver.text = I18N.t("프로토타입 · 그림은 임시 그래픽")
	ver.position = Vector2(90, 680)
	ver.add_theme_font_size_override("font_size", 13)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	menu_root.add_child(ver)

	endings_panel = PanelContainer.new()
	endings_panel.add_theme_stylebox_override("panel", _frame(40, 30))
	endings_panel.position = Vector2(470, 110)
	endings_panel.custom_minimum_size = Vector2(700, 0)
	menu_root.add_child(endings_panel)
	endings_box = VBoxContainer.new()
	endings_box.add_theme_constant_override("separation", 14)
	endings_panel.add_child(endings_box)
	endings_panel.hide()


func _show_menu() -> void:
	endings_panel.hide()
	menu_root.show()
	menu_layer.show()


func _on_menu_start() -> void:
	endings_panel.hide()
	menu_layer.hide()
	if _load_save().get_value("progress", "seen_rules", false):
		_begin_game()
	else:
		_open_rules("first")


func _open_endings() -> void:
	for ch in endings_box.get_children():
		endings_box.remove_child(ch)
		ch.queue_free()
	var seen: Array = _load_save().get_value("progress", "endings", [])
	var head := Label.new()
	head.text = I18N.t("엔딩 목록   %d / %d") % [seen.size(), ENDING_ORDER.size()]
	head.add_theme_font_override("font", FONT_SERIF)
	head.add_theme_font_size_override("font_size", 26)
	head.add_theme_color_override("font_color", Color("ffd27a"))
	endings_box.add_child(head)
	for id in ENDING_ORDER:
		var e: Dictionary = Game.ENDINGS[id]
		var name_l := Label.new()
		name_l.add_theme_font_override("font", FONT_SERIF)
		name_l.add_theme_font_size_override("font_size", 20)
		var body := Label.new()
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(660, 0)
		body.add_theme_font_size_override("font_size", 16)
		if seen.has(id):
			name_l.text = "★ %s" % I18N.t(e.name)
			name_l.add_theme_color_override("font_color", Color("f3e7c8"))
			body.text = I18N.t(e.text)
			body.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
		else:
			name_l.text = "☆ ???"
			name_l.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
			body.text = I18N.t(ENDING_HINTS[id])
			body.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
		endings_box.add_child(name_l)
		endings_box.add_child(body)
	var close := _button(I18N.t("닫기"), Vector2.ZERO, Vector2(140, 44), func(): endings_panel.hide())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	endings_box.add_child(close)
	endings_panel.show()


func _begin_game() -> void:
	menu_layer.hide()
	in_game = true
	props.visible = true
	menu_btn.visible = true
	_new_game()


func _to_menu() -> void:
	get_tree().paused = false
	pause_layer.hide()
	in_game = false
	gen += 1
	queue.clear()
	draining = false
	ai_busy = false
	overlay.hide()
	_reset_world()
	_show_menu()


func _reset_world() -> void:
	for c in opp_candles + my_candles:
		c.visible = false
	current_card.visible = false
	props.visible = false
	teller.set_stage(0)
	teller_hands.stage = 0
	tint.color = STAGE_TINT[0]
	crystal.set_composure(100, 0)
	for ch in hand_box.get_children():
		hand_box.remove_child(ch)
		ch.queue_free()
	btn_opp.visible = false
	btn_me.visible = false
	btn_accuse.visible = false
	menu_btn.visible = false
	tooltip.hide()
	speech_panel.modulate.a = 0
	caption_panel.modulate.a = 0
	round_label.text = ""
	turn_label.text = ""


# ── 게임 중 메뉴 ──────────────────────────────────

func _build_pause() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 3
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.75)
	dim.size = Vector2(1280, 720)
	pause_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame(40, 30))
	panel.position = Vector2(470, 180)
	pause_layer.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var t := Label.new()
	t.text = I18N.t("일시 정지")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", FONT_SERIF)
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", Color("ffd27a"))
	col.add_child(t)
	col.add_child(Orn.new())
	_menu_button(col, I18N.t("▶  계속하기"), func():
		pause_layer.hide()
		get_tree().paused = false)
	_menu_button(col, I18N.t("◇  규칙 보기"), func():
		pause_layer.hide()
		_open_rules("pause"))
	_menu_button(col, I18N.t("◆  메인 메뉴로"), _to_menu)
	pause_layer.hide()


func _open_pause() -> void:
	if not in_game:
		return
	tooltip.hide()
	get_tree().paused = true
	pause_layer.show()



## 제목 아래 장식선: ─── ◆ ───
class Orn extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 14)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x / 2, 7)
		var gold := Color("c9a24e")
		draw_line(c - Vector2(150, 0), c - Vector2(16, 0), gold, 1.2)
		draw_line(c + Vector2(16, 0), c + Vector2(150, 0), gold, 1.2)
		for sx in [-1, 1]:
			draw_circle(c + Vector2(sx * 156, 0), 2.2, gold)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), Color("ffd27a"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 0), c + Vector2(-11, -3), c + Vector2(-6, 0), c + Vector2(-11, 3)]), gold)
		draw_colored_polygon(PackedVector2Array([c + Vector2(16, 0), c + Vector2(11, -3), c + Vector2(6, 0), c + Vector2(11, 3)]), gold)


## 메인 메뉴 제목 위의 달의 위상 (그믐 → 보름 → 그믐)
class MoonPhases extends Node2D:
	func _draw() -> void:
		var gold := Color("e8c46a")
		var bg := Color(0.05, 0.03, 0.08)
		for i in 7:
			var p := Vector2(i * 34 + 10, 0)
			var k := float(i) / 6.0
			var lit := 1.0 - absf(k - 0.5) * 2.0
			draw_circle(p, 10, Color(gold, 0.25))
			if lit > 0.02:
				draw_circle(p, 10, gold)
				if lit < 0.99:
					var off := (lit * 20.0) * (1 if i < 3 else -1)
					draw_circle(p + Vector2(off, 0), 10, bg)
			draw_arc(p, 10, 0, TAU, 24, Color(gold, 0.6), 1)
