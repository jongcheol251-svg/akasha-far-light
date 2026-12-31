class_name RunRules
extends RefCounted
## 한 판의 확률과 수량. run-spec 3절. [자체] 표시는 자료에 없어 우리가 정한 값

## 싸움이 끝난 뒤의 걸음 배율, 넓은 방에서 적이 나오는 가장 먼 거리(걸어서)
const STROLL := 1.4
const SPAWN_REACH := 11.0

## 재미 기준(훈련실)에 맞춘 한 판의 배율. studio/tools/run-check.ps1로 다시 잰다
## 규칙 시험은 이 값을 비우고 돌린다
static var scale := {"enemy_hp": 1.9, "boss_hp": 1.4, "enemy_damage": 1.24}

# 보상 가방 [자체]
## 가진 유물 하나마다 그 사람의 유물이 문에 나올 몫이 이만큼 늘어난다. DRAWN_MOST개까지
const DRAWN := 0.1
const DRAWN_MOST := 8
## 고정한 조력자의 몫에 더한다. 한 사람을 정하고 떠나야 초월에 닿을 만하다
const DRAWN_PIN := 3.0
const GOLD_BAG := {"relic": 6, "swift": 1, "resonance": 2, "life": 1, "credits": 2, "upgrade": 1}
## 탐사 한 번의 최저 원두: 첫 지역의 BEAN_ROOMS번째 구역을 지나면 BEANS_LEAST, 보스를 쓰러뜨릴 때마다 하나 더. 모자란 만큼만 끝에 채워 준다
const BEAN_ROOMS := 4
const BEANS_LEAST := 2
const BLUE_BAG := {"shard": 5, "part": 3, "card": 2, "beans": 2}
## 보상 수량: [일반, 해골, 강화(봉쇄 구역·외우주 중간 보스)]
const AMOUNTS := {"credits": [100, 200, 200], "resonance": [1, 1, 2], "life": [1, 1, 2],
	"shard": [10, 25, 25], "part": [5, 10, 10], "card": [1, 2, 2], "beans": [1, 1, 1]}
const UPGRADE_MAX := [2, 2, 2, 2, 3]
## 파란 보상 문을 고를 때마다 다음 파란 비율에 곱한다 [자체]
const BLUE_STREAK := 0.7
const SKULL_CHANCE := 0.15  # [자체] 지역 안 5번째 구역부터

# 특별 구역 [자체]
const VENDING := 0.20
const LINK := 0.10
## 먼 빛으로 가는 균열이 다시 나오기까지 지나야 하는 구역 수
const LINK_GAP := 9
const CHEST := 0.12
const PURGE := 0.12
const SEALED := 0.15
const SEALED_HEAT := [5, 10, 12, 15]
const TRIAL := 0.10
const FOUNTAIN := 0.5
## 지도: 길 하나를 아무렇게나 갈 때 만나는 평균 수(보스 앞 상점은 따로 하나) [자체]
const MAP_SHOPS := 1.0
const MAP_MIDS := 1.4
## 옆 층과 갈라지지 않고 곧게 이어질 확률. 낮을수록 갈림길이 많다 [자체]
const MAP_STRAIGHT := 0.05
const SEALED_SCALE := 1.35
const SKULL_SCALE := 1.35

const FOUNTAIN_HEAL := 0.3
## 쓰러진 동료를 일으키는 데 걸리는 시간(초), 닿는 거리, 일어났을 때의 체력 비율
## 전투를 이긴 방식에 따른 보상 # 자체
const PERFECT_CREDITS := 8
const PERFECT_CALL := 1.0
const CLOSE_CALL := 0.25
const CLOSE_HEAL := 0.12
const CLOSE_CREDITS := 8
const RAISE_TIME := 3.0
const RAISE_REACH := 2.0
const RAISE_HEAL := 0.3
## 일으키는 사람이 건네는 제 체력의 비율. RAISE_HEAL은 전투를 이겨 저절로 일어날 때의 체력 # 사용자의 안
const RAISE_SHARE := 0.5
const REVIVE_HEAL := 0.5
const SELL := [30, 60, 120]
const SHOP_COUNT := 3
const LINK_COST := 10

# 전투 편성 [자체]
const BUDGET := 4.0
const BUDGET_STEP := 0.55
const WAVE_BREAK := 1.0
## 한 조에 함께 나오는 값의 합
const GROUP_COST := 4.0
const ELITE_COST := 2.0
const START_DELAY := 0.0  # 등장 표시 1초가 '1초 뒤'를 맡는다
const CHEST_TIME := 25.0
## 상자에 든 것. weight는 나올 비중, 나눌 수 없는 것(amount 1)은 늦어도 그대로다. 남은 시간이 CHEST_QUICK을 넘으면 덤을 함께 준다
const CHEST_REWARDS := [{"weight": 3, "type": "credits", "amount": 120}, {"weight": 2, "type": "shard", "amount": 100}, {"weight": 2, "type": "part", "amount": 60}, {"weight": 1, "type": "heal", "amount": 100},
	{"weight": 2, "type": "resonance", "amount": 1}, {"weight": 1, "type": "life", "amount": 1}, {"weight": 1, "type": "relic", "line": ""}, {"weight": 1, "type": "call", "amount": 4}]
const CHEST_QUICK := 0.5
## 적이 많은 전투에서는 기준 시간(waves.par)의 이만큼까지 늘어난다 # 자체
const CHEST_PAR := 1.6
const CHEST_EXTRA := {"type": "credits", "amount": 40}
const TRIAL_GAP := 3.0
const TRIAL_DAMAGE := 10.0
## [자체] 겨루는 동료의 공격에 한 번도 맞지 않은 사람이 받는 덤
const TRIAL_CLEAN := 30

# 지원 요청 [자체]
## 지원을 부르는 순간 다치지 않는 시간
const CALL_SAFE := 0.6
const CALL_MAX := 4.0
const CALL_DEALT := 600.0
const CALL_TAKEN := 100.0

const TUNNELS := 5
## 외우주의 통로 하나에 늘어선 방의 수. 마지막 방에 중간 보스나 좋은 보상이 있다
const TUNNEL_ROOMS := 3

# 적이 주는 크레딧 [자체]: 편성 값 1마다, 정예의 배율, 중간 보스, 지역 보스. 부른 적은 주지 않는다
const KILL_CREDITS := 1.0
const KILL_ELITE := 2.0
const KILL_MID := 10
const KILL_BOSS := 25
