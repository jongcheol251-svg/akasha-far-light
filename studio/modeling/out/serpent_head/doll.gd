extends FineFoe
## 오숀 · 물뱀머리
func room() -> Vector2:
	return Vector2(2.86,3.47)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 448993 20536b 17304c 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 8affeb 3bdac1 157781 abbaea 7989bf ff75ce".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"blue":[15,15,16],"core":[18,18,18],
		"accent":[19,20,21],"ice":[15,16,17],"light":[19,19,20],"glint":[19,19,19],"pink":[24,24,24],"slate":[22,23,6]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:21,20:21,21:8,22:6,23:6}
	weights = {12:2.0,15:2.0,16:2.0,18:2.0,19:2.0,24:2.0,9:1.3}

# 모서리를 깎은 판
func block(j:Node3D,t:String,p:Vector3,r:Vector3,angle:=Vector3.ZERO) -> void:
	var x := r.x
	var y := r.y
	var c := minf(x,y)*.37
	var shape := [Vector2(-x+c,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,-y+c),Vector2(x-c,-y),Vector2(-x+c,-y),Vector2(-x,-y+c),Vector2(-x,y-c)]
	put(plate(shape,2*r.z,c*.57,minf(.024,r.z*.26)),t,j,p,angle)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)

# 양끝이 닫힌 회전체. 관절과 포구 양쪽에서 보아도 빈 면이 없다.
func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=12) -> void:
	var y := a.distance_to(b)
	var q := end if end>=0 else r
	var mesh := loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[Vector3.UP*y,Vector2.ONE*q],[Vector3.UP*y,Vector2.ZERO]],0,360,sides)
	put(mesh,t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func link(j:Node3D,t:String,a:Vector3,b:Vector3,w:float,d:float) -> void:
	block(j,t,(a+b)*.5,Vector3(w,a.distance_to(b)*.5,d),Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()*180.0/PI)

func trail(j:Node3D,t:String,p:Array,r:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(p,r,flat,axis),t,j)

func gaze(j:Node3D,x:float,y:float,z:float,c:int) -> void:
	for s:int in [-1,1]:
		var eye := joint("eye"+str(s),Vector3(s*x,y,z),j)
		eye.rotation_degrees.y = s*22
		stamps.append({"node":eye,"least":.28,"deep":.13,"dots":[[0,0,c],[s,0,c]]})

func _build(action:String,n:int) -> void:
	var wind:float = [.21,.62,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.62,.19][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var bob := sin(turn)*(.018+.031*walk) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var skull := joint("skull",Vector3(0,1.728+.081*wave+.138*wind-.701*hit,.278-.469*wind+1.052*hit))
	skull.rotation_degrees.x = 9-36*wind+16*hit+6*step
	var base := Vector3(0,.003,0)
	var path := [base,Vector3(0,.132,0),Vector3(0,.34,-.122),Vector3(.068*step,.836-.276*hit,-.314+.248*hit),Vector3(.082*step,1.317-.376*hit,-.328-.218*wind+.836*hit),skull.position+Vector3(0,-.102,-.216),skull.position]
	trail(self,"shell",path,[.534,.509,.461,.374,.341,.311,.226])
	part()
	orb(skull,"shell",Vector3(0,.038,0),Vector3(.406,.244,.411))
	orb(skull,"shell",Vector3(0,-.044,.361),Vector3(.261,.144,.331))
	var throat := [Vector3(0,.008,.394),Vector3(0,.132,.394),Vector3(0,.347,.287),path[3]+Vector3(0,0,.333),path[4]+Vector3(0,-.068,.31),skull.position+Vector3(0,-.148,.061)]
	trail(self,"ivory",throat,[.32,.301,.261,.223,.196,.161],.717)
	var jaw := joint("jaw",Vector3(0,-.128,.087),skull)
	jaw.rotation_degrees.x = 17+38*wind-9*hit
	orb(jaw,"ivory",Vector3(0,-.044,.248),Vector3(.222,.078,.333))
	orb(jaw,"joint",Vector3(0,.014,.256),Vector3(.192,.049,.311))
	for s:int in [-1,1]:
		var fin := joint("fin"+str(s),Vector3(.241*s,.009,-.058),skull)
		fin.rotation_degrees.y = (24-23*wind+35*hit)*s
		var rays := [Vector3(.144,.378,0),Vector3(.374,.238,0),Vector3(.764,.244,0),Vector3(.631,.046,0),Vector3(.697,-.219,0),Vector3(.472,-.253,0),Vector3(.414,-.505,0),Vector3(.204,-.347,0),Vector3(.117,-.571,0)]
		part()
		for i in 8:
			var a:Vector3 = rays[i]*Vector3(s,1,1)
			var b:Vector3 = rays[i+1]*Vector3(s,1,1)
			var shape := [Vector2.ZERO,Vector2(a.x,a.y),Vector2(b.x,b.y)]
			if s<0:
				shape.reverse()
			put(plate(shape,.046),"accent",fin)
		for i in range(0,9,2):
			rod(fin,"shell",Vector3(0,0,.027),rays[i]*Vector3(s,1,1)+Vector3(0,0,.025),.066,.009,7)
		orb(skull,"light",Vector3(.23*s,.063,.384),Vector3(.063,.051,.064))
		rod(skull,"stripe",Vector3(.169*s,-.147,.529),Vector3(.163*s,-.321,.506),.045,.004,6)
		trail(skull,"edge",[Vector3(.358*s,.29,-.17),Vector3(.26*s,.163,.209),Vector3(.109*s,.047,.558)],[.007,.083,.011])
		rod(skull,"shell",Vector3(.111*s,.058,.38),Vector3(.227*s,.361,-.289),.094,.006,6)
		for i in 3:
			var at := Vector3(.196*s,-.115,.201+.093*i)
			rod(skull,"ivory",at,at+Vector3(0,-.104,.018),.037,.002,6)
		for i in 3:
			var root:Vector3 = path[i+1]
			rod(self,"accent",root+Vector3((.298-.047*i)*s,0,-.099),root+Vector3((.602-.051*i)*s,.352,-.327),.114,.005,6)
	rod(skull,"edge",Vector3(0,.172,.057),Vector3(0,.416,-.306),.141,.004,6)
	trail(jaw,"pink",[Vector3(0,.016,.385),Vector3(0,.018,.583),Vector3(.054,-.146,.667),Vector3(.022,-.238-.293*wind,.691)],[.054,.042,.026,.004],.59)
	for i in range(1,5):
		var mid:Vector3 = path[i]
		var next:Vector3 = path[i+1]
		var fin := mid.lerp(next,.48)
		rod(self,"edge",fin+Vector3(0,0,-.204),fin+Vector3(0,.213,-.549),.147,.002,6)
	for i in 10:
		var a := i*TAU/10
		var radial := Vector3(cos(a),0,sin(a))
		orb(self,"accent",radial*.526+Vector3(0,.054,0),Vector3(.191,.079,.163))
		trail(self,"blue",[radial*.441,radial*.563+Vector3(0,.118,0),radial*.673+Vector3(0,.146+.073*sin(3*a+turn),0)],[.071,.056,.009])

