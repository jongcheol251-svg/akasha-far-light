class_name VampMate
extends PackMate
## 블러드팩 컴퍼니의 두 임원. 체력 하나를 둘이 나누어 쓰므로 한쪽만 먼저 쓰러지지 않고, 협공(ball.gd)이 끝까지 짝을 이룬다.
## 체력이 다하면 한 번 되살아나 흡혈귀의 본모습이 된다(막대 자료의 awaken). 단계 자료의 act는 그때 반드시 보여 줄 협공이다

const FLOOR := 0.12

## 짝이 겪은 일을 따라 하는 중. 서로 끝없이 주고받지 않게 한다
var _echo: bool = false
## 본모습을 드러냈는가
var second: bool = false


func build() -> void:
	super.build()
	if data.get("lead", false):
		duet = Ball.new()
		duet.lead = self


func leader() -> VampMate:
	return self if duet != null else partner() as VampMate


func ball() -> Ball:
	var who := leader()
	return who.duet as Ball if who != null else null


func receive(hit: Combat.Hit) -> void:
	var plan := ball()
	# 꼭 보여 줄 협공을 기다리거나 하는 동안에는 다음 단계까지만 다친다
	if plan != null and plan.due != "" and not _echo:
		var steps := _phases()
		var least := max_hp * (float(steps[next_phase]["at"]) if next_phase < steps.size() else FLOOR) + 1.0
		hit.amount = minf(hit.amount, maxf(hp - least, 0.0))
	var mate := partner() as VampMate
	super.receive(hit)
	if _echo or mate == null:
		return
	mate.hp = hp
	if dead:
		mate._echo = true
		mate.hp = 1.0
		if plan != null:
			plan.halt()
		var tags_list: Array[String] = ["effect"]
		game.combat.apply(mate, 9999.0, "effect", mate.position, null, tags_list)


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	post_left = 0.0
	if spec.has("pace_mul"):
		pace *= float(spec["pace_mul"])
	if spec.has("awaken"):
		_reveal()
	# 협공은 이끄는 쪽의 자료에 적혀 있다
	if duet != null:
		var plan := duet as Ball
		plan.halt()
		if spec.has("act"):
			plan.due = spec["act"]
			plan.rest = 0.4
		elif spec.has("awaken"):
			plan.rest = Duet.FIRST
	if _echo:
		return
	var mate := partner() as VampMate
	if mate == null:
		return
	mate._echo = true
	mate.max_hp = max_hp
	mate.hp = hp
	if mate.bar != bar:
		mate.bar = bar
		mate._open(mate.bars[bar])
		mate._shift(mate.bars[bar])
	else:
		mate.next_phase = next_phase
		mate._shift(mate._phases()[next_phase - 1])
	mate._echo = false


## 본모습: 공격마다 적어 둔 second의 값으로 세진다
func _reveal() -> void:
	second = true
	for i in attacks.size():
		if attacks[i].spec.has("second"):
			var old := attacks[i]
			attacks[i] = FoeAttack.make(self, old.spec.merged(old.spec["second"], true))
			attacks[i].enabled = old.enabled
	current = null


## 둘이 나란히 서서 깨어난다
func awake_home() -> Vector3:
	return super() + Vector3(-1.3 if duet != null else 1.3, 0, 0)


func refuge(p: Vector3) -> Vector3:
	var plan := ball()
	var out := plan.refuge(p) if plan != null else Vector3.INF
	return out if out != Vector3.INF else super(p)


func _exit_tree() -> void:
	super()
	if duet != null:
		(duet as Ball).halt()
