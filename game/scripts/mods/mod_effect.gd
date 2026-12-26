class_name ModEffect
extends RefCounted
## 사건에 반응하는 효과 하나. effects/ 폴더에 이 클래스를 잇는 파일을 두면 파일 이름이 곧 do의 이름이다.
## 상태를 가지지 않는다(모든 항목이 함께 쓴다). 항목마다 기억할 것은 entry["memory"]에 둔다.

## 밀쳐내는 거리와 벽에 부딪힐 때의 피해  # 자체
const SHOVE_DISTANCE := 1.2
const SLAM_DAMAGE := 6.0


func run(_mods: Mods, _entry: Dictionary, _spec: Dictionary, _ctx: Dictionary) -> void:
	pass


## spec의 값을 등급과 레벨에 맞춰 읽는다
func num(spec: Dictionary, key: String, entry: Dictionary, fallback: float = 0.0) -> float:
	return Mods.value(spec[key], entry) if spec.has(key) else fallback


## 고정 피해. FLAT_SCALE이 곱해진다
func flat(spec: Dictionary, key: String, entry: Dictionary) -> float:
	return num(spec, key, entry) * Mods.FLAT_SCALE


## damage(그대로)와 hit(고정 피해, FLAT_SCALE)의 합
func damage_of(spec: Dictionary, entry: Dictionary) -> float:
	return num(spec, "damage", entry) + flat(spec, "hit", entry)


## 지원 요청: 게이지를 모두 쓰면 full배(기본 3)
func power_of(spec: Dictionary, ctx: Dictionary) -> float:
	return float(spec.get("full", 3.0)) if ctx.get("charge", 1) >= 4 else 1.0


## 지원 요청을 가득 채워 부르면 wide배 넓어진다
func wide_of(spec: Dictionary, ctx: Dictionary) -> float:
	return float(spec.get("wide", 1.0)) if ctx.get("charge", 1) >= 4 else 1.0


## 막기 반격은 바라보는 쪽이 아니라 공격이 날아온 쪽으로 나간다
func aim_of(game: Game, spec: Dictionary, ctx: Dictionary) -> Vector3:
	if spec.get("slot", "") == "magic" and ctx.get("source") is Vector3:
		return Shapes.flat_dir(game.hero.position, ctx["source"], game.hero.facing)
	return game.hero.facing


func color_of(entry: Dictionary, spec: Dictionary) -> Color:
	if spec.has("color"):
		return spec["color"]
	var line: String = entry["data"].get("line", "")
	return Color(Relics.LINES[line]["color"], 0.6) if Relics.LINES.has(line) else Color(1.0, 0.9, 0.4, 0.6)


## 겉모습을 정하는 유물 계열. 번개 피해는 누구의 유물이든 번개로 보인다
func look_of(entry: Dictionary, spec: Dictionary) -> String:
	if "lightning" in String(spec.get("tag", "")):
		return "storm"
	return spec.get("look", entry["data"].get("line", ""))


func strike(game: Game, target: Enemy, amount: float, from: Vector3, slot: String = "", extra: String = "") -> void:
	var tags: Array[String] = ["effect"]
	if slot != "":
		tags.append(slot)
	if extra != "":
		tags.append_array(extra.split(" "))
	game.combat.apply(target, amount, "effect", from, null, tags)


## 원이나 부채꼴 안의 적. facing이 없으면 원
func enemies_in(game: Game, at: Vector3, radius: float, facing: Vector3 = Vector3.ZERO, angle: float = 360.0) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy: Enemy in game.enemies:
		if enemy.dead or not enemy.targetable or Shapes.flat_distance(at, enemy.position) > radius + enemy.radius:
			continue
		if angle < 360.0 and facing.angle_to(Shapes.flat_dir(at, enemy.position, facing)) > deg_to_rad(angle * 0.5):
			continue
		out.append(enemy)
	return out


## at에서 가까운 적. skip은 제외
func nearest(game: Game, at: Vector3, skip: Array = [], reach: float = 100.0) -> Enemy:
	var best: Enemy = null
	for enemy in enemies_in(game, at, reach):
		if not skip.has(enemy) and (best == null or Shapes.flat_distance(at, enemy.position) < Shapes.flat_distance(at, best.position)):
			best = enemy
	return best


## 밀쳐낸다. 벽에 부딪히면 추가 피해. quiet면 다른 효과를 부르지 않는다
func shove(game: Game, enemy: Enemy, from: Vector3, distance: float = SHOVE_DISTANCE, quiet: bool = false) -> void:
	if enemy.dead or not enemy.targetable or enemy.immovable or enemy.armor > 0.0:
		return
	var dir := Shapes.flat_dir(from, enemy.position, Vector3.FORWARD)
	var goal := enemy.position + dir * distance
	var slam := Shapes.flat_distance(goal, Shapes.clamp_room(goal, enemy.radius)) > 0.05
	enemy.push(dir, distance)
	var ctx := {"target": enemy, "pos": enemy.position, "source": from}
	if not quiet:
		game.event("shove", ctx.duplicate())
	if slam:
		strike(game, enemy, game.mods.stat("slam_damage", SLAM_DAMAGE), from, "", "slam")
		if not quiet:
			game.event("slam", ctx.duplicate())
