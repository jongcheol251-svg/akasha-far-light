class_name Affixes
extends RefCounted
## 정예의 특성. 정예마다 하나씩 붙고, 지역이 바뀌면 다른 특성이 나온다. regions: 나오는 지역(1~5)
## 하는 일은 scripts/affix.gd

const ALL := {
	"blast": {"name": "폭주", "say": "쓰러지면 잠시 뒤 터집니다", "regions": [1, 4], "color": Color(1.0, 0.45, 0.25)},
	"swift": {"name": "쾌속", "say": "빠르게 움직이고 공격합니다", "regions": [1, 2, 3, 4, 5], "color": Color(0.6, 1.0, 0.75)},
	"mend": {"name": "재생", "say": "맞지 않는 동안 체력이 차오릅니다", "regions": [2, 3], "color": Color(0.5, 1.0, 0.55)},
	"spray": {"name": "물보라", "say": "공격할 때마다 물줄기가 주변으로 솟습니다", "regions": [2], "color": Color(0.45, 0.85, 1.0)},
	"spore": {"name": "포자", "say": "맞을 때 이따금 주변에 가시 포자를 뿌립니다", "regions": [3], "color": Color(0.72, 0.95, 0.35)},
	"ember": {"name": "불씨", "say": "지나간 자리가 잠시 불탑니다", "regions": [4], "color": Color(1.0, 0.65, 0.2)},
	"split": {"name": "분열", "say": "쓰러지면 빛무리 둘로 나뉩니다", "regions": [5], "color": Color(1.0, 0.95, 0.5)},
	"lure": {"name": "인력", "say": "가까이 있으면 천천히 끌려갑니다", "regions": [5], "color": Color(0.75, 0.55, 1.0)},
	"flicker": {"name": "점멸", "say": "맞으면 다른 자리로 옮겨 갑니다", "regions": [5], "color": Color(0.85, 0.9, 1.0)},
}


static func roll(region: int, rng: RandomNumberGenerator) -> String:
	var pool: Array[String] = []
	for id: String in ALL:
		if region + 1 in ALL[id]["regions"]:
			pool.append(id)
	return pool[rng.randi_range(0, pool.size() - 1)]
