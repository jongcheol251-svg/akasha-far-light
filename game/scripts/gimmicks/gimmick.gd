class_name Gimmick
extends Node3D
## 지역마다 하나씩 있는 움직이는 지형 장치. 싸우는 동안에만 움직인다. 기획은 studio/design/terrain.md
## flood(오숀의 밀물), bloom(무툴루스의 비명꽃), root(무툴루스의 뿌리), belt(아키츠의 운반대), well(외우주의 중력 우물)

const FOLDER := "res://scripts/gimmicks/"

var game: Game
var spec: Dictionary = {}
var clock: float = 0.0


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
