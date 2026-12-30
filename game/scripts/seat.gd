class_name Seat
extends RefCounted
## 전투에서 한 사람의 자리: 모험가, 방패, 유물, 입력과 한 판에서 그 사람의 것(Kit).
## Game.seat가 '지금 차례인 사람'이다. game.hero, game.mods, game.input, game.shield는 늘 그 사람의 것을 돌려준다.
## 모험가가 움직일 때는 그 사람, 적이 움직일 때는 그 적이 노리는 사람, 화면을 그릴 때는 나(Game.me)의 차례다.

var index: int = 0
## 일행에게 보이는 이름. 혼자면 비어 있다
var name: String = ""
var hero: Hero = null
var shield: Shield = null
var mods := Mods.new()
var input := PlayerInput.new()
## 한 판에서 이 사람의 것. 훈련실과 항구에서는 없다
var kit: Kit = null
## 이 사람의 선택 화면. 없으면 진행자의 것을 쓴다
var ui: Object = null
var focus_prop: Prop = null
## 이 사람의 화면 가운데. 나의 화면은 카메라가 정한다
var focus: Vector3 = Vector3.ZERO
## 쓰러진 뒤 동료가 일으킨 시간(초)
var raised: float = 0.0
## 연결이 끊겨 떠난 사람. 다음 구역으로 갈 때 자리를 치운다
var away: bool = false
## 박자를 맞추는 시간의 배율(설정 '박자 넉넉하게')
var ease: float = 1.0
## 인터넷이 느린 만큼 맞는 순간을 미뤄 주는 시간(초)과 미뤄 둔 타격(Combat.tick_late)
var slack: float = 0.0
var late: Array[Dictionary] = []
## 잃은 체력이 누구 때문인지 적은 장부. 화면에만 쓴다
var harm := Harm.new()


func is_down() -> bool:
	return hero != null and hero.dead and not away
