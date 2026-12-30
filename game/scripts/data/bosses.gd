class_name Bosses
extends RefCounted
## 보스의 표. 적과 같은 형식에 bars(체력 막대 수)와 phases가 더 있다.
## phases: at(이 체력 비율에서), summon{이름: 수}, around(부른 적이 방 둘레에 고르게 나타남), invuln(부른 적이 모두 쓰러질 때까지 무적), attacks(이 단계부터 쓰는 공격 번호)
## rage(단계에 적으면): 광폭화한다. 공격에 적은 rage의 값이 덮이고, storm([간격, 공격 번호])이 다른 공격 사이에 섞인다. 모든 보스가 체력 절반에서 한 번
## tails: 해룡이 함께 내놓는 꼬리의 수. id: 협공(scripts/foes/duet.gd)이 찾는 이름. lead: 협공을 이끄는 쪽
## mate, alone: 짝이 쓰러지면 성나서 여는 공격(scripts/foes/pack_mate.gd)
## 체력과 단계 비율은 run-spec 4절, 나머지 수치는 모두 # 자체

# 강습 기체 셋은 같은 부대지만 싸우는 법이 다르다. 붉은 기체는 근접, 푸른 기체는 광선, 초록 기체는 포격과 잔해

const ALL := {
	"raider_red": {"title": "도시를 덮친 붉은 강습대의 선봉", "name": "지즈 강습 기체 · 붉은", "hp": 1500.0, "speed": 3.8, "radius": 1.1, "keep": 2.5, "rest": 0.8, "height": 2.4,
		"color": Color(0.8, 0.15, 0.15), "shape": "capsule", "tags": ["machine"],
		"parts": [{"s": "box", "size": Vector3(1.6, 0.2, 0.9), "at": Vector3(-1.5, 1.6, -0.3), "c": Color(0.5, 0.08, 0.08), "rot": Vector3(0, 0, 15)},
			{"s": "box", "size": Vector3(1.6, 0.2, 0.9), "at": Vector3(1.5, 1.6, -0.3), "c": Color(0.5, 0.08, 0.08), "rot": Vector3(0, 0, -15)},
			{"s": "box", "size": Vector3(0.25, 0.25, 1.8), "at": Vector3(1.1, 1.0, 0.9), "c": Color(1.0, 0.6, 0.2)}],
		# 붙어서 두 번 베고, 두 번 돌진하고, 뛰어내린다
		"attacks": [{"type": "fan", "start": 3.4, "windup": 0.65, "active": 0.15, "recovery": 0.25, "interval": 1.4, "range": 3.6, "angle": 120.0, "damage": 13.0, "then": 1, "rage": {"angle": 150.0}}, # 자체
			{"type": "fan", "chained": true, "windup": 0.5, "active": 0.15, "recovery": 1.0, "interval": 0.5, "range": 4.2, "angle": 160.0, "damage": 15.0, "rage": {"then": 7}}, # 자체
			{"type": "charge", "start": 13.0, "min": 4.0, "windup": 0.8, "active": 0.55, "recovery": 0.2, "interval": 4.5, "speed": 18.0, "width": 1.2, "damage": 14.0, "then": 3, "rage": {"trail": {"radius": 0.85, "time": 2.4, "interval": 0.5, "damage": 3.0}}}, # 자체
			{"type": "charge", "chained": true, "windup": 0.55, "active": 0.5, "recovery": 1.2, "interval": 0.5, "speed": 18.0, "width": 1.2, "damage": 14.0,
				# 두 번째 돌진은 불길을 남긴다. 벽이나 기둥에 부딪히면 잠시 멈춘다
				"wall_stun": 1.6, "trail": {"radius": 0.85, "time": 2.4, "interval": 0.5, "damage": 3.0}}, # 자체
			{"type": "fan", "start": 3.0, "windup": 0.85, "active": 0.15, "recovery": 1.1, "interval": 5.0, "range": 3.4, "angle": 360.0, "damage": 15.0, "unblockable": true}, # 자체
			{"type": "leap", "start": 14.0, "min": 3.0, "windup": 1.0, "active": 0.4, "recovery": 1.2, "interval": 7.0, "radius": 3.0, "damage": 18.0, "unblockable": true, "rage": {"then": 8, "recovery": 0.3}}, # 자체
			# 칼날을 펴고 돌며 쫓아온다. 끝나면 어지러워 멈춘다
			{"type": "whirl", "start": 9.0, "windup": 0.9, "active": 2.8, "recovery": 0.6, "interval": 10.0, "range": 2.2, "speed": 4.6, "again": 0.8, "dizzy": 1.8, "damage": 11.0, "rage": {"speed": 5.4, "range": 2.6}},
			# 7, 8: 광폭화한 뒤에 이어지는 것. 세 번째 베기는 한 바퀴, 두 번째 뛰어내리기는 곧바로
			{"type": "fan", "chained": true, "windup": 0.6, "active": 0.15, "recovery": 1.1, "interval": 0.5, "range": 3.6, "angle": 360.0, "damage": 15.0, "unblockable": true}, # 자체
			{"type": "leap", "chained": true, "windup": 0.8, "active": 0.4, "recovery": 1.2, "interval": 0.5, "radius": 3.0, "damage": 18.0, "unblockable": true}], # 자체
		"open": [0, 2, 4], "phases": [{"at": 0.75, "summon": {"robot": 2}}, {"at": 0.5, "rage": true, "attacks": [0, 2, 4, 5, 6], "speed_mul": 1.15}, {"at": 0.25, "summon": {"sawbug": 4}}]},
	"raider_blue": {"title": "하늘을 가로막은 푸른 저격수", "name": "지즈 강습 기체 · 푸른", "hp": 1500.0, "speed": 3.2, "radius": 1.1, "keep": 8.0, "rest": 0.8, "height": 2.4,
		"color": Color(0.15, 0.35, 0.85), "shape": "box", "tags": ["machine"],
		"parts": [{"s": "ring", "size": Vector3(1.8, 0, 0), "at": Vector3(0, 2.7, 0), "c": Color(0.4, 0.8, 1.0)},
			{"s": "cylinder", "size": Vector3(0.3, 1.4, 0), "at": Vector3(-1.2, 2.0, -0.4), "c": Color(0.6, 0.85, 1.0)},
			{"s": "cylinder", "size": Vector3(0.3, 1.4, 0), "at": Vector3(1.2, 2.0, -0.4), "c": Color(0.6, 0.85, 1.0)}],
		# 멀리서 겨누고, 다가가면 순간 이동으로 물러난다
		"attacks": [{"type": "beam", "start": 18.0, "windup": 0.85, "active": 0.25, "recovery": 0.2, "interval": 2.4, "length": 20.0, "width": 0.45, "damage": 13.0, "then": 1}, # 자체
			{"type": "beam", "chained": true, "windup": 0.6, "active": 0.25, "recovery": 0.9, "interval": 0.5, "length": 20.0, "width": 0.45, "damage": 13.0}, # 자체
			{"type": "shot", "start": 16.0, "windup": 0.7, "active": 0.6, "recovery": 0.8, "interval": 5.0, "count": 5, "spread": 60.0, "volley": 3, "speed": 9.0, "damage": 8.0, "rage": {"count": 7, "spread": 84.0}}, # 자체
			{"type": "blink", "start": 5.0, "windup": 0.5, "active": 0.1, "recovery": 0.4, "interval": 6.0, "distance": 7.0}, # 자체
			# 도는 십자 광선
			{"type": "beam", "start": 14.0, "windup": 1.0, "active": 3.0, "recovery": 1.4, "interval": 9.0, "length": 40.0, "width": 0.35, "arms": 4, "sweep": 42.0, "again": 0.9, "damage": 14.0, "unblockable": true,
				"rage": {"turns": [[44.0, 1.9], [0.0, 0.6], [-44.0, 1.9]]}}, # 자체
			# 소용돌이처럼 퍼지는 탄
			{"type": "shot", "start": 16.0, "windup": 0.9, "active": 2.4, "recovery": 1.0, "interval": 9.0, "count": 3, "spread": 360.0, "volley": 9, "twist": 14.0, "speed": 6.5, "range": 18.0, "damage": 8.0, "rage": {"count": 4}}], # 자체
		# 절반부터 위성 둘이 방을 광선으로 가른다. 하나만 부숴도 끊어진다
		"open": [0, 2, 3], "phases": [{"at": 0.75, "summon": {"drone": 2}}, {"at": 0.5, "rage": true, "attacks": [0, 2, 3, 4, 5], "summon": {"satellite": 2}, "around": true}, {"at": 0.25, "summon": {"satellite": 2, "drone": 1}, "around": true}]},
	"raider_green": {"title": "무너진 거리에 뿌리내린 초록 포대", "name": "지즈 강습 기체 · 초록", "hp": 1750.0, "speed": 2.2, "radius": 1.2, "keep": 6.0, "rest": 0.9, "height": 2.0,
		"color": Color(0.15, 0.6, 0.3), "shape": "cylinder", "tags": ["machine"],
		"parts": [{"s": "sphere", "size": Vector3(0.7, 0, 0), "at": Vector3(-1.1, 2.1, -0.3), "c": Color(0.55, 0.85, 0.2)},
			{"s": "sphere", "size": Vector3(0.7, 0, 0), "at": Vector3(1.1, 2.1, -0.3), "c": Color(0.55, 0.85, 0.2)},
			{"s": "cylinder", "size": Vector3(0.45, 1.6, 0), "at": Vector3(0, 2.1, 0.6), "c": Color(0.1, 0.3, 0.15), "rot": Vector3(90, 0, 0)}],
		# 느리게 걸으며 포격한다. 떨어뜨린 잔해는 충격파를 막는 기둥이 된다
		"attacks": [{"type": "bomb", "start": 16.0, "windup": 0.8, "active": 0.2, "recovery": 1.0, "interval": 4.0, "count": 3, "scatter": 3.5, "radius": 1.6, "fuse": 1.0, "damage": 12.0, "rage": {"count": 5, "scatter": 4.5}}, # 자체
			{"type": "raise", "start": 16.0, "windup": 0.7, "active": 0.1, "recovery": 0.7, "interval": 9.0, "count": 3, "scatter": 7.0, "radius": 1.4, "fuse": 1.0, "size": 0.85, "damage": 12.0}, # 자체
			{"type": "ring", "start": 14.0, "windup": 1.0, "active": 2.4, "count": 2, "rage": {"count": 3, "active": 3.6}, "recovery": 1.2, "interval": 8.0, "damage": 12.0, "limit": 20.0, "unblockable": true}, # 자체
			{"type": "fan", "start": 3.2, "windup": 0.8, "active": 0.15, "recovery": 1.0, "interval": 2.5, "range": 3.4, "angle": 140.0, "damage": 15.0}, # 자체
			# 오염 포격
			{"type": "bomb", "start": 16.0, "windup": 0.9, "active": 0.2, "recovery": 1.3, "interval": 9.0, "count": 6, "scatter": 5.5, "radius": 1.6, "fuse": 1.1, "damage": 12.0, # 자체
				"pool": {"radius": 1.6, "time": 3.0, "interval": 0.5, "damage": 3.0}}, # 자체
			# 방을 줄지어 때리는 융단 포격. 다음 번에는 앞에서 비어 있던 줄을 때린다
			{"type": "lanes", "start": 18.0, "windup": 1.1, "active": 0.2, "recovery": 1.2, "interval": 11.0, "width": 0.85, "step": 3.8, "count": 3, "beat": 1.2, "damage": 13.0, "rage": {"count": 5, "turn": 45.0}}, # 자체
			{"type": "mine", "start": 16.0, "windup": 0.7, "active": 0.1, "recovery": 0.8, "interval": 10.0, "count": 4, "scatter": 5.0, "radius": 1.6, "near": 0.9, "life": 10.0, "fuse": 1.2, "damage": 12.0, "unblockable": true}], # 자체
		"open": [0, 1, 2, 3], "phases": [{"at": 0.75, "attacks": [0, 1, 2, 3, 6], "summon": {"turret": 1}}, {"at": 0.5, "rage": true, "attacks": [0, 1, 2, 3, 4, 5, 6]}, {"at": 0.25, "summon": {"turret": 1, "robot": 2}}]},

	# 방 밖의 바다에서 머리만 내밀어 싸운다(scripts/foes/leviathan.gd)
	"leviathan": {"title": "바다 밑에서 섬을 감아 조이는 거대한 뱀", "name": "폭풍의 해룡", "hp": 1750.0, "speed": 0.0, "radius": 1.3, "rest": 0.7, "height": 4.0,
		"color": Color(0.13, 0.46, 0.55), "shape": "box", "tags": [], "script": "res://scripts/foes/leviathan.gd", "tails": 2,
		"attacks": [{"type": "slam", "start": 13.0, "windup": 0.95, "active": 0.2, "recovery": 2.3, "interval": 5.0, "length": 9.0, "width": 1.5, "daze": 1.8, "damage": 18.0, "rage": {"recovery": 0.5, "then": 8}}, # 자체
			# 물줄기로 훑는다
			{"type": "beam", "start": 18.0, "windup": 1.0, "active": 1.5, "recovery": 1.0, "interval": 6.0, "length": 40.0, "width": 0.6, "sweep": 42.0, "again": 0.9, "damage": 14.0, "rage": {"active": 3.0, "turns": [[44.0, 1.4], [0.0, 0.5], [-44.0, 1.9]]}}, # 자체
			{"type": "fan", "start": 4.4, "windup": 0.7, "active": 0.15, "recovery": 1.1, "interval": 2.0, "range": 4.4, "angle": 130.0, "damage": 14.0}, # 자체
			# 바위를 뱉는다. 해일을 피할 곳이 된다
			{"type": "raise", "start": 18.0, "windup": 0.7, "active": 0.1, "recovery": 0.6, "interval": 10.0, "count": 3, "scatter": 7.0, "radius": 1.5, "fuse": 1.0, "size": 0.9, "damage": 12.0}, # 자체
			{"type": "tide", "start": 18.0, "windup": 1.2, "active": 0.2, "recovery": 1.4, "interval": 12.0, "speed": 7.0, "damage": 14.0, "unblockable": true}, # 자체
			{"type": "tide", "start": 18.0, "windup": 1.2, "active": 0.2, "recovery": 1.6, "interval": 14.0, "speed": 7.0, "count": 2, "damage": 14.0, "unblockable": true}, # 자체
			{"type": "bomb", "start": 18.0, "windup": 0.8, "active": 0.2, "recovery": 0.8, "interval": 7.0, "count": 5, "scatter": 5.0, "radius": 1.6, "fuse": 1.0, "damage": 12.0, "rage": {"count": 7}}, # 자체
			# 7: 발밑에 소용돌이
			{"type": "pull", "start": 18.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 10.0, "damage": 12.0, "tone": Color(0.35, 0.8, 1.0), "unblockable": true},
			# 8: 광폭화한 뒤 곧바로 한 번 더 내리찍는다
			{"type": "slam", "chained": true, "windup": 0.7, "active": 0.2, "recovery": 2.3, "interval": 0.5, "length": 9.0, "width": 1.5, "daze": 1.8, "damage": 18.0}], # 자체
		"open": [0, 1, 2, 3], "phases": [{"at": 0.66, "attacks": [0, 1, 2, 3, 4, 7], "summon": {"crab": 1}}, {"at": 0.5, "rage": true}, {"at": 0.33, "attacks": [0, 1, 2, 3, 5, 6, 7]}]},
	# 해룡의 꼬리: 머리와 다른 쪽에서 솟아 따로 부서진다(scripts/foes/tail.gd)
	"leviathan_tail": {"name": "해룡의 꼬리", "hp": 330.0, "speed": 0.0, "radius": 0.95, "rest": 1.8, "height": 3.0,
		"color": Color(0.13, 0.46, 0.55), "shape": "box", "tags": [], "script": "res://scripts/foes/tail.gd",
		# 내리치기, 둘레 휩쓸기, 물결 부르기, 줄지어 솟는 물기둥
		"attacks": [{"type": "slam", "start": 11.0, "windup": 0.95, "active": 0.2, "recovery": 1.7, "interval": 4.0, "length": 7.5, "width": 1.1, "daze": 1.4, "damage": 12.0}, # 자체
			{"type": "fan", "start": 4.6, "windup": 0.8, "active": 0.15, "recovery": 1.1, "interval": 3.0, "range": 4.4, "angle": 200.0, "damage": 11.0}, # 자체
			{"type": "tide", "start": 22.0, "windup": 1.3, "active": 0.2, "recovery": 1.4, "interval": 18.0, "speed": 6.0, "damage": 11.0, "unblockable": true}, # 자체
			{"type": "march", "start": 16.0, "min": 3.0, "windup": 0.9, "active": 0.1, "recovery": 1.1, "interval": 6.0, "count": 8, "gap": 1.7, "step": 0.13, "radius": 1.0, "damage": 9.0, "plume": Color(0.45, 0.8, 1.0, 0.9), "rage": {"arms": 3, "spread": 32.0}}], # 자체
		"phases": [{"at": 0.5, "rage": true}]},
	"serpent_mystic": {"title": "물뱀을 부려 바다를 가두는 수색자", "name": "요르문간드르 신비술사", "hp": 2300.0, "speed": 2.6, "radius": 0.9, "keep": 5.0, "rest": 1.0, "height": 2.6,
		"color": Color(0.1, 0.5, 0.55), "shape": "cylinder", "tags": [],
		"parts": [{"s": "sphere", "size": Vector3(0.6, 0, 0), "at": Vector3(0, 3.0, 0), "c": Color(0.8, 0.95, 0.9)},
			{"s": "ring", "size": Vector3(1.6, 0, 0), "at": Vector3(0, 1.4, 0), "c": Color(0.3, 0.9, 1.0)},
			{"s": "box", "size": Vector3(0.12, 3.2, 0.12), "at": Vector3(1.1, 1.6, 0.3), "c": Color(0.95, 0.85, 0.4)}],
		"attacks": [{"type": "shot", "start": 14.0, "windup": 0.7, "active": 0.5, "recovery": 0.9, "interval": 2.5, "count": 3, "spread": 80.0, "volley": 2, "homing": 70.0, "speed": 7.0, "range": 16.0, "damage": 9.0, "rage": {"volley": 3, "active": 0.9}}, # 자체
			# 물뱀이 바닥을 기며 쫓아온다. 옆으로 돌면 지나친다
			{"type": "snake", "start": 16.0, "windup": 0.8, "active": 0.2, "recovery": 1.1, "interval": 7.0, "count": 1, "speed": 5.6, "life": 4.6, "bend": 95.0, "damage": 12.0}, # 자체
			# 벽 끝에서 차오른 물이 방을 가로지른다
			{"type": "tide", "start": 16.0, "windup": 1.2, "active": 0.2, "recovery": 1.2, "interval": 10.0, "speed": 6.0, "damage": 12.0, "unblockable": true, "rage": {"count": 2, "speed": 6.8}}, # 자체
			{"type": "fan", "start": 3.0, "windup": 0.8, "active": 0.15, "recovery": 1.0, "interval": 3.0, "range": 3.2, "angle": 150.0, "damage": 14.0}, # 자체
			# 방 전체에 물이 차오른다. 밝게 솟은 원 위에 올라선다
			{"type": "safe", "start": 20.0, "windup": 1.7, "active": 0.2, "recovery": 1.4, "interval": 14.0, "count": 2, "radius": 1.9, "damage": 15.0, "unblockable": true}, # 자체
			# 5: 물뱀 두 마리
			{"type": "snake", "start": 16.0, "windup": 0.9, "active": 0.2, "recovery": 1.3, "interval": 9.0, "count": 2, "rage": {"count": 3}, "speed": 5.4, "life": 4.6, "bend": 90.0, "damage": 12.0},
			# 6: 광폭화한 뒤 다른 공격 사이에 떨어지는 물방울
			{"type": "bomb", "chained": true, "count": 3, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 10.0}], # 자체
		"storm": [9.1, 6], "open": [0, 1, 2, 3], "phases": [{"at": 0.66, "attacks": [0, 1, 2, 3, 4], "summon": {"serpent_head": 3}, "around": true, "invuln": true}, {"at": 0.5, "rage": true}, {"at": 0.33, "attacks": [0, 2, 3, 4, 5], "summon": {"serpent_head": 6}, "around": true, "invuln": true}]},
	"serpent_head": {"name": "물뱀 머리", "swims": true, "hp": 170.0, "speed": 0.0, "radius": 0.65, "rest": 1.0, "height": 1.3,
		"color": Color(0.2, 0.75, 0.5), "shape": "cylinder", "tags": [], "immovable": true, "ranged": true,
		"parts": [{"s": "box", "size": Vector3(0.9, 0.5, 1.2), "at": Vector3(0, 1.5, 0.3), "c": Color(0.25, 0.85, 0.55)},
			{"s": "sphere", "size": Vector3(0.14, 0, 0), "at": Vector3(-0.3, 1.85, 0.6), "c": Color(1.0, 0.9, 0.2)},
			{"s": "sphere", "size": Vector3(0.14, 0, 0), "at": Vector3(0.3, 1.85, 0.6), "c": Color(1.0, 0.9, 0.2)}],
		"attacks": [{"type": "shot", "start": 12.0, "min": 2.5, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 4.0, "speed": 8.0, "damage": 9.0}, # 자체
			{"type": "fan", "start": 2.4, "windup": 0.7, "active": 0.15, "recovery": 0.8, "interval": 2.5, "range": 2.6, "angle": 120.0, "damage": 12.0}, # 자체
			# 두 머리가 서로를 향해 물줄기를 뿜어 방을 가른다
			{"type": "link", "start": 20.0, "windup": 1.0, "active": 2.4, "recovery": 0.9, "interval": 8.0, "reach": 14.0, "most": 1, "width": 0.35, "tone": Color(0.4, 0.9, 1.0), "again": 0.9, "damage": 10.0}]}, # 자체

	# 묘목을 심어 스스로를 돌본다. 묘목이 다 자라기 전에 베어야 한다
	"elder_treant": {"title": "숲을 떠나지 않은 오래된 파수목", "name": "파수목", "hp": 3800.0, "speed": 1.5, "radius": 1.3, "keep": 3.0, "rest": 0.56, "height": 3.6, "turn": 120.0,
		"color": Color(0.38, 0.27, 0.18), "shape": "cylinder", "tags": [],
		"parts": [{"s": "sphere", "size": Vector3(1.5, 0, 0), "at": Vector3(0, 3.8, 0), "c": Color(0.3, 0.55, 0.22)}],
		"attacks": [{"type": "slam", "start": 7.5, "windup": 0.9, "active": 0.2, "recovery": 1.6, "interval": 4.0, "length": 7.5, "width": 1.3, "daze": 1.4, "damage": 28.5}, # 자체
			# 뿌리가 세 갈래로 줄지어 솟는다
			{"type": "march", "start": 15.0, "min": 3.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 5.0, "count": 8, "gap": 1.7, "step": 0.13, "radius": 1.0, "arms": 3, "rage": {"arms": 5}, "spread": 34.0, "damage": 20.5, "plume": Color(0.5, 0.36, 0.2, 0.9)}, # 자체
			{"type": "fan", "start": 3.6, "windup": 0.85, "active": 0.15, "recovery": 1.1, "interval": 4.5, "range": 4.0, "angle": 360.0, "damage": 22.0, "unblockable": true}, # 자체
			# 방의 너비만 한 통나무를 굴린다. 하나마다 다른 벽에서 온다. 빈틈으로 비켜선다
			{"type": "logs", "start": 20.0, "windup": 1.1, "recovery": 1.0, "interval": 14.0, "mix": true, "count": 3, "beat": 1.9, "speed": 6.5, "gap": 3.6, "damage": 20.5, "unblockable": true}, # 자체
			{"type": "summon", "start": 20.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 15.0, "kinds": {"sapling": 2}, "alive_max": 1}, # 자체
			# 통나무가 다섯 번 잇달아 굴러온다
			{"type": "logs", "start": 20.0, "windup": 1.1, "recovery": 1.3, "interval": 17.0, "mix": true, "count": 5, "beat": 1.65, "speed": 7.0, "gap": 3.4, "damage": 20.5, "unblockable": true}, # 자체
			# 덩굴에 맞으면 끌려가고 곧바로 팔이 온다
			{"type": "shot", "start": 13.0, "min": 4.0, "windup": 0.9, "active": 0.1, "recovery": 0.4, "interval": 6.0, "count": 3, "rage": {"count": 5, "spread": 64.0}, "spread": 36.0, "speed": 15.0, "size": 0.32, "range": 13.0, "aim": 11.0, "reel": 5.0, "damage": 13.0, "then": 7}, # 자체
			{"type": "fan", "chained": true, "windup": 0.7, "active": 0.15, "recovery": 1.1, "interval": 0.5, "range": 4.2, "angle": 150.0, "damage": 24.0},
			# 8: 가운데로 가서 사람마다 발밑에 꽃을 틔운다. 터진 자리에는 점점 넓어지는 독이 오래 남는다
			{"type": "bloomfall", "start": 24.0, "windup": 1.1, "active": 0.1, "recovery": 1.1, "interval": 12.0, "radius": 2.0, "fuse": 1.1, "damage": 22.0, "unblockable": true,
				"pool": {"radius": 1.3, "wide": 3.3, "time": 11.0, "interval": 0.6, "damage": 4.5}, "rage": {"count": 2}}, # 자체
			# 9: 방 밖에서 나무 기둥이 맵 전체를 꿰뚫는다. 광폭화하면 다른 공격 사이에도 섞인다(통나무와는 겹치지 않는다)
			{"type": "pierce", "start": 24.0, "windup": 0.9, "recovery": 1.2, "interval": 12.0, "count": 2, "step": 6.0, "waves": 2, "beat": 1.3, "width": 1.15, "damage": 24.0, "unblockable": true, "rage": {"waves": 3}}, # 자체
			{"type": "pierce", "chained": true, "count": 1, "width": 1.15, "damage": 24.0, "unblockable": true}], # 자체
		"storm": [8.4, 10], "open": [0, 1, 2, 3, 8], "phases": [{"at": 0.66, "attacks": [0, 1, 2, 3, 4, 6, 8, 9], "summon": {"sapling": 2}, "around": true}, {"at": 0.5, "rage": true}, {"at": 0.33, "attacks": [0, 1, 2, 4, 5, 6, 8, 9], "summon": {"mandrake": 2}, "around": true, "speed_mul": 1.2}]},
	# 낙인과 빛의 심판으로 방을 가른다
	"grand_inquisitor": {"title": "숲을 태우러 온 황제교의 대심문관", "name": "대심문관", "hp": 3700.0, "speed": 3.0, "radius": 0.85, "keep": 5.0, "rest": 0.62, "height": 2.6,
		"color": Color(0.9, 0.86, 0.74), "shape": "capsule", "tags": [],
		"parts": [{"s": "ring", "size": Vector3(0.9, 0, 0), "at": Vector3(0, 3.0, 0), "c": Color(1.0, 0.8, 0.3)},
			{"s": "box", "size": Vector3(0.12, 3.0, 0.12), "at": Vector3(1.0, 1.5, 0.3), "c": Color(0.95, 0.8, 0.35)}],
		"attacks": [{"type": "brand", "start": 18.0, "windup": 1.1, "active": 0.2, "recovery": 1.0, "interval": 6.0, "radius": 1.9, "count": 3, "rage": {"count": 5}, "gap": 1.5, "step": 0.16, "arm": 0.8, "damage": 22.0}, # 자체
			# 사슬에 매단 향로를 휘두른다. 멀어졌다가 돌아온다
			{"type": "censer", "start": 8.0, "windup": 0.8, "active": 3.0, "recovery": 1.0, "interval": 6.0, "count": 3, "rage": {"count": 4, "spin": 145.0}, "near": 1.8, "range": 6.2, "size": 0.6, "spin": 125.0, "again": 0.8, "damage": 16.5}, # 자체
			{"type": "fan", "start": 3.4, "windup": 0.7, "active": 0.15, "recovery": 0.25, "interval": 2.5, "range": 3.8, "angle": 130.0, "damage": 19.5, "then": 3}, # 자체
			{"type": "march", "chained": true, "windup": 0.6, "active": 0.1, "recovery": 1.1, "interval": 0.5, "count": 7, "rage": {"arms": 3, "spread": 40.0}, "gap": 1.6, "step": 0.11, "radius": 0.95, "damage": 19.5, "plume": Color(1.0, 0.78, 0.35, 0.9)}, # 자체
			# 4: 빛의 감옥이 조여든다. 돌고 있는 빈틈으로 빠져나간다
			{"type": "cage", "start": 16.0, "windup": 1.0, "active": 3.0, "recovery": 1.1, "interval": 9.0, "radius": 5.2, "inner": 1.5, "gap": 72.0, "rage": {"spin": 40.0, "active": 2.6}, "spin": 26.0, "damage": 22.0, "unblockable": true}, # 자체
			# 5: 심판의 저울. 방의 반을 태우고, 이어서 나머지 반을 태운다
			{"type": "verdict", "start": 20.0, "windup": 1.3, "active": 0.2, "recovery": 1.4, "interval": 13.0, "count": 2, "beat": 1.8, "damage": 26.0, "unblockable": true}, # 자체
			{"type": "verdict", "start": 20.0, "windup": 1.3, "active": 0.2, "recovery": 1.6, "interval": 13.0, "count": 4, "beat": 1.6, "damage": 26.0, "unblockable": true},
			# 7: 하늘에서 줄지어 꽂히는 빛의 창. 번마다 직각으로 꺾인다. 8: 광폭화한 뒤 다른 공격 사이에 떨어지는 불씨
			{"type": "lanes", "start": 20.0, "windup": 1.0, "active": 0.2, "recovery": 1.2, "interval": 12.0, "width": 0.85, "step": 4.0, "count": 3, "beat": 1.3, "turn": 90.0, "damage": 22.0, "unblockable": true, "rage": {"count": 5, "turn": 45.0}}, # 자체
			{"type": "bomb", "chained": true, "count": 3, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 19.5}, # 자체
			# 9: 칙령. 명을 어긴 사람의 발밑에 빛이 떨어진다. 10: 화형대를 세운다. 그의 쪽으로 쓰러뜨리면 스스로 깔린다
			{"type": "edict", "start": 20.0, "windup": 1.0, "recovery": 1.0, "interval": 9.0, "each": 3.2, "beat": 0.5, "near": 4.4, "far": 5.8, "radius": 1.3, "fuse": 0.7, "damage": 19.5, "unblockable": true, "rage": {"count": 2, "each": 2.7}}, # 자체
			{"type": "summon", "start": 20.0, "windup": 0.8, "active": 0.1, "recovery": 0.7, "interval": 14.0, "kinds": {"pyre": 2}, "alive_max": 1, "aside": 3.6, "cry": ["불을 놓아라!", "화형대를 대심문관 쪽으로 쓰러뜨리면 그가 깔립니다"]}], # 자체
		"storm": [9.8, 8], "open": [0, 1, 2, 9], "phases": [{"at": 0.66, "attacks": [1, 2, 4, 5, 9, 10]}, {"at": 0.5, "rage": true}, {"at": 0.33, "attacks": [0, 1, 6, 7, 9, 10], "summon": {"inquisitor": 2}, "around": true}]},

	"pack_spear": {"title": "피 냄새를 쫓는 흡혈종 용병대", "name": "블러드팩 창잡이", "hp": 2450.0, "speed": 3.2, "radius": 0.8, "keep": 4.0, "rest": 0.75, "height": 2.2,
		"color": Color(0.7, 0.55, 0.15), "shape": "capsule", "tags": [], "script": "res://scripts/foes/pack_mate.gd", "mate": "pack_axe", "lead": true,
		"front": 0.2, "turn": 120.0, "open_recovery": true,
		"parts": [{"s": "cylinder", "size": Vector3(0.08, 3.4, 0), "at": Vector3(0.95, 1.4, 0.6), "c": Color(0.95, 0.95, 1.0), "rot": Vector3(90, 0, 0)},
			{"s": "box", "size": Vector3(1.4, 1.6, 0.18), "at": Vector3(-0.2, 1.1, 0.95), "c": Color(0.55, 0.1, 0.1)}],
		"attacks": [{"type": "shot", "start": 14.0, "min": 3.0, "windup": 0.8, "active": 0.1, "recovery": 1.0, "interval": 3.0, "speed": 18.0, "size": 0.3, "aim": 12.0, "look": "spear", "damage": 21.0}, # 자체
			{"type": "fan", "start": 3.4, "windup": 0.7, "active": 0.15, "recovery": 1.0, "interval": 2.0, "range": 3.8, "angle": 60.0, "damage": 20.0}, # 자체
			# 50%부터 셋 중 하나(번개, 파도, 서리를 흉내낸 지원)
			{"type": "bomb", "start": 14.0, "windup": 0.6, "active": 0.2, "recovery": 0.8, "interval": 7.0, "count": 4, "scatter": 3.5, "radius": 1.4, "fuse": 0.9, "damage": 17.5}, # 자체
			{"type": "ring", "start": 12.0, "windup": 1.0, "active": 0.1, "recovery": 1.0, "interval": 7.0, "damage": 18.5, "unblockable": true}, # 자체
			{"type": "shot", "start": 14.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 7.0, "count": 8, "spread": 360.0, "speed": 8.5, "damage": 13.0}, # 자체
			# 5: 도끼잡이와 자신을 사슬로 잇는다. 6: 던진 창이 되돌아온다(짝을 잃은 뒤)
			{"type": "link", "start": 16.0, "kind": "pack_axe", "windup": 0.9, "active": 3.0, "recovery": 0.7, "interval": 10.0, "reach": 14.0, "most": 1, "width": 0.3, "tone": Color(0.95, 0.35, 0.4), "style": "cord", "again": 0.9, "damage": 14.5}, # 자체
			{"type": "shot", "start": 14.0, "windup": 0.7, "active": 0.1, "recovery": 0.9, "interval": 4.0, "count": 3, "spread": 50.0, "speed": 14.0, "size": 0.4, "back": 9.0, "look": "spear", "range": 20.0, "damage": 16.0},
			# 7~10: 협공에서만 쓴다. 사슬로 묶기, 탄막, 엇갈린 돌진, 던져져서 내리꽂기
			{"type": "leash", "id": "leash", "chained": true, "windup": 0.95, "active": 4.6, "recovery": 1.2, "interval": 0.5, "range": 7.5, "inner": 3.6, "snap": 0.06, "damage": 6.5, "status": {"id": "leash", "power": 0.0}, "unblockable": true}, # 자체
			{"type": "shot", "id": "barrage", "chained": true, "windup": 0.8, "active": 4.2, "recovery": 1.4, "interval": 0.5, "count": 5, "spread": 360.0, "volley": 15, "twist": 13.0, "speed": 9.0, "speeds": [9.0, 6.5], "range": 20.0, "damage": 12.0, "rage": {"count": 6}}, # 자체
			{"type": "charge", "id": "cross", "chained": true, "windup": 0.75, "active": 0.8, "recovery": 0.8, "interval": 0.5, "speed": 17.0, "width": 0.9, "damage": 20.0}, # 자체
			{"type": "leap", "id": "toss", "chained": true, "windup": 0.8, "active": 0.6, "recovery": 1.3, "interval": 0.5, "radius": 3.0, "damage": 24.0, "unblockable": true}], # 자체
		"open": [0, 1, 5], "support": [2, 3, 4], "alone": [6], "phases": [{"at": 0.5, "rage": true}]},
	"pack_axe": {"title": "피 냄새를 쫓는 흡혈종 용병대", "name": "블러드팩 도끼잡이", "hp": 3200.0, "speed": 3.0, "radius": 1.0, "keep": 2.0, "rest": 0.8, "height": 2.2,
		"color": Color(0.55, 0.12, 0.45), "shape": "box", "tags": [], "script": "res://scripts/foes/pack_mate.gd", "mate": "pack_spear", "open": [0, 1, 2, 3], "alone": [4], "phases": [{"at": 0.5, "rage": true}],
		"parts": [{"s": "box", "size": Vector3(0.16, 0.16, 1.8), "at": Vector3(1.3, 1.3, 0.5), "c": Color(0.4, 0.25, 0.15)},
			{"s": "box", "size": Vector3(0.9, 0.15, 0.7), "at": Vector3(1.3, 1.3, 1.3), "c": Color(0.85, 0.85, 0.9)},
			{"s": "sphere", "size": Vector3(0.45, 0, 0), "at": Vector3(0, 2.6, 0), "c": Color(0.8, 0.5, 0.4)}],
		"attacks": [{"type": "charge", "start": 16.0, "min": 3.0, "windup": 1.0, "active": 1.0, "recovery": 0.9, "interval": 5.0, "speed": 15.0, "width": 1.1, "wall_stun": 2.0, "breaks": 2.4, "damage": 26.5, "unblockable": true}, # 자체
			{"type": "fan", "start": 3.0, "windup": 0.75, "active": 0.15, "recovery": 1.1, "interval": 1.8, "range": 3.2, "angle": 130.0, "damage": 24.0}, # 자체
			{"type": "leap", "start": 9.0, "min": 3.0, "windup": 0.9, "active": 0.4, "recovery": 1.2, "interval": 6.0, "radius": 2.4, "damage": 24.0}, # 자체
			# 3: 던진 도끼가 벽에 튕기며 길을 따라 난다. 4: 바닥을 갈라 사방으로 돌기둥을 보낸다(짝을 잃은 뒤)
			{"type": "ricochet", "start": 16.0, "windup": 1.0, "recovery": 1.5, "interval": 9.0, "legs": 5, "speed": 15.0, "width": 0.6, "reach": 42.0, "breaks": true, "damage": 18.5}, # 자체
			{"type": "march", "start": 12.0, "windup": 0.9, "active": 0.1, "recovery": 1.1, "interval": 6.0, "count": 6, "gap": 1.7, "step": 0.13, "radius": 0.95, "arms": 6, "spread": 60.0, "damage": 18.5, "plume": Color(0.95, 0.4, 0.5, 0.85)},
			# 5~7: 협공에서만 쓴다. 주고받는 망치, 묶인 사람에게 돌진, 엇갈린 돌진
			{"type": "volley", "id": "volley", "chained": true, "windup": 0.9, "recovery": 1.2, "interval": 0.5, "legs": 4, "speed": 16.0, "width": 0.6, "reach": 34.0, "far": 9.0, "returns": 2, "breaks": true, "damage": 18.5, "rage": {"returns": 4}}, # 자체
			{"type": "charge", "id": "rush", "chained": true, "windup": 0.8, "active": 0.85, "recovery": 0.5, "interval": 0.5, "speed": 17.0, "width": 1.0, "breaks": 1.6, "damage": 22.5}, # 자체
			{"type": "charge", "id": "cross", "chained": true, "windup": 0.75, "active": 0.8, "recovery": 0.8, "interval": 0.5, "speed": 17.0, "width": 1.0, "breaks": 1.6, "damage": 21.0}]}, # 자체

	"light_source": {"title": "돌아가고 싶은 마음이 모여 태어난 빛", "name": "빛의 근원", "halo": true, "hp": 4900.0, "speed": 3.6, "radius": 1.0, "keep": 3.0, "rest": 0.6, "height": 2.6,
		"color": Color(0.95, 0.9, 0.7), "shape": "capsule", "tags": [],
		"parts": [{"s": "ring", "size": Vector3(1.9, 0, 0), "at": Vector3(0, 2.9, 0), "c": Color(1.0, 0.8, 0.2)},
			{"s": "box", "size": Vector3(0.18, 0.1, 2.6), "at": Vector3(1.2, 1.3, 1.0), "c": Color(1.0, 1.0, 1.0)},
			{"s": "sphere", "size": Vector3(0.35, 0, 0), "at": Vector3(-1.4, 2.4, 0), "c": Color(0.5, 0.9, 1.0)},
			{"s": "sphere", "size": Vector3(0.35, 0, 0), "at": Vector3(1.4, 2.4, 0), "c": Color(1.0, 0.5, 0.8)},
			{"s": "box", "size": Vector3(1.4, 2.0, 0.1), "at": Vector3(0, 1.4, -1.05), "c": Color(0.25, 0.2, 0.45)}],
		"attacks": [{"type": "fan", "start": 3.4, "windup": 0.6, "active": 0.15, "recovery": 0.9, "interval": 1.5, "range": 3.6, "angle": 130.0, "damage": 18.5}, # 자체
			{"type": "fan", "start": 3.4, "windup": 0.9, "active": 0.15, "recovery": 1.2, "interval": 5.0, "range": 3.8, "angle": 360.0, "damage": 22.5, "unblockable": true}, # 자체
			{"type": "shot", "start": 14.0, "windup": 0.7, "active": 0.1, "recovery": 0.9, "interval": 6.0, "count": 3, "spread": 90.0, "homing": 70.0, "speed": 6.0, "range": 18.0, "damage": 12.5}, # 자체
			{"type": "vanish", "start": 16.0, "windup": 0.5, "active": 0.9, "recovery": 1.0, "interval": 7.0, "radius": 2.2, "damage": 18.5}, # 자체
# 4~6: 3연속 베기. 2페이즈에서는 벨 때마다 탄이 함께 나간다
			{"type": "fan", "start": 4.0, "windup": 0.6, "active": 0.15, "recovery": 0.2, "interval": 3.0, "range": 3.8, "angle": 110.0, "damage": 16.0, "then": 5, "with": [[0.0, 10]]}, # 자체
			{"type": "fan", "chained": true, "windup": 0.45, "active": 0.15, "recovery": 0.2, "interval": 0.5, "range": 3.8, "angle": 110.0, "damage": 16.0, "then": 6, "with": [[0.0, 10]]}, # 자체
			{"type": "fan", "chained": true, "windup": 0.6, "active": 0.15, "recovery": 1.3, "interval": 0.5, "range": 4.2, "angle": 150.0, "damage": 24.5, "with": [[0.0, 11]]}, # 자체
			# 기절 폭탄(기절 상태 이상이 없어 큰 폭탄만)
			{"type": "bomb", "start": 14.0, "windup": 0.8, "active": 0.2, "recovery": 1.0, "interval": 6.0, "count": 5, "scatter": 5.0, "radius": 1.8, "fuse": 1.0, "damage": 16.0, "rage": {"count": 7}}, # 자체
			# 8: 도는 빛. 유도탄을 띄워 두고 왼쪽, 오른쪽, 왼쪽으로 번갈아 돈다
			{"type": "beam", "start": 14.0, "windup": 1.0, "recovery": 1.4, "interval": 12.0, "length": 40.0, "width": 0.35, "arms": 5, "rage": {"arms": 6}, "turns": [[44.0, 1.75], [0.0, 0.55], [-44.0, 1.75], [0.0, 0.55], [44.0, 1.75]], "again": 0.9, "damage": 18.5, "unblockable": true, "with": [[0.0, 12]]}, # 자체
			# 고리 사이로 유도탄이 따라온다
			{"type": "ring", "start": 14.0, "windup": 1.0, "active": 3.6, "count": 3, "recovery": 1.4, "interval": 11.0, "damage": 15.0, "unblockable": true, "with": [[0.6, 12]], "rage": {"count": 4, "active": 4.8, "with": [[0.6, 12], [2.4, 11]]}}, # 자체
			# 10~13: 다른 공격에 곁들이는 것
			{"type": "shot", "chained": true, "count": 3, "spread": 50.0, "speed": 7.5, "range": 16.0, "damage": 10.0}, # 자체
			{"type": "shot", "chained": true, "count": 10, "spread": 360.0, "speed": 6.0, "range": 16.0, "damage": 10.0}, # 자체
			{"type": "shot", "chained": true, "count": 3, "spread": 120.0, "homing": 60.0, "speed": 4.5, "range": 20.0, "damage": 10.0}, # 자체
			{"type": "bomb", "chained": true, "count": 3, "scatter": 4.0, "radius": 1.6, "fuse": 1.2, "damage": 15.0}, # 자체
			# 14: 한쪽으로 반 바퀴 넘게 돈다. 도는 동안 폭탄이 떨어진다
			{"type": "beam", "start": 14.0, "windup": 1.0, "recovery": 1.6, "interval": 14.0, "length": 40.0, "width": 0.35, "arms": 4, "turns": [[44.0, 4.6]], "again": 0.9, "damage": 18.5, "unblockable": true, "with": [[1.0, 13], [2.8, 13]]}, # 자체
			# 15: 사라졌다가 내리꽂으며 사방으로 탄을 뿌린다
			{"type": "vanish", "start": 16.0, "windup": 0.45, "active": 0.9, "recovery": 1.0, "interval": 7.0, "radius": 2.4, "damage": 18.5, "with": [[0.9, 11]], "rage": {"then": 19, "recovery": 0.2}}, # 자체
			# 16: 돌아가고 싶은 마음이 방을 채운다. 밝은 원 안에서만 버틸 수 있다
			{"type": "safe", "start": 20.0, "windup": 1.7, "active": 0.2, "recovery": 1.5, "interval": 16.0, "count": 2, "radius": 1.8, "damage": 22.5, "unblockable": true}, # 자체
			# 17: 셋으로 갈라진다. 진짜의 발밑에만 금빛 고리가 있다
			{"type": "split", "start": 16.0, "windup": 0.7, "active": 0.1, "recovery": 0.6, "interval": 17.0, "kind": "light_shade", "count": 2, "distance": 5.0}, # 자체
			{"type": "shot", "start": 16.0, "windup": 0.8, "active": 2.6, "recovery": 1.1, "interval": 12.0, "count": 4, "spread": 360.0, "volley": 9, "twist": 12.0, "speed": 6.0, "range": 16.0, "damage": 10.0},
			# 19: 광폭화한 뒤 곧바로 한 번 더 사라졌다 나타난다. 20: 다른 공격 사이에 떨어지는 빛
			{"type": "vanish", "chained": true, "windup": 0.4, "active": 0.9, "recovery": 1.1, "interval": 0.5, "radius": 2.4, "damage": 18.5, "with": [[0.9, 11]]}, # 자체
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.6, "fuse": 1.2, "damage": 15.0}, # 자체
			# 21: 빛의 유성우. 22~24: 마지막 발악에서만 쓰는 세 번의 돌진 베기. 세 번째 뒤에 크게 쉰다
			{"type": "meteors", "start": 40.0, "windup": 0.9, "recovery": 1.2, "interval": 18.0, "count": 3, "rage": {"count": 4}, "beat": 1.9, "speed": 6.4, "damage": 17.0, "unblockable": true}, # 자체
			{"type": "charge", "start": 40.0, "windup": 0.65, "active": 0.42, "recovery": 0.1, "interval": 0.3, "speed": 22.0, "width": 1.1, "damage": 16.0, "then": 23}, # 자체
			{"type": "charge", "chained": true, "windup": 0.5, "active": 0.42, "recovery": 0.1, "interval": 0.3, "speed": 22.0, "width": 1.1, "damage": 16.0, "then": 24}, # 자체
			{"type": "charge", "chained": true, "windup": 0.6, "active": 0.46, "recovery": 1.7, "interval": 0.3, "speed": 24.0, "width": 1.4, "damage": 21.5, "with": [[0.4, 11]]}], # 자체
		"phases": [], "storm": [9.1, 20],
		"bars": [{"open": [0, 1, 2, 3], "phases": [{"at": 0.7, "attacks": [0, 1, 2, 3, 18], "summon": {"mote": 4}}, {"at": 0.4, "attacks": [0, 1, 2, 3, 16, 18], "summon": {"priest": 1, "mote": 3}}]},
			# 두 번째 막대는 첫 막대의 공격을 섞어 쓴다. 이름이 바뀔 때까지 있다는 것을 알리지 않는다
			{"hp": 4900.0, "name": "빛의 근원 · 꺼지지 않는 마음", "awaken": 4.4, "sheet": "light_awake", "open": [1, 4, 7, 8, 15, 17], "phases": [{"at": 0.5, "rage": true, "attacks": [4, 8, 9, 14, 15, 16, 17, 21], "gimmick": {"type": "crumble", "first": 1.5, "every": 7.0}}]},
			# 마지막 발악: 저절로 줄어드는 막대. 버티기만 해도 끝나고, 때리면 더 빨리 끝난다
			{"hp": 1900.0, "name": "빛의 근원 · 마지막 발악", "drain": 15.0, "open": [22], "phases": [], "cry": ["마지막 발악", "빛의 껍질은 저절로 닳고, 공격하면 더 빨리 닳습니다"]}]},
}


## 아직 만들지 않은 보스는 붉은 기체로 대신해 한 판이 끊기지 않게 한다
static func find(kind: String) -> Dictionary:
	if ALL.has(kind):
		return ALL[kind]
	return ALL["raider_red"]
