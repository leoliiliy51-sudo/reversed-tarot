extends RefCounted
## 점술사 AI. 기획서 '상대 AI' 섹션의 규칙을 그대로 따른다.
## next_action()은 한 번에 행동 하나만 돌려준다: 아이템 사용 또는 펼치기.

const Game = preload("res://scripts/game.gd")

var rng: RandomNumberGenerator


func _init(p_rng: RandomNumberGenerator) -> void:
	rng = p_rng


func next_action(g) -> Dictionary:
	if not g.can_act("opp"):
		return {}
	# 붕괴: 아이템을 쓰지 않고 항상 플레이어에게 펼친다.
	if g.stage() == Game.STAGE_COLLAPSE:
		return {"type": "unfold", "self": false}

	var hand: Array = g.hands.opp
	var k = g.known_top("opp")

	# 아이템 순서: 정보 → (역방향 확실할 때) 공격 → 회복
	if k == null and hand.has("ace_swords"):
		return _item(hand, "ace_swords")
	if k == true:
		if hand.has("ten_swords") and not g.double_damage.opp:
			return _item(hand, "ten_swords")
		if hand.has("eight_swords") and not g.skip_next.player:
			return _item(hand, "eight_swords")
	if k == false and hand.has("seven_cups"):
		return _item(hand, "seven_cups")
	if g.hp.opp < g.max_hp and hand.has("ace_pentacles"):
		return _item(hand, "ace_pentacles")

	# 펼칠 대상 정하기
	var on_self: bool
	if k != null:
		on_self = not k
	else:
		var left: Dictionary = g.public_left()
		if left.rev > left.up:
			on_self = false
		elif left.up > left.rev:
			on_self = true
		else:
			on_self = rng.randf() < 0.5
		# 균열·동요: 가끔 판단을 반대로 한다
		var st: int = g.stage()
		if (st == Game.STAGE_CRACK or st == Game.STAGE_SHAKEN) and rng.randf() < Game.AI_MISTAKE_CHANCE:
			on_self = not on_self
	return {"type": "unfold", "self": on_self}


func _item(hand: Array, id: String) -> Dictionary:
	return {"type": "item", "index": hand.find(id)}


## AI 행동 하나를 실제로 적용한다.
static func apply(g, action: Dictionary) -> void:
	if action.is_empty():
		return
	if action.type == "item":
		g.use_item("opp", action.index)
	else:
		g.unfold("opp", action.self)
