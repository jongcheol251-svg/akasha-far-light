class_name Album
extends RefCounted
## 탐사 기록: 쓰러뜨린 적과 찾은 유물. 저장의 album에 {foes: {적: 수}, relics: {유물: 고른 수}}로 남는다.
## 글은 실제 동작(foes.gd, bosses.gd)에서 플레이어가 알면 도움이 되는 것 한 가지만 적는다

const FOES := {
	"robot": "가까이 붙어 팔을 휘두릅니다. 정면에서 막고 받아치기 좋은 상대입니다.",
	"drone": "멀리서 탄환을 쏩니다. 먼저 쓰러뜨리면 싸움이 한결 편해집니다.",
	"pod": "하늘에서 떨어져 정비 로봇을 불러냅니다. 바닥의 그림자에서 벗어났다가, 로봇이 늘기 전에 부수세요.",
	"sawbug": "작고 약하지만 멀리서 뛰어듭니다. 뛰어든 직후가 빈틈입니다.",
	"turret": "제자리에서 광선을 쏩니다. 기둥 뒤에 서면 닿지 않습니다.",
	"crab": "껍데기가 앞을 가립니다. 돌진을 피한 다음 옆이나 뒤를 노리세요.",
	"corpse": "느리게 다가와 오염된 덩어리를 던집니다. 터진 자리에는 잠시 서 있지 마세요.",
	"spirit": "순간 이동을 한 뒤 따라오는 탄환을 쏩니다. 나타난 자리로 바로 달려드세요.",
	"seeker": "주변의 적에게 보호막을 둘러 줍니다. 여럿이 있으면 가장 먼저 노리세요.",
	"katana": "빠르게 두 번 이어서 벱니다. 첫 번째를 피했다고 마음을 놓지 마세요.",
	"guard": "정면이 아주 단단하고 천천히 돌아섭니다. 뒤로 돌아가거나, 크게 휘두른 직후를 노리세요.",
	"sniper": "멀리서 한 발을 오래 겨눕니다. 조준선이 멈추면 바로 움직이세요.",
	"vampire": "위험해지면 박쥐로 흩어졌다가 되돌아옵니다. 박쥐를 놓치지 마세요.",
	"vamp_bat": "흡혈 용병이 흩어진 모습입니다. 다시 모이기 전에 쓰러뜨리세요.",
	"priest": "취기를 일으키는 탄환을 세 갈래로 쏩니다. 취기가 쌓이기 전에 거리를 좁히세요.",
	"angel": "광선으로 넓게 훑습니다. 광선이 움직이는 반대쪽으로 도세요.",
	"mote": "달라붙어 터집니다. 밀쳐 내면 다른 적 곁에서 터지게 할 수 있습니다.",
}
const BOSSES := {
	"raider_red": "돌진과 내려찍기를 섞어 씁니다. 보라색으로 뛰어오르면 떨어질 자리를 벗어나세요.",
	"raider_blue": "탄환을 넓게 뿌리고 보라색 광선으로 훑습니다. 광선은 기둥으로 막을 수 있습니다.",
	"raider_green": "폭탄을 여럿 던져 설 자리를 줄입니다. 구석으로 몰리지 않게 움직이세요.",
	"serpent_mystic": "물뱀의 머리를 불러냅니다. 머리가 있는 동안에는 다치지 않으니 머리부터 쓰러뜨리세요.",
	"serpent_head": "신비술사를 지키는 머리입니다. 자리를 옮기지 못하니 하나씩 상대하세요.",
	"pack_spear": "방패로 앞을 가리고 창을 던집니다. 공격을 마친 직후에는 정면도 열립니다.",
	"pack_axe": "막을 수 없는 돌진을 합니다. 벽에 부딪히게 하면 잠시 멈춥니다.",
	"light_source": "한 번 쓰러져도 다시 일어납니다. 회복할 것을 조금 남겨 두세요.",
}


static func met(save: Save, kind: String) -> int:
	return int(save.data["album"]["foes"].get(kind, 0))


static func defeat(save: Save, kind: String) -> void:
	save.data["album"]["foes"][kind] = met(save, kind) + 1


static func take(save: Save, relic: String) -> void:
	save.data["album"]["relics"][relic] = int(save.data["album"]["relics"].get(relic, 0)) + 1
