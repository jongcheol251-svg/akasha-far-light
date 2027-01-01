class_name Challengers
extends RefCounted
## 챌린지 보스의 표. 형식은 Bosses와 같고 Bosses.find가 여기도 찾는다. 보스 러시에서만 나온다(run/rush.gd)
## 체력 막대가 둘이다. 첫 막대를 비우면 짧게 각성하고, 두 번째 막대에서 광폭화해 공격이 세지고 새 공격이 열린다
## 이름과 수치는 모두 임시다. 그림은 이름과 같은 도트이고, 각성하면 막대 자료의 sheet로 바뀐다. bare: 세 기체를 내보낸 동안의 뼈대(challenger.gd)

## 지역 번호 → 챌린지 보스
const OF: Array[String] = ["trinity", "emperor_crab", "forest_stag", "oni_boss", "void_god"]

const ALL := {
	# 스타폴: 붉은 기체의 칼, 푸른 기체의 광선, 초록 기체의 포격을 한 몸에 지녔다. 합체를 풀고 셋이 따로 출격하기도 한다
	"trinity": {"title": "세 기체가 하나로 합쳐진 최후의 병기", "name": "지즈 합체 기체 · 트리니티", "script": "res://scripts/foes/challenger.gd", "strike": "shell", "hp": 1700.0, "speed": 3.0, "radius": 1.5, "keep": 3.0, "rest": 0.4, "height": 4.4, "bare": "trinity_core",
		"color": Color(0.72, 0.74, 0.86), "shape": "capsule", "tags": ["machine"],
		"attacks": [{"type": "fan", "start": 4.6, "windup": 0.7, "active": 0.15, "recovery": 0.25, "interval": 2.0, "range": 4.8, "angle": 130.0, "damage": 14.0, "then": 1, "way": "붉은 대검"},
			{"type": "slam", "chained": true, "windup": 0.7, "active": 0.2, "recovery": 1.3, "interval": 0.5, "length": 8.5, "width": 1.4, "damage": 17.0, "way": "붉은 대검 내려찍기"},
			{"type": "beam", "start": 20.0, "windup": 1.0, "active": 2.6, "recovery": 1.2, "interval": 9.0, "length": 40.0, "width": 0.55, "arms": 2, "sweep": 46.0, "again": 0.9, "damage": 14.0, "unblockable": true, "way": "푸른 쌍포", "rage": {"arms": 3}},
			{"type": "bomb", "start": 18.0, "windup": 0.8, "active": 0.2, "recovery": 0.9, "interval": 6.0, "count": 6, "scatter": 5.5, "radius": 1.6, "fuse": 1.0, "damage": 12.0, "way": "초록 포격", "rage": {"count": 8}},
			# 4: 바둑판 폭격. 한 번 빈 칸은 다음 번에 떨어진다
			{"type": "beats", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.2, "interval": 9.4, "beat": 1.15, "damage": 13.0, "unblockable": true, "way": "바둑판 폭격",
				"sets": [[["checker", 4.0, 0], ["checker", 4.0, 1], ["checker", 4.0, 0]], [["checker", 4.0, 1], ["checker", 4.0, 0], ["checker", 4.0, 1]]],
				"rage": {"beat": 1.0, "sets": [[["checker", 4.0, 0], ["checker", 4.0, 1], ["disc", 0.0, 5.0], ["checker", 4.0, 1], ["checker", 4.0, 0]]]}},
			# 5: 합체를 풀고 세 기체가 차례로 훑고 지나간다
			{"type": "sortie", "start": 40.0, "count": 3, "beat": 0.6, "lead": 1.5, "width": 1.25, "active": 0.2, "recovery": 1.4, "interval": 9.4, "damage": 14.0, "unblockable": true, "way": "삼기 출격", "rage": {"count": 6, "beat": 0.55}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.45, "recovery": 1.1, "interval": 8.0, "radius": 3.6, "damage": 17.0, "unblockable": true, "way": "합체 강하", "rage": {"then": 7, "recovery": 0.3}},
			{"type": "ring", "chained": true, "windup": 0.7, "active": 0.3, "recovery": 1.3, "interval": 0.5, "damage": 12.0, "limit": 20.0, "unblockable": true, "way": "강하의 충격"},
			{"type": "bomb", "chained": true, "count": 2, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 10.0, "way": "떨어지는 포탄"},
			# 9: 세 기체가 모험가를 에워싼다. 좁아지는 삼각형 안에서 버티다가, 다시 합치려 달려들 때 가운데를 비운다
			{"type": "trine", "start": 40.0, "windup": 1.5, "recovery": 1.4, "interval": 14.4, "wide": 9.0, "tight": 5.4, "hold": 6.5, "beat": 1.2, "spin": 24.0, "away": 4.4, "shells": 1.25, "crash": 3.3, "damage": 13.0, "unblockable": true, "way": "삼각 포위망", "rage": {"tight": 4.9, "spin": 34.0, "shells": 1.2}}],
		"storm": [8.5, 8], "bars": [{"open": [0, 2, 3, 6], "phases": [{"at": 0.6, "attacks": [0, 2, 3, 4, 6, 9]}]},
			{"hp": 1900.0, "name": "트리니티 · 한계 돌파", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "trinity_2", "open": [0, 2, 4, 5, 6, 9], "phases": [{"at": 0.4, "attacks": [0, 2, 3, 4, 5, 6, 9]}]}]},

	# 오숀: 옆으로 걷는다. 집게 사이로 파고들면 안전하고, 껍데기를 벗으면 작고 빨라진다
	"emperor_crab": {"title": "심해의 주인", "name": "엠페러 킹크랩", "script": "res://scripts/foes/challenger.gd", "strike": "water", "hp": 2300.0, "speed": 3.4, "radius": 1.7, "keep": 3.5, "rest": 0.4, "height": 3.0, "sidle": true,
		"color": Color(0.8, 0.2, 0.16), "shape": "sphere", "tags": [],
		"attacks": [
			# 0: 집게 조이기. 두 집게가 양옆을 쓸어 가운데 앞길만 빈다. 이어서 앞을 찌른다
			{"type": "beats", "start": 7.0, "face": true, "windup": 0.9, "active": 0.2, "recovery": 1.1, "interval": 4.0, "beat": 0.95, "damage": 15.0, "way": "집게 조이기",
				"sets": [[["fans", 2, 130.0, 90.0, 6.5], ["fans", 1, 60.0, 0.0, 9.0]]], "rage": {"sets": [[["fans", 2, 130.0, 90.0, 7.5], ["fans", 1, 60.0, 0.0, 10.0], ["disc", 0.0, 4.6]]]}},
			{"type": "zigzag", "start": 18.0, "min": 3.0, "windup": 0.9, "recovery": 1.0, "interval": 6.0, "legs": 4, "aside": 3.6, "step": 3.0, "speed": 17.0, "width": 1.4, "damage": 14.0, "way": "옆걸음 돌진", "rage": {"legs": 6, "speed": 20.0}},
			# 2: 느린 거품이 길을 막는다
			{"type": "shot", "start": 18.0, "windup": 0.8, "active": 1.2, "recovery": 0.8, "interval": 7.0, "count": 9, "spread": 360.0, "volley": 2, "twist": 20.0, "speed": 2.6, "size": 0.5, "range": 13.0, "damage": 9.0, "way": "거품 뿜기", "rage": {"volley": 3}},
			{"type": "tide", "start": 40.0, "windup": 1.2, "active": 0.2, "recovery": 1.3, "interval": 10.8, "speed": 7.0, "damage": 14.0, "unblockable": true, "way": "심해의 해일", "rage": {"count": 2}},
			# 4: 새끼 게 떼가 방을 가로지른다. 빈 줄로 비켜선다
			{"type": "logs", "look": "crab", "start": 40.0, "windup": 1.0, "recovery": 1.0, "interval": 9.4, "count": 3, "beat": 1.7, "gap": 3.4, "speed": 7.5, "damage": 11.0, "unblockable": true, "way": "새끼 게 행진", "rage": {"count": 5, "beat": 1.5}},
			{"type": "raise", "start": 40.0, "windup": 0.7, "active": 0.1, "recovery": 0.6, "interval": 12.0, "count": 3, "scatter": 7.0, "radius": 1.5, "fuse": 1.0, "size": 0.9, "damage": 11.0, "way": "바위 뱉기"},
			{"type": "leap", "start": 18.0, "min": 3.0, "windup": 1.0, "active": 0.5, "recovery": 1.2, "interval": 8.0, "radius": 3.8, "damage": 17.0, "unblockable": true, "way": "황제의 낙하"},
			# 7: 소용돌이 네 갈래가 번갈아 솟는다
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.2, "active": 0.2, "recovery": 1.3, "interval": 10.8, "beat": 1.0, "damage": 13.0, "unblockable": true, "way": "황제의 소용돌이",
				"sets": [[["fans", 4, 44.0, 0.0, 30.0], ["fans", 4, 44.0, 45.0, 30.0], ["fans", 4, 44.0, 0.0, 30.0], ["disc", 0.0, 5.0]]]},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.5, "fuse": 1.1, "damage": 10.0, "way": "튀는 물덩이"},
			# 9: 게걸음 박자. 빈 쐐기 하나가 박자마다 옆으로 걸어간다. 게처럼 옆으로 따라 걷는다
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.3, "active": 0.2, "recovery": 1.3, "interval": 11.5, "beat": 0.95, "damage": 13.0, "unblockable": true, "way": "게걸음 박자", "cry": ["게걸음 박자", "빈 자리가 옆으로 걸어갑니다. 게처럼 옆으로 따라가세요"],
				"sets": [[["gap", 76.0, 0.0], ["gap", 76.0, 48.0], ["gap", 76.0, 96.0], ["gap", 76.0, 144.0], ["gap", 76.0, 192.0]], [["gap", 76.0, 0.0], ["gap", 76.0, -48.0], ["gap", 76.0, -96.0], ["gap", 76.0, -144.0], ["gap", 76.0, -192.0]]],
				"rage": {"beat": 0.85, "sets": [[["gap", 70.0, 0.0], ["gap", 70.0, 48.0], ["gap", 70.0, 96.0], ["gap", 70.0, 48.0], ["gap", 70.0, 0.0], ["gap", 70.0, -48.0]], [["gap", 70.0, 0.0], ["gap", 70.0, -48.0], ["gap", 70.0, -96.0], ["gap", 70.0, -144.0], ["gap", 70.0, -96.0], ["gap", 70.0, -48.0]]]}},
			# 10: 방이 바닷물에 잠긴다. 줄어드는 공기 방울을 옮겨 다닌다
			{"type": "airs", "start": 40.0, "windup": 1.6, "recovery": 1.4, "interval": 15.1, "count": 3, "radius": 1.9, "hold": 8.0, "beat": 1.35, "life": 2.9, "damage": 11.0, "unblockable": true, "way": "심해의 압력", "with": [[2.2, 8], [5.0, 8]], "rage": {"with": [[1.6, 8], [4.0, 8], [6.4, 8]], "beat": 1.35, "life": 2.5, "hold": 8.8}}],
		"storm": [9.0, 8], "bars": [{"open": [0, 1, 2, 5], "phases": [{"at": 0.6, "attacks": [0, 1, 2, 3, 4, 5, 9]}]},
			{"hp": 2600.0, "name": "엠페러 킹크랩 · 탈피", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "emperor_crab_2", "speed_mul": 1.3, "open": [0, 1, 2, 4, 6, 10], "phases": [{"at": 0.4, "attacks": [0, 1, 3, 4, 6, 7, 9, 10]}]}]},

	# 무툴루손: 숲이 어두워지면 움직이는 달빛을 따라 걷는다
	"forest_stag": {"title": "숲이 스스로를 지키려 깨운 신수", "name": "숲의 신수 케르누스", "script": "res://scripts/foes/challenger.gd", "strike": "earth", "patience": 2.0, "signs": {"first": 30.0, "every": 60.0, "order": [5, 8]}, "hp": 4300.0, "speed": 4.2, "radius": 1.3, "keep": 4.0, "rest": 0.4, "height": 4.0,
		"color": Color(0.36, 0.55, 0.46), "shape": "capsule", "tags": [],
		"attacks": [{"type": "fan", "start": 4.4, "windup": 0.65, "active": 0.15, "recovery": 0.3, "interval": 2.4, "range": 4.8, "angle": 150.0, "damage": 15.0, "then": 1, "way": "뿔 휘두르기"},
			{"type": "fan", "chained": true, "windup": 0.7, "active": 0.15, "recovery": 1.2, "interval": 0.5, "range": 4.2, "angle": 360.0, "damage": 17.0, "unblockable": true, "way": "뒷발질"},
			{"type": "charge", "start": 18.0, "min": 4.0, "windup": 0.85, "active": 0.6, "recovery": 0.2, "interval": 6.0, "speed": 22.0, "width": 1.4, "damage": 16.0, "then": 3, "way": "뿔 돌진"},
			{"type": "charge", "chained": true, "windup": 0.6, "active": 0.55, "recovery": 1.3, "interval": 0.5, "speed": 22.0, "width": 1.4, "damage": 16.0, "wall_stun": 1.4, "way": "뿔 돌진"},
			{"type": "march", "start": 15.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 6.0, "count": 8, "gap": 1.7, "step": 0.13, "radius": 1.0, "arms": 3, "spread": 44.0, "damage": 14.0, "plume": Color(0.45, 0.8, 0.4, 0.9), "way": "솟는 가시", "rage": {"arms": 6, "spread": 300.0}},
			# 5: 달빛 숲길. 도는 동안 꽃가루가 흩날린다
			{"type": "moonlit", "start": 40.0, "windup": 1.5, "hold": 7.0, "beat": 1.1, "radius": 2.5, "drift": 1.7, "away": 3.6, "recovery": 1.4, "interval": 14.4, "damage": 8.0, "unblockable": true, "way": "달빛 밖의 어둠", "turns": [0, 0, 1, 0, 0, 1], "rage": {"radius": 2.3, "drift": 2.1, "turns": [0, 1, 0, 0, 1, 0, 1], "with": [[2.4, 9], [4.8, 9]]}},
			# 6: 사슴 떼가 달려온다
			{"type": "logs", "look": "stag", "start": 40.0, "windup": 1.1, "recovery": 1.0, "interval": 9.4, "count": 3, "beat": 1.6, "gap": 3.2, "speed": 9.5, "damage": 13.0, "unblockable": true, "way": "사슴 떼의 질주", "rage": {"count": 5, "mix": true, "beat": 2.1}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.5, "recovery": 1.1, "interval": 8.0, "radius": 3.4, "damage": 17.0, "unblockable": true, "way": "신수의 도약", "rage": {"with": [[0.5, 10]]}},
			# 8: 나이테처럼 안에서 밖으로, 밖에서 안으로 뿌리가 솟는다
			{"type": "beats", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.2, "interval": 10.1, "beat": 1.0, "damage": 14.0, "unblockable": true, "way": "나이테 뿌리",
				"sets": [[["disc", 0.0, 3.4], ["disc", 3.4, 6.8], ["disc", 6.8, 30.0]], [["disc", 6.8, 30.0], ["disc", 3.4, 6.8], ["disc", 0.0, 3.4]]], "rage": {"beat": 0.9, "sets": [[["disc", 0.0, 3.4], ["disc", 3.4, 6.8], ["disc", 6.8, 30.0], ["disc", 3.4, 6.8], ["disc", 0.0, 3.4]]]}},
			{"type": "shot", "chained": true, "count": 8, "spread": 360.0, "speed": 3.6, "size": 0.28, "range": 13.0, "damage": 8.0, "way": "흩날리는 꽃가루"},
			{"type": "shot", "chained": true, "count": 12, "spread": 360.0, "speed": 5.5, "range": 14.0, "damage": 8.5, "way": "튀는 나뭇잎"},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.5, "fuse": 1.1, "damage": 11.0, "way": "떨어지는 열매"},
			# 12: 땅속의 뿔이 마디마다 꺾이고 갈라진다. 다음 마디는 앞 마디가 솟을 때에야 보인다
			{"type": "antler", "start": 40.0, "windup": 1.3, "recovery": 1.0, "interval": 9.4, "rounds": 2, "lead": 1.25, "step": 0.56, "long": [3.0, 2.7, 2.4, 2.2, 2.0, 1.9, 1.8, 1.7], "fork": 34.0, "loose": 16.0, "turn": 62.0, "most": 6, "width": 0.6, "damage": 10.1, "unblockable": true, "way": "뿔이 자라는 길", "rage": {"with": [[1.0, 11], [4.4, 11]], "trunks": 3, "most": 5, "lead": 1.15, "step": 0.52}}],
		"storm": [9.0, 11], "bars": [{"open": [0, 2, 7, 12], "phases": [{"at": 0.6, "attacks": [0, 2, 4, 7, 12]}]},
			{"hp": 4900.0, "name": "케르누스 · 만월의 뿔", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "forest_stag_2", "open": [0, 2, 6, 7, 12], "phases": [{"at": 0.4, "attacks": [0, 2, 4, 6, 7, 12]}]}]},

	# 아키츠: 북소리에 맞춰 안과 밖을 친다. 술을 마시기 시작하면 때려서 막는다
	"oni_boss": {"title": "술과 싸움으로 산을 차지한 오니의 대두목", "name": "오니 대두목 슈텐", "script": "res://scripts/foes/challenger.gd", "strike": "earth", "patience": 2.0, "signs": {"first": 30.0, "every": 60.0, "order": [[7, 8, 9, 10], [11, 12, 13, 14]]}, "hp": 4500.0, "speed": 3.3, "radius": 1.4, "keep": 2.8, "rest": 0.4, "height": 4.0,
		"color": Color(0.78, 0.26, 0.2), "shape": "capsule", "tags": [],
		"attacks": [{"type": "slam", "start": 7.0, "windup": 0.8, "active": 0.2, "recovery": 0.3, "interval": 3.0, "length": 7.5, "width": 1.6, "damage": 17.0, "then": 1, "way": "쇠몽둥이"},
			{"type": "fan", "chained": true, "windup": 0.65, "active": 0.15, "recovery": 1.2, "interval": 0.5, "range": 5.0, "angle": 200.0, "damage": 16.0, "way": "쇠몽둥이 휘두르기", "rage": {"then": 2, "recovery": 0.3}},
			{"type": "ring", "chained": true, "windup": 0.8, "active": 0.3, "recovery": 1.4, "interval": 0.5, "damage": 13.0, "limit": 20.0, "unblockable": true, "way": "땅울림"},
			# 3: 불 뿜기. 부채꼴 불길을 훑는다
			{"type": "beam", "start": 14.0, "windup": 1.0, "active": 1.8, "recovery": 1.2, "interval": 8.0, "length": 9.0, "width": 1.1, "sweep": 60.0, "again": 0.8, "damage": 13.0, "unblockable": true, "way": "술기운의 불길", "rage": {"length": 13.0}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.5, "recovery": 1.1, "interval": 8.0, "radius": 3.6, "damage": 18.0, "unblockable": true, "way": "천지 짓밟기", "rage": {"then": 2, "recovery": 0.3}},
			{"type": "charge", "start": 18.0, "min": 4.0, "windup": 0.85, "active": 0.6, "recovery": 1.1, "interval": 7.0, "speed": 18.0, "width": 1.4, "damage": 16.0, "wall_stun": 1.8, "way": "들소 돌진", "rage": {"trail": {"radius": 0.9, "time": 2.4, "interval": 0.5, "damage": 3.0}}},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 11.0, "way": "튀는 불씨"},
			# 7~10: 괴력난신. 평소에는 한 글자씩, 대표 공격 때는 네 글자를 이어서 쓴다
			{"type": "maw", "start": 40.0, "glyph": "怪", "lead": 1.25, "count": 4, "beat": 0.95, "width": 1.35, "over": 4.0, "fire": 2.6, "recovery": 0.5, "interval": 11.0, "damage": 11.5, "unblockable": true, "way": "괴", "about": "귀면이 물고 지나간 길에 불이 남습니다", "rage": {"count": 5, "beat": 0.86, "fire": 3.2}},
			{"type": "boulder", "start": 40.0, "glyph": "力", "lead": 1.2, "sizes": [2.4, 3.0, 3.6], "beat": 0.95, "swell": 0.6, "burst": 0.4, "recovery": 0.5, "interval": 11.0, "damage": 11.0, "unblockable": true, "way": "력", "about": "박힌 바위가 던진 차례대로 터집니다", "rage": {"sizes": [2.4, 2.8, 3.2, 3.8], "beat": 0.84}},
			{"type": "rampage", "start": 40.0, "glyph": "亂", "lead": 1.1, "count": 5, "swing": 0.64, "step": 0.2, "stride": 3.0, "range": 4.4, "angle": 170.0, "recovery": 0.9, "interval": 11.0, "damage": 10.5, "unblockable": true, "way": "난", "about": "번갈아 휘두르며 다가옵니다. 마지막은 한 바퀴 돕니다", "rage": {"count": 7, "swing": 0.6, "stride": 3.0}},
			{"type": "stride", "start": 40.0, "glyph": "神", "lead": 1.25, "rounds": 2, "steps": 7, "stride": 2.9, "beat": 0.36, "ahead": 1.0, "radius": 2.3, "fist": 4.2, "recovery": 0.9, "interval": 13.0, "damage": 13.0, "unblockable": true, "way": "신", "about": "거대한 발자국이 지나간 뒤 주먹이 떨어집니다", "rage": {"beat": 0.31, "fist": 4.6}},
			# 11~14: 백귀야행. 만취하면 쓰기 시작한다
			{"type": "hundred", "start": 40.0, "glyph": "百", "lead": 1.1, "many": 100, "gap": 0.022, "fuse": 1.1, "radius": 0.85, "apart": 1.12, "rounds": 2, "recovery": 0.5, "interval": 12.0, "damage": 11.0, "unblockable": true, "way": "백", "about": "가운데에서 바깥으로, 다시 바깥에서 가운데로 터집니다"},
			{"type": "tag", "start": 40.0, "glyph": "鬼", "lead": 1.2, "span": 4.6, "speed": [4.0, 5.3], "more": 0, "radius": 0.75, "blast": 2.9, "recovery": 0.5, "interval": 13.0, "damage": 11.0, "unblockable": true, "way": "귀", "about": "귀신 술래가 쫓아옵니다. 잡히지 말고 달아나세요", "rage": {"more": 1}},
			{"type": "night", "start": 40.0, "glyph": "夜", "lead": 1.1, "waves": 3, "eyes": 3, "beat": 1.4, "fuse": 1.3, "step": 0.22, "angle": 23.0, "recovery": 0.5, "interval": 12.0, "damage": 11.0, "unblockable": true, "way": "야", "about": "눈이 바라보는 곳에서 벗어나세요", "rage": {"waves": 5, "beat": 1.2, "step": 0.18, "angle": 24.0}},
			{"type": "parade", "start": 40.0, "glyph": "行", "lead": 1.2, "waves": 2, "later": 2.2, "lines": 3, "apart": 5.6, "many": 11, "gap": 1.45, "speed": 9.0, "sway": 1.5, "recovery": 0.8, "interval": 14.0, "damage": 11.5, "unblockable": true, "way": "행", "about": "요괴들의 행렬 사이로 비켜서세요", "rage": {"speed": 9.6}}],
		"storm": [9.0, 6], "bars": [{"open": [0, 3, 4, 7, 8], "phases": [{"at": 0.6, "attacks": [0, 3, 5, 7, 8, 9, 10]}]},
			{"hp": 5100.0, "name": "슈텐 · 만취의 귀신", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "oni_boss_2", "open": [0, 4, 11, 12, 13, 14], "phases": [{"at": 0.45, "attacks": [0, 4, 5, 9, 11, 12, 13, 14]}]}]},

	# 외우주: 위키의 공허 신 보이악크. 공간을 반으로, 부챗살로 가른다. 제거된 기록이 없는 존재라 쓰러지는 것이 아니라 물러간다(마지막 막대는 저절로 준다)
	# 그의 기술은 모두 그만의 것이다. 다른 보스의 무늬를 빌려 쓰지 않는다
	"void_god": {"title": "블랙홀을 찢고 내우주로 들어온 존재", "name": "공허 신 보이악크", "script": "res://scripts/foes/challenger.gd", "strike": "light", "patience": 3.0, "signs": {"first": 30.0, "every": 60.0, "order": [6, 7, [3, 1, 4, 2]]}, "gash": 2.6, "hp": 5500.0, "speed": 3.0, "radius": 1.4, "keep": 5.0, "rest": 0.15, "height": 4.4,
		"color": Color(0.3, 0.2, 0.5), "shape": "capsule", "tags": [],
		"attacks": [{"type": "fan", "start": 4.0, "windup": 0.7, "active": 0.15, "recovery": 0.9, "interval": 3.0, "range": 4.6, "angle": 360.0, "damage": 15.0, "way": "손아귀"},
			# 1: 하늘의 틈에서 내려오는 손
			{"type": "hands", "start": 40.0, "lead": 1.2, "moves": ["slam", "slam", "rake", "slam", "rake"], "beat": 0.62, "ahead": 1.0, "palm": 2.5, "claw": 0.42, "apart": 2.3, "recovery": 0.6, "interval": 6.0, "damage": 13.0, "unblockable": true, "way": "공허의 손", "rage": {"moves": ["slam", "rake", "slam", "slam", "rake", "slam", "rake"], "beat": 0.58}},
			# 2: 별들이 겹겹이 도는 고리
			{"type": "orrery", "start": 40.0, "lead": 1.5, "hold": 6.0, "size": 0.62, "sway": 0.8, "rings": [[2.9, 2, 74.0], [5.0, 4, -52.0], [7.2, 6, 40.0], [9.6, 8, -31.0], [12.0, 10, 25.0], [14.4, 12, -20.0]], "recovery": 0.7, "interval": 13.0, "damage": 12.0, "unblockable": true, "way": "중력의 고리", "about": "별과 함께 돌다가, 방향이 뒤집히면 따라 돌아서세요", "rage": {"hold": 6.6, "rings": [[2.9, 3, 70.0], [5.0, 5, -52.0], [7.2, 7, 42.0], [9.6, 9, -33.0], [12.0, 11, 26.0], [14.4, 13, -21.0]]}},
			# 3: 허공에서 멎었다가 쏟아지는 어둠
			{"type": "stasis", "start": 40.0, "lead": 1.0, "rounds": 1, "arms": 5, "volley": 9, "twist": 17.0, "speed": 6.4, "flow": 1.3, "still": 0.95, "rush": 9.5, "fly": 1.7, "size": 0.3, "recovery": 0.5, "interval": 9.0, "damage": 11.0, "unblockable": true, "way": "멈춘 시간", "about": "멎은 동안 보이는 길을 읽고 비켜서세요", "rage": {"rounds": 2, "arms": 6, "volley": 8}},
			# 4: 지나온 자리가 거꾸로 터진다
			{"type": "rewind", "start": 40.0, "rounds": 1, "watch": 2.2, "every": 0.14, "fuse": 0.75, "step": 0.09, "radius": 1.35, "recovery": 0.5, "interval": 10.0, "damage": 15.0, "unblockable": true, "way": "되감기는 발자취", "about": "걸어온 길로 되돌아가지 마세요", "rage": {"rounds": 2, "watch": 1.9, "fuse": 0.68, "step": 0.075}},
			# 5: 닫히지 않는 금이 방을 가른다
			{"type": "tears", "start": 40.0, "lead": 1.2, "count": 4, "beat": 0.85, "ahead": 1.15, "width": 0.42, "hold": 1.5, "recovery": 0.6, "interval": 10.0, "damage": 12.0, "unblockable": true, "way": "찢어지는 공간", "about": "벌어진 금은 한동안 닫히지 않습니다", "rage": {"count": 5, "beat": 0.78, "width": 0.5}},
			# 6, 7: 대표 공격. 나선 팔과 함께 돌기, 빨려 드는 잔해 사이로 버티기
			{"type": "spiral", "start": 40.0, "lead": 1.7, "pull": 0.9, "arms": 3, "width": 0.75, "bend": 0.16, "core": 1.9, "turns": [[26.0, 3.4], [-26.0, 3.4]], "recovery": 0.8, "interval": 16.0, "damage": 14.0, "unblockable": true, "way": "사건의 지평선", "about": "나선 팔 사이에서 함께 돌며 끌려가지 않게 버티세요", "rage": {"pull": 1.2, "turns": [[30.0, 2.8], [-30.0, 3.0], [32.0, 2.8]]}},
			{"type": "devour", "start": 40.0, "lead": 1.5, "pull": 1.2, "rings": 5, "beat": 1.0, "pieces": 20, "gap": 84.0, "speed": 5.6, "size": 0.55, "blast": 6.6, "fuse": 1.7, "recovery": 0.9, "interval": 16.0, "damage": 15.0, "unblockable": true, "way": "블랙홀을 찢는 손", "about": "밀려드는 잔해의 빈틈으로 빠져나가세요", "rage": {"pull": 1.5, "rings": 7, "beat": 0.9, "pieces": 22, "gap": 78.0}},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.6, "fuse": 1.2, "damage": 12.0, "way": "떨어지는 어둠"},
			# 9: 마지막 발악에서만 쓴다
			{"type": "hands", "start": 40.0, "lead": 1.1, "moves": ["rake", "slam", "rake", "slam", "slam", "rake"], "beat": 0.5, "ahead": 1.0, "palm": 2.5, "claw": 0.42, "apart": 2.3, "recovery": 0.3, "interval": 0.3, "damage": 13.0, "unblockable": true, "way": "마지막 사념"}],
		"storm": [9.0, 8], "bars": [{"open": [0, 1, 2], "phases": [{"at": 0.55, "attacks": [0, 1, 2, 4]}]},
			{"hp": 6500.0, "name": "보이악크 · 블랙홀을 찢는 손", "pace": 1.08, "storm": [7.5, 8], "awaken": 2.8, "quiet": true, "rage": true, "sheet": "void_god_2", "open": [0, 3, 5, 1], "phases": [{"at": 0.5, "attacks": [0, 3, 5, 4, 1]}]},
			{"hp": 7500.0, "name": "보이악크 · 끝없는 밤", "pace": 1.1, "storm": [5.5, 8], "awaken": 2.8, "quiet": true, "sheet": "void_god_2", "open": [0, 2, 4, 5, 3], "phases": [{"at": 0.55, "attacks": [0, 1, 2, 3, 4, 5]}]},
			{"hp": 3000.0, "name": "보이악크 · 멀어지는 사념", "awaken": 2.8, "quiet": true, "sheet": "void_god_2", "drain": 14.0, "shield": 0.3, "open": [9, 3], "phases": []}]},
}
