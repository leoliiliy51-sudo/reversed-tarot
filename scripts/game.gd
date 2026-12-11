extends RefCounted
## 게임 규칙 전부 (UI와 분리). 기획서 '핵심 룰', '무너짐 시스템', '아이템', '엔딩' 섹션을 코드로 옮긴 것.

signal log_added(text: String)
signal changed
## 화면 연출용 이벤트. kind별 data는 각 emit 위치 참고.
signal event(kind: String, data: Dictionary)

const Card = preload("res://scripts/card.gd")

# ── 평정 단계 ─────────────────────────────────────
const STAGE_CALM := 0
const STAGE_CRACK := 1
const STAGE_SHAKEN := 2
const STAGE_COLLAPSE := 3
const STAGE_NAMES := ["평온", "균열", "동요", "붕괴"]
const STAGE_LINES := [
	"점술사가 다시 느긋하게 미소 짓는다.",
	"점술사의 손끝이 미세하게 떨리기 시작한다. 귀걸이가 흔들린다.",
	"점술사의 머리가 흐트러지고, 촛불이 보랏빛으로 변한다. 수정구에 금이 간다.",
	"점술사의 눈 색이 바뀐다. 그림자가 테이블을 덮고, 카드의 잉크가 번진다.",
]

# ── 라운드 구조 (기획서 표) ───────────────────────
const ROUND_HP := [3, 4, 5]
const ROUND_ITEMS := [1, 2, 3]
const ROUND_LOAD_SIZE := [[2, 4], [4, 6], [5, 8]]
const HAND_MAX := 5

# ── 밸런스 수치 (첫 테스트용) ─────────────────────
const COMPOSURE_START := 100
const COMPOSURE_MISS := -20
const COMPOSURE_HIT := 5
const COMPOSURE_OPP_CANDLE := -5
## 2·3라운드 시작 때 점술사가 되찾는 평정 (기획서 '남은 결정 사항': 라운드 사이 회복)
const COMPOSURE_ROUND_RECOVER := 20
const COMPOSURE_BRAVE := -5
const COMPOSURE_THREE_SWORDS := -15
const COMPOSURE_SIX_CUPS := 10
const AI_MISTAKE_CHANCE := 0.2
const CHEAT_CHANCE := 0.3
const CHEAT_TELL_CHANCE := 0.7
const CRACK_TELL_CHANCE := 0.7
const RESONANCE_CUPS := 3

## true로 바꾸면 MVP 이후 아이템(검의 10, 컵의 7, 지팡이의 8)도 나온다.
const USE_EXTENDED_ITEMS := false

# MVP 메이저 아르카나 8장 (특수: 수레바퀴, 죽음, 태양)
const MAJORS := [
	["fool", "0", "바보"],
	["magician", "I", "마법사"],
	["priestess", "II", "여사제"],
	["wheel", "X", "운명의 수레바퀴"],
	["death", "XIII", "죽음"],
	["tower", "XVI", "탑"],
	["moon", "XVIII", "달"],
	["sun", "XIX", "태양"],
]

const ITEMS := {
	"ace_swords": {"name": "검의 에이스", "desc": "맨 위 카드의 방향을 몰래 본다."},
	"eight_swords": {"name": "검의 8", "desc": "상대의 다음 차례를 건너뛴다."},
	"ten_swords": {"name": "검의 10", "desc": "이번 펼침의 피해가 2배가 된다."},
	"five_cups": {"name": "컵의 5", "desc": "맨 위 카드를 펼치지 않고 버린다. 방향은 공개된다."},
	"seven_cups": {"name": "컵의 7", "desc": "맨 위 카드의 방향을 뒤집는다."},
	"eight_wands": {"name": "지팡이의 8", "desc": "남은 카드 중 무작위 1장의 순서와 방향을 알려준다."},
	"ace_pentacles": {"name": "펜타클의 에이스", "desc": "내 촛불 +1 (최대치까지)."},
	"three_swords": {"name": "검의 3", "desc": "점술사 평정 −15. 내 다음 차례에는 아이템을 못 쓴다."},
	"six_cups": {"name": "컵의 6", "desc": "점술사 평정 +10, 내 촛불 +1, 이번 장전의 반칙 1회 무효. 사용 횟수가 엔딩에 반영된다."},
}
const PLAYER_POOL := ["ace_swords", "eight_swords", "five_cups", "ace_pentacles", "three_swords", "six_cups"]
const OPP_POOL := ["ace_swords", "eight_swords", "five_cups", "ace_pentacles"]
const EXTENDED_POOL := ["ten_swords", "seven_cups", "eight_wands"]

const ENDINGS := {
	"seal": {"name": "봉인", "text": "당신의 운명은 카드 한 장이 되어, 점술사의 덱 속으로 조용히 섞여 들어간다."},
	"release": {"name": "해방", "text": "예언을 이기고 살롱을 나선다. 점술사는 담담하게 문을 열어 배웅한다."},
	"reversed": {"name": "역위치", "text": "예언이 깨진 점술사가 본심을 털어놓는다. 당신은 떠나지만, 그믐마다 살롱의 문은 다시 열린다."},
	"resonance": {"name": "공명", "text": "점술사와 마주 앉아, 서로의 운명을 처음부터 다시 읽기로 한다."},
}

var rng := RandomNumberGenerator.new()

var round_idx := 0
var max_hp := 3
var hp := {"player": 3, "opp": 3}
var hands := {"player": [], "opp": []}
var deck: Array = []
var turn := "player"
var skip_next := {"player": false, "opp": false}
var double_damage := {"player": false, "opp": false}
## 각자 알고 있는 카드 방향: { card: 본 시점의 reversed 값 }
var known := {"player": {}, "opp": {}}
var composure := COMPOSURE_START
var cups6_used := 0
var announced := {"rev": 0, "up": 0}
var revealed := {"rev": 0, "up": 0}
var prediction := -1
var player_lost_this_load := 0
var cheat_last = null
var cheat_block := false
var accused_this_turn := false
var items_locked := false
var lock_items_next := false
## playing / round_won / lost / ended
var phase := "playing"
var ending := ""
var _round_snapshot := {}


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


# ── 기본 도우미 ───────────────────────────────────

func say(text: String) -> void:
	log_added.emit(text)


func other(actor: String) -> String:
	return "opp" if actor == "player" else "player"


func who(actor: String) -> String:
	return "당신" if actor == "player" else "점술사"


static func orient(rev: bool) -> String:
	return "역방향" if rev else "정방향"


func stage() -> int:
	if composure >= 76:
		return STAGE_CALM
	if composure >= 51:
		return STAGE_CRACK
	if composure >= 26:
		return STAGE_SHAKEN
	return STAGE_COLLAPSE


func can_act(actor: String) -> bool:
	return phase == "playing" and turn == actor and not deck.is_empty()


func top():
	return deck[0] if not deck.is_empty() else null


## 공개 정보 기준 남은 장수 (장전 때 공개된 수 − 지금까지 펼쳐지거나 버려진 수)
func public_left() -> Dictionary:
	return {
		"rev": maxi(0, announced.rev - revealed.rev),
		"up": maxi(0, announced.up - revealed.up),
	}


## actor가 맨 위 카드 방향을 안다고 믿는 값. true=역방향, false=정방향, null=모름
func known_top(actor: String):
	var c = top()
	if c == null:
		return null
	if known[actor].has(c):
		return known[actor][c]
	var left := public_left()
	if left.rev == 0 and left.up > 0:
		return false
	if left.up == 0 and left.rev > 0:
		return true
	return null


func tell_visible() -> bool:
	var c = top()
	return stage() == STAGE_CRACK and turn == "player" and c != null and c.reversed and c.shows_tell


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# ── 게임 / 라운드 / 장전 ──────────────────────────

func start_game() -> void:
	composure = COMPOSURE_START
	cups6_used = 0
	ending = ""
	say("[b]그믐 살롱.[/b] 점술사가 카드를 섞으며 말한다. \"당신은 오늘 밤 제게 지게 될 거예요.\"")
	start_round(0)


func start_round(i: int) -> void:
	round_idx = i
	if i > 0 and phase == "round_won":
		composure = clampi(composure + COMPOSURE_ROUND_RECOVER, 0, 100)
	_round_snapshot = {"composure": composure, "cups6": cups6_used}
	max_hp = ROUND_HP[i]
	hp = {"player": max_hp, "opp": max_hp}
	hands = {"player": [], "opp": []}
	skip_next = {"player": false, "opp": false}
	double_damage = {"player": false, "opp": false}
	items_locked = false
	lock_items_next = false
	cheat_last = null
	phase = "playing"
	say("\n[b]── %d라운드 ──[/b] 촛불 각자 %d개" % [i + 1, max_hp])
	new_load()


func retry_round() -> void:
	composure = _round_snapshot.composure
	cups6_used = _round_snapshot.cups6
	ending = ""
	say("\n[i]운명을 되감는다…[/i]")
	start_round(round_idx)


func next_round() -> void:
	if phase == "round_won" and round_idx < 2:
		start_round(round_idx + 1)


func new_load() -> void:
	var size_range: Array = ROUND_LOAD_SIZE[round_idx]
	var n := rng.randi_range(size_range[0], size_range[1])
	var pool := MAJORS.duplicate()
	_shuffle(pool)
	var rev_n := rng.randi_range(1, n - 1)
	deck = []
	for k in n:
		var d: Array = pool[k]
		var c = Card.new(d[0], d[1], d[2])
		c.reversed = k < rev_n
		c.shows_tell = rng.randf() < CRACK_TELL_CHANCE
		deck.append(c)
	_shuffle(deck)
	known = {"player": {}, "opp": {}}
	announced = {"rev": rev_n, "up": n - rev_n}
	revealed = {"rev": 0, "up": 0}
	cheat_block = false
	player_lost_this_load = 0
	say("\n[color=#c9a0ff]새 장전: 역방향 %d · 정방향 %d (총 %d장)[/color]" % [rev_n, n - rev_n, n])
	if stage() != STAGE_COLLAPSE:
		prediction = ceili(rev_n / 2.0)
		say("점술사의 예언: \"이번 장전이 끝날 때 당신의 촛불은 %d개 줄어 있을 거예요.\"" % prediction)
	else:
		prediction = -1
		say("점술사는 더 이상 예언하지 않는다.")
	event.emit("load", {"rev": rev_n, "up": n - rev_n, "prediction": prediction})
	_deal()
	turn = "player"
	_on_turn_start("player")


func _deal() -> void:
	var count: int = ROUND_ITEMS[round_idx]
	for actor in ["player", "opp"]:
		var pool: Array = (PLAYER_POOL if actor == "player" else OPP_POOL).duplicate()
		if USE_EXTENDED_ITEMS:
			pool.append_array(EXTENDED_POOL)
		var got: Array = []
		for k in count:
			if hands[actor].size() >= HAND_MAX:
				break
			var id: String = pool[rng.randi_range(0, pool.size() - 1)]
			hands[actor].append(id)
			got.append(ITEMS[id].name)
		if actor == "player" and not got.is_empty():
			say("손패에 들어온 카드: %s" % ", ".join(got))
		event.emit("deal", {"actor": actor, "count": got.size()})


func _end_load() -> void:
	if prediction >= 0:
		event.emit("prediction", {"hit": player_lost_this_load >= prediction})
		if player_lost_this_load < prediction:
			change_composure(COMPOSURE_MISS, "예언이 빗나갔다! (예언 %d, 실제 %d)" % [prediction, player_lost_this_load])
		else:
			change_composure(COMPOSURE_HIT, "예언이 적중했다. 점술사가 여유를 되찾는다.")
	new_load()


# ── 평정 ──────────────────────────────────────────

func change_composure(delta: int, reason: String) -> void:
	var before := stage()
	composure = clampi(composure + delta, 0, 100)
	say("%s [color=#888888](평정 %+d → %d)[/color]" % [reason, delta, composure])
	var after := stage()
	event.emit("composure", {"delta": delta, "value": composure})
	if after != before:
		event.emit("stage", {"stage": after})
		say("[color=#ff9a9a][b]〈%s〉[/b] %s[/color]" % [STAGE_NAMES[after], STAGE_LINES[after]])


# ── 차례 ──────────────────────────────────────────

func _pass_turn() -> void:
	if turn == "player":
		cheat_last = null
	var nxt := other(turn)
	if skip_next[nxt]:
		skip_next[nxt] = false
		say("%s의 차례를 건너뛴다. (검의 8)" % who(nxt))
		event.emit("skip", {"actor": nxt})
		nxt = turn
	turn = nxt
	_on_turn_start(nxt)


func _on_turn_start(actor: String) -> void:
	if actor == "player":
		accused_this_turn = false
		items_locked = lock_items_next
		lock_items_next = false
		if items_locked:
			say("검의 3의 여파로 이번 차례에는 아이템을 쓸 수 없다.")
	else:
		_maybe_cheat()


# ── 아이템 ────────────────────────────────────────

func use_item(actor: String, index: int) -> bool:
	if not can_act(actor):
		return false
	if actor == "player" and items_locked:
		return false
	if index < 0 or index >= hands[actor].size():
		return false
	var id: String = hands[actor][index]
	var c = top()
	hands[actor].remove_at(index)
	var info := {"actor": actor, "id": id}
	if id == "ace_swords":
		info["reversed"] = c.reversed
	event.emit("item", info)
	var item_name: String = ITEMS[id].name
	match id:
		"ace_swords":
			known[actor][c] = c.reversed
			if actor == "player":
				say("%s: 맨 위 카드는 [b]%s[/b]이다." % [item_name, orient(c.reversed)])
			else:
				say("점술사가 %s로 맨 위 카드를 몰래 들여다본다." % item_name)
		"eight_swords":
			skip_next[other(actor)] = true
			say("%s이(가) %s를 쓴다. %s의 다음 차례가 묶인다." % [who(actor), item_name, who(other(actor))])
		"ten_swords":
			double_damage[actor] = true
			say("%s이(가) %s를 쓴다. 이번 펼침의 피해가 2배가 된다." % [who(actor), item_name])
		"five_cups":
			deck.pop_front()
			_count_reveal(c)
			event.emit("discard", {"card": c})
			say("%s이(가) %s로 맨 위 카드를 버린다. [%s]는 %s였다." % [who(actor), item_name, c.label(), orient(c.reversed)])
			if deck.is_empty():
				changed.emit()
				_end_load()
		"seven_cups":
			c.reversed = not c.reversed
			for a in known:
				if known[a].has(c):
					known[a][c] = not known[a][c]
			say("%s이(가) %s를 쓴다. 맨 위 카드의 방향이 뒤집혔다." % [who(actor), item_name])
		"eight_wands":
			var i := rng.randi_range(0, deck.size() - 1)
			var cc = deck[i]
			known[actor][cc] = cc.reversed
			if actor == "player":
				event.emit("foresee", {"index": i, "reversed": cc.reversed})
				say("%s: 위에서 %d번째 카드는 [b]%s[/b]이다." % [item_name, i + 1, orient(cc.reversed)])
			else:
				say("점술사가 %s로 앞날을 엿본다." % item_name)
		"ace_pentacles":
			hp[actor] = mini(max_hp, hp[actor] + 1)
			event.emit("heal", {"target": actor})
			say("%s이(가) %s를 쓴다. 촛불 하나가 다시 켜진다." % [who(actor), item_name])
		"three_swords":
			lock_items_next = true
			change_composure(COMPOSURE_THREE_SWORDS, "%s: 점술사의 가슴에 상처 난 기억을 들이민다." % item_name)
		"six_cups":
			cups6_used += 1
			cheat_block = true
			hp.player = mini(max_hp, hp.player + 1)
			event.emit("heal", {"target": "player"})
			change_composure(COMPOSURE_SIX_CUPS, "%s: 따뜻한 옛 기억을 건넨다. 점술사의 어깨가 조금 풀린다." % item_name)
	changed.emit()
	return true


func _count_reveal(c) -> void:
	if c.reversed:
		revealed.rev += 1
	else:
		revealed.up += 1
	for a in known:
		known[a].erase(c)


# ── 펼치기 ────────────────────────────────────────

func unfold(actor: String, on_self: bool) -> void:
	if not can_act(actor):
		return
	var c = deck.pop_front()
	_count_reveal(c)
	var target := actor if on_self else other(actor)
	event.emit("reveal", {"actor": actor, "target": target, "card": c})
	say("%s이(가) 카드를 [b]%s[/b]의 운명으로 펼친다 → [b][%s] %s[/b]" % [who(actor), who(target), c.label(), orient(c.reversed)])
	var keep_turn: bool = on_self and not c.reversed
	if c.reversed:
		var dmg := 2 if c.id == "death" else 1
		if c.id == "death":
			say("죽음의 카드가 역방향으로 떨어졌다. 피해 2.")
		if double_damage[actor]:
			dmg *= 2
		if stage() == STAGE_COLLAPSE and actor == "opp" and target == "player":
			dmg += 1
			say("붕괴한 점술사의 저주가 피해를 키운다.")
		_damage(target, dmg)
	else:
		if c.id == "sun":
			hp[target] = mini(max_hp, hp[target] + 1)
			event.emit("heal", {"target": target})
			say("태양이 정방향으로 떠올랐다. %s의 촛불 +1." % who(target))
		if on_self and actor == "player":
			change_composure(COMPOSURE_BRAVE, "당신이 스스로 운명을 펼치고도 버텨내자 점술사가 눈을 가늘게 뜬다.")
	double_damage[actor] = false
	if c.id == "wheel" and not deck.is_empty():
		_shuffle(deck)
		known = {"player": {}, "opp": {}}
		event.emit("wheel", {})
		say("운명의 수레바퀴가 돈다. 남은 카드가 다시 섞이고, 엿본 정보는 모두 무효가 된다.")
	if _check_round_end():
		changed.emit()
		return
	if deck.is_empty():
		changed.emit()
		_end_load()
		changed.emit()
		return
	if keep_turn:
		event.emit("keep_turn", {"actor": actor})
		say("무사하다. 차례가 이어진다.")
	else:
		_pass_turn()
	changed.emit()


func _damage(target: String, dmg: int) -> void:
	hp[target] = maxi(0, hp[target] - dmg)
	event.emit("damage", {"target": target, "amount": dmg})
	say("%s의 촛불 %d개가 꺼진다." % [who(target), dmg])
	if target == "player":
		player_lost_this_load += dmg
	else:
		change_composure(COMPOSURE_OPP_CANDLE, "촛불이 꺼지자 점술사의 표정이 굳는다.")


func _check_round_end() -> bool:
	if phase != "playing":
		return true
	if hp.player <= 0:
		phase = "lost"
		ending = "seal"
		say("\n[color=#ff7777][b]당신의 마지막 촛불이 꺼졌다.[/b][/color]")
		return true
	if hp.opp <= 0:
		if round_idx >= 2:
			phase = "ended"
			ending = _decide_ending()
			say("\n[color=#a0ffb0][b]세 번째 라운드에서 이겼다![/b][/color]")
		else:
			phase = "round_won"
			say("\n[color=#a0ffb0][b]%d라운드 승리.[/b][/color]" % (round_idx + 1))
		return true
	return false


func _decide_ending() -> String:
	if composure <= 25:
		return "reversed"
	if cups6_used >= RESONANCE_CUPS:
		return "resonance"
	return "release"


# ── 반칙과 지적하기 ───────────────────────────────

func _maybe_cheat() -> void:
	if stage() != STAGE_SHAKEN or phase != "playing":
		return
	if rng.randf() >= CHEAT_CHANCE:
		return
	if cheat_block:
		cheat_block = false
		say("점술사의 손이 무언가를 하려다 멈춘다. (컵의 6의 기억)")
		return
	var options: Array = []
	if not deck.is_empty():
		options.append("flip")
	if not hands.player.is_empty():
		options.append("steal")
	if options.is_empty():
		return
	var kind: String = options[rng.randi_range(0, options.size() - 1)]
	if kind == "flip":
		var c = deck[rng.randi_range(0, deck.size() - 1)]
		c.reversed = not c.reversed
		known.opp[c] = c.reversed
		cheat_last = {"type": "flip", "card": c}
	else:
		var i := rng.randi_range(0, hands.player.size() - 1)
		var id: String = hands.player[i]
		hands.player.remove_at(i)
		hands.opp.append(id)
		cheat_last = {"type": "steal", "item": id}
	var tell := rng.randf() < CHEAT_TELL_CHANCE
	event.emit("cheat", {"kind": kind, "tell": tell})
	if tell:
		if kind == "flip":
			say("[color=#ffd27a][단서] 점술사의 손가락이 덱 위를 스치고, 카드 한 장의 모서리가 어긋나 있다…[/color]")
		else:
			say("[color=#ffd27a][단서] 당신의 손패가 한 장 줄어든 것 같다…[/color]")


func can_accuse() -> bool:
	return can_act("player") and stage() >= STAGE_SHAKEN and not accused_this_turn


func accuse() -> void:
	if not can_accuse():
		return
	accused_this_turn = true
	if cheat_last != null:
		if cheat_last.type == "flip" and deck.has(cheat_last.card):
			cheat_last.card.reversed = not cheat_last.card.reversed
			known.opp.erase(cheat_last.card)
		elif cheat_last.type == "steal" and hands.opp.has(cheat_last.item):
			hands.opp.erase(cheat_last.item)
			if hands.player.size() < HAND_MAX:
				hands.player.append(cheat_last.item)
		event.emit("accuse", {"correct": true})
		say("지적이 맞았다! 반칙이 무효가 된다.")
		cheat_last = null
		_damage("opp", 1)
	else:
		event.emit("accuse", {"correct": false})
		say("반칙은 없었다. 섣부른 지적의 대가를 치른다.")
		_damage("player", 1)
	_check_round_end()
	changed.emit()
