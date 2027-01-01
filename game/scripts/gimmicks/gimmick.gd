class_name Gimmick
extends Node3D
## 지역마다 하나씩 있는 움직이는 지형 장치. 싸우는 동안에만 움직인다. 기획은 studio/design/terrain.md
## giant(스타폴의 거대 기체), flood(오숀의 밀물), bombing(무툴루스의 폭격), planetfall(빛의 근원의 떨어지는 행성), wrath(무툴루스의 가시), eruption(아키츠의 용암), bloom(무툴루스의 비명꽃), root(무툴루스의 뿌리), belt(아키츠의 운반대), well(외우주의 중력 우물), drift(외우주의 떠도는 바닥)

const FOLDER := "res://scripts/gimmicks/"
## 막을 수 없는 공격의 색
const PURPLE := Color(0.65, 0.2, 1.0)

var game: Game
var spec: Dictionary = {}
var clock: float = 0.0
## 이 장치에 다쳤을 때 적을 이름 [이름, 공격]
var cause: Array = []


static func make(owner: Game, new_spec: Dictionary) -> Gimmick:
	var out: Gimmick = (load(FOLDER + String(new_spec["type"]) + ".gd") as GDScript).new()
	out.game = owner
	out.spec = new_spec
	return out


func build() -> void:
	pass


## on: 싸우는 중인가
func tick(delta: float, on: bool) -> void:
	if on:
		clock += delta
	run(delta, on)


func run(_delta: float, _on: bool) -> void:
	pass


## 외우주에서는 다른 지역의 장치가 그곳의 빛깔로 나온다(spec의 tone)
func tone(color: Color) -> Color:
	if not spec.has("tone"):
		return color
	var to: Color = spec["tone"]
	return Color(to * (0.35 + color.get_luminance() * 1.3), color.a)


## 화면 위쪽에 외친다. 외우주에서는 다른 말로 한다
func cry(text: String, far: String, color: Color) -> void:
	HazardCry.shout(game, far if spec.has("tone") else text, spec.get("tone", color))
	game.sfx.play("warn")


## 노릴 사람 하나. 함께하는 모두에게서 같은 답이 나오게 지형의 무작위를 쓴다
func target() -> Hero:
	var here := game.standing()
	if here.is_empty():
		return game.hero
	return here[0].hero if here.size() == 1 else here[game.terrain.rng.randi_range(0, here.size() - 1)].hero


## 발이 바닥에 닿아 있는 모험가를 옮긴다. 대쉬와 돌진으로 지나가는 동안에는 끌려가지 않는다
func carry_hero(by: Vector3) -> void:
	var hero := game.hero
	if hero.dead or hero.state in [Hero.State.DASH, Hero.State.LEAP] or hero.dash.invuln > Balance.EPS:
		return
	hero.position = Shapes.clamp_room(hero.position + by, hero.radius)


func carry_foe(enemy: Enemy, by: Vector3) -> void:
	if enemy.immovable or enemy.is_boss or enemy.speed <= 0.0 or enemy.attack == Enemy.Attack.ACTIVE:
		return
	enemy.position = game.terrain.keep(enemy.position, Shapes.clamp_room(enemy.position + by, enemy.radius))


func foes() -> Array[Enemy]:
	return game.enemies.filter(func(e: Enemy) -> bool: return e.targetable and not e.dead)


## 바닥에 까는 재질
static func paint(shader: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/%s.gdshader" % shader)
	return mat
