class_name Warmup
extends Node3D
## 싸움에 쓰이는 이펙트를 불러오는 화면 뒤에서 한 번씩 미리 그린다.
## 처음 그리는 것은 그래픽 카드가 준비하느라 잠깐 멈추므로, 첫 교전이 아니라 여기서 멈추게 한다.
## 지역마다 빛이 달라 지역이 바뀌면 다시 한다. 화면이 없는 시험에서는 아무 일도 하지 않는다

const FRAMES := 14

static var _seen: Dictionary = {}

var _game: Game
var _left: int = FRAMES


static func play(game: Game, theme: String) -> void:
	if not Loading.busy() or not Look.can_draw() or _seen.has([theme, Look.light]):
		return
	_seen[[theme, Look.light]] = true
	var out := Warmup.new()
	out._game = game
	out.process_mode = Node.PROCESS_MODE_ALWAYS
	game.add_child(out)
	out._build()
	Loading.wait(FRAMES)


func _build() -> void:
	# 맞은 자리와 터지는 자리
	for i in 5:
		add_child(Voxel.make("spark", [i], Color.WHITE))
	for size: float in [1.6, 2.2]:
		add_child(Voxel.make("boom", [size], SpawnMark.TONE))
	add_child(Voxel.solid("orb", [Balance.DRONE["shot_radius"], Color(1.0, 0.3, 0.1)]))
	var bits := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.13
	cube.material = StageSet.light(Color(1.0, 0.8, 0.45).lerp(Color.WHITE, 0.25), 0.9)
	bits.mesh = cube
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	Plume.cubes(self, 14, 0.5, 0.5, Color.WHITE, 1.0, 2.0, 0.13)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 5.0
	add_child(lamp)
	# 바닥의 예고와 적이 나올 자리
	var mark := SpawnMark.new()
	add_child(mark)
	mark.setup(Vector3.ZERO, false)
	add_child(Warn.area(1.0, 360.0, Color.RED, false))
	add_child(Warn.area(1.0, 90.0, Color.RED, true))
	add_child(Warn.strip(1.0, Color.RED, true))
	add_child(Shapes.sector(1.0, 120.0, Color(1, 1, 1, 0.5), 0.5))
	# 적의 몸(그림 뒤에서 그늘만 만든다)과 그 밖의 도형. 빛나는 것은 번쩍임과 탄이 쓴다
	for shade in [GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, GeometryInstance3D.SHADOW_CASTING_SETTING_ON]:
		for glow in 2:
			var body := Shapes.capsule(0.3, 1.0, Color.WHITE)
			if glow == 1:
				var mat: StandardMaterial3D = body.material_override
				mat.emission_enabled = true
				mat.emission = Color.BLACK
				Shapes.keep(mat)
			body.cast_shadow = shade
			add_child(body)
	for plain in 2:
		add_child(Shapes.instance(cube.duplicate() as Mesh, Shapes.material(Color(1, 1, 1, 0.5), plain == 1)))
	# 막기의 모습과, 화면 아래의 얼굴과 기술 그림
	var guard := GuardLook.new()
	add_child(guard)
	guard.shape(_game.hero.id if _game.hero.id != "rubelia" else "onyx", 1.0)
	guard.scale = Vector3.ONE
	guard.set_process(false)
	guard.show()
	_game.hud.warm()
	# 인물 그림: 또렷한 것과 흐린 것(잔상)
	for clear: float in [0.0, 0.45]:
		var dot := DotActor.still(_game.hero.sheet())
		dot.transparency = clear
		add_child(dot)
	_follow()


## 카메라 앞에 모아 둔다. 화면 밖에 있으면 그려지지 않는다
func _follow() -> void:
	var camera := _game.camera_rig.camera
	global_position = camera.global_position - camera.global_basis.z * Balance.CAMERA_DISTANCE
	for child in get_children():
		if child is DotActor:
			(child as DotActor).global_transform = Transform3D(camera.global_basis, global_position)


func _process(_delta: float) -> void:
	_follow()
	_left -= 1
	if _left <= 0:
		queue_free()
