extends TallHero
## 플로레인 · 숲의 부엌
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 ffbd52 f88526 af431e 94bc43 54842e 214931 ffe1ce ef9676 492237 fff9cf ead49a b08965 cc8146 894327 4f2730 fffafa eec292 b27461 c8f257 70bc42 2c6242 83cc27 b190ed".split(" ")
	for i in inks.size():
		colors[i+1] = Color.html(inks[i])
	tones = {"hair":[2,3,4],"light":[2,2,3],"cloth":[5,6,7],"dark":[6,7,7],
		"skin":[8,8,9],"second":[11,12,13],"hide":[14,15,16],"white":[17,17,18],
		"metal":[17,18,19],"accent":[20,21,22],"bright":[20,20,21],"gem":[24,24,24],"ink":[7,1,1]}
	deeper = {2:4,3:4,4:7,5:7,6:7,7:1,8:9,9:10,11:13,12:13,13:16,14:16,15:16,16:1,17:19,18:19,19:7,20:22,21:22,22:7}
	weights = {17:1.35,20:1.6,21:1.6,24:1.5}

# 단면의 높이와 두 반지름
func tube(j:Node3D,t:String,rows:Array,at:=Vector3.ZERO,arc:=Vector2(0,360),bias:=0.0) -> void:
	var rings := []
	for r:Array in rows:
		rings.append([Vector3(0,r[0],0),Vector2(r[1],r[2])])
	put(loft(rings,arc.x,arc.y,16),t,j,at,Vector3.ZERO,bias)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3,bias:=0.0) -> void:
	put(ball(r),t,j,p,Vector3.ZERO,bias)

func box(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	put(plate([Vector2(-r.x,r.y),Vector2(r.x,r.y),Vector2(r.x,-r.y),Vector2(-r.x,-r.y)],2*r.z,.009,.005),t,j,p,rot)

func room() -> Vector2:
	return Vector2(1.86,2.47)

func rest() -> Dictionary:
	return {"body":Vector3(1,-5,0),"head":Vector3(-23,5,0),"arm_r":Vector3(-8,0,-24),"fore_r":-31,"wrist":Vector3.ZERO,
		"arm_l":Vector3(-23,0,26),"fore_l":-49}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.012*sin(TAU*n/count)-.012}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var kneel := action=="smash"
			var t := n-(2 if kneel else 1)
			var turn:int = [-21,-47,-53,-56,-22][t+2]
			p = _lunge({},.68 if action=="slash_a" else -.69)
			p.body = Vector3(3,turn,0)
			p.head = Vector3(-24,-turn*.96,0)
			p.arm_l = Vector3([-46,-78,-92,-94,-61][t+2],-turn,0)
			p.fore_l = [-23,-14,0,0,-17][t+2]
			p.arm_r = Vector3([-56,-40,-19,17,4][t+2],[-6,8,22,9,0][t+2],[-5,-42,-57,-63,-28][t+2])
			p.fore_r = [-61,-88,-112,-132,-72][t+2]
			p.draw = true
			p.release = t>0
			p.cant = -.38 if action=="slash_b" else .04
			if kneel:
				p.merge({"leg_l":Vector3(-87,0,12),"shin_l":88,"leg_r":Vector3(5,0,-9),"shin_r":87,"lift":-.247,"flare":8},true)
		"guard":
			p = _lunge({"arm_l":Vector3([-41,-72,-91][n],-21,5),"fore_l":[-63,-36,-14][n],"shield":Vector3(0,12,0),"pan":true},.67)
		"leap":
			p = {"lift":[.17,.103][n],"body":Vector3(12,0,0),"head":Vector3(-31,0,0),"arm_l":Vector3(-34,0,53),"fore_l":-38,"arm_r":Vector3(12,0,-45),"fore_r":-27,
				"leg_l":Vector3(-53,0,8),"shin_l":81,"leg_r":Vector3(23,0,-9),"shin_r":46,"flare":14,"wind":Vector3(0,.28,-1)}
		"throw":
			p = _lunge({"arm_r":Vector3([-39,-95,-73][n],10,-11),"fore_r":[-59,-9,-28][n],"fox":n+1},.66)
		"burst":
			p = {"body":Vector3(8,[-12,4,12,-3][n],0),"head":Vector3(-11,0,0),"arm_r":Vector3([-54,-69,-53,-41][n],[24,35,52,32][n],-9),
				"fore_r":-51,"arm_l":Vector3(-22,0,27),"fore_l":-69,"stir":n+1}
		"down":
			p.drop = n+1
			p.wrist = Vector3(-49,0,-23)
		_:
			p.wrist = Vector3.ZERO
	return p


func _dress(_variant:Variant) -> void:
	# 뼈대 전체를 발바닥 기준으로 맞춘다.
	joints.hip.scale = Vector3.ONE*1
	joints.hip.position *= 1
	var body:Node3D = joints.body
	part()
	tube(body,"cloth",[[-.025,.158,.121],[.114,.127,.107],[.335,.18,.151],[.45,.16,.116],[.49,.089,.085]])
	tube(body,"skin",[[.435,.074,.075],[.61,.066,.065]])
	for s:int in [-1,1]:
		var side := "r" if s<0 else "l"
		var leg:Node3D = joints["leg_"+side]
		var shin:Node3D = joints["shin_"+side]
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		var hand:Node3D = joints["hand_"+side]
		part()
		tube(leg,"skin",[[.035,.1,.102],[-.23,.097,.098],[-.423,.078,.082]])
		tube(shin,"skin",[[.032,.078,.084],[-.12,.075,.079],[-.347,.054,.064]])
		orb(shin,"hide",Vector3(0,-.352,.04),Vector3(.081,.058,.138))
		part()
		tube(arm,"cloth",[[.059,.049,.05],[0,.087,.093],[-.278,.064,.068]])
		tube(fore,"skin",[[.035,.068,.068],[-.258,.052,.054]])
		orb(arm,"cloth",Vector3(.017*s,-.047,0),Vector3(.114,.135,.123))
		tube(arm,"dark",[[-.126,.096,.092],[-.174,.087,.087]])
		tube(shin,"hide",[[-.153,.091,.098],[-.26,.069,.08],[-.37,.072,.092]])
		tube(shin,"metal",[[-.147,.096,.101],[-.19,.094,.095]])
		orb(hand,"skin",Vector3(0,-.029,0),Vector3(.066,.078,.061),.4)
	_skirt()
	part()
	orb(joints.head,"skin",Vector3(0,.194,0),Vector3(.184,.196,.183),.73)
	_face(joints.head)
	_bow()

func _skirt() -> void:
	part()
	var top := Vector2(.184,.166)
	var low := Vector2(.359,.31)
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(74,184) if back else Vector2(-4,109)
			var b := Vector2(77,183) if back else Vector2(-4,107)
			put(gore(a*s,b*s,top,low,.521),"cloth",j)

			if not back:
				put(gore(Vector2(-3,49)*s,Vector2(-3,43)*s,top,low,.521,Vector2(0,.896),.013),"second",j,Vector3.ZERO,Vector3.ZERO,.26)
				put(gore(Vector2(-3,49)*s,Vector2(-3,43)*s,top,low,.521,Vector2(.743,.808),.023),"cloth",j)

func _face(h:Node3D) -> void:
	eyes(10,22,23,Vector3(.06,.144,.15))
	for m:Dictionary in stamps:
		m.least = .21
		m.deep = .16
		var s:int = m.dots[1][0]
		if not pose.shut:
			m.dots.append([2*s,-1,10])
			m.dots.append([2*s,0,17])
			m.dots[4][2] = 20
	part()
	var cap := []
	for k in 12:
		var a := deg_to_rad(k*8.9)
		cap.append([Vector3(0,.222*cos(a),0),Vector2(.221,.214)*sin(a)])
	put(loft(cap),"hair",h,Vector3(0,.21,-.02),Vector3(-36,0,0))
	for s in [-1,1]:
		put(rope([Vector3(.07*s,.352,.08),Vector3(.146*s,.292,.125),Vector3(.18*s,.171,.089),Vector3(.151*s,.077,.117)],[.066,.066,.042,.004],.68),"hair",h)
	put(rope([Vector3(-.035,.384,.092),Vector3(-.068,.31,.158),Vector3(-.045,.232,.19),Vector3(-.015,.151,.181)],[.065,.058,.039,.003],.66),"light",h)
	for s in [-1,1]:
		put(plate([Vector2(.145*s,.195),Vector2(.368*s,.27),Vector2(.246*s,.137),Vector2(.147*s,.102)],.057,.029,.022),"skin",h,Vector3(0,0,.01),Vector3.ZERO,.5)
		put(plate([Vector2(.18*s,.173),Vector2(.298*s,.226),Vector2(.201*s,.13)],.016),"skin",h,Vector3(0,0,.062),Vector3.ZERO,-.6)

	for i in range(-2,3):
		var u := i*.5
		var a := absf(u)
		put(rope([Vector3(.126*u,.066,.018),Vector3(.156*u,-.12,-.062+.069*a),Vector3(.184*u,-.39,-.133+.068*a),Vector3(.164*u,-.556,-.135+.044*a),Vector3(.089*u,-.655+.072*a,-.093)],[.081,.103,.123,.108,.005],.91),"hair",joints.hair)
	put(rope([Vector3(-.15,.19,.053),Vector3(-.183,.035,.076),Vector3(-.143,-.068,.153)],[.071,.061,.047]),"hair",h)
	var b:Node3D = joints.body
	for i in 5:
		orb(b,"light" if i%2==0 else "hair",Vector3(-.151+.024*(i%2),.5-.07*i,.121+.013*i),Vector3(.058-i*.003,.066,.05))
	orb(b,"hide",Vector3(-.142,.178,.173),Vector3(.047,.028,.047))
	put(rope([Vector3(-.14,.18,.17),Vector3(-.151,.113,.18),Vector3(-.119,.065,.195)],[.029,.045,.003]),"hair",b)

	tube(b,"second",[[.376,.191,.165],[.116,.144,.129],[.017,.173,.138]],Vector3.ZERO,Vector2(-54,54),.38)
	tube(b,"hide",[[.079,.176,.149],[-.014,.192,.177]])
	for s in [-1,1]:
		put(rope([Vector3(.118*s,.47,.06),Vector3(.11*s,.355,.132)],[.024,.025]),"second",b)
		put(plate([Vector2(0,0),Vector2(.166*s,.088),Vector2(.184*s,-.073),Vector2(.124*s,-.109)],.065,.022,.011),"second",b,Vector3(0,-.054,-.252),Vector3.ZERO,.4)
		put(rope([Vector3(.025*s,-.027,-.215),Vector3(.091*s,-.301,-.324)],[.033,.049],.45),"second",b,Vector3.ZERO,Vector3.ZERO,.5)
	orb(b,"second",Vector3(0,-.043,-.261),Vector3(.054,.054,.051))

	orb(b,"second",Vector3(.163,-.071,.144),Vector3(.077,.095,.068))
	for s in [-1,1]:
		orb(b,"accent",Vector3(.16+.034*s,.028,.151),Vector3(.03,.068,.036))
	orb(b,"gem",Vector3(.18,.094,.149),Vector3(.03,.054,.034))
	box(b,"hide",Vector3(-.169,-.061,.13),Vector3(.066,.082,.048))

func _bow() -> void:
	part()
	if pose.get("pan",false):
		orb(joints.shield,"metal",Vector3(0,0,.061),Vector3(.302,.302,.077))
		orb(joints.shield,"dark",Vector3(0,0,.116),Vector3(.257,.257,.053))
		orb(joints.shield,"metal",Vector3(0,0,.161),Vector3(.083,.083,.067))
		return
	if pose.get("stir",0)>0:
		var pot := joint("pot",Vector3(0,.887,.465))
		tube(pot,"dark",[[.08,.23,.23],[-.102,.202,.202],[-.151,.088,.088]])
		tube(pot,"metal",[[.115,.25,.25],[.063,.25,.25]])
		orb(pot,"hair",Vector3(0,.06,0),Vector3(.218,.033,.218))
		var grip_l := _world(joints.hand_l).origin-pot.position
		put(rope([Vector3(.175,.04,0),grip_l],[.038,.029]),"hide",pot)
		var angle:float = pose.stir*PI*.5
		var tip := Vector3(.134*cos(angle),.062,.129*sin(angle))
		var grip := _world(joints.hand_r).origin-pot.position
		put(rope([tip,grip*1.43-tip*.43],[.032,.026]),"hide",pot)
		orb(pot,"metal",tip,Vector3(.067,.066,.062))
		return
	var h:Node3D = joints.hand_l
	# 활의 위아래 끝은 시위 쪽으로 휜다.
	var bow := joint("yew",Vector3(0,-.038,0),h)
	bow.basis = _world(h).basis.inverse()*Basis.from_euler(Vector3(.02,.25,-.33-.395*pose.get('drop',0)))
	var r:Node3D = joints.hand_r
	var drawn:bool = pose.get("draw",false)
	if drawn:
		if not pose.release:
			# 두 팔 길이를 유지하며 화살을 든 손을 활 손잡이 높이에 맞춘다.
			var arm:Node3D = joints.arm_r
			var fore:Node3D = joints.fore_r
			var shoulder := _world(arm).origin
			var target := _world(bow).origin-Vector3(0,0,.54)
			var reach := (target-shoulder).limit_length(.47)
			var bend := Vector3.LEFT.slide(reach.normalized()).normalized()
			var elbow := reach*.5+bend*sqrt(maxf(.24*.24-reach.length_squared()*.25,0))
			arm.basis = _world(joints.body).basis.inverse()*Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
			fore.basis = _world(arm).basis.inverse()*Basis(Quaternion(Vector3.DOWN,(reach-elbow).normalized()))
		bow.basis = _world(h).basis.inverse()*Basis(Vector3.BACK,pose.cant)
	var pull := _world(bow).affine_inverse()*_world(r).origin if drawn and not pose.get('release',false) else Vector3(0,0,-.205)
	for s in [-1,1]:
		var tip := Vector3(0,.722*s,-.205)
		put(rope([Vector3.ZERO,Vector3(0,.197*s,.04),Vector3(0,.436*s,-.013),Vector3(0,.618*s,-.164),tip],[.034,.046,.035,.026,.015]),"hide",bow)
		put(rope([tip,pull],[.01,.01]),"second",bow)
		for k in [-1,1]:
			put(rope([Vector3(0,.434*s,-.021),Vector3(.064*k,.507*s,-.025),Vector3(.107*k,.591*s,-.041)],[.023,.058,.002],.58),"accent",bow)

	if drawn:
		if not pose.release:
			var end := (Vector3.ZERO-pull).normalized()*.32
			put(rope([pull,end],[.017,.018]),"second",bow)
			put(rope([end,end*1.4],[.055,.003]),"metal",bow)
		return
	if pose.get("fox",0)>0:
		var fox := joint("fox",Vector3(-.12,.64+.19*sin(pose.fox),.26+.294*pose.fox))
		orb(fox,"hair",Vector3.ZERO,Vector3(.111,.105,.192))
		orb(fox,"light",Vector3(0,.092,.162),Vector3(.121,.107,.116))
		for s in [-1,1]:
			put(rope([Vector3(.073*s,.132,.15),Vector3(.108*s,.264,.138)],[.062,.003]),"hair",fox)
			orb(fox,"ink",Vector3(.05*s,.11,.264),Vector3.ONE*.018)
		put(rope([Vector3(0,0,-.11),Vector3(.086,.049,-.236),Vector3(.143,.23,-.312)],[.057,.088,.004]),"light",fox)
		return
	put(rope([Vector3(0,.22,0),Vector3(0,-.55,0)],[.016,.017]),"second",r)
	put(rope([Vector3(0,-.505,0),Vector3(0,-.646,0)],[.055,.002]),"metal",r)
	put(rope([Vector3(0,.132,0),Vector3(0,.232,0)],[.025,.046],.54),"accent",r)

