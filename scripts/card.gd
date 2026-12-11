extends RefCounted
## 메이저 아르카나 카드 한 장. 덱의 '탄' 역할을 한다.

var id: String
var numeral: String
var title: String
var reversed: bool = false
## 균열 단계에서 이 카드가 역방향일 때 점술사의 손이 멈칫하는 단서를 보일지 (장전 때 정해짐)
var shows_tell: bool = false


func _init(p_id: String, p_numeral: String, p_title: String) -> void:
	id = p_id
	numeral = p_numeral
	title = p_title


func label() -> String:
	return "%s %s" % [numeral, title]
