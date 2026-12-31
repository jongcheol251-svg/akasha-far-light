class_name BossMusic
extends RefCounted
## 보스마다의 전용 곡. 곡은 studio/tools/music의 BossTunes.cs와 ChallengeTunes.cs(챌린지 보스)가 만든다.
##
## 새 보스에 곡을 붙이는 법
## 1. 이미 있는 곡이면 그 곡의 foes에 보스의 이름(kind)을 더한다. 그것으로 끝이다.
## 2. 새 곡이면 BossTunes.cs에 곡을 쓰고 bake.sh로 구운 뒤, 아래에 한 줄을 더한다: "곡 이름": {"foes": ["보스 이름"], "stages": 1}
## 3. stages가 2 이상이면 assets/music에 "곡 이름_1", "곡 이름_2" …가 있어야 하고 길이가 모두 같아야 한다.
##    함께 틀어 두고 Boss.music_stage()가 가리키는 것만 들리게 하므로, 단계가 바뀌어도 가락이 끊기지 않는다.
## 여기에 없는 보스는 지역의 옛 보스 곡(boss, boss_ohsone …)을 쓴다.

const ALL := {
	"boss_v_starfall": {"foes": ["raider_red", "raider_blue", "raider_green"], "stages": 1},
	"boss_v_ohsone": {"foes": ["leviathan", "serpent_mystic"], "stages": 1},
	"boss_v_treant": {"foes": ["elder_treant"], "stages": 1},
	"boss_v_inquisitor": {"foes": ["grand_inquisitor"], "stages": 1},
	"boss_v_vampires": {"foes": ["vamp_lady", "vamp_lord"], "stages": 2},
	"boss_v_fox": {"foes": ["fox_miko"], "stages": 1},
	"boss_v_final": {"foes": ["light_source", "light_blade", "light_eye", "light_core"], "stages": 4},
	"boss_c_trinity": {"foes": ["trinity"], "stages": 1},
	"boss_c_crab": {"foes": ["emperor_crab"], "stages": 1},
	"boss_c_stag": {"foes": ["forest_stag"], "stages": 1},
	"boss_c_oni": {"foes": ["oni_boss"], "stages": 1},
	"boss_c_void": {"foes": ["void_god"], "stages": 1},
}


## 이 적의 전용 곡. 없으면 빈 글
static func of(kind: String) -> String:
	for title: String in ALL:
		if ALL[title]["foes"].has(kind):
			return title
	return ""


## 단계의 수. 전용 곡이 아니면 1
static func stages(title: String) -> int:
	return int(ALL[title]["stages"]) if ALL.has(title) else 1


## 단계마다의 파일 이름
static func files(title: String) -> Array[String]:
	var out: Array[String] = []
	for i in stages(title):
		out.append(title if stages(title) == 1 else "%s_%d" % [title, i + 1])
	return out
