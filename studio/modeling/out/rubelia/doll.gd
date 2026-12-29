extends TallHero
## 루벨리아 · 4등신
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 ff769e e71e65 8b0f48 625170 392a49 231834 ffe7db e7a193 54182a ffe39a eaa446 995036 b02f59 70133e 440c2d fff5e9 cdc7e2 81749c ff5475 c60e44 780b3e ff236c ffe8a2".split(" ")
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
	return Vector2(1.96,2.99)

func rest() -> Dictionary:
	return {"body":Vector3(2,-6,0),"head":Vector3(-23,6,0),"arm_r":Vector3(-9,0,-23),"fore_r":-32,"wrist":Vector3(-21,0,0),
		"arm_l":Vector3(-16,0,23),"fore_l":-48}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.013*sin(TAU*n/count)-.013,"wave":TAU*n/count}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var cut := action=="slash_b"
			var t := n-(2 if action=="smash" else 1)
			p = _lunge({},[-.34,-.58,1.49 if action=="smash" else 1.24,1.03,.61][t+2])
			p.body = Vector3([-5,0,14,10,4][t+2],[-18,-42,31,58,13][t+2],-5)
			p.head = Vector3(-22-p.body.x,-p.body.y*.88,5)
			p.arm_r = Vector3([-58,-134 if cut else 12,-98,-74,-28][t+2],[-11,-47,-41,2,-7][t+2],-9)
			p.fore_r = [-76,-54 if cut else -99,-5,-16,-52][t+2]
			p.wrist = Vector3(3,0,-25 if cut else -3)
			p.arm_l = Vector3([-35,-47,53,37,-8][t+2],0,47)
			p.fore_l = -13
			p.flare = [0,8,19,15,4][t+2]
			p.wind = Vector3(-.35,.11,-.52)
		"burst":
			var spread:int = [15,53,86,78][n]
			p = {"arm_l":Vector3(-29,0,spread),"arm_r":Vector3(-28,0,-spread),"fore_r":-22,"fore_l":-23,"wrist":Vector3(19,0,7),
				"head":Vector3(-22-5*n,0,0),"lift":.046*n,"wind":Vector3(0,.37*n,-.25*n),"flare":7*n}
		"guard":
			p = _lunge({"arm_r":Vector3(-65,9,-9),"fore_r":-68,"wrist":Vector3(-39,4,28),"arm_l":Vector3(12,0,47)},.65)
		"down":
			p.wrist = Vector3(-56,0,-39)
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
		tube(shin,"dark",[[.04,.078,.084],[-.115,.078,.08],[-.361,.062,.071]])
		orb(shin,"dark",Vector3(0,-.353,.037),Vector3(.077,.057,.136))
		part()
		tube(arm,"cloth",[[.06,.046,.052],[.007,.089,.094],[-.266,.064,.068]])
		tube(fore,"cloth",[[.04,.072,.071],[-.263,.053,.058]])
		tube(fore,"dark",[[.02,.076,.082],[-.176,.117,.099]])
		tube(fore,"second",[[-.17,.118,.103],[-.212,.124,.109]])
		orb(hand,"skin",Vector3(0,-.027,0),Vector3(.063,.078,.065),.36)
	_skirt()
	tube(b,"cloth",[[.506,.117,.118],[.319,.269,.176]],Vector3.ZERO,Vector2(37,323))
	tube(b,"second",[[.33,.27,.18],[.294,.272,.183]],Vector3.ZERO,Vector2(39,321))
	tube(b,"second",[[.09,.162,.133],[.042,.175,.15]])
	orb(b,"accent",Vector3(0,.058,.15),Vector3(.044,.066,.037))
	var t:Node3D = joints.tail
	for k in 3:
		var p := Vector3(.22+k*.105,-.189-.104*k,-.377-.042*k)
		strand(t,"hair",[p,p+Vector3(.067,.059,-.104)],[.061,.004])
	strand(t,"accent",[Vector3.ZERO,Vector3(.111,-.072,-.241),Vector3(.259,-.239,-.399),Vector3(.453,-.433,-.456),Vector3(.599,-.545,-.416),Vector3(.524,-.662,-.319)],[.125,.114,.103,.072,.046,.002])
	part()
	orb(h,"skin",Vector3(0,.187,0),Vector3(.183,.196,.18),.65)
	_face(h)
	_weapon()

func _skirt() -> void:
	part()
	var top := Vector2(.173,.149)
	var low := Vector2(0.339,0.294)
	var length := 0.696
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(71,183) if back else Vector2(-4,108)
			var z := Vector2(76,182) if back else Vector2(-4,109)
			put(gore(a*s,z*s,top,low,length),"cloth",j)

			put(gore(a*s,z*s,top,low,length,Vector2(.942,1),.009),"second",j)
			if not back:
				put(gore(Vector2(38,112)*s,Vector2(72,112)*s,top,low,length,Vector2(0,.72),.032),"dark",j)
				put(gore(Vector2(38,48)*s,Vector2(72,79)*s,top,low,length,Vector2(0,.72),.039),"second",j)
				put(gore(Vector2(a.x,a.x+11)*s,Vector2(z.x,z.x+7)*s,top,low,length,Vector2(0,1),.009),"second",j)

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.057,.146,.156))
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
	for s in [-1,1]:
		strand(h,"accent",[Vector3(.149*s,.328,0),Vector3(.224*s,.458,.107),Vector3(.262*s,.563,.111),Vector3(.211*s,.673,.132)],[.077,.061,.035,.003])
	# 열린 후드의 앞단은 이마를 지나 어깨로 벌어진다.
	tube(h,"cloth",[[.495,.024,.058],[.437,.177,.195],[.329,.239,.244],[.17,.257,.255],[-.016,.31,.283],[-.105,.254,.222]],Vector3(0,0,-.042),Vector2(45,315))
	tube(h,"cloth",[[.495,.024,.058],[.438,.18,.21],[.362,.227,.248]],Vector3(0,0,-.031),Vector2(-57,57))
	for s in [-1,1]:
		strand(h,"second",[Vector3(0,.395,.209),Vector3(.114*s,.344,.207),Vector3(.189*s,.209,.154),Vector3(.227*s,.074,.142),Vector3(.261*s,-.026,.113)],[.026,.025,.024,.026,.028])

	for s in [-1,1]:
		strand(h,"hair",[Vector3(.167*s,.157,.083),Vector3(.174*s,.001,.139),Vector3(.123*s,-.156,.185),Vector3(.19*s,-.279,.172),Vector3(.151*s,-.387,.164)],[.074,.059,.047,.039,.002],.8)
	for k in range(-2,3):
		var u := k*.5
		strand(joints.hair,"hair",[Vector3(.122*u,.018,0),Vector3( .161*u,-.265,-.086),Vector3( .182*u+.033,-.509,-.145),Vector3(.153*u-.021,-.758,-.201),Vector3(.19*u,-.939+.148*absf(u),-.149)],[.082,.111,.157,.127,.002])

func _weapon() -> void:
	part()
	var hand:Node3D = joints.hand_r
	strand(hand,"hide",[Vector3(0,.123,0),Vector3(0,-.121,0)],[.027,.027])
	orb(hand,"second",Vector3(0,.117,0),Vector3.ONE*.047)
	strand(hand,"second",[Vector3(-.156,-.145,0),Vector3(0,-.088,0),Vector3(.156,-.145,0)],[.019,.049,.019])
	orb(hand,"accent",Vector3(0,-.117,0),Vector3(.044,.061,.054))
	put(loft([[Vector3(0,-.114,0),Vector2(.056,.032)],[Vector3(0,-.828,0),Vector2(.034,.026)],[Vector3(0,-.958,0),Vector2(.001,.001)]],0,360,4),"metal",hand,Vector3.ZERO,Vector3.ZERO,.52)

