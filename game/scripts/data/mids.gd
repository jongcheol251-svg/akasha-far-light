class_name Mids
extends RefCounted
## 중간 보스의 자료. 보통 적을 중간 보스로 키울 때(Foes.find의 mid) 덧붙는다. 값은 모두 # 자체
## hp: 체력. extra: 평소에 더 쓰는 공격. signs: 체력이 2/3과 1/3이 될 때 반드시 한 번씩 쓰는 큰 공격(foes/mid_boss.gd)
## signs의 chain은 차례로 이어지고, with의 번호는 side의 차례다. 한 번 보여 준 뒤에는 여느 공격처럼 다시 쓴다(again초마다)
## 걸리는 시간의 기준은 studio/design/foes-and-bosses.md '중간 보스'

## 오래 버티는 만큼 한 번 한 번은 덜 아프다. 평소의 공격에도 큰 공격에도 곱한다 # 자체, 새내기 봇으로 잼
const BITE := 0.5
const BLUE := Color(0.45, 0.8, 1.0, 0.9)

const ALL := {
	# --- 지역 1 ---
	"sawbug": {"hp": 600.0,
		"extra": [{"type": "shot", "start": 12.0, "min": 3.0, "windup": 0.7, "active": 0.1, "recovery": 0.7, "interval": 4.0, "count": 3, "spread": 44.0, "speed": 9.0, "back": 9.0, "damage": 8.0}],
		"signs": [
			{"name": "톱날 연타", "say": "네 번 잇달아 뛰어듭니다. 마지막에는 충격 고리가 퍼집니다", "again": 11.0, "chain": [
				{"type": "leap", "windup": 0.7, "active": 0.3, "recovery": 0.1, "radius": 1.6, "damage": 9.0},
				{"type": "leap", "windup": 0.5, "active": 0.3, "recovery": 0.1, "radius": 1.6, "damage": 9.0},
				{"type": "leap", "windup": 0.5, "active": 0.3, "recovery": 0.1, "radius": 1.6, "damage": 9.0},
				{"type": "leap", "windup": 0.8, "active": 0.35, "recovery": 1.6, "radius": 2.2, "damage": 12.0, "with": [[0.3, 0]]}],
				"side": [{"type": "ring", "damage": 11.0, "limit": 12.0, "unblockable": true}]},
			{"name": "톱날 폭풍", "say": "몸을 돌리며 쫓아오고 사방으로 톱니를 뿌립니다", "again": 13.0, "chain": [
				{"type": "whirl", "windup": 0.9, "active": 3.4, "recovery": 0.6, "range": 2.1, "speed": 4.8, "again": 0.8, "dizzy": 2.0, "damage": 9.0, "with": [[0.5, 0], [1.5, 0], [2.5, 0]]}],
				"side": [{"type": "shot", "count": 10, "spread": 360.0, "speed": 6.0, "range": 14.0, "damage": 8.0}]}]},
	"turret": {"hp": 600.0,
		"extra": [{"type": "bomb", "start": 14.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 5.0, "count": 4, "scatter": 3.6, "radius": 1.5, "fuse": 1.0, "damage": 10.0}],
		"signs": [
			{"name": "회전 사격", "say": "두 갈래 광선이 돕니다. 같은 방향으로 함께 도세요", "again": 12.0, "chain": [
				{"type": "beam", "windup": 1.1, "active": 4.6, "recovery": 1.4, "length": 18.0, "width": 0.35, "sweep": 46.0, "arms": 2, "again": 0.8, "damage": 11.0}]},
			{"name": "일제 포격", "say": "폭탄이 쏟아지는 동안 충격 고리가 잇달아 퍼집니다", "again": 13.0, "chain": [
				{"type": "ring", "windup": 1.0, "active": 3.2, "count": 3, "recovery": 1.4, "damage": 11.0, "limit": 13.0, "unblockable": true, "with": [[0.4, 0], [1.9, 0]]}],
				"side": [{"type": "bomb", "count": 5, "scatter": 5.0, "radius": 1.5, "fuse": 1.2, "damage": 10.0}]}]},
	# --- 지역 2 ---
	"crab": {"hp": 720.0,
		"extra": [{"type": "fan", "start": 3.4, "windup": 0.7, "active": 0.15, "recovery": 0.8, "interval": 3.0, "range": 3.4, "angle": 150.0, "damage": 12.0}],
		"signs": [
			{"name": "집게 지진", "say": "충격 고리가 잇달아 퍼지고 물기둥이 줄지어 솟습니다", "again": 12.0, "chain": [
				{"type": "ring", "windup": 1.0, "active": 3.0, "count": 3, "recovery": 1.4, "damage": 12.0, "limit": 13.0, "unblockable": true, "with": [[0.6, 0], [2.0, 0]]}],
				"side": [{"type": "march", "count": 8, "gap": 1.6, "step": 0.14, "radius": 0.9, "arms": 3, "spread": 60.0, "damage": 10.0, "plume": BLUE}]},
			{"name": "거품 폭격", "say": "뛰어내린 자리마다 물거품이 터집니다", "again": 13.0, "chain": [
				{"type": "leap", "windup": 0.8, "active": 0.4, "recovery": 0.1, "radius": 2.2, "damage": 13.0, "with": [[0.4, 0]]},
				{"type": "leap", "windup": 0.6, "active": 0.4, "recovery": 0.1, "radius": 2.2, "damage": 13.0, "with": [[0.4, 0]]},
				{"type": "leap", "windup": 0.8, "active": 0.4, "recovery": 1.7, "radius": 2.6, "damage": 14.0, "with": [[0.4, 0]]}],
				"side": [{"type": "bomb", "count": 5, "scatter": 4.4, "radius": 1.5, "fuse": 1.1, "damage": 10.0}]}]},
	"seeker": {"hp": 720.0,
		"extra": [{"type": "march", "start": 14.0, "min": 3.0, "windup": 0.9, "active": 0.1, "recovery": 0.9, "interval": 5.0, "count": 8, "gap": 1.7, "step": 0.13, "radius": 1.0, "damage": 10.0, "plume": BLUE}],
		"signs": [
			{"name": "물뱀 떼", "say": "물뱀이 바닥을 기며 쫓아옵니다. 옆으로 돌면 지나칩니다", "again": 13.0, "chain": [
				{"type": "snake", "windup": 0.9, "active": 0.2, "recovery": 0.2, "count": 3, "speed": 5.4, "life": 4.6, "bend": 88.0, "damage": 11.0},
				{"type": "shot", "windup": 0.7, "active": 1.6, "recovery": 1.4, "count": 3, "spread": 40.0, "volley": 4, "speed": 7.5, "damage": 9.0}]},
			{"name": "작은 해일", "say": "", "again": 14.0, "chain": [
				{"type": "tide", "windup": 1.2, "active": 0.2, "recovery": 1.4, "count": 2, "speed": 6.4, "damage": 13.0, "unblockable": true}]}]},
	# --- 지역 3 ---
	"griffin": {"hp": 1350.0,
		"signs": [
			{"name": "하늘 사냥", "say": "세 번 잇달아 내리꽂힙니다", "again": 12.0, "chain": [
				{"type": "charge", "windup": 0.8, "active": 0.55, "recovery": 0.1, "speed": 17.0, "width": 1.1, "damage": 15.0},
				{"type": "charge", "windup": 0.5, "active": 0.55, "recovery": 0.1, "speed": 17.0, "width": 1.1, "damage": 15.0},
				{"type": "vanish", "windup": 0.5, "active": 0.9, "recovery": 1.7, "radius": 2.5, "damage": 17.0, "with": [[0.9, 0]]}],
				"side": [{"type": "ring", "damage": 14.0, "limit": 12.0, "unblockable": true}]},
			{"name": "회오리 날개", "say": "깃털이 소용돌이치며 퍼집니다. 줄 사이로 비켜서세요", "again": 13.0, "chain": [
				{"type": "shot", "windup": 1.0, "active": 3.4, "recovery": 1.6, "count": 7, "spread": 360.0, "volley": 9, "twist": 17.0, "speed": 6.0, "range": 16.0, "damage": 12.0}]}]},
	"cockatrice": {"hp": 1280.0,
		"extra": [{"type": "fan", "start": 3.2, "windup": 0.7, "active": 0.15, "recovery": 0.8, "interval": 3.0, "range": 3.4, "angle": 130.0, "damage": 14.0}],
		"signs": [
			{"name": "독깃 소나기", "say": "독이 고인 자리는 오래 남습니다", "again": 12.0, "chain": [
				{"type": "bomb", "windup": 0.9, "active": 2.2, "recovery": 1.3, "count": 5, "scatter": 4.2, "radius": 1.5, "fuse": 1.1, "damage": 13.0, "pool": {"radius": 1.5, "time": 5.0, "interval": 0.5, "damage": 4.0}, "with": [[1.1, 0]]}],
				"side": [{"type": "bomb", "count": 5, "scatter": 5.5, "radius": 1.5, "fuse": 1.1, "damage": 13.0}]},
			{"name": "돌이 되는 울음", "say": "울음의 고리가 겹겹이 퍼지고 그 틈으로 뛰어듭니다", "again": 13.0, "chain": [
				{"type": "ring", "windup": 1.0, "active": 2.6, "count": 3, "recovery": 0.1, "damage": 14.0, "limit": 13.0, "unblockable": true},
				{"type": "leap", "windup": 0.7, "active": 0.4, "recovery": 0.1, "radius": 2.0, "damage": 15.0},
				{"type": "leap", "windup": 0.6, "active": 0.4, "recovery": 1.7, "radius": 2.4, "damage": 16.0}]}]},
	# --- 지역 4 ---
	"katana": {"hp": 1450.0,
		"extra": [{"type": "shot", "start": 12.0, "min": 3.5, "windup": 0.7, "active": 0.5, "recovery": 0.7, "interval": 5.0, "count": 1, "volley": 3, "speed": 12.0, "damage": 13.0}],
		"signs": [
			{"name": "일섬 연무", "say": "네 번 잇달아 베고 지나갑니다", "again": 12.0, "chain": [
				{"type": "charge", "windup": 0.8, "active": 0.4, "recovery": 0.08, "speed": 22.0, "width": 0.9, "damage": 15.0},
				{"type": "charge", "windup": 0.5, "active": 0.4, "recovery": 0.08, "speed": 22.0, "width": 0.9, "damage": 15.0},
				{"type": "charge", "windup": 0.5, "active": 0.4, "recovery": 0.08, "speed": 22.0, "width": 0.9, "damage": 15.0},
				{"type": "charge", "windup": 0.7, "active": 0.45, "recovery": 1.8, "speed": 24.0, "width": 1.1, "damage": 17.0}]},
			{"name": "천 갈래 베기", "say": "방을 가로지르는 칼자국이 차례로 터집니다", "again": 13.0, "chain": [
				{"type": "lanes", "strike": "cut", "windup": 1.1, "active": 0.2, "recovery": 0.1, "width": 0.8, "step": 3.8, "count": 4, "beat": 1.1, "turn": 45.0, "damage": 15.0},
				{"type": "fan", "windup": 0.8, "active": 0.15, "recovery": 1.7, "range": 3.8, "angle": 360.0, "damage": 17.0}]}]},
	"guard": {"hp": 1520.0,
		"extra": [{"type": "shot", "start": 13.0, "min": 3.5, "windup": 0.8, "active": 0.8, "recovery": 0.7, "interval": 4.0, "count": 2, "spread": 14.0, "volley": 4, "speed": 11.0, "damage": 11.0}],
		"signs": [
			{"name": "방패 연속 돌격", "say": "벽에 부딪히면 잠시 멈춰 섭니다", "again": 12.0, "chain": [
				{"type": "charge", "windup": 0.9, "active": 0.7, "recovery": 0.1, "speed": 15.0, "width": 1.3, "damage": 17.0},
				{"type": "charge", "windup": 0.6, "active": 0.7, "recovery": 0.1, "speed": 15.0, "width": 1.3, "damage": 17.0},
				{"type": "charge", "windup": 0.8, "active": 1.2, "recovery": 1.2, "speed": 16.0, "width": 1.3, "wall_stun": 2.0, "damage": 19.0}]},
			{"name": "봉쇄 명령", "say": "충격 고리 사이로 총알이 쏟아집니다", "again": 13.0, "chain": [
				{"type": "ring", "windup": 1.0, "active": 3.4, "count": 3, "recovery": 1.5, "damage": 15.0, "limit": 14.0, "unblockable": true, "with": [[0.5, 0], [1.6, 0], [2.7, 0]]}],
				"side": [{"type": "shot", "count": 5, "spread": 70.0, "speed": 9.0, "range": 16.0, "damage": 12.0}]}]},
	# --- 지역 5 ---
	"priest": {"hp": 1850.0,
		"signs": [
			{"name": "종말의 기도", "say": "", "again": 15.0, "chain": [
				{"type": "safe", "windup": 1.7, "active": 0.2, "recovery": 1.4, "count": 2, "radius": 1.9, "damage": 20.0, "unblockable": true}]},
			{"name": "순교의 고리", "say": "불덩이의 고리가 조여듭니다. 빈틈으로 빠져나가세요", "again": 16.0, "chain": [
				{"type": "meteors", "windup": 0.9, "recovery": 1.6, "count": 2, "beat": 2.0, "speed": 6.0, "damage": 16.0, "unblockable": true}]}]},
	"angel": {"hp": 1950.0,
		"signs": [
			{"name": "천벌의 빛", "say": "세 갈래 빛이 돌다가 반대로 돕니다", "again": 13.0, "chain": [
				{"type": "beam", "windup": 1.1, "recovery": 1.6, "length": 20.0, "width": 0.4, "arms": 3, "turns": [[42.0, 2.4], [0.0, 0.7], [-42.0, 2.4]], "active": 5.5, "again": 0.8, "damage": 15.0}]},
			{"name": "빛의 감옥", "say": "조여드는 창살의 빈틈으로 빠져나가세요", "again": 14.0, "chain": [
				{"type": "cage", "windup": 1.0, "active": 3.0, "recovery": 0.1, "radius": 5.2, "inner": 1.5, "gap": 72.0, "spin": 24.0, "damage": 18.0, "unblockable": true},
				{"type": "shot", "windup": 0.8, "active": 1.8, "recovery": 1.6, "count": 8, "spread": 360.0, "volley": 4, "twist": 22.0, "speed": 6.0, "range": 16.0, "damage": 14.0}]}]},
}


## data에 중간 보스의 공격을 덧붙인다. heads: 큰 공격이 시작되는 번호
static func arm(kind: String, data: Dictionary) -> void:
	if not ALL.has(kind):
		data["hp"] *= 6.0
		return
	var more: Dictionary = ALL[kind]
	data["hp"] = more["hp"]
	var list: Array = data["attacks"]
	list.append_array(more.get("extra", []).duplicate(true))
	var heads: Array[int] = []
	for sign_: Dictionary in more["signs"]:
		var head := list.size()
		var chain: Array = sign_["chain"].duplicate(true)
		heads.append(head)
		for i in chain.size():
			var spec: Dictionary = chain[i]
			spec["start"] = 60.0
			spec["interval"] = sign_["again"] if i == 0 else 0.5
			if i > 0:
				spec["chained"] = true
			if i + 1 < chain.size():
				spec["then"] = head + i + 1
			for item: Array in spec.get("with", []):
				item[1] = head + chain.size() + int(item[1])
			list.append(spec)
		for spec: Dictionary in sign_.get("side", []).duplicate(true):
			spec["chained"] = true
			list.append(spec)
	for spec: Dictionary in list:
		if spec.has("damage"):
			spec["damage"] = float(spec["damage"]) * BITE
	data["heads"] = heads
	data["signs"] = more["signs"].map(func(item: Dictionary) -> Array: return [item["name"], item["say"]])
	data["script"] = "res://scripts/foes/mid_boss.gd"
