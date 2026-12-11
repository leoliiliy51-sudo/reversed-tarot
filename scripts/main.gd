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
const FONT_BOLD = preload("res://fonts/NotoSansKR-Bold.ttf")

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

var queue: Array = []
var draining := false
var ai_busy := false
var speech_token := 0
var caption_token := 0


func _ready() -> void:
	_build_world()
	_build_ui()
	_new_game()


func _new_game() -> void:
	queue.clear()
	game = Game.new()
	ai = AI.new(game.rng)
	game.event.connect(_on_event)
	game.changed.connect(_on_changed)
	overlay.hide()
	game.start_game()
	_speak("어서 오세요. 당신은 오늘 밤, 제게 지게 될 거예요.")


# ── 화면 구성 ─────────────────────────────────────

func _build_world() -> void:
	world = Node2D.new()
	add_child(world)
	tint = CanvasModulate.new()
	tint.color = STAGE_TINT[0]
	add_child(tint)
	world.add_child(Backdrop.new())
	teller = Teller.new()
	teller.position = Vector2(640, 0)
	world.add_child(teller)
	world.add_child(Table.new())
	for i in 5:
		var c = Candle.new()
		c.position = Vector2(300 + i * 34, 372)
		c.scale = Vector2(0.75, 0.75)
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
	current_card.position = DECK_POS
	world.add_child(current_card)
	for i in 5:
		var c = Candle.new()
		c.position = Vector2(70 + i * 48, 690)
		c.scale = Vector2(1.15, 1.15)
		world.add_child(c)
		my_candles.append(c)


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


func _button(text: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _style(Color(0.1, 0.07, 0.14, 0.92), Color("c9a24e")))
	b.add_theme_stylebox_override("hover", _style(Color(0.22, 0.15, 0.3, 0.95), Color("ffd27a")))
	b.add_theme_stylebox_override("pressed", _style(Color(0.3, 0.2, 0.4, 0.95), Color("ffd27a")))
	b.add_theme_stylebox_override("disabled", _style(Color(0.1, 0.07, 0.14, 0.4), Color(0.5, 0.4, 0.2, 0.4)))
	b.add_theme_color_override("font_color", Color("f3e7c8"))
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
	round_label.add_theme_font_override("font", FONT_BOLD)
	round_label.add_theme_font_size_override("font_size", 18)
	round_label.add_theme_color_override("font_color", Color("c9a24e"))
	ui.add_child(round_label)

	caption_panel = PanelContainer.new()
	caption_panel.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 6))
	caption_panel.position = Vector2(340, 18)
	caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caption_panel)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 17)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.custom_minimum_size = Vector2(600, 0)
	caption_panel.add_child(caption)
	caption_panel.modulate.a = 0

	speech_panel = PanelContainer.new()
	speech_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.05, 0.11, 0.93), Color("c9a24e"), 12))
	speech_panel.position = Vector2(790, 120)
	speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(speech_panel)
	speech_label = Label.new()
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_label.custom_minimum_size = Vector2(300, 0)
	speech_label.add_theme_font_size_override("font_size", 18)
	speech_label.add_theme_color_override("font_color", Color("f3e7c8"))
	speech_panel.add_child(speech_label)
	speech_panel.modulate.a = 0

	btn_opp = _button("▲  그녀의 운명으로", Vector2(530, 382), Vector2(220, 40), func(): _player_unfold(false))
	ui.add_child(btn_opp)
	btn_me = _button("▼  나의 운명으로", Vector2(530, 562), Vector2(220, 40), func(): _player_unfold(true))
	ui.add_child(btn_me)
	btn_accuse = _button("☝  반칙이다!", Vector2(1086, 452), Vector2(170, 44), func(): _player_accuse())
	btn_accuse.tooltip_text = "반칙을 봤다면 지적한다. 맞으면 반칙 무효 + 그녀의 촛불 −1, 틀리면 내 촛불 −1."
	ui.add_child(btn_accuse)

	turn_label = Label.new()
	turn_label.position = Vector2(1092, 408)
	turn_label.add_theme_font_override("font", FONT_BOLD)
	turn_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(turn_label)

	hand_box = HBoxContainer.new()
	hand_box.position = Vector2(780, 600)
	hand_box.add_theme_constant_override("separation", 4)
	ui.add_child(hand_box)

	tooltip = PanelContainer.new()
	tooltip.add_theme_stylebox_override("panel", _style(Color(0.08, 0.05, 0.11, 0.95), Color("c9a24e")))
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
	var box := VBoxContainer.new()
	box.position = Vector2(290, 220)
	box.custom_minimum_size = Vector2(700, 0)
	box.add_theme_constant_override("separation", 22)
	overlay.add_child(box)
	overlay_title = Label.new()
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_override("font", FONT_BOLD)
	overlay_title.add_theme_font_size_override("font_size", 44)
	overlay_title.add_theme_color_override("font_color", Color("ffd27a"))
	box.add_child(overlay_title)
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


# ── 말풍선 · 자막 ─────────────────────────────────

func _speak(text: String, hold := 3.2) -> void:
	speech_token += 1
	var my := speech_token
	speech_label.text = text
	speech_label.visible_ratio = 0.0
	speech_panel.modulate.a = 1.0
	create_tween().tween_property(speech_label, "visible_ratio", 1.0, 0.025 * text.length())
	await get_tree().create_timer(hold + 0.025 * text.length()).timeout
	if my == speech_token:
		create_tween().tween_property(speech_panel, "modulate:a", 0.0, 0.4)


func _caption(text: String, hold := 2.2) -> void:
	caption_token += 1
	var my := caption_token
	caption.text = text
	caption_panel.modulate.a = 1.0
	await get_tree().create_timer(hold).timeout
	if my == caption_token:
		create_tween().tween_property(caption_panel, "modulate:a", 0.0, 0.4)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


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
	tooltip_label.text = "%s\n%s" % [Game.ITEMS[id].name, Game.ITEMS[id].desc]
	tooltip.position = Vector2(440, 616)
	tooltip.show()


# ── 이벤트 큐 ─────────────────────────────────────

func _on_event(kind: String, data: Dictionary) -> void:
	queue.append([kind, data])
	if not draining:
		_drain()


func _on_changed() -> void:
	if not draining and queue.is_empty():
		_sync()
		_after_idle()


func _drain() -> void:
	draining = true
	_sync_controls()
	while not queue.is_empty():
		var e: Array = queue.pop_front()
		await _play(e[0], e[1])
	draining = false
	_sync()
	_after_idle()


func _after_idle() -> void:
	if game.phase != "playing":
		_show_overlay()
		return
	if game.turn == "opp" and not ai_busy:
		_ai_step()


func _ai_step() -> void:
	ai_busy = true
	_sync_controls()
	await _wait(AI_DELAY)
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
			_caption("새 장전 — 역방향 %d · 정방향 %d" % [d.rev, d.up])
			if d.prediction >= 0:
				_speak("이번 장전이 끝날 때, 당신의 촛불은 %d개 줄어 있을 거예요." % d.prediction)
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
				_caption("그녀가 「%s」를 쓴다 — %s" % [item.name, item.desc], 2.6)
				await _wait(1.0)
			else:
				_sync_hand()
				_caption("「%s」 — %s" % [item.name, item.desc], 2.6)
				if d.id == "ace_swords":
					current_card.tag = "본 방향: %s" % Game.orient(d.reversed)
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
			_caption("앞날이 보인다 — 위에서 %d번째 카드는 %s" % [d.index + 1, Game.orient(d.reversed)], 3.0)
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
			_caption("〈%s〉 %s" % [Game.STAGE_NAMES[s], Game.STAGE_LINES[s]], 3.5)
			_speak(STAGE_SPEECH[s])
			await _wait(1.6)
		"prediction":
			if d.hit:
				_speak("역시… 운명대로네요.")
			else:
				_speak("…어째서? 예언이 빗나갔어요.")
				teller.flinch()
			await _wait(1.2)
		"skip":
			_caption("「검의 8」 — %s의 차례가 묶였다" % ("당신" if d.actor == "player" else "그녀"))
			await _wait(0.9)
		"wheel":
			_caption("운명의 수레바퀴가 돈다 — 남은 카드가 다시 섞인다", 2.6)
			_shake(5)
			await _wait(0.8)
		"keep_turn":
			if d.actor == "player":
				_caption("무사하다 — 한 번 더")
				_speak("…대담하시네요.", 1.6)
			else:
				_caption("그녀는 무사하다 — 그녀의 차례가 이어진다")
			await _wait(0.5)
		"cheat":
			if d.tell:
				teller_hands.reach_for_deck()
				if d.kind == "flip":
					_caption("…방금, 그녀의 손가락이 덱 위를 스쳤다?", 3.0)
				else:
					_caption("…손패가 한 장 줄어든 것 같은데?", 3.0)
				_sync_hand()
				await _wait(1.0)
		"accuse":
			if d.correct:
				_speak("…들켰네요.")
				_caption("지적 성공 — 반칙이 무효가 된다")
			else:
				_speak("의심이 많으시네요. 그 대가는 치르셔야죠.")
				_caption("반칙은 없었다")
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
	var line := "%s — %s" % [c.label(), Game.orient(c.reversed)]
	if c.id == "death" and c.reversed:
		line += " · 피해 2"
	elif c.id == "sun" and not c.reversed:
		line += " · 촛불 하나가 다시 켜진다"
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
			current_card.tag = "본 방향: %s" % Game.orient(rv)
			current_card.tag_color = Color("ff5f7a") if rv else Color("ffd27a")
		elif g.tell_visible():
			current_card.tag = "그녀의 손끝이 멈칫했다"
			current_card.tag_color = Color("d8d0ff")
		current_card.queue_redraw()
	round_label.text = "%d / 3 라운드" % (g.round_idx + 1)


func _sync_hand() -> void:
	for ch in hand_box.get_children():
		hand_box.remove_child(ch)
		ch.queue_free()
	for i in game.hands.player.size():
		var id: String = game.hands.player[i]
		var hc = HandCard.new()
		hc.setup(i, id, Game.ITEMS[id].name)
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
		turn_label.text = "당신의 차례" if not game.items_locked else "당신의 차례\n(아이템 봉인)"
		turn_label.add_theme_color_override("font_color", Color("ffd27a"))
	else:
		turn_label.text = "그녀의 차례…"
		turn_label.add_theme_color_override("font_color", Color("b77bff"))


func _show_overlay() -> void:
	if overlay.visible:
		return
	for ch in overlay_buttons.get_children():
		overlay_buttons.remove_child(ch)
		ch.queue_free()
	match game.phase:
		"round_won":
			overlay_title.text = "%d라운드 승리" % (game.round_idx + 1)
			overlay_body.text = "그녀가 새 촛불에 불을 붙인다.\n\"아직 끝나지 않았어요.\""
			overlay_buttons.add_child(_button("다음 라운드", Vector2.ZERO, Vector2(200, 48), func():
				overlay.hide()
				game.next_round()))
		"lost":
			_fill_ending()
			overlay_buttons.add_child(_button("이 라운드 다시", Vector2.ZERO, Vector2(200, 48), func():
				overlay.hide()
				game.retry_round()))
			overlay_buttons.add_child(_button("처음부터", Vector2.ZERO, Vector2(200, 48), _new_game))
		"ended":
			_fill_ending()
			overlay_buttons.add_child(_button("처음부터", Vector2.ZERO, Vector2(200, 48), _new_game))
	overlay.modulate.a = 0.0
	overlay.show()
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6)


func _fill_ending() -> void:
	var e: Dictionary = Game.ENDINGS[game.ending]
	overlay_title.text = "— %s —" % e.name
	overlay_body.text = "%s\n\n최종 평정 %d · 컵의 6 사용 %d회" % [e.text, game.composure, game.cups6_used]
