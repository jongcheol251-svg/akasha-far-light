extends SceneTree
## 화면의 글 전체에서 흔한 오탈자와 정한 표기를 어긴 곳을 찾는다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_text_tests.gd

## [찾는 꼴, 까닭]
const WRONG := [
	["(?<![이니])에요", "'예요'로 쓴다 (이에요, 아니에요만 '에요')"],
	["됬|되요|되서|됀|몇일|않되|안되요|웬지|왠만|왠일|금새|어떻해|오랫만|[할갈올줄볼]께|께요", "맞춤법"],
	["역활|설레임|희안|일일히|곰곰히|틈틈히|깨끗히|뵈요|어짜피|갯수|촛점|헛점|우뢰|설겆|뒤쳐지|햇갈|알맞는|걸맞는|바꼈|바다새", "맞춤법"],
	["건내|잠궈|담궈|치뤄|널부러|날라[가와]", "맞춤법"],
	["할수 |될수 |수있|수없|것같|거같", "띄어쓰기"],
	["둘레", "'주변'으로 쓴다"],
	["을 을 |를 를 |\\.\\. |,,|\\?\\.|!\\.", "겹친 글자"],
	[", 휴먼", "시리우스의 '휴먼' 앞에는 쉼표를 찍지 않는다"],
]

var checks := 0
var failures := 0


func _initialize() -> void:
	var rules: Array[RegEx] = []
	for rule: Array in WRONG:
		rules.append(RegEx.create_from_string(rule[0]))
	var texts := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var polite := RegEx.create_from_string("([가-힣])니까(?: 휴먼)?\\.(?!\\.)")
	var spoken := RegEx.create_from_string("([가-힣])예요")
	for path in _scripts("res://scripts"):
		var rows := FileAccess.get_file_as_string(path).split("\n")
		for i in rows.size():
			if rows[i].strip_edges().begins_with("#"):
				continue
			for found in texts.search_all(rows[i]):
				var text := found.get_string(1)
				var at := "%s:%d %s" % [path.get_file(), i + 1, text]
				for k in rules.size():
					_check(rules[k].search(text) == null, "%s: %s" % [WRONG[k][1], at])
				for hit in spoken.search_all(text):
					_check(_final(hit.get_string(1)) == 0, "받침 뒤에는 '이에요': " + at)
				# 로빈의 물음은 시트의 버릇대로 마침표로 끝난다
				if path.contains("/data/") and not rows[i].contains("robin") and not text.contains("괜찮으십니까."):
					for hit in polite.search_all(text):
						_check(_final(hit.get_string(1)) != 17, "물음에는 물음표: " + at)
	# 툴팁의 용어는 줄이지 않고 다 적는다
	for term: String in Words.TERMS:
		_check(term.length() >= 2, "한 글자로 줄인 용어: " + term)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	quit(1 if failures > 0 else 0)


## 받침의 차례. 0은 받침 없음, 17은 ㅂ
func _final(letter: String) -> int:
	return (letter.unicode_at(0) - 0xAC00) % 28


func _scripts(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder + "/" + file)
	for inner in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder + "/" + inner))
	return out


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("실패 %s" % what)
