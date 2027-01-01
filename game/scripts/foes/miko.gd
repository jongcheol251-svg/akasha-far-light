class_name Miko
extends Boss
## 여우 무녀. 영부를 펼치면 결계 안에서 방을 채우는 탄막을 부르고, 그동안은 다치지 않는다(단계 자료의 card, wisps, after).
## 체력 막대에서 한 번뿐이다. 다른 단계는 무적 없이 새 공격(first)으로 시작한다: 방울춤, 도리이 행렬, 여우 둔갑.
## 그동안 방 곳곳에 여우불(fox_fire.gd)이 한꺼번에 풀려나고, 때리면 결계로 날아가 부딪힌다. 모두 되돌려 보내면 결계가 깨지고 크게 비틀거린다

const WEARY := 2.8
## 영부를 펼친 뒤 첫 여우불이 나타나기까지와 그다음 것까지, 여우불끼리와 무녀에게서 떨어지는 거리
const FIRST := 0.9
const NEXT := 0.05
const APART := 3.2
const CLEAR := 4.2
const HOME := 6.0
const TONE := Color(1.0, 0.72, 0.3)

## 펼친 영부. 없으면 비어 있다
var card: Dictionary = {}
var _seal: Node3D
var _papers: Array[Node3D] = []
var _lamps: Array[Node3D] = []


## 단계가 바뀌고 가장 먼저 보여 줄 공격(단계 자료의 first). 없으면 -1
var _first: int = -1


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	_first = spec.get("first", -1)
	if _first >= 0:
		cooldown = minf(cooldown, 0.3)
	if spec.has("card"):
		_cast(spec)


func _cast(spec: Dictionary) -> void:
	card = spec
	game.clear_hostile()
	HazardCry.shout(game, "영부 「%s」" % spec["card"], TONE, "흩어진 여우불을 모두 때려 결계로 되돌려 보내세요", 2.6)
	var many: int = spec["wisps"]
	var spots := _scatter(many)
	for i in many:
		var wisp := game.spawn_enemy("fox_fire", spots[i]) as FoxFire
		wisp.caller = self
		wisp.home = spots[i]
		wisp.turn = TAU * i / many
		wisp.hide_for(FIRST + NEXT * i)
		wards.append(wisp)
	_draw_seal()


## 방 곳곳에 고르게 흩어진 자리. 서로 멀리 떨어진 자리부터 고른다
func _scatter(many: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var home := awake_home()
	while out.size() < many:
		var best := home
		var room := -INF
		for k in 14:
			var at := Shapes.clamp_room(Vector3(game.fight_rng.randf_range(-1.0, 1.0) * Arena.half.x, 0, game.fight_rng.randf_range(-1.0, 1.0) * Arena.half.y), 1.0)
			at = game.terrain.push_out(at, 0.6)
			var gap := Shapes.flat_distance(at, home) - (CLEAR - APART)
			for other in out:
				gap = minf(gap, Shapes.flat_distance(at, other))
			if gap > room:
				room = gap
				best = at
		out.append(Vector3(best.x, 0, best.z))
	return out


func tick(delta: float) -> void:
	super.tick(delta)
	if card.is_empty() or dead:
		return
	if wards.is_empty() and shifting <= 0.0:
		_break()
	elif _seal != null:
		_seal.rotation.y += delta * 0.8
		for i in _papers.size():
			_papers[i].position.y = 1.4 + 0.25 * sin(_seal.rotation.y * 3.0 + i)
		for i in _lamps.size():
			_lamps[i].position.y = 1.1 + 0.16 * sin(_seal.rotation.y * 2.4 + i * 1.6)


func begin_attack() -> void:
	if _first < 0:
		super.begin_attack()
		return
	var next := attacks[_first]
	_first = -1
	next.set_meta("used", true)
	start_attack(next)


## 영부를 펼친 동안에는 방의 가운데를 지킨다
func roam(delta: float) -> void:
	if card.is_empty():
		super.roam(delta)
		return
	var home := awake_home()
	position = position.move_toward(Vector3(home.x, position.y, home.z), HOME * delta)
	body.rotation.y = Shapes.yaw(Shapes.flat_dir(position, game.hero.position, attack_dir))


## 여우불 하나가 결계에 부딪혔다
func crack() -> void:
	game.feedback.burst(position + Vector3(0, 1.4, 0), 2.0, TONE)
	game.feedback.shake(0.25, 0.2)
	game.sfx.play("break")
	var gone := ceili(_papers.size() / float(maxi(wards.size(), 1)))
	for i in mini(gone, _papers.size()):
		_papers.pop_back().queue_free()


func _break() -> void:
	var after: Array = card["after"]
	card = {}
	cancel_attack(1.0)
	game.clear_hostile()
	_use(after)
	stun = maxf(stun, WEARY)
	game.feedback.plainly(game.feedback.shockwave.bind(position, 6.0, TONE))
	game.feedback.shake(0.5, 0.4)
	game.sfx.play("shock")
	if _seal != null:
		Plume.scatter(game, position + Vector3(0, 1.4, 0), 50, 1.4, TONE, 7.0, 0.2)
		_seal.queue_free()
	_seal = null
	_papers.clear()
	_lamps.clear()


func _draw_seal() -> void:
	if not Look.can_draw():
		return
	if _seal != null:
		_seal.queue_free()
	_papers.clear()
	_lamps.clear()
	_seal = Node3D.new()
	add_child(_seal)
	var shell := Shapes.sphere(1.0, Color(TONE, 0.2), Vector3(0, 1.3, 0))
	(shell.mesh as SphereMesh).radius = 1.9
	(shell.mesh as SphereMesh).height = 3.8
	shell.material_override = Shapes.material(Color(TONE, 0.2), true)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seal.add_child(shell)
	for wide: float in [2.0, 2.5]:
		var rim := Shapes.sector(wide, 360.0, Color(1.0, 0.35, 0.25, 0.85), wide - 0.12)
		rim.position.y = 0.06
		_seal.add_child(rim)
	for i in 12:
		var way := TAU * i / 12.0
		var paper := Node3D.new()
		paper.position = Vector3(sin(way) * 2.2, 1.4, cos(way) * 2.2)
		paper.rotation.y = way
		var sheet := Shapes.box(Vector3(0.34, 0.8, 0.03), Color(1.0, 0.97, 0.88))
		sheet.material_override = Shapes.material(Color(1.0, 0.97, 0.88), true)
		var ink := Shapes.box(Vector3(0.12, 0.5, 0.05), Color(0.85, 0.15, 0.12))
		ink.material_override = Shapes.material(Color(0.85, 0.15, 0.12), true)
		paper.add_child(sheet)
		paper.add_child(ink)
		_seal.add_child(paper)
		_papers.append(paper)
	# 네 귀의 종이등과 그 아래 바닥의 부적판
	for i in 4:
		var way := TAU * (i + 0.5) / 4.0
		var out := Vector3(sin(way), 0, cos(way))
		_seal.add_child(MapParts.node("akitsu", "prop_fox_seal", out * 2.75, 1.0, way))
		var lamp := MapParts.node("akitsu", "prop_fox_lantern", out * 2.75, 1.25, way)
		_seal.add_child(lamp)
		_lamps.append(lamp)
