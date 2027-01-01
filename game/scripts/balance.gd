class_name Balance
extends RefCounted
## 모든 수치(임시). 단위는 m, s, m/s. 기획서: studio/design/combat-test.md

const EPS := 0.0001

# 방, 카메라, 흐름
const ROOM_HALF := Vector2(12.0, 9.0)
const CAMERA_PITCH := 55.0
const CAMERA_FOV := 40.0
const CAMERA_DISTANCE := 20.0
const CAMERA_LAG := 0.1
const DEVICE_POS := Vector3(0, 0, 0)
const DEVICE_RANGE := 2.5
const LISHA_START := Vector3(0, 0, 3)
const START_DELAY := 2.0
const WAVE_BREAK := 3.0
const RESULT_DELAY := 1.0
const WAVE_BANNER := 1.5

# 리샤
const LISHA_RADIUS := 0.4
const HP_MAX := 100.0
const MOVE_SPEED := 6.0
const ATTACK_MOVE_SPEED := 3.0
const BLOCK_MOVE_SPEED := 2.5
const OVER_MAX := 50.0
const OVER_DECAY_DELAY := 3.0
const OVER_DECAY := 5.0
const HURT_STAGGER := 0.2
const HURT_INVULN := 0.6
const BUFFER := 0.2
const AIM_DEADZONE := 0.3
## 모험가의 탄이 나는 높이. 마우스도 이 높이에서 겨눈다
const AIM_HEIGHT := 0.9

# 좌클릭 3연격. kind는 FEEDBACK의 키
const ATTACKS: Array[Dictionary] = [
	{"windup": 0.07, "active": 0.08, "recovery": 0.09, "damage": 11.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
	{"windup": 0.07, "active": 0.08, "recovery": 0.09, "damage": 12.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
	{"windup": 0.13, "active": 0.10, "recovery": 0.20, "damage": 24.0, "range": 2.8, "angle": 150.0, "step": 0.6, "kind": "heavy"},
]
const COMBO_WINDOW := 0.6

# 우클릭 막기
## 방패를 드는 데와 내리는 데 걸리는 시간
const GUARD_WINDUP := 0.1
const GUARD_RECOVERY := 0.18
## 방패 게이지: 들고 있으면 줄고, 막으면 더 줄고, 내려 두면 찬다. 바닥나면 GUARD_BACK까지 찰 때까지 들 수 없다
const GUARD_FULL := 100.0
const GUARD_RAISE := 10.0
const GUARD_DRAIN := 20.0
const GUARD_HIT := 1.2
const GUARD_HIT_MOST := 40.0
const GUARD_REST := 0.6
const GUARD_REGEN := 42.0
const GUARD_BACK := 45.0
const GUARD_ANGLE := 150.0
const GUARD_CONVERT := 0.6
const TAUNT_RADIUS := 6.0
const TAUNT_TIME := 3.0
const TAUNT_COOLDOWN := 6.0

# Q 던지기와 방패 돌진
const THROW_WINDUP := 0.10
const THROW_RECOVERY := 0.10
const THROW_COOLDOWN := 5.0
## 던진 직후의 Q 연타를 돌진으로 보지 않는 시간
const LEAP_LOCK := 0.2
const LEAP_SPEED := 30.0
const LEAP_RECOVERY := 0.06
const LEAP_DAMAGE := 18.0
const LEAP_WIDTH := 0.8

# E 무지개 결속
const E_WINDUP := 0.25
const E_DURATION := 5.0
const E_COOLDOWN := 25.0
const E_OVER_GAIN := 20.0
const E_RADIUS := 6.0
const E_BASE_DAMAGE := 30.0
const E_OVER_SCALE := 2.0
const E_MAX_DAMAGE := 130.0
const E_STUN := 2.0

# SPACE 대쉬 (모든 캐릭터 공유)
const DASH_TIME := 0.18
const DASH_RECOVERY := 0.04
const DASH_DISTANCE := 4.0
const DASH_INVULN := 0.24
const DASH_COOLDOWN := 0.9

# 방패
const SHIELD_RADIUS := 0.6
const SHIELD_OUT_SPEED := 22.0
const SHIELD_RANGE := 9.0
const SHIELD_HOVER := 1.2
const SHIELD_RETURN_SPEED := 16.0
const SHIELD_RECALL_SPEED := 34.0
const SHIELD_CATCH := 0.6
const SHIELD_TIMEOUT := 4.0
const SHIELD_OUT_DAMAGE := 20.0
const SHIELD_RETURN_DAMAGE := 14.0
const SHIELD_RECALL_DAMAGE := 16.0

# 적. interval은 마무리가 끝난 뒤 다음 공격까지의 대기로 해석
const ROBOT := {"hp": 45.0, "speed": 3.5, "radius": 0.5, "windup": 0.95, "active": 0.15,
	"recovery": 0.80, "damage": 12.0, "range": 2.0, "start": 1.8, "angle": 90.0,
	"interval": 1.5, "wait_distance": 3.0}
const DRONE := {"hp": 30.0, "speed": 3.0, "radius": 0.4, "windup": 1.20, "recovery": 0.50,
	"damage": 8.0, "range": 14.0, "interval": 2.5, "keep": 7.0, "taunt_keep": 4.0,
	"shot_speed": 10.0, "shot_radius": 0.25}
const POD := {"hp": 150.0, "radius": 1.0, "windup": 1.50, "active": 0.10, "recovery": 1.50,
	"damage": 20.0, "blast": 2.5, "call_warn": 1.0, "call_first": 3.0, "call_interval": 7.0,
	"call_offset": 2.0, "call_alive_max": 3, "call_total_max": 4,
	"ring_warn": 0.8, "ring_first": 4.0, "ring_interval": 6.0, "ring_speed": 12.0, "ring_start": 1.0,
	"ring_end": 20.0, "ring_width": 0.6, "ring_damage": 12.0,
	"solo_time": 8.0, "gap": 3.0, "wall_gap": 2.0}
const STAGGER := 0.3
const MELEE_SLOTS := 2
const RANGED_SLOTS := 2
const ATTACK_GAP := 0.4
## 겨누던 방향과 자리가 굳은 뒤 때리기까지
const AIM_LOCK := 0.5
const SPAWN_WARN := 1.0
const SPAWN_MIN_DISTANCE := 6.0
const SPAWN_POINTS: Array[Vector3] = [
	Vector3(-9, 0, -6), Vector3(0, 0, -7), Vector3(9, 0, -6), Vector3(10, 0, 0),
	Vector3(9, 0, 6), Vector3(0, 0, 7), Vector3(-9, 0, 6), Vector3(-10, 0, 0)]

## 물결 → 조 → {적 종류: 수}
const WAVES := [
	[{"robot": 3}, {"robot": 4}, {"robot": 4}],
	[{"drone": 2}, {"robot": 3, "drone": 2}, {"robot": 3, "drone": 3}],
	[{"pod": 1}, {"robot": 3, "drone": 2}, {"pod": 1, "robot": 3, "drone": 2}],
]
const NEXT_GROUP_REMAINING := 1

# 맞는 느낌
const KNOCK_TIME := 0.12
const KILL_HITSTOP := 0.03
const FLASH_ENEMY := 0.08
const FLASH_LISHA := 0.12
const BLINK := 0.1
## hitstop, shake(세기), shake_time, push, sound
const FEEDBACK := {
	"slash": {"hitstop": 0.05, "shake": 0.05, "shake_time": 0.08, "push": 0.3, "sound": "slash"},
	"heavy": {"hitstop": 0.08, "shake": 0.12, "shake_time": 0.12, "push": 0.8, "sound": "heavy"},
	"block": {"hitstop": 0.05, "shake": 0.08, "shake_time": 0.10, "push": 0.6, "sound": "block"},
	"hurt": {"hitstop": 0.08, "shake": 0.20, "shake_time": 0.20, "push": 0.5, "sound": "hurt"},
	"shock": {"hitstop": 0.12, "shake": 0.35, "shake_time": 0.35, "push": 2.0, "sound": "shock"},
	# 활과 총. 적을 경직시키지 않는다
	"shot": {"hitstop": 0.0, "shake": 0.02, "shake_time": 0.05, "push": 0.05, "sound": "shot_hit"},
	# 유물과 상태 이상의 추가 피해. 경직과 밀림이 없다
	"effect": {"hitstop": 0.0, "shake": 0.0, "shake_time": 0.0, "push": 0.0, "sound": "effect"},
}
## 파형, 시작 Hz, 끝 Hz, 길이
const SOUNDS := {
	"slash": ["square", 220.0, 220.0, 0.06], "heavy": ["square", 160.0, 160.0, 0.10],
	"kill": ["noise", 0.0, 0.0, 0.15], "block": ["triangle", 880.0, 880.0, 0.08],
	"hurt": ["saw", 110.0, 110.0, 0.15], "shock": ["noise_sine", 60.0, 60.0, 0.50], "stamp": ["noise_sine", 70.0, 50.0, 0.40],
	"throw": ["sine", 500.0, 300.0, 0.12], "catch": ["sine", 300.0, 600.0, 0.12],
	"fail": ["square", 90.0, 90.0, 0.08],
	"warn": ["triangle", 330.0, 247.0, 0.22], "cue": ["triangle", 1320.0, 1320.0, 0.07],
	"ring": ["sine", 180.0, 420.0, 0.8], "effect": ["triangle", 700.0, 900.0, 0.05],
	"perfect": ["sine", 1568.0, 2093.0, 0.18], "shot_hit": ["square", 300.0, 240.0, 0.03], "gun": ["noise", 0.0, 0.0, 0.04], "bow": ["triangle", 520.0, 260.0, 0.07],
	"zap": ["saw", 900.0, 300.0, 0.12], "swish": ["sine", 700.0, 300.0, 0.1], "brew": ["noise", 0.0, 0.0, 0.3], "bell": ["sine", 988.0, 988.0, 0.25],
	# 휘두르는 바람 소리
	"swing_blade": ["noise", 0.0, 0.0, 0.1], "swing_blade2": ["noise", 0.0, 0.0, 0.1], "swing_big": ["noise", 0.0, 0.0, 0.2], "swing_axe": ["noise", 0.0, 0.0, 0.12], "swing_twin": ["noise", 0.0, 0.0, 0.1],
	"swing_fist": ["noise", 0.0, 0.0, 0.07], "swing_fist_big": ["noise", 0.0, 0.0, 0.12], "swing_chain": ["noise", 0.0, 0.0, 0.12], "swing_chain_big": ["noise", 0.0, 0.0, 0.2],
	"reward": ["sine", 440.0, 880.0, 0.25], "break": ["noise", 0.0, 0.0, 0.2],
	# 박자를 맞춘 소리와 알맞은 때를 알리는 소리. 파일이 없을 때만 쓴다
	"perfect_lisha": ["sine", 1568.0, 2093.0, 0.18], "perfect_boden": ["sine", 1568.0, 2093.0, 0.18], "perfect_sirius": ["sine", 1568.0, 2093.0, 0.18], "perfect_bryn": ["sine", 1568.0, 2093.0, 0.18], "perfect_baekha": ["sine", 1568.0, 2093.0, 0.18], "perfect_rubelia": ["sine", 1568.0, 2093.0, 0.18], "perfect_louis": ["sine", 1568.0, 2093.0, 0.18], "perfect_robin": ["sine", 1568.0, 2093.0, 0.18], "perfect_florain": ["sine", 1568.0, 2093.0, 0.18], "perfect_cheshire": ["sine", 1568.0, 2093.0, 0.18], "perfect_iskazena": ["sine", 1568.0, 2093.0, 0.18],
	"charm": ["sine", 698.0, 880.0, 0.3], "spirit": ["sine", 1047.0, 1568.0, 0.2], "sizzle": ["noise", 0.0, 0.0, 0.2], "resonate": ["sine", 587.0, 1175.0, 0.5], "awaken": ["sine", 262.0, 1047.0, 0.8], "blaze": ["noise_sine", 196.0, 392.0, 0.3],
	"reinforce": ["square", 220.0, 330.0, 0.3], "dive": ["noise", 0.0, 0.0, 0.3], "cleared": ["sine", 523.0, 1047.0, 0.4], "arrive": ["noise_sine", 70.0, 50.0, 1.0], "versus_in": ["noise", 300.0, 300.0, 0.2], "versus": ["noise_sine", 90.0, 40.0, 0.5], "launch_hum": ["triangle", 50.0, 70.0, 1.5], "launch_go": ["noise", 300.0, 300.0, 1.5], "tick_lisha": ["triangle", 1200.0, 1200.0, 0.04], "tick_rubelia": ["triangle", 1200.0, 1200.0, 0.04], "tick_boden": ["triangle", 1200.0, 1200.0, 0.04], "tick_bryn": ["triangle", 1200.0, 1200.0, 0.04], "tick_louis": ["triangle", 1200.0, 1200.0, 0.04], "tick_florain": ["triangle", 1200.0, 1200.0, 0.04], "tick_robin": ["triangle", 1200.0, 1200.0, 0.04], "tick_sirius": ["triangle", 1200.0, 1200.0, 0.04], "tick_baekha": ["sine", 1760.0, 1760.0, 0.05], "tick_cheshire": ["triangle", 1200.0, 1200.0, 0.04], "tick_iskazena": ["triangle", 1200.0, 1200.0, 0.04],
}
