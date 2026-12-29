class_name Dash
extends RefCounted
## 모든 캐릭터가 함께 쓰는 대쉬. 캐릭터의 기술이나 방패 상태는 알지 못한다.

var cooldown: float = 0.0
## 잇달아 쓴 횟수. 횟수가 남아 있으면 cooldown 없이 다시 쓴다
var used: int = 0
var refill: float = 0.0
var invuln: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var left: float = 0.0
## 대쉬를 시작한 자리
var origin: Vector3 = Vector3.ZERO
## 순간이동: 정해진 거리를 한 틱에 간다(체셔)
var blink: bool = false


func reset() -> void:
	cooldown = 0.0
	used = 0
	refill = 0.0
	invuln = 0.0
	left = 0.0


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	refill = maxf(refill - delta, 0.0)
	if refill <= Balance.EPS:
		used = 0
	invuln = maxf(invuln - delta, 0.0)


func start(from: Vector3, dir: Vector3, mods: Mods) -> void:
	origin = from
	velocity = dir * (mods.stat("dash_distance", Balance.DASH_DISTANCE) / Balance.DASH_TIME)
	left = Balance.DASH_TIME
	if blink:
		velocity *= Balance.DASH_TIME * 60.0
		left = 1.0 / 60.0
	invuln = mods.stat("dash_invuln", Balance.DASH_INVULN)
	refill = mods.stat("dash_cooldown", Balance.DASH_COOLDOWN)
	used += 1
	if used >= int(mods.stat("dash_count", 1.0)):
		cooldown = refill


## 이번 틱에 옮겨 갈 위치. 적은 통과하고, 단단한 적(포드)은 정면이면 멈추고 비스듬하면 미끄러진다
func advance(from: Vector3, radius: float, enemies: Array[Enemy], delta: float) -> Vector3:
	# 틱 길이로 나누어떨어지지 않아도 정해진 거리만 간다
	var step := minf(delta, left)
	left -= step
	var next := Shapes.clamp_room(from + velocity * step, radius)
	for enemy: Enemy in enemies:
		if not enemy.solid():
			continue
		var limit := enemy.radius + radius
		var closest := Geometry3D.get_closest_point_to_segment(enemy.position, from, next)
		# 이미 닿아 있어도 멀어지는 이동은 막지 않는다
		if Shapes.flat_distance(closest, enemy.position) < minf(limit, Shapes.flat_distance(from, enemy.position)) - 0.01:
			var out := Shapes.flat_dir(enemy.position, from, -velocity.normalized())
			velocity -= out * minf(velocity.dot(out), 0.0)
			next = Shapes.clamp_room(from + velocity * step, radius)
	return next
