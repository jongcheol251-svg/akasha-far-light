extends TallHero
## 로빈 · 4등신
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 ffe6a5 eca657 9e542c d78c5a a15a39 5b322b ffe3cb eea582 522735 fde099 cb883d 83492a 926045 59392f 301f28 fffcf1 c7c1bc 797582 9ad559 4c8836 234429 258cff 8bf547".split(" ")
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
	return Vector2(1.76,2.48)

func rest() -> Dictionary:
	return {"body":Vector3(2,-6,0),"head":Vector3(-23,6,0),"arm_r":Vector3(-9,0,-23),"fore_r":-32,"wrist":Vector3(-21,0,0),
		"arm_l":Vector3(-16,0,23),"fore_l":-48}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.013*sin(TAU*n/count)-.013,"wave":TAU*n/count}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var horizontal := action=="smash"
			var t := n-(2 if horizontal else 1)
			var turn:int = [-21,-47,-53,-56,-22][t+2]
			p = _lunge({},1.1 if action=="slash_a" else -1.12)
			p.body = Vector3(3,turn,0)
			p.head = Vector3(-24,-turn*.96,0)
			p.arm_l = Vector3([-46,-78,-92,-94,-61][t+2],-turn,0)
			p.fore_l = [-23,-14,0,0,-17][t+2]
			p.arm_r = Vector3([-56,-40,-19,17,4][t+2],[-6,8,22,9,0][t+2],[-5,-42,-57,-63,-28][t+2])
			p.fore_r = [-61,-88,-112,-132,-72][t+2]
			p.draw = true
			p.release = t>0
			p.cant = -1.52 if horizontal else (-.32 if action=="slash_b" else .07)

			p.wind = Vector3(.35,.16,-.81)
			p.flare = 13
		"leap":
			p = {"tilt":Vector3(0,[108,278][n],[-22,24][n]),"body":Vector3(33,0,0),"head":Vector3(-21,0,0),"lift":.205,
				"leg_r":Vector3(-68,0,-8),"shin_r":95,"leg_l":Vector3(-88,0,9),"shin_l":106,"arm_l":Vector3(-61,0,28),"fore_l":-69,
				"arm_r":Vector3(-31,0,-25),"fore_r":-81,"flare":26,"wind":Vector3(1,.48,-.7)}
		"down":
			p.drop = n+1
			p.wrist = Vector3(-51,0,-28)
		_:
			p.wrist = Vector3.ZERO
	return p


func _dress(_variant:Variant) -> void:
	var b:Node3D = joints.body
	var h:Node3D = joints.head
	part()
	tube(b,"accent",[[-.08,.16,.129],[.121,.138,.111],[.36,.184,.141],[.446,.178,.113],[.505,.079,.079]])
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
		tube(fore,"hide",[[.04,.072,.071],[-.263,.053,.058]])
		tube(arm,"cloth",[[.041,.073,.084],[-.15,.141,.131]])
		tube(arm,"dark",[[-.146,.133,.127],[-.185,.138,.129]])
		tube(fore,"white",[[.031,.078,.079],[-.02,.076,.078]])
		tube(shin,"hide",[[.017,.091,.099],[-.13,.081,.081]])
		tube(shin,"metal",[[-.258,.074,.082],[-.293,.074,.079]])
		tube(shin,"second",[[-.052,.096,.099],[-.092,.094,.099]])
		orb(hand,"hide",Vector3(0,-.027,0),Vector3(.063,.078,.065),.36)
	_skirt()
	tube(b,"cloth",[[.475,.193,.159],[.242,.243,.187],[.008,.191,.169]],Vector3.ZERO,Vector2(54,306))
	tube(b,"hide",[[.097,.172,.148],[.015,.19,.167]])
	box(b,"second",Vector3(0,.06,.151),Vector3(.041,.043,.018))
	var q := joint("quiver",Vector3(-.122,.334,-.297),b)
	q.rotation_degrees.z = 39
	strand(b,"hide",[Vector3(-.19,.404,-.129),Vector3(-.186,.398,-.287)],[.051,.056])
	tube(q,"hide",[[.24,.092,.097],[-.241,.082,.082],[-.264,.001,.001]])
	for y in [-.223,.174]:
		tube(q,"second",[[y+.042,.098,.103],[y,.098,.101]])
	for i in [-1,0,1]:
		strand(q,"white",[Vector3(i*.04,.218,0),Vector3(i*.057,.416+i*.052,0)],[.019,.028])
	part()
	orb(h,"skin",Vector3(0,.187,0),Vector3(.183,.196,.18),.65)
	_face(h)
	_weapon()

func _skirt() -> void:
	part()
	var top := Vector2(.173,.149)
	var low := Vector2(0.367,0.319)
	var length := 0.617
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(71,183) if back else Vector2(35,108)
			var z := Vector2(76,182) if back else Vector2(39,109)
			put(gore(a*s,z*s,top,low,length),"cloth",j)

			put(gore(a*s,z*s,top,low,length,Vector2(.942,1),.009),"hair",j)
			if not back:
				put(gore(Vector2(a.x,a.x+11)*s,Vector2(z.x,z.x+7)*s,top,low,length,Vector2(0,1),.009),"hair",j)

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.058,.143,.156))
	for m:Dictionary in stamps:
		m.least = .21
		m.deep = .16
		if not pose.shut:
			var s:int = m.dots[1][0]
			m.dots.append([s*2,-1,10])
			m.dots.append([s*2,0,17])
			m.dots[4][2] = 23
	part()
	var cap := []
	for k in 12:
		var a := deg_to_rad(k*9.1)
		cap.append([Vector3(0,.224*cos(a),0),Vector2(.222,.212)*sin(a)])
	put(loft(cap),"hair",h,Vector3(0,.205,-.022),Vector3(-36,0,0))
	for s in [-1,1]:
		strand(h,"hair",[Vector3(.083*s,.351,.092),Vector3(.154*s,.278,.113),Vector3(.184*s,.169,.069),Vector3(.166*s,.085,.08)],[.065,.061,.043,.004],.7)
	strand(h,"light",[Vector3(-.045,.365,.116),Vector3(-.043,.292,.178),Vector3(-.017,.23,.19),Vector3(.028,.157,.177)],[.068,.06,.043,.003],.55)
	strand(h,"hair",[Vector3(.028,.336,.134),Vector3(.087,.258,.152),Vector3(.116,.213,.135)],[.054,.041,.004],.59)
	# 열린 후드의 앞단은 이마를 지나 어깨로 벌어진다.
	tube(h,"cloth",[[.495,.024,.058],[.437,.177,.195],[.329,.239,.244],[.17,.257,.255],[-.016,.31,.283],[-.105,.254,.222]],Vector3(0,0,-.042),Vector2(45,315))
	tube(h,"cloth",[[.495,.024,.058],[.438,.18,.21],[.362,.227,.248]],Vector3(0,0,-.031),Vector2(-57,57))
	for s in [-1,1]:
		strand(h,"cloth",[Vector3(0,.395,.209),Vector3(.114*s,.344,.207),Vector3(.189*s,.209,.154),Vector3(.227*s,.074,.142),Vector3(.253*s,-.026,.113)],[.03,.039,.045,.059,.065])

	var b:Node3D = joints.body
	tube(b,"white",[[.461,.186,.14],[.34,.189,.154],[.067,.163,.142]],Vector3.ZERO,Vector2(-33,33))
	put(rope([Vector3(.152,.46,.082),Vector3(.019,.249,.161),Vector3(-.145,.062,.085)],[.038,.043,.037],.57,Vector3(.75,-.65,0)),"hide",b)

func _weapon() -> void:
	part()
	var hand:Node3D = joints.hand_r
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
			var target := _world(bow).origin-Vector3(0,0,.604)
			var reach := (target-shoulder).limit_length(.47)
			var bend := Vector3.LEFT.slide(reach.normalized()).normalized()
			var elbow := reach*.5+bend*sqrt(maxf(.24*.24-reach.length_squared()*.25,0))
			arm.basis = _world(joints.body).basis.inverse()*Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
			fore.basis = _world(arm).basis.inverse()*Basis(Quaternion(Vector3.DOWN,(reach-elbow).normalized()))
		bow.basis = _world(h).basis.inverse()*Basis(Vector3.BACK,pose.cant)
	var pull := _world(bow).affine_inverse()*_world(r).origin if drawn and not pose.get('release',false) else Vector3(0,0,-.159)
	for s in [-1,1]:
		var tip := Vector3(0,.558*s,-.159)
		put(rope([Vector3.ZERO,Vector3(0,.197*s,.04),Vector3(0,.339*s,-.013),Vector3(0,.451*s,-.136),tip],[.034,.046,.035,.026,.015]),"hide",bow)
		put(rope([tip,pull],[.01,.01 ]),"white",bow)
		strand(bow,"second",[Vector3(0,.274*s,.013),Vector3(0,.34*s,-.014)],[.054,.05])
		if s>0:
			for k in [-1,1]:
				strand(bow,"accent",[Vector3(0,.347,0),Vector3(.102*k,.304,-.088),Vector3(.175*k,.153,-.123),Vector3(.22*k,.102,-.254)],[.032,.066,.054,.003],.62)

	if drawn:
		if not pose.release:
			var end := (Vector3.ZERO-pull).normalized()*.32
			put(rope([pull,end],[.017,.018 ]),"white",bow)
			put(rope([end,end*1.4],[.055,.003]),"metal",bow)
		return
	put(rope([Vector3(0,.22,0),Vector3(0,-.55,0)],[.016,.017]),"second",r)
	put(rope([Vector3(0,-.505,0),Vector3(0,-.646,0)],[.055,.002]),"metal",r)
	put(rope([Vector3(0,.132,0),Vector3(0,.232,0)],[.025,.046],.54),"accent",r)

