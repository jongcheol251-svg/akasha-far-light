class_name Foes
extends RefCounted
## 적의 표. cost는 편성 값, regions는 나오는 지역(1~5). 형식은 game/README.md
## 기존 3종은 builtin: 수치는 Balance, 동작은 robot.gd·drone.gd·pod.gd
## 수치는 run-spec 4절, 거기 없는 값은 모두 # 자체
## 더 쓰는 키: parts(덧붙이는 도형), turn(돌아서는 속도 초당 도), strafe(옆걸음), open_recovery(마무리 중에는 정면이 열림)
## halo(발밑의 금빛 고리), ghost(쓰러지면 남기는 것), shade(분신), sheet·tint(분신이 빌려 쓰는 그림과 색)
## cost가 없고 regions가 빈 항목은 소환이나 변신으로만 나온다

const ALL := {
	"robot": {"builtin": true, "name": "정비 로봇", "cost": 1.0, "regions": [1]},
	"drone": {"builtin": true, "name": "경비 드론", "cost": 1.0, "regions": [1]},
	"pod": {"builtin": true, "name": "강습 포드", "cost": 4.0, "regions": [1], "from": 4, "max": 1},

	# --- 지역 1: 스타폴 시티 ---
	"sawbug": {"name": "톱니 벌레", "cost": 0.6, "regions": [1], "hp": 18.0, "speed": 4.5, "radius": 0.35, "keep": 3.0, # 자체
		"color": Color(0.75, 0.4, 0.15), "shape": "box", "tags": ["machine"],
		"parts": [{"s": "cylinder", "size": Vector3(0.42, 0.1, 0), "at": Vector3(0, 0.95, 0), "c": Color(0.85, 0.85, 0.9), "rot": Vector3(0, 0, 90)}],
		"attacks": [{"type": "leap", "start": 4.5, "windup": 0.6, "active": 0.3, "recovery": 0.7, "interval": 1.6, "radius": 1.1, "damage": 8.0}], # 자체
		# 중간 보스일 때 더해지는 공격
		"mid": [{"type": "ring", "start": 6.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 5.0, "damage": 12.0, "limit": 12.0, "unblockable": true}]}, # 자체
	"turret": {"name": "경비 포탑", "cost": 2.0, "regions": [1], "from": 3, "max": 2, "hp": 60.0, "speed": 0.0, "radius": 0.6, # 자체
		"color": Color(0.1, 0.55, 0.55), "shape": "cylinder", "height": 0.7, "tags": ["machine"], "immovable": true, "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.3, 0.3, 1.1), "at": Vector3(0, 0.95, 0.45), "c": Color(0.75, 0.8, 0.85)},
			{"s": "sphere", "size": Vector3(0.35, 0, 0), "at": Vector3(0, 0.95, 0), "c": Color(0.15, 0.7, 0.7)}],
		"attacks": [{"type": "beam", "start": 12.0, "windup": 0.9, "active": 0.25, "recovery": 0.8, "interval": 2.8, "length": 14.0, "width": 0.3, "damage": 14.0}, # 자체
			{"type": "shot", "start": 10.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 5.0, "count": 5, "spread": 70.0, "speed": 8.0, "damage": 8.0}], # 자체
		"mid": [{"type": "ring", "start": 9.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 6.0, "damage": 12.0, "limit": 12.0, "unblockable": true}]}, # 자체

	# 혼자서는 약하지만 둘이 모이면 사이를 전깃줄로 잇는다
	"linker": {"name": "전격 중계기", "cost": 1.2, "regions": [1], "from": 2, "max": 3, "hp": 42.0, "speed": 2.6, "radius": 0.4, "keep": 5.0, "strafe": true, # 자체
		"color": Color(0.35, 0.45, 0.6), "shape": "cylinder", "height": 1.3, "tags": ["machine"], "ranged": true,
		"parts": [{"s": "sphere", "size": Vector3(0.25, 0, 0), "at": Vector3(0, 1.6, 0), "c": Color(1.0, 0.95, 0.4)}],
		"attacks": [{"type": "link", "start": 12.0, "windup": 0.8, "active": 2.6, "recovery": 0.9, "interval": 4.0, "reach": 9.0, "most": 2, "width": 0.25, "tone": Color(1.0, 0.92, 0.35), "style": "bolt", "drift": 1.5, "again": 0.9, "damage": 9.0}, # 자체
			{"type": "shot", "start": 10.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 4.0, "speed": 9.0, "damage": 7.0}]}, # 자체
	"miner": {"name": "지뢰 살포기", "cost": 1.2, "regions": [1], "from": 2, "max": 2, "hp": 40.0, "speed": 2.8, "radius": 0.45, "keep": 6.5, # 자체
		"color": Color(0.75, 0.65, 0.2), "shape": "box", "height": 0.9, "tags": ["machine"], "ranged": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.35, 0.5, 0), "at": Vector3(0, 1.1, -0.1), "c": Color(0.3, 0.3, 0.35)}],
		"attacks": [{"type": "mine", "start": 10.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 6.0, "count": 3, "scatter": 3.6, "radius": 1.5, "near": 0.9, "life": 7.0, "fuse": 1.2, "damage": 11.0, "unblockable": true}, # 자체
			{"type": "shot", "start": 10.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 3.0, "speed": 9.0, "damage": 7.0}]}, # 자체

	# --- 지역 2: 오숀 ---
	"crab": {"name": "변이 게", "swims": true, "cost": 1.5, "regions": [2], "hp": 90.0, "speed": 3.0, "radius": 0.7, "keep": 3.5, "strafe": true, # 자체
		"color": Color(0.85, 0.3, 0.25), "shape": "box", "height": 0.55, "tags": [], "front": 0.4,
		"parts": [{"s": "sphere", "size": Vector3(0.3, 0, 0), "at": Vector3(-0.65, 0.4, 0.7), "c": Color(0.95, 0.5, 0.35)},
			{"s": "sphere", "size": Vector3(0.3, 0, 0), "at": Vector3(0.65, 0.4, 0.7), "c": Color(0.95, 0.5, 0.35)},
			{"s": "box", "size": Vector3(2.0, 0.1, 0.15), "at": Vector3(0, 0.15, -0.3), "c": Color(0.55, 0.2, 0.15)}],
		"attacks": [{"type": "charge", "start": 6.0, "windup": 0.7, "active": 0.4, "recovery": 0.9, "interval": 2.5, "speed": 13.0, "width": 0.7, "damage": 7.0}, # 자체
			# 집게로 바닥을 쳐 물줄기를 줄지어 솟게 한다
			{"type": "march", "start": 8.0, "min": 3.0, "windup": 0.7, "active": 0.1, "recovery": 0.9, "interval": 6.0, "count": 5, "gap": 1.6, "step": 0.14, "radius": 0.9, "damage": 5.0, "plume": Color(0.5, 0.8, 1.0, 0.75)}], # 자체
		"mid": [{"type": "leap", "start": 9.0, "windup": 0.9, "active": 0.4, "recovery": 1.0, "interval": 6.0, "radius": 2.6, "damage": 16.0, "unblockable": true}]}, # 자체
	"corpse": {"name": "걷는 시체", "swims": true, "cost": 1.0, "regions": [2], "hp": 70.0, "speed": 1.5, "radius": 0.45, "keep": 5.0, # 자체
		"color": Color(0.45, 0.58, 0.3), "shape": "capsule", "height": 1.5, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.14, 0.14, 0.8), "at": Vector3(-0.4, 1.0, 0.35), "c": Color(0.55, 0.65, 0.4)},
			{"s": "box", "size": Vector3(0.14, 0.14, 0.8), "at": Vector3(0.4, 1.0, 0.35), "c": Color(0.55, 0.65, 0.4)}],
		"attacks": [{"type": "bomb", "start": 9.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 3.5, "radius": 1.5, "fuse": 0.9, "damage": 8.0, # 자체
			"pool": {"radius": 1.5, "time": 2.0, "interval": 0.5, "damage": 3.0}}, # 자체
			{"type": "fan", "start": 2.0, "windup": 0.7, "active": 0.15, "recovery": 0.9, "interval": 2.5, "range": 2.2, "angle": 110.0, "damage": 9.0}]},
	"spirit": {"name": "스피릿", "swims": true, "cost": 1.2, "regions": [2], "hp": 50.0, "speed": 2.5, "radius": 0.4, "keep": 6.0, "light": true, # 자체
		"color": Color(0.6, 0.95, 1.0, 0.65), "shape": "sphere", "height": 1.2, "tags": [], "ranged": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.12, 0.7, 0), "at": Vector3(0, 0.35, -0.1), "c": Color(0.6, 0.95, 1.0, 0.4)}],
		"attacks": [{"type": "blink", "start": 14.0, "windup": 0.4, "active": 0.1, "recovery": 0.2, "interval": 3.5, "distance": 5.5, "then": 1}, # 자체
			{"type": "shot", "chained": true, "windup": 0.6, "active": 0.1, "recovery": 0.8, "interval": 0.5, "count": 2, "spread": 40.0, "homing": 60.0, "speed": 6.5, "damage": 8.0}]}, # 자체
	"seeker": {"name": "수색자", "swims": true, "cost": 2.0, "regions": [2], "from": 3, "max": 1, "hp": 80.0, "speed": 2.6, "radius": 0.5, "keep": 4.0, # 자체
		"color": Color(0.9, 0.25, 0.65), "shape": "cylinder", "height": 1.4, "tags": [],
		"parts": [{"s": "ring", "size": Vector3(0.8, 0, 0), "at": Vector3(0, 1.75, 0), "c": Color(0.5, 0.9, 1.0)},
			{"s": "sphere", "size": Vector3(0.22, 0, 0), "at": Vector3(0, 1.75, 0), "c": Color(0.5, 0.9, 1.0)}],
		"attacks": [{"type": "shelter", "start": 20.0, "windup": 0.6, "active": 0.1, "recovery": 0.6, "interval": 5.0, "radius": 8.0, "amount": 20.0}, # 자체
			{"type": "ring", "start": 5.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 5.0, "damage": 12.0, "limit": 9.0, "unblockable": true}], # 자체
		"mid": [{"type": "shot", "start": 12.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 4.0, "count": 5, "spread": 70.0, "speed": 8.0, "damage": 9.0}]}, # 자체
	# 물결처럼 도는 전기를 쏘고, 가까이 오면 둘레를 감전시킨다
	"jelly": {"name": "폭풍 해파리", "swims": true, "cost": 1.5, "regions": [2], "max": 2, "hp": 58.0, "speed": 1.8, "radius": 0.5, "keep": 5.0, # 자체
		"color": Color(0.7, 0.55, 1.0, 0.7), "shape": "sphere", "height": 1.6, "tags": [], "ranged": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.3, 0.7, 0), "at": Vector3(0, 0.5, 0), "c": Color(0.6, 0.9, 1.0, 0.6)}],
		"attacks": [{"type": "shot", "start": 10.0, "windup": 0.8, "active": 1.4, "recovery": 0.9, "interval": 4.5, "count": 3, "spread": 360.0, "volley": 5, "twist": 26.0, "speed": 5.5, "range": 12.0, "damage": 7.0}, # 자체
			{"type": "fan", "start": 2.4, "windup": 0.8, "active": 0.15, "recovery": 1.0, "interval": 4.0, "range": 2.5, "angle": 360.0, "damage": 11.0, "unblockable": true}]}, # 자체
	"harpooner": {"name": "작살 해적", "cost": 1.4, "regions": [2], "max": 2, "hp": 72.0, "speed": 3.0, "radius": 0.45, "keep": 6.0, # 자체
		"color": Color(0.3, 0.35, 0.5), "shape": "capsule", "height": 1.5, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.1, 0.1, 1.6), "at": Vector3(0.35, 0.9, 0.6), "c": Color(0.85, 0.85, 0.9)}],
		# 작살에 맞으면 끌려가고, 곧바로 갈고리가 온다
		"attacks": [{"type": "shot", "start": 9.0, "min": 2.5, "windup": 0.85, "active": 0.1, "recovery": 0.35, "interval": 4.5, "speed": 16.0, "size": 0.25, "range": 10.0, "aim": 9.0, "reel": 3.5, "look": "spear", "damage": 8.0, "then": 1}, # 자체
			{"type": "fan", "start": 2.2, "windup": 0.6, "active": 0.15, "recovery": 0.9, "interval": 2.5, "range": 2.5, "angle": 110.0, "damage": 11.0}]}, # 자체

	# --- 지역 3: 무툴루스 ---
	# 뿔을 앞세워 무리로 달려든다
	"hornhare": {"name": "뿔토끼", "cost": 0.7, "regions": [3], "hp": 34.0, "speed": 4.8, "radius": 0.35, "keep": 3.6, "strafe": true, "light": true, # 자체
		"color": Color(0.72, 0.56, 0.42), "shape": "capsule", "height": 0.7, "tags": [],
		"parts": [{"s": "cylinder", "size": Vector3(0.08, 0.6, 0.01), "at": Vector3(0, 0.95, 0.3), "c": Color(0.95, 0.9, 0.75), "rot": Vector3(35, 0, 0)}],
		"attacks": [{"type": "charge", "start": 5.0, "windup": 0.6, "active": 0.3, "recovery": 0.7, "interval": 2.2, "speed": 15.0, "width": 0.5, "damage": 9.0}, # 자체
			{"type": "leap", "start": 5.0, "min": 2.0, "windup": 0.7, "active": 0.3, "recovery": 0.8, "interval": 4.0, "radius": 1.2, "damage": 9.0}]}, # 자체
	# 쓰러뜨린 자리에서 소리낭이 터진다(scripts/foes/mandrake.gd)
	"mandrake": {"name": "자귀뿌리", "cost": 1.2, "regions": [3], "max": 3, "hp": 62.0, "speed": 2.6, "radius": 0.42, "keep": 4.5, "strafe": true, # 자체
		"color": Color(0.7, 0.55, 0.36), "shape": "capsule", "height": 1.1, "tags": [], "ranged": true, "script": "res://scripts/foes/mandrake.gd",
		"parts": [{"s": "sphere", "size": Vector3(0.3, 0, 0), "at": Vector3(0, 1.35, 0), "c": Color(0.4, 0.75, 0.3)}],
		"attacks": [{"type": "shot", "start": 9.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 3.2, "count": 3, "spread": 40.0, "speed": 8.0, "damage": 8.0}, # 자체
			{"type": "fan", "start": 2.4, "windup": 0.8, "active": 0.15, "recovery": 1.0, "interval": 5.0, "range": 2.6, "angle": 360.0, "damage": 11.0, "unblockable": true}]}, # 자체
	# 제자리에서 덩굴로 끌어당겨 문다
	"yateveo": {"name": "야테베오", "cost": 2.0, "regions": [3], "from": 2, "max": 2, "hp": 125.0, "speed": 0.0, "radius": 0.7, "immovable": true, "ranged": true, # 자체
		"color": Color(0.36, 0.26, 0.2), "shape": "cylinder", "height": 1.6, "tags": [],
		"parts": [{"s": "sphere", "size": Vector3(0.7, 0, 0), "at": Vector3(0, 1.7, 0), "c": Color(0.45, 0.16, 0.24)}],
		"attacks": [{"type": "shot", "start": 9.5, "min": 2.6, "windup": 0.85, "active": 0.1, "recovery": 0.4, "interval": 4.5, "speed": 15.0, "size": 0.28, "range": 10.5, "aim": 9.5, "reel": 4.0, "damage": 8.0, "then": 1}, # 자체
			{"type": "fan", "start": 2.8, "windup": 0.65, "active": 0.15, "recovery": 1.0, "interval": 2.5, "range": 3.0, "angle": 130.0, "damage": 14.0}, # 자체
			{"type": "march", "start": 9.0, "min": 3.0, "windup": 0.8, "active": 0.1, "recovery": 1.0, "interval": 6.0, "count": 5, "gap": 1.6, "step": 0.14, "radius": 0.9, "damage": 12.0, "plume": Color(0.5, 0.36, 0.2, 0.85)}]}, # 자체
	# 눈빛으로 훑고 깃을 뿌린다
	"cockatrice": {"name": "코카트리스", "cost": 1.6, "regions": [3], "from": 2, "max": 2, "hp": 88.0, "speed": 3.2, "radius": 0.5, "keep": 5.0, "strafe": true, # 자체
		"color": Color(0.5, 0.6, 0.3), "shape": "capsule", "height": 1.4, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.12, 0.3, 0.4), "at": Vector3(0, 1.65, 0.1), "c": Color(0.85, 0.2, 0.2)}],
		"attacks": [{"type": "beam", "start": 9.0, "windup": 0.9, "active": 0.9, "recovery": 0.9, "interval": 5.0, "length": 10.0, "width": 0.4, "sweep": 36.0, "again": 0.9, "damage": 12.0}, # 자체
			{"type": "shot", "start": 9.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 3.4, "count": 3, "spread": 44.0, "speed": 10.0, "damage": 9.0}, # 자체
			{"type": "fan", "start": 2.2, "windup": 0.65, "active": 0.15, "recovery": 0.9, "interval": 2.5, "range": 2.4, "angle": 110.0, "damage": 12.0}], # 자체
		"mid": [{"type": "leap", "start": 10.0, "windup": 0.9, "active": 0.4, "recovery": 1.0, "interval": 6.0, "radius": 2.6, "damage": 16.0, "unblockable": true}]}, # 자체
	# 황제교의 심문관: 화염병을 던지고 횃불로 불길을 보낸다
	"inquisitor": {"name": "제국 심문관", "cost": 1.8, "regions": [3], "from": 2, "max": 2, "hp": 100.0, "speed": 2.8, "radius": 0.45, "keep": 5.0, # 자체
		"color": Color(0.8, 0.78, 0.72), "shape": "capsule", "height": 1.6, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.1, 0.1, 1.2), "at": Vector3(0.4, 1.0, 0.5), "c": Color(1.0, 0.6, 0.2)}],
		"attacks": [{"type": "bomb", "start": 10.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 4.0, "radius": 1.6, "fuse": 1.0, "damage": 10.0, # 자체
			"pool": {"radius": 1.5, "time": 2.2, "interval": 0.5, "damage": 3.0}}, # 자체
			{"type": "march", "start": 8.0, "min": 2.5, "windup": 0.75, "active": 0.1, "recovery": 0.9, "interval": 5.5, "count": 5, "gap": 1.6, "step": 0.14, "radius": 0.9, "damage": 12.0, "plume": Color(1.0, 0.62, 0.2, 0.85)}, # 자체
			{"type": "fan", "start": 2.3, "windup": 0.65, "active": 0.15, "recovery": 0.9, "interval": 2.5, "range": 2.6, "angle": 120.0, "damage": 13.0}]}, # 자체
	# 날아올라 덮치고 날갯짓으로 바람을 보낸다
	"griffin": {"name": "그리폰", "cost": 2.4, "regions": [3], "from": 3, "max": 1, "hp": 150.0, "speed": 3.6, "radius": 0.7, "keep": 3.4, "strafe": true, # 자체
		"color": Color(0.72, 0.55, 0.32), "shape": "box", "height": 1.3, "tags": [],
		"parts": [{"s": "box", "size": Vector3(2.4, 0.1, 0.8), "at": Vector3(0, 1.3, -0.2), "c": Color(0.9, 0.85, 0.75)}],
		"attacks": [{"type": "leap", "start": 9.0, "min": 3.0, "windup": 0.8, "active": 0.4, "recovery": 1.0, "interval": 4.5, "radius": 1.9, "damage": 15.0}, # 자체
			{"type": "fan", "start": 2.6, "windup": 0.65, "active": 0.15, "recovery": 0.8, "interval": 2.0, "range": 2.9, "angle": 120.0, "damage": 14.0}, # 자체
			{"type": "march", "start": 9.0, "min": 3.0, "windup": 0.8, "active": 0.1, "recovery": 0.9, "interval": 6.0, "count": 5, "gap": 1.7, "step": 0.12, "radius": 0.9, "arms": 2, "spread": 34.0, "damage": 11.0, "plume": Color(0.85, 0.95, 0.9, 0.75)}], # 자체
		"mid": [{"type": "charge", "start": 11.0, "min": 3.0, "windup": 0.9, "active": 0.6, "recovery": 1.2, "interval": 5.0, "speed": 15.0, "width": 1.0, "damage": 17.0}]}, # 자체
	# 파수목이 심는다. 7초 안에 베지 않으면 파수목의 체력이 찬다(scripts/foes/sapling.gd)
	"sapling": {"name": "파수목의 묘목", "regions": [], "hp": 110.0, "speed": 0.0, "radius": 0.45, "life": 8.0, "heal": 0.04, "immovable": true, "script": "res://scripts/foes/sapling.gd", # 자체
		"color": Color(0.4, 0.8, 0.35), "shape": "cylinder", "height": 1.0, "tags": [], "attacks": []},

	# 대심문관이 세운다. 불길이 spread까지 넓어지고, life초가 지나면 불의 고리가 번진다(scripts/foes/pyre.gd)
	"pyre": {"name": "화형대", "regions": [], "hp": 105.0, "speed": 0.0, "radius": 0.5, "life": 10.0, "spread": 3.6, "burn": 6.0, "blaze": 13.0, "crush": 0.035, "daze": 2.0, "immovable": true, "script": "res://scripts/foes/pyre.gd", # 자체
		"color": Color(0.4, 0.25, 0.15), "shape": "none", "height": 3.0, "tags": [], "attacks": []},

	# --- 지역 4: 아키츠 ---
	"katana": {"name": "카타나 조직원", "cost": 1.5, "regions": [4], "hp": 95.0, "speed": 4.2, "radius": 0.45, "keep": 3.0, # 자체
		"color": Color(0.16, 0.18, 0.45), "shape": "capsule", "height": 1.5, "tags": [],
		"parts": [{"s": "box", "size": Vector3(0.06, 0.06, 1.4), "at": Vector3(0.45, 0.85, 0.55), "c": Color(0.92, 0.95, 1.0)},
			{"s": "box", "size": Vector3(0.75, 0.12, 0.75), "at": Vector3(0, 1.3, 0), "c": Color(0.85, 0.2, 0.3)}],
		"attacks": [{"type": "charge", "start": 5.0, "windup": 0.55, "active": 0.22, "recovery": 0.15, "interval": 2.2, "speed": 20.0, "width": 0.8, "damage": 11.0, "then": 1}, # 자체
			{"type": "charge", "chained": true, "windup": 0.45, "active": 0.22, "recovery": 0.9, "interval": 0.5, "speed": 20.0, "width": 0.8, "damage": 11.0}], # 자체
		"mid": [{"type": "fan", "start": 3.0, "windup": 0.8, "active": 0.15, "recovery": 1.0, "interval": 4.0, "range": 3.2, "angle": 360.0, "damage": 14.0, "unblockable": true}]}, # 자체
	"guard": {"name": "재벌 경비병", "cost": 2.0, "regions": [4], "hp": 130.0, "speed": 2.2, "radius": 0.65, "keep": 1.6, # 자체
		"color": Color(0.22, 0.28, 0.34), "shape": "box", "height": 1.7, "tags": [], "front": 0.1, "turn": 100.0, "open_recovery": true,
		"parts": [{"s": "box", "size": Vector3(1.5, 1.5, 0.16), "at": Vector3(0, 0.85, 0.8), "c": Color(0.95, 0.75, 0.25)},
			{"s": "sphere", "size": Vector3(0.28, 0, 0), "at": Vector3(0, 1.95, 0), "c": Color(0.85, 0.7, 0.55)}],
		"attacks": [{"type": "fan", "start": 2.4, "windup": 0.75, "active": 0.15, "recovery": 1.2, "interval": 2.2, "range": 2.6, "angle": 100.0, "damage": 16.0}, # 자체
			# 방패로 바닥을 내리쳐 불길을 보낸다
			{"type": "march", "start": 8.0, "min": 3.2, "windup": 0.8, "active": 0.1, "recovery": 1.3, "interval": 6.5, "count": 5, "gap": 1.7, "step": 0.15, "radius": 1.0, "damage": 14.0, "plume": Color(1.0, 0.55, 0.15, 0.8)}], # 자체
		"mid": [{"type": "charge", "start": 10.0, "min": 3.0, "windup": 0.9, "active": 0.6, "recovery": 1.2, "interval": 5.0, "speed": 14.0, "width": 1.1, "damage": 18.0}]}, # 자체
	"sniper": {"name": "저격 용병", "cost": 1.5, "regions": [4], "max": 3, "hp": 75.0, "speed": 2.6, "radius": 0.4, "keep": 8.0, "light": true, # 자체
		"color": Color(0.5, 0.5, 0.22), "shape": "capsule", "height": 1.3, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.1, 0.1, 1.7), "at": Vector3(0.25, 0.9, 0.7), "c": Color(0.1, 0.1, 0.1)},
			{"s": "cylinder", "size": Vector3(0.6, 0.08, 0), "at": Vector3(0, 1.38, 0), "c": Color(0.3, 0.3, 0.15)}],
		"attacks": [{"type": "shot", "start": 14.0, "windup": 1.0, "active": 0.1, "recovery": 0.8, "interval": 3.2, "speed": 30.0, "size": 0.18, "range": 24.0, "aim": 16.0, "damage": 18.0}, # 자체
			# 다가오면 연막을 치고 물러난다
			{"type": "blink", "start": 3.5, "windup": 0.5, "active": 0.1, "recovery": 0.4, "interval": 6.0, "distance": 6.5}]}, # 자체
	"vampire": {"name": "흡혈 용병", "cost": 2.0, "regions": [4], "from": 3, "max": 2, "hp": 100.0, "speed": 3.6, "radius": 0.45, "keep": 1.5, # 자체
		"color": Color(0.45, 0.04, 0.1), "shape": "capsule", "height": 1.6, "tags": [], "script": "res://scripts/foes/vampire.gd", "ghost": "vamp_bat",
		"parts": [{"s": "box", "size": Vector3(1.1, 1.3, 0.1), "at": Vector3(0, 0.85, -0.5), "c": Color(0.08, 0.02, 0.05)},
			{"s": "sphere", "size": Vector3(0.25, 0, 0), "at": Vector3(0, 1.75, 0), "c": Color(0.9, 0.88, 0.85)}],
		"attacks": [{"type": "fan", "start": 2.0, "windup": 0.55, "active": 0.15, "recovery": 0.8, "interval": 1.6, "range": 2.2, "angle": 100.0, "damage": 13.0}, # 자체
			{"type": "leap", "start": 6.5, "min": 3.0, "windup": 0.65, "active": 0.3, "recovery": 0.8, "interval": 4.0, "radius": 1.3, "damage": 12.0}]}, # 자체
	"vamp_bat": {"name": "박쥐", "regions": [], "hp": 30.0, "speed": 5.0, "radius": 0.3, "light": true, "life": 4.0, "back": "vampire", # 자체
		"color": Color(0.3, 0.05, 0.4), "shape": "sphere", "height": 1.0, "tags": [], "script": "res://scripts/foes/bat.gd", "attacks": [],
		"parts": [{"s": "box", "size": Vector3(0.7, 0.05, 0.3), "at": Vector3(-0.55, 0.85, 0), "c": Color(0.15, 0.02, 0.2), "rot": Vector3(0, 0, -20)},
			{"s": "box", "size": Vector3(0.7, 0.05, 0.3), "at": Vector3(0.55, 0.85, 0), "c": Color(0.15, 0.02, 0.2), "rot": Vector3(0, 0, 20)}]},
	# 북을 쳐 둘레의 적을 부추긴다
	"drummer": {"name": "북잡이", "cost": 1.6, "regions": [4], "from": 2, "max": 1, "hp": 85.0, "speed": 2.6, "radius": 0.5, "keep": 6.5, # 자체
		"color": Color(0.85, 0.45, 0.2), "shape": "capsule", "height": 1.5, "tags": [], "ranged": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.45, 0.5, 0), "at": Vector3(0, 0.8, 0.55), "c": Color(0.7, 0.15, 0.15), "rot": Vector3(90, 0, 0)}],
		"attacks": [{"type": "rally", "start": 20.0, "windup": 0.8, "active": 0.1, "recovery": 0.7, "interval": 9.0, "radius": 9.0, "time": 6.0}, # 자체
			# 북소리가 바닥을 타고 세 갈래로 번진다
			{"type": "march", "start": 9.0, "windup": 0.8, "active": 0.1, "recovery": 0.9, "interval": 5.0, "count": 5, "gap": 1.6, "step": 0.13, "radius": 0.85, "arms": 3, "spread": 34.0, "damage": 11.0, "plume": Color(1.0, 0.65, 0.3, 0.8)}]}, # 자체
	"chakram": {"name": "고리칼 무희", "cost": 1.5, "regions": [4], "max": 2, "hp": 72.0, "speed": 3.8, "radius": 0.4, "keep": 5.0, "strafe": true, "light": true, # 자체
		"color": Color(0.85, 0.3, 0.55), "shape": "capsule", "height": 1.5, "tags": [], "ranged": true,
		"parts": [{"s": "ring", "size": Vector3(0.45, 0, 0), "at": Vector3(0.5, 1.0, 0.2), "c": Color(1.0, 0.85, 0.35)}],
		"attacks": [{"type": "shot", "start": 9.0, "windup": 0.7, "active": 0.1, "recovery": 0.9, "interval": 3.2, "count": 3, "spread": 56.0, "speed": 10.0, "size": 0.35, "back": 7.0, "look": "disc", "range": 15.0, "damage": 8.0}, # 자체
			{"type": "blink", "start": 2.8, "windup": 0.45, "active": 0.1, "recovery": 0.3, "interval": 6.0, "distance": 5.0}]}, # 자체

	# --- 지역 5: 외우주 ---
	"priest": {"name": "교단 사제", "cost": 2.0, "regions": [5], "hp": 120.0, "speed": 2.2, "radius": 0.5, "keep": 6.0, # 자체
		"color": Color(0.38, 0.16, 0.6), "shape": "cylinder", "height": 1.6, "tags": [], "ranged": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.3, 0.8, 0.02), "at": Vector3(0, 2.0, 0), "c": Color(0.9, 0.75, 0.2)},
			{"s": "box", "size": Vector3(0.08, 2.0, 0.08), "at": Vector3(0.65, 1.0, 0.2), "c": Color(0.6, 0.9, 0.2)}],
		"attacks": [{"type": "shot", "start": 11.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 2.8, "count": 3, "spread": 30.0, "speed": 9.0, "damage": 8.0, # 자체
			"status": {"id": "venom", "power": 3.0}},
			# 작은 별을 던져 끌어당긴다
			{"type": "pull", "start": 11.0, "windup": 0.8, "active": 0.1, "recovery": 0.9, "interval": 9.0, "damage": 12.0, "unblockable": true}], # 자체
		"mid": [{"type": "bomb", "start": 12.0, "windup": 0.8, "active": 0.1, "recovery": 1.0, "interval": 6.0, "count": 4, "scatter": 3.5, "radius": 1.6, "fuse": 1.0, "damage": 14.0}]}, # 자체
	"angel": {"name": "빛의 천사", "cost": 3.0, "regions": [5], "max": 2, "hp": 170.0, "speed": 2.4, "radius": 0.6, "keep": 4.0, # 자체
		"color": Color(0.96, 0.96, 1.0), "shape": "capsule", "height": 1.8, "tags": [], "ranged": true,
		"parts": [{"s": "box", "size": Vector3(1.1, 0.7, 0.08), "at": Vector3(-0.95, 1.4, -0.2), "c": Color(1.0, 0.92, 0.6), "rot": Vector3(0, 0, 25)},
			{"s": "box", "size": Vector3(1.1, 0.7, 0.08), "at": Vector3(0.95, 1.4, -0.2), "c": Color(1.0, 0.92, 0.6), "rot": Vector3(0, 0, -25)},
			{"s": "ring", "size": Vector3(0.45, 0, 0), "at": Vector3(0, 2.2, 0), "c": Color(1.0, 0.85, 0.2)}],
		"attacks": [{"type": "beam", "start": 8.0, "windup": 0.9, "active": 1.4, "recovery": 1.0, "interval": 3.5, "length": 10.0, "width": 0.3, "sweep": 60.0, "damage": 14.0}, # 자체
			{"type": "blink", "start": 16.0, "min": 6.0, "windup": 0.5, "active": 0.1, "recovery": 0.3, "interval": 5.0, "distance": 4.0}, # 자체
			# 빛기둥 세 줄
			{"type": "march", "start": 9.0, "windup": 0.8, "active": 0.1, "recovery": 0.9, "interval": 5.5, "count": 5, "gap": 1.7, "step": 0.12, "radius": 0.85, "arms": 3, "spread": 38.0, "damage": 13.0, "plume": Color(1.0, 0.92, 0.6, 0.85)}], # 자체
		"mid": [{"type": "ring", "start": 8.0, "windup": 1.0, "active": 2.4, "count": 2, "recovery": 1.0, "interval": 7.0, "damage": 14.0, "limit": 12.0, "unblockable": true}]}, # 자체
	"devourer": {"name": "별먹이", "cost": 2.0, "regions": [5], "from": 2, "max": 2, "hp": 130.0, "speed": 3.0, "radius": 0.55, "keep": 2.0, # 자체
		"color": Color(0.2, 0.1, 0.35), "shape": "cylinder", "height": 1.5, "tags": [],
		"parts": [{"s": "ring", "size": Vector3(0.6, 0, 0), "at": Vector3(0, 1.6, 0), "c": Color(0.6, 0.9, 1.0)}],
		# 바닥 밑으로 쫓아와 솟아오르고, 가까우면 문다
		"attacks": [{"type": "burrow", "start": 13.0, "windup": 0.5, "active": 1.7, "recovery": 1.1, "interval": 4.0, "radius": 1.6, "speed": 5.0, "damage": 15.0}, # 자체
			{"type": "fan", "start": 2.2, "windup": 0.6, "active": 0.15, "recovery": 0.8, "interval": 2.0, "range": 2.3, "angle": 90.0, "damage": 13.0}]}, # 자체
	"mote": {"name": "빛무리", "cost": 0.5, "regions": [5], "hp": 30.0, "speed": 4.2, "radius": 0.3, "keep": 1.0, "light": true, # 자체
		"color": Color(1.0, 0.95, 0.35), "shape": "sphere", "height": 0.9, "tags": [],
		"parts": [{"s": "box", "size": Vector3(0.9, 0.06, 0.06), "at": Vector3(0, 0.75, 0), "c": Color(1.0, 1.0, 0.8)},
			{"s": "box", "size": Vector3(0.06, 0.9, 0.06), "at": Vector3(0, 0.75, 0), "c": Color(1.0, 1.0, 0.8)}],
		"attacks": [{"type": "explode", "start": 1.6, "windup": 0.7, "active": 0.1, "recovery": 0.1, "interval": 1.0, "range": 1.8, "angle": 360.0, "damage": 10.0}]}, # 자체
	# 둘로 갈라진 분신과 함께 에워싼다. 진짜의 발밑에만 금빛 고리가 있다
	"mirror": {"name": "거울 신도", "cost": 2.0, "regions": [5], "from": 2, "max": 1, "hp": 115.0, "speed": 3.2, "radius": 0.45, "keep": 2.2, "halo": true, # 자체
		"color": Color(0.7, 0.8, 0.95), "shape": "capsule", "height": 1.6, "tags": [],
		"parts": [{"s": "box", "size": Vector3(0.7, 0.9, 0.06), "at": Vector3(0, 1.1, 0.45), "c": Color(0.85, 0.95, 1.0)}],
		"attacks": [{"type": "split", "start": 9.0, "windup": 0.7, "active": 0.1, "recovery": 0.5, "interval": 9.0, "kind": "mirror_shade", "count": 2, "distance": 3.6}, # 자체
			{"type": "fan", "start": 2.6, "windup": 0.65, "active": 0.15, "recovery": 0.8, "interval": 2.0, "range": 2.8, "angle": 110.0, "damage": 13.0}]}, # 자체
	"mirror_shade": {"name": "거울 분신", "regions": [], "hp": 24.0, "speed": 3.2, "radius": 0.45, "keep": 2.2, "life": 6.0, "shade": true, "light": true, # 자체
		"color": Color(0.6, 0.65, 0.95, 0.6), "shape": "capsule", "height": 1.6, "tags": [], "script": "res://scripts/foes/shade.gd", "sheet": "mirror", "tint": Color(0.45, 0.45, 0.95),
		"attacks": [{"type": "fan", "start": 2.8, "windup": 0.7, "active": 0.15, "recovery": 0.8, "interval": 2.4, "range": 2.8, "angle": 110.0, "damage": 9.0}]}, # 자체
	# 쓰러지면 별씨앗을 남긴다. 씨앗을 깨지 않으면 되살아난다
	"starfire": {"name": "꺼지지 않는 별불", "cost": 1.7, "regions": [5], "max": 2, "hp": 88.0, "speed": 3.4, "radius": 0.45, "keep": 2.6, # 자체
		"color": Color(1.0, 0.6, 0.3), "shape": "sphere", "height": 1.3, "tags": [], "script": "res://scripts/foes/vampire.gd", "ghost": "star_seed",
		"parts": [{"s": "cylinder", "size": Vector3(0.25, 0.7, 0.02), "at": Vector3(0, 1.4, 0), "c": Color(1.0, 0.85, 0.4)}],
		"attacks": [{"type": "leap", "start": 6.0, "windup": 0.7, "active": 0.35, "recovery": 0.9, "interval": 3.0, "radius": 1.5, "damage": 12.0}, # 자체
			{"type": "shot", "start": 9.0, "min": 3.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 4.0, "count": 6, "spread": 360.0, "speed": 6.0, "damage": 8.0}]}, # 자체
	"star_seed": {"name": "별씨앗", "regions": [], "hp": 40.0, "speed": 0.0, "radius": 0.35, "life": 3.6, "back": "starfire", "immovable": true, # 자체
		"color": Color(1.0, 0.8, 0.45), "shape": "sphere", "height": 0.7, "tags": [], "script": "res://scripts/foes/bat.gd", "attacks": []},

	# --- 보스가 부르는 것 ---
	"satellite": {"name": "광선 위성", "regions": [], "hp": 105.0, "speed": 0.0, "radius": 0.5, "rest": 0.6, "immovable": true, "ranged": true, # 자체
		"color": Color(0.35, 0.55, 0.95), "shape": "cylinder", "height": 1.4, "tags": ["machine"],
		"parts": [{"s": "ring", "size": Vector3(0.7, 0, 0), "at": Vector3(0, 1.5, 0), "c": Color(0.5, 0.9, 1.0)}],
		"attacks": [{"type": "link", "start": 30.0, "windup": 1.0, "active": 4.0, "recovery": 0.8, "interval": 3.5, "reach": 40.0, "most": 1, "width": 0.3, "tone": Color(0.4, 0.85, 1.0), "drift": 1.3, "again": 0.9, "damage": 12.0}]}, # 자체
	"fox_fire": {"name": "여우불", "regions": [], "hp": 130.0, "speed": 2.0, "radius": 0.5, "rest": 1.0, "immovable": true, "steady": true, "ranged": true, # 자체
		"color": Color(1.0, 0.6, 0.25), "shape": "sphere", "height": 1.4, "tags": [], "script": "res://scripts/foes/fox_fire.gd", "sheet": "starfire", "tint": Color(1.0, 0.55, 0.2),
		"attacks": [{"type": "shot", "start": 16.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 4.5, "speed": 6.0, "size": 0.3, "damage": 6.5, "way": "여우불"}]}, # 자체
	# 여우 무녀의 가짜 모습(attacks/twins.gd). 건드리면 사라진다
	"fox_twin": {"name": "여우 분신", "regions": [], "hp": 40.0, "speed": 0.0, "radius": 0.6, "shade": true, "light": true, "immovable": true, "steady": true, # 자체
		"color": Color(0.95, 0.78, 0.4), "shape": "capsule", "height": 2.4, "tags": [], "script": "res://scripts/foes/fox_twin.gd", "sheet": "fox_miko",
		"attacks": [{"type": "shot", "chained": true, "start": 0.0, "windup": 0.6, "active": 0.1, "recovery": 0.5, "interval": 99.0, "count": 6, "spread": 360.0, "speed": 4.6, "size": 0.26, "range": 12.0, "damage": 7.0, "way": "흩날리는 꽃잎"}]}, # 자체
}


## 훈련장의 허수아비(scripts/foes/dummy.gd). 탐사에는 나오지 않으므로 ALL에 넣지 않는다. 공격은 모두 막을 수 있는 것이다
const STRAW := {"name": "허수아비", "script": "res://scripts/foes/dummy.gd", "hp": 1500.0, "speed": 0.0, "radius": 0.5, "height": 2.0, "shape": "none", "color": Color(0.82, 0.66, 0.36),
	"tags": ["straw"], "immovable": true, "steady": true, "rest": 0.6,
	"attacks": [{"type": "fan", "start": 3.0, "windup": 0.8, "active": 0.12, "recovery": 0.7, "interval": 1.6, "range": 2.9, "angle": 120.0, "damage": 10.0}, # 자체
		{"type": "shot", "start": 16.0, "min": 3.0, "windup": 0.8, "active": 0.1, "recovery": 0.6, "interval": 1.6, "speed": 9.0, "damage": 8.0}]} # 자체


## 적이나 보스의 데이터. 아직 없는 이름이면 예시로 대신한다. mid면 중간 보스로 강화한다
static func find(kind: String, mid: bool = false) -> Dictionary:
	var data: Dictionary
	if kind == "straw":
		data = STRAW
	elif ALL.has(kind):
		data = ALL[kind]
	else:
		data = Bosses.find(kind)
	if not mid:
		return data
	data = data.duplicate(true)
	# 둘이 함께 나오는 중간 보스(PackMate)는 처음부터 그 크기와 체력으로 적혀 있다
	if not ALL.has(kind):
		data["mid_boss"] = true
		return data
	data["radius"] *= 1.5
	if data.has("height"):
		data["height"] *= 1.5
	data["scale"] = 1.5
	data["attacks"].append_array(data.get("mid", []))
	Mids.arm(kind, data)
	data["mid_boss"] = true
	return data


static func make(data: Dictionary) -> Enemy:
	if data.has("script"):
		return (load(data["script"]) as GDScript).new()
	return Boss.new() if data.has("phases") else Foe.new()
