extends SceneTree
## 자동 대전 테스트: godot --headless --path . --script res://tests/sim.gd
## 플레이어도 간단한 규칙으로 두게 해서 수백 판을 돌리고, 오류·무한 루프·엔딩 분포를 확인한다.

const Game = preload("res://scripts/game.gd")
const AI = preload("res://scripts/ai.gd")
const GAMES := 500
const STEP_LIMIT := 5000
var STYLE := "break"


func _init() -> void:
	for style in ["break", "soothe"]:
		STYLE = style
		print("== player style: ", style)
		_run()
	quit()


func _run() -> void:
	var endings := {}
	var round_losses := [0, 0, 0]
	var stages_seen := [0, 0, 0, 0]
	var total_steps := 0
	for n in GAMES:
		var g = Game.new(n)
		var ai = AI.new(g.rng)
		g.start_game()
		var steps := 0
		var seen := {}
		while steps < STEP_LIMIT:
			steps += 1
			seen[g.stage()] = true
			if g.phase == "round_won":
				g.next_round()
				continue
			if g.phase == "lost":
				round_losses[g.round_idx] += 1
				break
			if g.phase == "ended":
				break
			if g.turn == "opp":
				AI.apply(g, ai.next_action(g))
			else:
				_player_step(g)
		if steps >= STEP_LIMIT:
			push_error("step limit hit in game %d" % n)
		total_steps += steps
		for s in seen:
			stages_seen[s] += 1
		var key: String = g.ending if g.ending != "" else "unfinished"
		endings[key] = endings.get(key, 0) + 1
	print("games: ", GAMES, "  avg steps: ", total_steps / GAMES)
	print("endings: ", endings)
	print("lost at round 1/2/3: ", round_losses)
	print("games reaching stage calm/crack/shaken/collapse: ", stages_seen)


func _player_step(g) -> void:
	var r: RandomNumberGenerator = g.rng
	if g.can_accuse() and g.cheat_last != null and r.randf() < 0.6:
		g.accuse()
		return
	var hand: Array = g.hands.player
	var k = g.known_top("player")
	if not g.items_locked:
		if k == null and hand.has("ace_swords"):
			g.use_item("player", hand.find("ace_swords"))
			return
		if k == true and hand.has("eight_swords") and not g.skip_next.opp:
			g.use_item("player", hand.find("eight_swords"))
			return
		if g.hp.player < g.max_hp and hand.has("ace_pentacles"):
			g.use_item("player", hand.find("ace_pentacles"))
			return
		if STYLE == "soothe" and hand.has("six_cups"):
			g.use_item("player", hand.find("six_cups"))
			return
		if STYLE == "break" and hand.has("three_swords"):
			g.use_item("player", hand.find("three_swords"))
			return
		if STYLE == "break" and hand.has("six_cups") and g.hp.player < g.max_hp:
			g.use_item("player", hand.find("six_cups"))
			return
	var on_self: bool
	if k != null:
		on_self = not k
	else:
		var left: Dictionary = g.public_left()
		on_self = left.up > left.rev if left.up != left.rev else r.randf() < 0.5
	g.unfold("player", on_self)
