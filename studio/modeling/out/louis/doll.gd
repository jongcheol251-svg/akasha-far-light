extends TallHero
## 루이 · 4등신
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 fff9ff d5cce2 9685a7 4865dc 273da3 171d59 ffe3cf eda18e 4d2735 fff497 ffb838 a95b29 ba7950 774329 42243a fff9ed b5bfdc 646383 6cffff 268afa 1c3ba1 97ec2e 50ffc6".split(" ")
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
	return Vector2(1.91,3.08)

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
			var heavy := action=="smash"
			var t := n-(2 if heavy else 1)
			p = _lunge({},[-.41,-.61,1.36,1.17,.59][t+2]*d)
			p.body = Vector3([-4,-9,21,24,7][t+2],[-12,-51,31,61,16][t+2]*d,0)
			p.head = Vector3(-24-p.body.x,-.83*p.body.y,0)
			p.grip = [Vector3(0,.56,.29),Vector3(-.114*d,.345,.27),Vector3(0,.39,.336),Vector3(.089*d,.26,.25),Vector3(0,.18,.29)][t+2]
			p.blade = [Vector3(-.48,.84,.13),Vector3(-.91*d,.14,.26),Vector3(-.42*d,.014,1),Vector3(.91*d,-.27,.25),Vector3(.59*d,-.57,.41)][t+2]
			if heavy:
				p.grip = [Vector3(0,.54,.307),Vector3(0,.716,.278),Vector3(0,.415,.344),Vector3(0,.23,.306),Vector3(0,.18,.292)][n]
				p.blade = [Vector3(-.6,.85,.32),Vector3(.18,.97,-.21),Vector3(-.31,-.31,1),Vector3(.14,-.66,.75),Vector3(-.58,-.53,.65)][n]
			p.flare = 16
			p.wind = Vector3(-.66*d,.18,-1)
		"guard":
			p = _lunge({"grip":Vector3(0,.256,.327),"blade":Vector3([.61,.44,-.53][n],.81,.26),"body":Vector3(7,-17,0)},.75)
		"throw":
			p = _lunge({"one":true,"arm_r":Vector3(5,0,-32),"fore_r":-27,"wrist":Vector3(-22,0,0),
				"arm_l":Vector3([-46,-91,-77][n],-6,16),"fore_l":[-58,-11,-22][n],"spark":n+1},.81)
		"burst":
			p.grip = Vector3(0,.265+.144*n,.26)
			p.blade = Vector3(-.52,.41+.21*n,.36)
		"down":
			p.blade = Vector3(-.77,.03,.6)
		_:
			p.blade = Vector3(-.76,-.22,.58)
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
		tube(leg,"dark",[[.038,.094,.105],[-.23,.088,.097],[-.427,.071,.081]])
		tube(shin,"second",[[-.225,.083,.088],[-.266,.081,.087]])
		tube(shin,"hide",[[.04,.078,.084],[-.115,.078,.08],[-.361,.062,.071]])
		orb(shin,"hide",Vector3(0,-.353,.037),Vector3(.077,.057,.136))
		part()
		tube(arm,"cloth",[[.06,.046,.052],[.007,.089,.094],[-.266,.064,.068]])
		tube(fore,"cloth",[[.04,.072,.071],[-.263,.053,.058]])
		tube(arm,"cloth",[[.059,.062,.081],[-.151,.148,.147]])
		tube(arm,"second",[[-.147,.15,.149],[-.186,.155,.155]])
		tube(arm,"white",[[-.18,.085,.088],[-.271,.077,.081]])
		tube(fore,"skin",[[.018,.074,.074],[-.151,.06,.058]])
		tube(fore,"hide",[[-.116,.079,.074],[-.243,.072,.067]])
		tube(shin,"second",[[.019,.093,.092],[-.031,.092,.091]])
		tube(shin,"hide",[[-.027,.093,.091],[-.161,.077,.083],[-.309,.069,.077]])
		orb(hand,"hide",Vector3(0,-.027,0),Vector3(.063,.078,.065),.36)
	_skirt()
	tube(b,"cloth",[[.47,.189,.158],[.163,.282,.208]],Vector3.ZERO,Vector2(87,273))
	tube(b,"second",[[.179,.283,.209],[.14,.293,.222]],Vector3.ZERO,Vector2(85,275))
	tube(b,"white",[[.49,.157,.14],[.242,.169,.138]],Vector3.ZERO,Vector2(-31,31))
	for s in [-1,1]:
		box(b,"second",Vector3(.161*s,.462,0),Vector3(.07,.039,.102))
		strand(b,"hide",[Vector3(.144*s,.441,.091),Vector3(.098*s,.09,.115)],[.028,.024])
	orb(b,"gem",Vector3(0,.416,.15),Vector3(.039,.048,.027))
	tube(b,"hide",[[.087,.165,.151],[.002,.18,.16]])
	box(b,"second",Vector3(0,.038,.155),Vector3(.046,.033,.018))
	part()
	orb(h,"skin",Vector3(0,.187,0),Vector3(.183,.196,.18),.65)
	_face(h)
	_weapon()

func _skirt() -> void:
	part()
	var top := Vector2(.173,.149)
	var low := Vector2(0.305,0.265)
	var length := 0.42
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(71,183) if back else Vector2(13,108)
			var z := Vector2(76,182) if back else Vector2(34,109)
			put(gore(a*s,z*s,top,low,length),"cloth",j)

			put(gore(a*s,z*s,top,low,length,Vector2(.907,1),.009),"second",j)
			if not back:
				put(gore(Vector2(a.x,a.x+11)*s,Vector2(z.x,z.x+7)*s,top,low,length,Vector2(0,1),.009),"second",j)

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.059,.147,.156))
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
		for k in 3:
			orb(h,"hair",Vector3(.162*s,.302-k*.061,.052-.073*k),Vector3(.084,.082,.086))
		strand(h,"light",[Vector3(.133*s,.357,0),Vector3(.214*s,.303,.014),Vector3(.271*s,.328,.027)],[.069,.048,.004])
	strand(h,"hair",[Vector3(0,.387,.042),Vector3(-.027,.47,.031),Vector3(-.124,.528,.023)],[.039,.024,.003])

	tube(h,"hide",[[.349,.215,.229],[.292,.231,.246]],Vector3(0,0,-.02))
	for s in [-1,1]:
		var p := Vector3(.105*s,.323,.178)
		orb(h,"second",p,Vector3(.102,.087,.057))
		orb(h,"accent",p+Vector3(.008*s,.006,.033),Vector3(.063,.049,.039))
		orb(h,"white",p+Vector3(-.023,.021,.069),Vector3.ONE*.019)
	orb(h,"cloth",Vector3(0,.136,-.231),Vector3(.106,.063,.063))
	strand(joints.hair,"hair",[Vector3(0,-.057,-.076),Vector3(0,-.177,-.187),Vector3(.042,-.304,-.181)],[.061,.096,.012])

func _weapon() -> void:
	part()
	var hand:Node3D = joints.hand_r
	if not pose.get("one",false):
		_two_hands(pose.get("grip",Vector3(-.029,.154,.299)),pose.get("blade",Vector3(-.75,-.58,.41)))
	strand(hand,"hide",[Vector3(0,.265,0),Vector3(0,-.138,0)],[.036,.037])
	orb(hand,"second",Vector3(0,.237,0),Vector3.ONE*.058)
	box(hand,"second",Vector3(0,-.113,0),Vector3(.178,.041,.086))
	tube(hand,"metal",[[-.13,.152,.089],[-.269,.157,.091],[-.94,.121,.077],[-1.08,.006,.007]])
	box(hand,"hide",Vector3(0,-.428,0),Vector3(.059,.248,.092))
	box(hand,"second",Vector3(0,-.632,0),Vector3(.132,.045,.091))
	for s in [-1,1]:
		var wheel := joint("gear"+str(s),Vector3(0,-.303,.084*s),hand)
		for k in 4:
			box(wheel,"second",Vector3.ZERO,Vector3(.168,.039,.026),Vector3(0,0,45*k))
		orb(wheel,"hide",Vector3.ZERO,Vector3(.103,.103,.056))
		orb(wheel,"second",Vector3(0,0,.045*s),Vector3(.059,.059,.038))

	if pose.get("spark",0)>0:
		var f := joint("spark_fox",Vector3(.277,1.28+.08*pose.spark,.274+.263*pose.spark))
		orb(f,"accent",Vector3.ZERO,Vector3(.103,.097,.166))
		orb(f,"bright",Vector3(0,.081,.142),Vector3(.129,.103,.098))
		for s in [-1,1]:
			strand(f,"bright",[Vector3(.057*s,.145,.137),Vector3(.109*s,.284,.116)],[.063,.003])
			orb(f,"ink",Vector3(.053*s,.092,.229),Vector3.ONE*.019)
		strand(f,"bright",[Vector3(0,0,-.107),Vector3(.065,.141,-.205),Vector3(.057,.126,-.308),Vector3(.095,.245,-.365)],[.056,.053,.043,.003])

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

