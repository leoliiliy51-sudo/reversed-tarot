extends RefCounted
## 다국어 (한국어 / 日本語 / English).
## 코드 안의 한국어 문장을 키로 쓰고, t()가 현재 언어로 바꿔 준다. 표에 없으면 한국어 그대로 나온다.
## 문장을 추가할 때: 코드에 한국어로 쓰고, 아래 TABLE에 같은 한국어 키로 ja / en 을 추가하면 된다.

const LANGS := ["ko", "ja", "en"]
const LANG_NAMES := {"ko": "한국어", "ja": "日本語", "en": "English"}

static var lang := "ko"


static func t(ko: String) -> String:
	if lang == "ko":
		return ko
	if TABLE.has(ko):
		return TABLE[ko].get(lang, ko)
	return ko


static func rules() -> Array:
	return RULES[lang]


static func detect() -> String:
	var l := OS.get_locale_language()
	return l if l in LANGS else "en"


const TABLE := {
	# ── 제목 · 메뉴 ──
	"역위치": {"ja": "逆位置", "en": "REVERSED"},
	"REVERSED  ·  그믐 살롱의 타로 룰렛": {"ja": "REVERSED  ·  朔月サロンのタロット・ルーレット", "en": "Tarot roulette in the New Moon Salon"},
	"▶  시작하기": {"ja": "▶  はじめる", "en": "▶  Begin"},
	"◇  규칙 보기": {"ja": "◇  ルール", "en": "◇  How to Play"},
	"★  엔딩 목록": {"ja": "★  エンディング", "en": "★  Endings"},
	"×  종료": {"ja": "×  終了", "en": "×  Quit"},
	"프로토타입 · 그림은 임시 그래픽": {"ja": "プロトタイプ · 絵は仮グラフィック", "en": "Prototype · placeholder art"},
	"엔딩 목록   %d / %d": {"ja": "エンディング   %d / %d", "en": "Endings   %d / %d"},
	"일시 정지": {"ja": "一時停止", "en": "Paused"},
	"▶  계속하기": {"ja": "▶  つづける", "en": "▶  Resume"},
	"◆  메인 메뉴로": {"ja": "◆  タイトルへ", "en": "◆  Main Menu"},
	"≡  메뉴": {"ja": "≡  メニュー", "en": "≡  Menu"},
	"언어": {"ja": "言語", "en": "Language"},
	"건너뛰기": {"ja": "スキップ", "en": "Skip"},
	"◀ 이전": {"ja": "◀ 前へ", "en": "◀ Back"},
	"다음 ▶": {"ja": "次へ ▶", "en": "Next ▶"},
	"게임 시작": {"ja": "ゲーム開始", "en": "Begin"},
	"돌아가기": {"ja": "戻る", "en": "Return"},
	"닫기": {"ja": "閉じる", "en": "Close"},
	"한 라운드라도 지면…": {"ja": "一度でもラウンドに負けると…", "en": "Lose even one round…"},
	"평정을 지켜 준 채로 이기면…": {"ja": "彼女の平静を保ったまま勝つと…", "en": "Win while leaving her composure intact…"},
	"그녀를 끝까지 무너뜨리고 이기면…": {"ja": "彼女を最後まで崩して勝つと…", "en": "Break her completely and win…"},
	"그녀를 여러 번 달래며 이기면…": {"ja": "何度も彼女をなだめながら勝つと…", "en": "Soothe her again and again, and win…"},

	# ── 테이블 ──
	"▲  그녀의 운명으로": {"ja": "▲  彼女の運命に", "en": "▲  Her fate"},
	"▼  나의 운명으로": {"ja": "▼  わたしの運命に", "en": "▼  My fate"},
	"☝  반칙이다!": {"ja": "☝  イカサマだ!", "en": "☝  Cheater!"},
	"반칙을 봤다면 지적한다. 맞으면 반칙 무효 + 그녀의 촛불 −1, 틀리면 내 촛불 −1.": {"ja": "イカサマを見たら指摘する。当たれば無効+彼女のろうそく −1、外れれば自分のろうそく −1。", "en": "Call out a cheat. Right: it's undone and her candle −1. Wrong: your candle −1."},
	"이번 장전": {"ja": "今回の装填", "en": "This load"},
	"그림자에 가려졌다": {"ja": "影に覆われている", "en": "lost in shadow"},
	"역 %d": {"ja": "逆 %d", "en": "Rev %d"},
	"정 %d": {"ja": "正 %d", "en": "Up %d"},
	"남은: 역 %d · 정 %d": {"ja": "残り: 逆 %d · 正 %d", "en": "Left: rev %d · up %d"},
	"%d / 3 라운드": {"ja": "ラウンド %d / 3", "en": "Round %d / 3"},
	"당신의 차례": {"ja": "あなたの番", "en": "Your turn"},
	"당신의 차례\n(아이템 봉인)": {"ja": "あなたの番\n(アイテム封印)", "en": "Your turn\n(items sealed)"},
	"그녀의 차례…": {"ja": "彼女の番…", "en": "Her turn…"},
	"본 방향: %s": {"ja": "見た向き: %s", "en": "Seen: %s"},
	"그녀의 손끝이 멈칫했다": {"ja": "彼女の指先が止まった", "en": "Her fingers hesitated"},
	"역방향": {"ja": "逆位置", "en": "Reversed"},
	"정방향": {"ja": "正位置", "en": "Upright"},
	"당신": {"ja": "あなた", "en": "you"},
	"그녀": {"ja": "彼女", "en": "her"},

	# ── 자막 · 대사 ──
	"어서 오세요. 당신은 오늘 밤, 제게 지게 될 거예요.": {"ja": "いらっしゃい。あなたは今夜、わたしに負けるのよ。", "en": "Welcome. Tonight, you are going to lose to me."},
	"새 장전 — 역방향 %d · 정방향 %d": {"ja": "新たな装填 — 逆位置 %d · 正位置 %d", "en": "New load — %d reversed · %d upright"},
	"이번 장전이 끝날 때, 당신의 촛불은 %d개 줄어 있을 거예요.": {"ja": "この装填が終わる頃、あなたのろうそくは %d 本減っているわ。", "en": "By the end of this load, you will have lost %d candle(s)."},
	"그녀가 「%s」를 쓴다 — %s": {"ja": "彼女が「%s」を使う — %s", "en": "She plays “%s” — %s"},
	"앞날이 보인다 — 위에서 %d번째 카드는 %s": {"ja": "先が見える — 上から %d 枚目は %s", "en": "A glimpse ahead — card #%d from the top is %s"},
	"역시… 운명대로네요.": {"ja": "やっぱり…運命のとおりね。", "en": "As fated… just as I said."},
	"…어째서? 예언이 빗나갔어요.": {"ja": "…どうして? 予言が外れた。", "en": "…Why? My prophecy missed."},
	"「검의 8」 — %s의 차례가 묶였다": {"ja": "「ソードの8」 — %sの番が縛られた", "en": "“Eight of Swords” — a turn is skipped (%s)"},
	"운명의 수레바퀴가 돈다 — 남은 카드가 다시 섞인다": {"ja": "運命の輪が回る — 残りのカードが混ぜ直される", "en": "The Wheel turns — the remaining cards are reshuffled"},
	"무사하다 — 한 번 더": {"ja": "無事 — もう一度", "en": "Safe — go again"},
	"…대담하시네요.": {"ja": "…大胆なのね。", "en": "…How daring."},
	"그녀는 무사하다 — 그녀의 차례가 이어진다": {"ja": "彼女は無事 — 彼女の番が続く", "en": "She is safe — her turn continues"},
	"…방금, 그녀의 손가락이 덱 위를 스쳤다?": {"ja": "…今、彼女の指がデッキをかすめた?", "en": "…Did her fingers just brush the deck?"},
	"…손패가 한 장 줄어든 것 같은데?": {"ja": "…手札が一枚減った気がする?", "en": "…Is your hand one card short?"},
	"…들켰네요.": {"ja": "…ばれちゃった。", "en": "…You caught me."},
	"지적 성공 — 반칙이 무효가 된다": {"ja": "指摘成功 — イカサマは無効", "en": "Caught — the cheat is undone"},
	"의심이 많으시네요. 그 대가는 치르셔야죠.": {"ja": "疑り深いのね。その代償は払ってもらうわ。", "en": "So suspicious. You'll pay for that."},
	"반칙은 없었다": {"ja": "イカサマはなかった", "en": "There was no cheat"},
	" · 피해 2": {"ja": " · ダメージ 2", "en": " · 2 damage"},
	" · 촛불 하나가 다시 켜진다": {"ja": " · ろうそくが一本灯る", "en": " · a candle is relit"},
	"…다시 운명대로 흘러가네요.": {"ja": "…また運命どおりに流れていく。", "en": "…Fate flows as it should again."},
	"…이상하네요. 당신의 운명만 흐릿해요.": {"ja": "…おかしいわ。あなたの運命だけがぼやけてる。", "en": "…Strange. Only your fate is blurred."},
	"어째서 읽히지 않는 거죠? 당신은, 당신만은…!": {"ja": "どうして読めないの? あなたは、あなただけは…!", "en": "Why can't I read you? You, only you…!"},
	"예언 따위 이제 필요 없어요. 당신은 제 거예요.": {"ja": "予言なんてもういらない。あなたはわたしのもの。", "en": "I don't need prophecy anymore. You are mine."},

	# ── 라운드 · 엔딩 화면 ──
	"%d라운드 승리": {"ja": "ラウンド %d 勝利", "en": "Round %d won"},
	"그녀가 새 촛불에 불을 붙인다.\n\"아직 끝나지 않았어요.\"": {"ja": "彼女が新しいろうそくに火を灯す。\n「まだ終わっていないわ。」", "en": "She lights fresh candles.\n\"It isn't over yet.\""},
	"다음 라운드": {"ja": "次のラウンド", "en": "Next round"},
	"이 라운드 다시": {"ja": "このラウンドをやり直す", "en": "Retry round"},
	"처음부터": {"ja": "最初から", "en": "Start over"},
	"메인 메뉴": {"ja": "タイトルへ", "en": "Main menu"},
	"%s\n\n최종 평정 %d · 컵의 6 사용 %d회": {"ja": "%s\n\n最終の平静 %d · カップの6 使用 %d 回", "en": "%s\n\nFinal composure %d · Six of Cups used %d time(s)"},

	# ── 평정 단계 ──
	"평온": {"ja": "平穏", "en": "Calm"},
	"균열": {"ja": "亀裂", "en": "Cracked"},
	"동요": {"ja": "動揺", "en": "Shaken"},
	"붕괴": {"ja": "崩壊", "en": "Collapse"},
	"점술사가 다시 느긋하게 미소 짓는다.": {"ja": "占い師がまたゆったりと微笑む。", "en": "The fortune teller smiles at ease again."},
	"점술사의 손끝이 미세하게 떨리기 시작한다. 귀걸이가 흔들린다.": {"ja": "占い師の指先がかすかに震えはじめる。耳飾りが揺れる。", "en": "Her fingertips begin to tremble. Her earrings sway."},
	"점술사의 머리가 흐트러지고, 촛불이 보랏빛으로 변한다. 수정구에 금이 간다.": {"ja": "髪が乱れ、ろうそくが紫に揺らぐ。水晶玉にひびが入る。", "en": "Her hair comes loose, the candles burn violet. The crystal ball cracks."},
	"점술사의 눈 색이 바뀐다. 그림자가 테이블을 덮고, 카드의 잉크가 번진다.": {"ja": "瞳の色が変わる。影がテーブルを覆い、カードのインクが滲む。", "en": "Her eyes change color. Shadow covers the table; the ink on the cards bleeds."},

	# ── 메이저 아르카나 ──
	"바보": {"ja": "愚者", "en": "The Fool"},
	"마법사": {"ja": "魔術師", "en": "The Magician"},
	"여사제": {"ja": "女教皇", "en": "High Priestess"},
	"운명의 수레바퀴": {"ja": "運命の輪", "en": "Wheel of Fortune"},
	"죽음": {"ja": "死神", "en": "Death"},
	"탑": {"ja": "塔", "en": "The Tower"},
	"달": {"ja": "月", "en": "The Moon"},
	"태양": {"ja": "太陽", "en": "The Sun"},

	# ── 아이템 (마이너 아르카나) ──
	"검의 에이스": {"ja": "ソードのエース", "en": "Ace of Swords"},
	"맨 위 카드의 방향을 몰래 본다.": {"ja": "一番上のカードの向きをこっそり見る。", "en": "Secretly see which way the top card faces."},
	"검의 8": {"ja": "ソードの8", "en": "Eight of Swords"},
	"상대의 다음 차례를 건너뛴다.": {"ja": "相手の次の番を飛ばす。", "en": "Your opponent skips their next turn."},
	"검의 10": {"ja": "ソードの10", "en": "Ten of Swords"},
	"이번 펼침의 피해가 2배가 된다.": {"ja": "今回めくるカードのダメージが2倍になる。", "en": "This reveal deals double damage."},
	"컵의 5": {"ja": "カップの5", "en": "Five of Cups"},
	"맨 위 카드를 펼치지 않고 버린다. 방향은 공개된다.": {"ja": "一番上のカードをめくらずに捨てる。向きは公開される。", "en": "Discard the top card unrevealed. Its direction is shown."},
	"컵의 7": {"ja": "カップの7", "en": "Seven of Cups"},
	"맨 위 카드의 방향을 뒤집는다.": {"ja": "一番上のカードの向きを反転させる。", "en": "Flip the top card's direction."},
	"지팡이의 8": {"ja": "ワンドの8", "en": "Eight of Wands"},
	"남은 카드 중 무작위 1장의 순서와 방향을 알려준다.": {"ja": "残りのカードから1枚、順番と向きを教えてくれる。", "en": "Reveals the position and direction of one random remaining card."},
	"펜타클의 에이스": {"ja": "ペンタクルのエース", "en": "Ace of Pentacles"},
	"내 촛불 +1 (최대치까지).": {"ja": "自分のろうそく +1 (最大まで)。", "en": "Your candles +1 (up to max)."},
	"검의 3": {"ja": "ソードの3", "en": "Three of Swords"},
	"점술사 평정 −15. 내 다음 차례에는 아이템을 못 쓴다.": {"ja": "占い師の平静 −15。次の自分の番はアイテムを使えない。", "en": "Her composure −15. You can't use items on your next turn."},
	"컵의 6": {"ja": "カップの6", "en": "Six of Cups"},
	"점술사 평정 +10, 내 촛불 +1, 이번 장전의 반칙 1회 무효. 사용 횟수가 엔딩에 반영된다.": {"ja": "占い師の平静 +10、自分のろうそく +1、この装填のイカサマを1回防ぐ。使用回数がエンディングに影響する。", "en": "Her composure +10, your candles +1, blocks one cheat this load. How often you use it shapes the ending."},

	# ── 엔딩 ──
	"봉인": {"ja": "封印", "en": "Sealed"},
	"당신의 운명은 카드 한 장이 되어, 점술사의 덱 속으로 조용히 섞여 들어간다.": {"ja": "あなたの運命は一枚のカードとなり、占い師のデッキへ静かに混ざっていく。", "en": "Your fate becomes a single card, quietly shuffled into her deck."},
	"해방": {"ja": "解放", "en": "Released"},
	"예언을 이기고 살롱을 나선다. 점술사는 담담하게 문을 열어 배웅한다.": {"ja": "予言に打ち勝ち、サロンを後にする。占い師は静かに扉を開けて見送る。", "en": "You beat the prophecy and leave the salon. She calmly opens the door for you."},
	"예언이 깨진 점술사가 본심을 털어놓는다. 당신은 떠나지만, 그믐마다 살롱의 문은 다시 열린다.": {"ja": "予言の砕けた占い師が本心を打ち明ける。あなたは去るが、新月のたびにサロンの扉はまた開く。", "en": "Her prophecy shattered, she confesses what she truly wanted. You leave—but every new moon, the salon door opens again."},
	"공명": {"ja": "共鳴", "en": "Resonance"},
	"점술사와 마주 앉아, 서로의 운명을 처음부터 다시 읽기로 한다.": {"ja": "占い師と向かい合い、互いの運命を最初から読み直すことにする。", "en": "You sit facing her, and agree to read each other's fates anew."},
}


const RULES := {
	"ko": [
		["역위치", "[center][font_size=20]그믐밤에만 문이 열리는 점술 살롱.[/font_size]\n\n100년 동안 한 번도 예언이 틀린 적 없는 점술사가\n당신에게 말합니다.\n\n[color=#ffd27a]\"당신은 오늘 밤, 제게 지게 될 거예요.\"[/color]\n\n판돈은 서로의 [b]운명[/b].\n지면 당신의 운명은 카드 한 장이 되어 그녀의 덱에 섞입니다.\n그 예언을 뒤집으세요.[/center]"],
		["카드 펼치기", "장전할 때마다 [color=#ff5f7a]역방향[/color]과 [color=#ffd27a]정방향[/color] 카드가 [b]몇 장[/b] 들었는지 공개됩니다. 순서는 아무도 모릅니다.\n\n당신의 차례에 맨 위 카드를 누구의 운명으로 펼칠지 고르세요.\n\n[b]▼ 나의 운명으로[/b]\n　[color=#ffd27a]정방향[/color] → 무사. [b]한 번 더[/b] 당신 차례\n　[color=#ff5f7a]역방향[/color] → 내 촛불 하나가 꺼짐\n\n[b]▲ 그녀의 운명으로[/b]\n　[color=#ff5f7a]역방향[/color] → 그녀의 촛불 하나가 꺼짐\n　[color=#ffd27a]정방향[/color] → 아무 일 없음, 차례가 넘어감\n\n[color=#aaaaaa]왼쪽의 '이번 장전' 패에 남은 장수가 표시됩니다. 잘 세어 보세요.[/color]"],
		["촛불과 라운드", "테이블 위 [b]촛불이 생명[/b]입니다. 아래 왼쪽이 당신, 그녀 옆이 점술사의 촛불.\n먼저 모든 촛불이 꺼진 쪽이 그 라운드를 집니다.\n\n라운드는 3번. 촛불은 각자 [b]3개 → 4개 → 5개[/b].\n[b]세 라운드를 모두 이겨야[/b] 살롱을 나갈 수 있습니다.\n한 번이라도 지면 봉인 엔딩이지만, 진 라운드부터 다시 도전할 수 있어요.\n\n[b]특별한 카드[/b]\n　XIII 죽음 — 역방향이면 피해 2\n　XIX 태양 — 정방향이면 펼친 쪽 촛불 +1\n　X 운명의 수레바퀴 — 남은 카드가 다시 섞임"],
		["손패 (마이너 아르카나)", "장전할 때마다 오른쪽 아래에 [b]손패 카드[/b]를 받습니다. 펼치기 전에 원하는 만큼 쓸 수 있어요.\n마우스를 올리면 효과가 보이고, 누르면 사용합니다.\n\n　검의 에이스 — 맨 위 카드 방향을 몰래 봄\n　검의 8 — 상대의 다음 차례를 건너뜀\n　컵의 5 — 맨 위 카드를 펼치지 않고 버림\n　펜타클의 에이스 — 내 촛불 +1\n　[color=#ff5f7a]검의 3[/color] — 그녀를 몰아붙임 (평정 크게 하락)\n　[color=#9fd6ff]컵의 6[/color] — 그녀를 달램 (평정 회복, 내 촛불 +1)\n\n[color=#aaaaaa]점술사도 손패를 씁니다.[/color]"],
		["점술사의 평정", "오른쪽 [b]수정구의 금빛 고리[/b]가 점술사의 평정입니다.\n\n평정이 떨어지는 때\n　· 장전마다 하는 [b]예언이 빗나갈 때[/b] (가장 크게)\n　· 그녀의 촛불이 꺼질 때\n　· 당신이 스스로 운명을 펼쳐 버텨낼 때\n\n평정이 무너질수록 그녀가 변합니다.\n　[color=#d8d0ff]균열[/color] — 손끝이 떨리고, 역방향 카드에서 멈칫하기도 함\n　[color=#b77bff]동요[/color] — [b]반칙[/b]을 시작함. 수상하면 [b]☝ 반칙이다![/b]\n　[color=#ff5577]붕괴[/color] — 장수가 가려지고, 그녀의 공격이 거세짐\n\n그녀를 무너뜨리고 이길지, 달래면서 이길지에 따라 [b]엔딩이 달라집니다[/b]."],
	],
	"ja": [
		["逆位置", "[center][font_size=20]新月の夜にだけ扉が開く占いサロン。[/font_size]\n\n百年のあいだ一度も予言を外したことのない占い師が\nあなたに告げます。\n\n[color=#ffd27a]「あなたは今夜、わたしに負けるのよ。」[/color]\n\n賭けるのは互いの[b]運命[/b]。\n負ければ、あなたの運命は一枚のカードとなって彼女のデッキに混ざります。\nその予言を覆してください。[/center]"],
		["カードをめくる", "装填のたびに、[color=#ff5f7a]逆位置[/color]と[color=#ffd27a]正位置[/color]のカードが[b]何枚[/b]入っているか公開されます。順番は誰にもわかりません。\n\nあなたの番に、一番上のカードを誰の運命としてめくるか選んでください。\n\n[b]▼ わたしの運命に[/b]\n　[color=#ffd27a]正位置[/color] → 無事。[b]もう一度[/b]あなたの番\n　[color=#ff5f7a]逆位置[/color] → 自分のろうそくが一本消える\n\n[b]▲ 彼女の運命に[/b]\n　[color=#ff5f7a]逆位置[/color] → 彼女のろうそくが一本消える\n　[color=#ffd27a]正位置[/color] → 何も起きず、番が移る\n\n[color=#aaaaaa]左の「今回の装填」の札に残り枚数が表示されます。よく数えて。[/color]"],
		["ろうそくとラウンド", "テーブルの[b]ろうそくが命[/b]です。左下があなた、彼女のそばが占い師のろうそく。\n先にすべてのろうそくが消えた方がそのラウンドの負けです。\n\nラウンドは3回。ろうそくはそれぞれ[b]3本 → 4本 → 5本[/b]。\n[b]3ラウンドすべてに勝たないと[/b]サロンからは出られません。\n一度でも負ければ封印エンディングですが、負けたラウンドからやり直せます。\n\n[b]特別なカード[/b]\n　XIII 死神 — 逆位置ならダメージ 2\n　XIX 太陽 — 正位置ならめくられた側のろうそく +1\n　X 運命の輪 — 残りのカードが混ぜ直される"],
		["手札(小アルカナ)", "装填のたびに右下に[b]手札[/b]が配られます。めくる前に好きなだけ使えます。\nマウスを乗せると効果が見え、クリックで使用します。\n\n　ソードのエース — 一番上のカードの向きをこっそり見る\n　ソードの8 — 相手の次の番を飛ばす\n　カップの5 — 一番上のカードをめくらずに捨てる\n　ペンタクルのエース — 自分のろうそく +1\n　[color=#ff5f7a]ソードの3[/color] — 彼女を追い詰める(平静が大きく下がる)\n　[color=#9fd6ff]カップの6[/color] — 彼女をなだめる(平静回復、自分のろうそく +1)\n\n[color=#aaaaaa]占い師も手札を使います。[/color]"],
		["占い師の平静", "右の[b]水晶玉の金の輪[/b]が占い師の平静です。\n\n平静が下がるとき\n　· 装填ごとの[b]予言が外れたとき[/b](最も大きい)\n　· 彼女のろうそくが消えたとき\n　· あなたが自らの運命をめくって耐えたとき\n\n平静が崩れるほど、彼女は変わっていきます。\n　[color=#d8d0ff]亀裂[/color] — 指先が震え、逆位置のカードで手が止まることも\n　[color=#b77bff]動揺[/color] — [b]イカサマ[/b]を始める。怪しければ[b]☝ イカサマだ![/b]\n　[color=#ff5577]崩壊[/color] — 枚数が隠れ、彼女の攻撃が激しくなる\n\n彼女を崩して勝つか、なだめながら勝つかで[b]エンディングが変わります[/b]。"],
	],
	"en": [
		["REVERSED", "[center][font_size=20]A fortune-telling salon whose door opens only on new-moon nights.[/font_size]\n\nA fortune teller whose prophecies have not failed once in a hundred years\nsays to you:\n\n[color=#ffd27a]\"Tonight, you are going to lose to me.\"[/color]\n\nThe stake is each other's [b]fate[/b].\nLose, and your fate becomes a single card shuffled into her deck.\nOverturn that prophecy.[/center]"],
		["Revealing cards", "Each load announces [b]how many[/b] [color=#ff5f7a]reversed[/color] and [color=#ffd27a]upright[/color] cards it holds. Nobody knows the order.\n\nOn your turn, choose whose fate the top card is revealed for.\n\n[b]▼ My fate[/b]\n　[color=#ffd27a]Upright[/color] → safe, and you [b]go again[/b]\n　[color=#ff5f7a]Reversed[/color] → one of your candles goes out\n\n[b]▲ Her fate[/b]\n　[color=#ff5f7a]Reversed[/color] → one of her candles goes out\n　[color=#ffd27a]Upright[/color] → nothing happens, turn passes\n\n[color=#aaaaaa]The \"This load\" plaque on the left shows what's left. Keep count.[/color]"],
		["Candles & rounds", "The [b]candles are your lives[/b]. Bottom left are yours; hers stand beside her.\nWhoever loses every candle first loses the round.\n\nThere are 3 rounds, with [b]3 → 4 → 5[/b] candles each.\nYou must [b]win all three rounds[/b] to leave the salon.\nLose once and you get the Sealed ending, but you can retry from that round.\n\n[b]Special cards[/b]\n　XIII Death — reversed deals 2 damage\n　XIX The Sun — upright gives +1 candle to whoever it's revealed for\n　X Wheel of Fortune — reshuffles the remaining cards"],
		["Your hand (Minor Arcana)", "Each load deals you [b]cards to your hand[/b] (bottom right). Use as many as you like before revealing.\nHover to see what a card does; click to use it.\n\n　Ace of Swords — secretly see the top card's direction\n　Eight of Swords — your opponent skips their next turn\n　Five of Cups — discard the top card unrevealed\n　Ace of Pentacles — your candles +1\n　[color=#ff5f7a]Three of Swords[/color] — press her hard (big composure loss)\n　[color=#9fd6ff]Six of Cups[/color] — soothe her (composure up, your candles +1)\n\n[color=#aaaaaa]The fortune teller uses cards too.[/color]"],
		["Her composure", "The [b]gold ring around the crystal ball[/b] on the right is her composure.\n\nComposure drops when\n　· her [b]prophecy for a load misses[/b] (the biggest drop)\n　· one of her candles goes out\n　· you reveal your own fate and survive\n\nAs her composure crumbles, she changes.\n　[color=#d8d0ff]Cracked[/color] — her fingers tremble, sometimes pausing over a reversed card\n　[color=#b77bff]Shaken[/color] — she starts to [b]cheat[/b]. If it looks off, press [b]☝ Cheater![/b]\n　[color=#ff5577]Collapse[/color] — the counts are hidden and her attacks grow fierce\n\nWhether you break her or soothe her on the way to victory [b]changes the ending[/b]."],
	],
}
