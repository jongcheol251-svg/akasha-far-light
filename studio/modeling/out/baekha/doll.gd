extends TallHero
## 백하 · 4등신
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 ffcb77 f58623 bc481a 534758 342c3f 201a2c ffe9d9 e5ad9b 482531 5289ed 2154b5 172e74 7b5d59 4f3942 271d2c fff5ec cdc2cb 706880 62edff 279cff 2053b1 1bc8ff 92fbff".split(" ")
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
	return Vector2(1.7,2.39)

func rest() -> Dictionary:
	return {"body":Vector3(2,-6,0),"head":Vector3(-23,6,0),"arm_r":Vector3(-9,0,-23),"fore_r":-32,"wrist":Vector3(-21,0,0),
		"arm_l":Vector3(-16,0,23),"fore_l":-48}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.013*sin(TAU*n/count)-.013,"wave":TAU*n/count}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var d := -1 if action=="slash_b" else 1
			var hard := action=="smash"
			var t := n-(2 if hard else 1)
			var lead := "l" if d<0 else "r"
			var back := "r" if d<0 else "l"
			p = _lunge({},d*[-.37,-.72,1.42 if hard else 1.1,.98,.51][t+2])
			p.body = Vector3([3,0,22 if hard else 10,17,4][t+2],d*[4,-47,32,49,12][t+2],0)
			p.head = Vector3(-22-p.body.x,-p.body.y*.9,0)
			p["arm_"+lead] = Vector3([-91,-143 if hard else -61,-103,-74,-41][t+2],d*[-36,-47,-48,-21,0][t+2],-16*d)
			p["fore_"+lead] = [-61,-43,-6,-9,-41][t+2]
			p["arm_"+back] = Vector3([0,-52,38,21,-9][t+2],0,45*d)
			p["fore_"+back] = -24
			p.wrist = Vector3.ZERO
			p.signal = lead
			p.wind = Vector3(.6*d,.23,-1)
		"burst":
			p = {"body":Vector3(8,[-26,-48,26,52][n],0),"arm_r":Vector3([-33,-24,-74,-131][n],[44,62,-62,-44][n],[-12,0,-36,-41][n]),
				"fore_r":[-42,-68,-14,-7][n],"wrist":Vector3.ZERO,"arm_l":Vector3(14,0,37),"fore_l":-64,"signal":"r","wind":Vector3(.8,.51,-1)}
		"run":
			var step := cos(TAU*n/count)
			p.merge({"arm_r":Vector3(3-48*step,0,-18),"arm_l":Vector3(3+48*step,0,18),"wrist":Vector3.ZERO,"fore_r":-58,"fore_l":-58},true)
		_:
			p.wrist = Vector3.ZERO
	return p


func _dress(_variant:Variant) -> void:
	var b:Node3D = joints.body
	var h:Node3D = joints.head
	part()
	tube(b,"cloth",[[-.08,.16,.129],[.121,.138,.111],[.36,.201,.153],[.446,.178,.113],[.505,.079,.079]])
	tube(b,"skin",[[.45,.079,.076],[.625,.067,.071]])
	for s:int in [-1,1]:
		var side := "r" if s<0 else "l"
		var leg:Node3D = joints["leg_"+side]
		var shin:Node3D = joints["shin_"+side]
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		var hand:Node3D = joints["hand_"+side]
		part()
		tube(leg,"cloth",[[.038,.094,.105],[-.23,.088,.097],[-.427,.071,.081]])
		tube(shin,"dark",[[.04,.078,.084],[-.115,.078,.08],[-.361,.062,.071]])
		orb(shin,"hide",Vector3(0,-.353,.037),Vector3(.077,.057,.136))
		part()
		tube(arm,"cloth",[[.06,.046,.052],[.007,.089,.094],[-.266,.064,.068]])
		tube(fore,"cloth",[[.04,.072,.071],[-.263,.053,.058]])
		box(leg,"dark",Vector3(.087*s,-.177,0),Vector3(.046,.093,.087))
		box(leg,"bright",Vector3(.129*s,-.15,0),Vector3(.012,.021,.068))
		tube(shin,"metal",[[-.297,.079,.083],[-.329,.078,.088]])
		tube(shin,"bright",[[-.161,.083,.09],[-.222,.081,.087]])
		tube(fore,"hair",[[-.047,.073,.072],[-.163,.064,.066]])
		tube(fore,"hide",[[-.151,.077,.077],[-.221,.074,.076]])
		box(fore,"bright",Vector3(.063*s,-.185,.036),Vector3(.019,.019,.027))
		box(arm,"accent",Vector3(.078*s,-.111,0),Vector3(.021,.021,.062))
		if pose.get("signal","")==side:
			for k in [-1,1]:
				strand(hand,"metal",[Vector3(.028*k,-.05,0),Vector3(.044*k,-.188,0)],[.024,.018])
		orb(hand,"hide",Vector3(0,-.027,0),Vector3(.063,.078,.065),.36)

	tube(b,"hide",[[.048,.176,.152],[-.018,.175,.153]])
	box(b,"metal",Vector3(0,.013,.153),Vector3(.052,.035,.014))
	for s in [-1,1]:
		box(b,"dark",Vector3(.123*s,.221,.122),Vector3(.053,.094,.043))
		box(b,"bright",Vector3(.129*s,.204,.167),Vector3(.018,.053,.012))
	strand(joints.hair,"second",[Vector3(0,-.159,.024),Vector3(-.125,-.287,-.146),Vector3(-.214,-.55,-.241),Vector3(-.164,-.668,-.33)],[.067,.084,.071,.069],.4)
	part()
	orb(h,"hair",Vector3(0,.187,0),Vector3(.183,.196,.18),.65)
	_face(h)

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.069,.183,.157))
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
	strand(h,"light",[Vector3(-.045,.365,.116),Vector3(-.043,.292,.178),Vector3(-.017,.23,.19),Vector3(.028,.213,.177)],[.068,.06,.043,.003],.55)
	for s in [-1,1]:
		strand(h,"hair",[Vector3(.126*s,.291,-.041),Vector3(.178*s,.409,-.042),Vector3(.248*s,.604,-.02)],[.109,.077,.003],.73)
		put(plate([Vector2(.123*s,.357),Vector2(.21*s,.532),Vector2(.211*s,.334)],.037),"skin",h,Vector3(0,0,.025),Vector3.ZERO,.52)
		strand(h,"white",[Vector3(.052*s,.082,.068),Vector3(.142*s,.101,.093),Vector3(.274*s,.125,.039)],[.075,.072,.003])
	orb(h,"white",Vector3(0,.084,.153),Vector3(.12,.075,.115),.4)
	orb(h,"ink",Vector3(0,.115,.265),Vector3(.046,.03,.03))

	for s in [-1,1]:
		strand(h,"hide",[Vector3(.223*s,.547,-.027),Vector3(.248*s,.604,-.02)],[.035,.002])
	var b:Node3D = joints.body
	tube(b,"second",[[.559,.154,.16],[.481,.208,.192],[.391,.137,.152]])
	strand(b,"second",[Vector3(-.139,.483,.085),Vector3(-.021,.392,.167),Vector3(.181,.5,.059)],[.067,.07,.064])
	strand(b,"second",[Vector3(-.118,.45,.116),Vector3(-.108,.221,.17),Vector3(-.128,.057,.156)],[.064,.067,.055],.37)
	var t:Node3D = joints.tail
	strand(t,"hair",[Vector3.ZERO,Vector3(.124,-.037,-.198),Vector3(.236,-.157,-.34),Vector3(.36,-.289,-.435)],[.087,.154,.202,.166])
	strand(t,"white",[Vector3(.309,-.228,-.419),Vector3(.4,-.354,-.466),Vector3(.486,-.484,-.479),Vector3(.53,-.498,-.435)],[.183,.154,.081,.003])

	# 귀 아래로 삐치는 볼 털
	for s in [-1,1]:
		strand(h,"hair",[Vector3(.146*s,.219,.026),Vector3(.202*s,.2,.044),Vector3(.266*s,.209,.021)],[.065,.046,.002])
		strand(h,"white",[Vector3(.09*s,.083,.099),Vector3(.173*s,.064,.063),Vector3(.232*s,.037,.014)],[.061,.047,.003])

