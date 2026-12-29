extends FineFoe
## 오숀 · 신비술사
func room() -> Vector2:
	return Vector2(3.71,4.69)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 4b9696 205364 132945 78849b 48536c 272d43 161b2b effdff bdc8e2 828db9 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 9bffdb 25cea8 147e86 abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("spine",Vector3(0,1.531+bob*1.6-.227*wind-.146*hit,.266*hit))
	body.rotation_degrees.x = 4+7*walk-11*wind+17*hit
	var hem := .846+.237*wind+.062*wave
	put(loft([[Vector3(0,.018,-.278),Vector2(hem,.804)],[Vector3(0,.283,-.119),Vector2(.583,.494)],[body.position+Vector3(0,-.572,0),Vector2(.371,.312)],[body.position+Vector3(0,.087,0),Vector2(.248,.214)]]),"shell",self)
	part()
	put(loft([[Vector3(0,-.081,0),Vector2(.263,.219)],[Vector3(0,.136,0),Vector2(.219,.179)],[Vector3(0,.479,0),Vector2(.352,.277)],[Vector3(0,.676,0),Vector2(.415,.212)],[Vector3(0,.756,0),Vector2(.135,.142)]]),"shell",body)
	rod(body,"ivory",Vector3(0,.708,0),Vector3(0,.999,0),.119)
	var head := joint("crown",Vector3(0,1.095,.047),body)
	head.rotation_degrees.x = -6+7*wind-14*hit
	orb(head,"stripe",Vector3.ZERO,Vector3(.254,.309,.266))
	orb(head,"black",Vector3(0,.061,-.134),Vector3(.326,.371,.316))
	for s:int in [-1,1]:
		trail(self,"shell",[Vector3(.237*s,.861,0),Vector3(.447*s,.462,-.132),Vector3(.739*s,.154,-.219),Vector3((1.11+.31*wind)*s,.023,-.387)],[.236,.19,.148,.011],.733,Vector3.BACK)
		part()
		orb(head,"gold",Vector3(.317*s,.171,-.156),Vector3(.357,.401,.165))
		orb(head,"iron",Vector3(.328*s,.176,-.13),Vector3(.294,.318,.164))
		trail(head,"black",[Vector3(.183*s,.226,.091),Vector3(.247*s,-.157,.111),Vector3(.258*s,-.587,-.151),Vector3(.337*s,-1.27,-.427-.292*walk),Vector3(.389*s,-1.959,-.639-.496*walk)],[.112,.088,.142,.116,.006])
		trail(head,"gold",[Vector3(.013*s,.096,.249),Vector3(.169*s,.266,.193),Vector3(.341*s,.439,.021),Vector3(.546*s,.438,-.061)],[.06,.057,.052,.011])
		trail(body,"gold",[Vector3(0,.474,.269),Vector3(.271*s,.662,.18),Vector3(.471*s,.689,0)],[.058,.066,.093])
		orb(body,"gold",Vector3(.451*s,.676,0),Vector3(.123,.089,.123))
	gaze(head,.079,-.039,.267,8)
	rod(head,"gold",Vector3(0,.118,0),Vector3(0,.261,0),.289,.283)
	orb(head,"gold",Vector3(0,.438,.062),Vector3(.165,.243,.156))
	orb(head,"gold",Vector3(0,.621,.187),Vector3(.119,.087,.172))
	orb(head,"accent",Vector3(0,.176,.283),Vector3(.051,.073,.037))
	for s:int in [-1,1]:
		var shoulder := Vector3(.411*s,.625,0)
		var elbow := Vector3(.614*s,.281,-.036)
		var hand := Vector3(.911*s,.246,.219)
		elbow += Vector3(.139*s*wind,.401*wind+.193*hit,.328*hit)
		hand += Vector3(.033*s*wind-.13*s*hit,.921*wind+.499*hit,.836*hit)
		part()
		rod(body,"ivory",shoulder,elbow,.083,.072)
		rod(body,"gold",shoulder.lerp(elbow,.312),shoulder.lerp(elbow,.526),.091)
		rod(body,"ivory",elbow,hand,.073,.05)
		orb(body,"ivory",hand,Vector3(.076,.069,.087))
		var cuff := elbow.lerp(hand,.576)
		var tip := cuff+Vector3(.064*s,-1.176+.431*wind,-.347-.493*hit-.289*walk)
		trail(body,"shell",[cuff+Vector3(0,.071,0),cuff+Vector3(.041*s,-.404,-.079),tip],[.119,.153,.019],.789)
		trail(body,"gold",[cuff+Vector3(.079*s,.077,.092),cuff+Vector3(.136*s,-.398,.009),tip],[.033,.026,.009])
		rod(body,"gold",cuff,cuff.lerp(hand,.566),.097)
		if s<0:
			var staff := joint("sceptre",hand,body)
			staff.rotation_degrees.x = -4-21*wind+41*hit
			rod(staff,"ivory",Vector3(0,-1.694,0),Vector3(0,.886,0),.042)
			trail(staff,"gold",[Vector3(0,.446,0),Vector3(.119,.729,0),Vector3(-.123,1.029,0),Vector3(-.096,1.299,0),Vector3(.064,1.354,.062)],[.059,.083,.126,.152,.084])
			orb(staff,"gold",Vector3(.018,1.357,.128),Vector3(.175,.112,.22))
			orb(staff,"accent",Vector3(.018,1.381,.333),Vector3.ONE*.042)
	part()
	for s:int in [-1,1]:
		trail(self,"gold",[body.position+Vector3(.071*s,.043,.206),Vector3(.183*s,.862,.277),Vector3(.273*s,.343,.349),Vector3(.481*s,.031,.417)],[.046,.034,.036,.061],.74)
		trail(self,"edge",[body.position+Vector3(.106*s,-.021,.131),Vector3(.314*s,.676,.145),Vector3(.468*s,.277,.221),Vector3(.844*s,.036,.135)],[.087,.081,.107,.008],.668)
		trail(body,"gold",[Vector3(.218*s,.774,-.119),Vector3(.18*s,.489,-.247),Vector3(.043*s,.294,-.273)],[.031,.029,.011])
		rod(head,"gold",Vector3(.244*s,.075,-.254),Vector3(.338*s,-.315,-.21),.056,.012)
	rod(body,"gold",Vector3(0,-.033,0),Vector3(0,.059,0),.269)
	for i in 3:
		var y := .473-i*.237
		block(body,"gold",Vector3(0,y,.263),Vector3(.093,.093,.043),Vector3(0,0,45))
		block(body,"accent",Vector3(0,y,.307),Vector3(.062,.062,.023),Vector3(0,0,45))
	for i in 5:
		var y := 1.243-.206*i
		block(self,"edge",Vector3(0,y,.249+.033*i+(.172-.034*i)*hit),Vector3(.114,.114,.047),Vector3(-11,0,45))
	for s:int in [-1,1]:
		trail(head,"gold",[Vector3(.234*s,-.171,.044),Vector3(.298*s,.094,.072),Vector3(.433*s,.189,.047),Vector3(.605*s,.176,-.059)],[.034,.029,.024,.018])
		trail(head,"gold",[Vector3(.258*s,-.088,.047),Vector3(.431*s,.038,.048),Vector3(.602*s,.063,-.084)],[.019,.018,.016])
		orb(head,"black",Vector3(.084*s,.641,.295),Vector3.ONE*.031)
		trail(self,"gold",[Vector3(.376*s,.508,.119),Vector3(.524*s,.259,.196),Vector3(.764*s,.035,.141)],[.019,.028,.007])

