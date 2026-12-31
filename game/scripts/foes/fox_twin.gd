class_name FoxTwin
extends Foe
## 여우 무녀의 가짜 모습(attacks/twins.gd). 그림자가 없고, 건드리면 꽃잎을 터뜨리며 사라진다

var _shadeless: bool = false


func tick(delta: float) -> void:
	super.tick(delta)
	if dead:
		return
	if not is_instance_valid(caller) or caller.dead:
		leave()
		return
	if not _shadeless and Voxel.ready() and DotActor.sheet_of(self) != "":
		_shadeless = true
		for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			node.visible = false


## 체력 막대가 보이면 진짜와 바로 구별된다
func bar_height() -> float:
	return -50.0


## 진짜처럼 가운데를 노려보고 서 있는다
func behave(_delta: float) -> void:
	body.rotation.y = Shapes.yaw(attack_dir)


func leave() -> void:
	dead = true
	visible = false
	targetable = false
	game.feedback.puff(position, 1.4, Color(1.0, 0.9, 0.75))


func receive(hit: Combat.Hit) -> void:
	if dead:
		hit.amount = 0.0
		return
	hit.amount = 0.0
	attacks[0].burst()
	game.sfx.play("break")
	leave()
