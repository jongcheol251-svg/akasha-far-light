class_name FoeAttack
extends RefCounted
## 공격 하나의 공통. 예고(aim, show_mark) → fire → during(active 동안) → stop
## 공통 spec: type, start(시작 거리), min, windup, active, recovery, interval, damage, unblockable, then(이어서 할 공격 번호), status

const FOLDER := "res://scripts/foes/attacks/"

var foe: Foe
var spec: Dictionary = {}
## 다시 쓸 수 있을 때까지
var ready_in: float = 0.0
var enabled: bool = true
var marks: Array[MeshInstance3D] = []


static func make(owner: Foe, new_spec: Dictionary) -> FoeAttack:
	var out: FoeAttack = (load(FOLDER + new_spec["type"] + ".gd") as GDScript).new()
	out.foe = owner
	out.spec = new_spec
	out.build()
	out.stop()
	return out


# --- 종류마다 바꾸는 것 ---

func build() -> void:
	pass


func begin() -> void:
	pass


## 예고 중, 방향이 굳기 전까지 매 틱
func aim() -> void:
	pass


func fire() -> void:
	pass


func during(_delta: float) -> void:
	pass


func place_marks(_progress: float) -> void:
	pass


# --- 공통 ---

func windup() -> float:
	# 행동 속도가 빨라져도 실제 예고는 0.4초 아래로 줄지 않는다
	return maxf(spec.get("windup", 0.6), 0.4 * foe.pace)


func usable() -> bool:
	var distance := Shapes.flat_distance(foe.position, foe.game.lisha.position)
	return enabled and ready_in <= 0.0 and not spec.get("chained", false) and distance <= spec.get("start", 3.0) and distance >= spec.get("min", 0.0)


func show_mark(progress: float) -> void:
	for mark in marks:
		mark.visible = true
	place_marks(progress)


func stop() -> void:
	for mark in marks:
		mark.visible = false


## 막을 수 없으면 보라색, 막을 수 있으면 빨간색
func color(alpha: float) -> Color:
	return Color(0.65, 0.2, 1.0, alpha) if spec.get("unblockable", false) else Color(1.0, 0.1, 0.1, alpha)


func add_mark(mesh: MeshInstance3D) -> MeshInstance3D:
	foe.add_child(mesh)
	marks.append(mesh)
	return mesh


## 앞으로 뻗는 띠. 길이 1짜리로 만들어 늘려 쓴다
func add_strip(width: float, alpha: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.03, 1.0)
	return add_mark(Shapes.instance(mesh, Shapes.material(color(alpha), true)))


func place_strip(mark: MeshInstance3D, dir: Vector3, length: float) -> void:
	mark.position = dir * length * 0.5 + Vector3(0, 0.05, 0)
	mark.rotation.y = Shapes.yaw(dir)
	mark.scale = Vector3(1, 1, maxf(length, 0.01))


func hurt(from: Vector3, kind: String = "melee") -> String:
	var tags: Array[String] = [kind]
	if spec.get("unblockable", false):
		tags.append("unblockable")
	var game := foe.game
	var result := game.combat.apply(game.lisha, spec.get("damage", 10.0), "hurt", from, foe, tags)
	if result == "hit" and spec.has("status"):
		Status.add(game, game.lisha, spec["status"]["id"], spec["status"]["power"])
	return result


func touches(center: Vector3, radius: float) -> bool:
	var lisha := foe.game.lisha
	return Shapes.flat_distance(center, lisha.position) <= radius + lisha.radius
