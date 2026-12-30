extends TallHero
## 브린 · 4등신
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 62588d 31294e 17152e 80469a 492060 241138 ffd6bf d88874 441e2b cebad8 837796 40354e 564561 2e223b 181323 ece4ff a398b3 584764 e78aff a231dd 620e99 f37c33 ff6efa".split(" ")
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


func strand(j:Node3D,t:String,path:PackedVector3Array,radii:PackedFloat32Array,flat:=1.0) -> void:
	put(rope(path,radii,flat),t,j)

func room() -> Vector2:
	return Vector2(1.91,2.9)

func rest() -> Dictionary:
	return {"body":Vector3(2,-6,0),"head":Vector3(-23,6,0),"arm_r":Vector3(-9,0,-32),"fore_r":-32,"wrist":Vector3(-21,0,0),
		"arm_l":Vector3(-16,0,33),"fore_l":-48}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.013*sin(TAU*n/count)-.013,"wave":TAU*n/count}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b":
			var d := 1 if action=="slash_a" else -1
			# 절도: 왼손으로 겨누며 감았다가, 깊게 디디며 곧게 뻗고(왼손은 허리로), 그 자세로 멈춘 뒤, 팔을 접어 다시 겨눈다
			p = _lunge({},[-.7,1.5,1.5,.6][n]*d)
			p.body = Vector3([6,20,16,7][n],[-64,16,50,10][n]*d,0)
			p.head = Vector3(-20-p.body.x,-.85*p.body.y,0)
			p.arm_r = Vector3([-98,-90,-90,-60][n],[-46,-16,12,-20][n]*d,0)
			p.fore_r = [-92,0,0,-96][n]
			p.wrist = Vector3([0,0,0,-30][n],0,0)
			p.arm_l = [Vector3(-82,24*d,0),Vector3(42,0,30),Vector3(46,0,30),Vector3(-52,10*d,10)][n]
			p.fore_l = [-6,-98,-98,-50][n]
			p.flare = [6,26,20,8][n]
			p.thrown = n in [1,2]
		"smash":
			p.double = true
			p.thrown = n in [2,3]
			p.grip = [Vector3(0,.54,.27),Vector3(0,.711,.281),Vector3(0,.414,.324),Vector3(0,.199,.289),Vector3(0,.164,.257)][n]
			p.blade = [Vector3(-.61,.8,.31),Vector3(0,1,-.55),Vector3(-.38,-.37,1),Vector3(0,-.73,.68),Vector3(-.85,-.31,.41)][n]
		"guard":
			p = _lunge({"arm_r":Vector3(-74,38,-8),"fore_r":-66,"arm_l":Vector3(-54,-47,11),"fore_l":-62,"wrist":Vector3(0,0,-53)},.54)
			if n==2:
				p.merge({"arm_r":Vector3(-67,0,-61),"arm_l":Vector3(-63,0,59),"fore_r":-23,"fore_l":-19},true)
		"burst":
			p = {"arm_r":Vector3(-9,0,-41),"fore_r":-23,"arm_l":Vector3([-31,-61,-94,-109][n],0,34),"fore_l":-41,"fruit":n+1,"flare":n*5}
		"down":
			p.wrist = Vector3(-64,0,-35)
			p.fallen = n==2
	return p


func _dress(_variant:Variant) -> void:
	var b:Node3D = joints.body
	var h:Node3D = joints.head
	part()
	tube(b,"cloth",[[-.08,.16,.129],[.121,.138,.111],[.36,.184,.141],[.446,.178,.113],[.505,.079,.079]])
	tube(b,"skin",[[.45,.079,.076],[.625,.067,.071]])
	for s:int in [-1,1]:
		var side := "r" if s<0 else "l"
		var leg:Node3D = joints["leg_"+side]
		var shin:Node3D = joints["shin_"+side]
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		var hand:Node3D = joints["hand_"+side]
		part()
		tube(leg,"hide",[[.038,.094,.105],[-.23,.088,.097],[-.427,.071,.081]])
		tube(shin,"hide",[[.04,.078,.084],[-.115,.078,.08],[-.361,.062,.071]])
		orb(shin,"hide",Vector3(0,-.353,.037),Vector3(.077,.057,.136))
		part()
		tube(arm,"cloth",[[.06,.046,.052],[.007,.089,.094],[-.266,.064,.068]])
		tube(fore,"cloth",[[.04,.072,.071],[-.263,.053,.058]])
		tube(fore,"cloth",[[.045,.094,.095],[-.204,.185,.155]])
		tube(fore,"second",[[-.197,.187,.156],[-.24,.195,.165]])
		strand(fore,"cloth",[Vector3(0,-.136,-.039),Vector3(0,-.279,-.183),Vector3(0,-.463,-.234)],[.129,.102,.004])
		orb(arm,"hide",Vector3(.054*s,-.046,0),Vector3(.191,.141,.154))
		for k in 3:
			var p := Vector3((.019+.075*k)*s,.008-.059*k,.071)
			strand(arm,"second",[p,p+Vector3(.095*s,.066,.012),p+Vector3(.163*s,.151,0)],[.059,.032,.003])
		orb(arm,"accent",Vector3(.198*s,-.124,.069),Vector3(.045,.06,.041))
		orb(hand,"skin",Vector3(0,-.027,0),Vector3(.063,.078,.065),.36)
	_skirt()
	tube(b,"cloth",[[.48,.204,.17],[.212,.194,.154]],Vector3.ZERO,Vector2(107,253),.25)
	tube(b,"second",[[.111,.183,.162],[.074,.196,.168]],Vector3.ZERO,Vector2(75,285))
	tube(b,"hide",[[.121,.172,.155],[.02,.19,.167]])
	orb(b,"gem",Vector3(0,.064,.169),Vector3(.048,.072,.032))
	for s in [-1,1]:
		orb(b,"accent",Vector3(.123*s,.075,.122),Vector3(.031,.041,.031))
	part()
	orb(h,"skin",Vector3(0,.187,0),Vector3(.183,.196,.18),.65)
	_face(h)
	_weapon()

func _skirt() -> void:
	part()
	var top := Vector2(.173,.149)
	var low := Vector2(0.445,0.386)
	var length := 0.812
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(71,183) if back else Vector2(-3,108)
			var z := Vector2(76,182) if back else Vector2(0,109)
			put(gore(a*s,z*s,top,low,length),"cloth",j)

			put(gore(a*s,z*s,top,low,length,Vector2(.942,1),.009),"second",j)
			if back:
				put(gore(Vector2(130,143)*s,Vector2(140,149)*s,top,low,length,Vector2(.1,.935),.011),"cloth",j,Vector3.ZERO,Vector3.ZERO,.42)
			if not back:
				put(gore(Vector2(a.x,a.x+11)*s,Vector2(z.x,z.x+7)*s,top,low,length,Vector2(0,1),.009),"second",j)

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.061,.149,.156))
	for m:Dictionary in stamps:
		m.least = .21
		m.deep = .16
		if not pose.shut:
			var s:int = m.dots[1][0]
			m.dots.append([s*2,-1,10])
			m.dots.append([s*2,0,17])
			m.dots[4][2] = 10
	part()
	var cap := []
	for k in 12:
		var a := deg_to_rad(k*9.1)
		cap.append([Vector3(0,.224*cos(a),0),Vector2(.222,.212)*sin(a)])
	put(loft(cap),"hair",h,Vector3(0,.205,-.022),Vector3(-36,0,0))
	for s in [-1,1]:
		strand(h,"hair",[Vector3(.083*s,.351,.092),Vector3(.154*s,.278,.113),Vector3(.184*s,.169,.069),Vector3(.166*s,.085,.08)],[.065,.061,.043,.004],.7)
	strand(h,"hair",[Vector3(-.045,.365,.116),Vector3(-.043,.292,.178),Vector3(-.017,.23,.19),Vector3(.028,.157,.177)],[.068,.06,.043,.003],.55)
	for s in [-1,1]:
		put(plate([Vector2(.152*s,.194),Vector2(.342*s,.283),Vector2(.193*s,.088)],.05),"skin",h,Vector3.ZERO,Vector3.ZERO,.5)
		strand(h,"hair",[Vector3(.13*s,.305,0),Vector3(.218*s,.252,-.036),Vector3(.263*s,.296,-.059)],[.078,.062,.002])
	orb(h,"hair",Vector3(0,.203,-.091),Vector3(.193,.181,.143))

	tube(h,"second",[[.346,.224,.216],[.304,.239,.232]],Vector3(0,0,-.009))
	for s in [-1,1]:
		for k in 2:
			strand(h,"second",[Vector3((.089+.091*k)*s,.32,.166-.098*k),Vector3((.143+.091*k)*s,.362,.152-.1*k),Vector3((.157+.113*k)*s,.422+.071*k,.136-.117*k)],[.036,.026,.002])
	orb(h,"gem",Vector3(0,.321,.237),Vector3(.032,.055,.024))
	var b:Node3D = joints.body
	tube(b,"cloth",[[.636,.229,.21],[.444,.144,.118]],Vector3(0,0,-.041),Vector2(63,297))
	put(plate([Vector2(-.123,.491),Vector2(.123,.491),Vector2(0,.123)],.036),"skin",b,Vector3(0,0,.134),Vector3.ZERO,.6)
	for s in [-1,1]:
		put(line([Vector2(.086*s,.418),Vector2(.029*s,.358),Vector2(0,.228)],.036),"accent",b,Vector3(0,0,.156))
	orb(b,"gem",Vector3(0,.455,.173),Vector3(.044,.058,.027))

func _weapon() -> void:
	part()
	var hand:Node3D = joints.hand_r
	if pose.get("fallen",false):
		# 옆으로 누웠을 때 손잡이와 날을 바닥과 나란히 둔다.
		hand.basis = _world(joints.fore_r).basis.inverse()*Basis(Vector3.RIGHT,PI*.5)
	if pose.get("double",false):
		_two_hands(pose.grip,pose.blade)
		hand.rotate_object_local(Vector3.UP,-1.11)
	# 날이 사슬에 매달려 날아가는 동안 손에는 짧은 손잡이만 남는다(look/vine_chain.gd)
	if pose.get("thrown",false):
		strand(hand,"hide",[Vector3(0,.2,0),Vector3(0,-.3,0)],[.04,.05])
		orb(hand,"accent",Vector3(0,-.3,0),Vector3(.066,.06,.066))
		return
	strand(hand,"hide",[Vector3(0,.251,0),Vector3(.031,-.227,0),Vector3(0,-.61,0)],[.036,.044,.052])
	strand(hand,"metal",[Vector3(0,-.606,0),Vector3(-.212,-.68,0),Vector3(-.42,-.627,0),Vector3(-.59,-.445,0),Vector3(-.667,-.201,0)],[.094,.099,.074,.043,.002],.52)
	strand(hand,"hide",[Vector3(.124,-.472,0),Vector3(-.036,-.648,0),Vector3(-.294,-.722,0),Vector3(-.47,-.596,0)],[.003,.093,.058,.003])
	for k in 3:
		strand(hand,"second",[Vector3(.02,-.168-.146*k,0),Vector3(.112,-.222-.146*k,0)],[.036,.002])
	orb(hand,"accent",Vector3(0,-.593,.027),Vector3(.062,.074,.069))

	if pose.get("fruit",0)>0:
		var palm:Node3D = joints.hand_l
		var fruit := joint("fruit",_world(palm).origin+Vector3(0,.104+.035*pose.fruit,0))
		orb(fruit,"accent",Vector3.ZERO,Vector3(.098,.116,.098))
		orb(fruit,"gem",Vector3(-.039,.041,.067),Vector3.ONE*.036)
		strand(fruit,"second",[Vector3(0,.092,0),Vector3(.051,.171,0),Vector3(.125,.178,0)],[.024,.044,.002])
		for s in [-1,1]:
			strand(palm,"skin",[Vector3(.027*s,0,0),Vector3(.047*s,-.156,.033)],[.038,.019])

# 두 팔 길이를 유지하면서 손잡이의 서로 다른 두 곳을 잡는다.
func _grip(side:String,target:Vector3) -> void:
	var arm:Node3D = joints["arm_"+side]
	var fore:Node3D = joints["fore_"+side]
	var v := (target-_world(arm).origin).limit_length(.479)
	var axis := Vector3(-1 if side=="r" else 1,-.82,-.28).slide(v.normalized()).normalized()
	var elbow := .5*v+axis*sqrt(maxf(0,.0576-v.length_squared()*.25))
	arm.basis = _world(joints.body).basis.inverse()*Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
	fore.basis = _world(arm).basis.inverse()*Basis(Quaternion(Vector3.DOWN,(v-elbow).normalized()))

func _two_hands(grip:Vector3,direction:Vector3) -> void:
	var d := direction.normalized()
	var center := _world(joints.body)*grip
	_grip("r",center+.079*d)
	_grip("l",center-.079*d)
	var angle := (_world(joints.hand_l).origin-_world(joints.hand_r).origin).normalized()
	var h:Node3D = joints.hand_r
	h.basis = _world(joints.fore_r).basis.inverse()*Basis(Quaternion(Vector3.DOWN,angle * -1.0))

