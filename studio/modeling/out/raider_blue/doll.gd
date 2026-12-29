extends FineFoe
## 스타폴 시티 · 지즈 청색 저격기
func room() -> Vector2:
	return Vector2(3.8,3.96)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 79adff 3a63b8 213771 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"blue":[15,15,16],"core":[18,18,18],
		"hot":[19,20,21],"ice":[15,16,17],"pink":[24,24,24],"slate":[22,23,6]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:21,20:21,21:8,22:6,23:6}
	weights = {12:2.0,15:2.0,16:2.0,18:2.0,19:2.0,24:2.0,9:1.3}

# 반지름이 r인 모서리 깎은 장갑판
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

func _build(action:String,n:int) -> void:
	var wind:float = [.21,.62,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.62,.19][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var bob := sin(turn)*(.018+.031*walk) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var scale_x := 0.906
	var bulk := 0.911
	var crouch := 0.235*wind+0.112*hit
	var pelvis := joint("hips",Vector3(0,1.51+bob-crouch,.207*hit-.065*wind))
	var chest := joint("breast",Vector3(0,.591,0),pelvis)
	chest.rotation_degrees = Vector3(6+7*walk-7*wind+14*hit,5*step,3*step)
	block(pelvis,"joint",Vector3.ZERO,Vector3(.324*scale_x,.153,.195))
	rod(pelvis,"iron",Vector3.ZERO,Vector3(0,.558,0),.212*scale_x,.26*scale_x,8)
	block(chest,"joint",Vector3.ZERO,Vector3(.439*scale_x,.272,.229))
	block(chest,"shell",Vector3(0,.054,.047),Vector3(.467*scale_x,.205,.253))
	for s:int in [-1,1]:
		var hip := pelvis.position+Vector3(s*.207*scale_x,0,0)
		var foot := Vector3(s*(.386*scale_x+.117*wind),.093+walk*maxf(0,s*sin(turn))*.224,s*(.436*step+.277*wind+.425*hit))
		var knee := hip.lerp(foot,.51)+Vector3(.052*s,.041,.096+crouch*.91+.124*walk)
		part()
		rod(self,"joint",hip,knee,.111*bulk)
		link(self,"shell",hip.lerp(knee,.105),hip.lerp(knee,.815),.138*bulk,.149*bulk)
		rod(self,"joint",knee,foot,.111*bulk)
		link(self,"shell",knee.lerp(foot,.124),knee.lerp(foot,.84),.144*bulk,.153*bulk)
		block(self,"iron",foot+Vector3(0,0,.065),Vector3(.164*bulk,.102,.241*bulk))
		block(self,"ivory",foot+Vector3(0,-.017,.234*bulk),Vector3(.156*bulk,.079,.12*bulk))
		block(self,"iron",knee,Vector3(.146*bulk,.122,.148*bulk))
		block(self,"shell",knee+Vector3(0,.015,.134*bulk),Vector3(.105*bulk,.16,.071*bulk),Vector3(-19,0,-s*7))
		block(pelvis,"shell",Vector3(.312*s*scale_x,-.057,0),Vector3(.095*bulk,.216,.188),Vector3(0,0,16*s))
	part()
	block(pelvis,"shell",Vector3(0,-.077,.217),Vector3(.137*bulk,.206,.082))
	block(chest,"iron",Vector3(0,-.076,.252),Vector3(.217*bulk,.201,.083),Vector3(-16,0,0))
	block(chest,"shell",Vector3(0,.002,.308),Vector3(.179*bulk,.161,.085),Vector3(-21,0,0))
	part()
	var head := joint("head",Vector3(0,.482,.083),chest)
	head.rotation_degrees.x = -5+13*wind-16*hit
	block(head,"joint",Vector3.ZERO,Vector3(.22,.219,.196))
	block(head,"shell",Vector3(0,.094,-.036),Vector3(.249,.167,.219))
	block(head,"black",Vector3(0,.005,.186),Vector3(.217,.093,.069))
	for s:int in [-1,1]:
		block(head,"blue",Vector3(.104*s,.009,.259),Vector3(.095,.027,.023),Vector3(0,0,16*s))
	rod(head,"gold",Vector3(0,-.014,.223),Vector3(0,-.153,.428),.094,.008,5)
	rod(head,"shell",Vector3(0,.148,.204),Vector3(0,.407,-.449),.162,.008,5)
	rod(head,"edge",Vector3(0,.164,.31),Vector3(0,.327,-.273),.061,.055,5)
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(.588*s*scale_x,.102,0)
		var elbow := shoulder+Vector3(.098*s,-.479,-.088-.224*step*s)
		var hand := elbow+Vector3(.051*s,-.452,.228)
		if s==1:
			elbow = elbow.lerp(Vector3(.749,-.27,-.246),wind+hit)
			hand = (hand+Vector3(0,.213,.127)).lerp(Vector3(.408,.092,.442),wind).lerp(Vector3(.437,.248,.651),hit)
		else:
			elbow = elbow.lerp(Vector3(-.512,-.324,.36),wind+hit)
			hand = hand.lerp(Vector3(.41,.322,.835),wind).lerp(Vector3(.437,.297,1.045),hit)

		rod(chest,"iron",shoulder,elbow,.118*bulk)
		orb(chest,"joint",elbow,Vector3.ONE*.128*bulk)
		link(chest,"shell",elbow.lerp(hand,.088),elbow.lerp(hand,.822),.134*bulk,.145*bulk)
		block(chest,"joint",hand,Vector3(.119,.146,.127)*bulk)
		block(chest,"shell",shoulder,Vector3(.183,.191,.199)*bulk,Vector3(0,0,s*9))
		block(chest,"ivory",shoulder+Vector3(.16*s*bulk,0,0),Vector3(.066,.154,.176)*bulk)
		if s==1:
			var gun := joint("rifle",hand,chest)
			gun.rotation_degrees = Vector3(12-39*wind-26*hit,12-12*(wind+hit),0)
			block(gun,"iron",Vector3(0,.12,.118),Vector3(.11,.137,.593))
			block(gun,"joint",Vector3(0,.103,-.476),Vector3(.127,.17,.194))
			rod(gun,"steel",Vector3(0,.123,.689),Vector3(0,.123,2.105),.072)
			rod(gun,"joint",Vector3(0,.123,.613),Vector3(0,.123,1.206),.107)
			rod(gun,"iron",Vector3(0,.123,1.935),Vector3(0,.123,2.172),.083)
			rod(gun,"iron",Vector3(0,.297,-.118),Vector3(0,.297,.435),.083)
			rod(gun,"blue",Vector3(0,.297,.434),Vector3(0,.297,.453),.062)
			rod(gun,"steel",Vector3(0,.123,1.854),Vector3(0,.123,1.97),.095)
			block(gun,"blue",Vector3(0,.125,.452),Vector3(.119,.024,.139))
			rod(gun,"blue" if hit>.8 else "iron",Vector3(0,.123,2.169),Vector3(0,.123,2.191),.058)
		block(chest,"blue",Vector3(.337*s*scale_x,.057,.31),Vector3(.086,.032,.024),Vector3(0,0,18*s))
		block(chest,"iron",Vector3(.201*s*scale_x,0,-.283),Vector3(.132*bulk,.255,.147),Vector3(0,0,11*s))
		block(chest,"steel",Vector3(.202*s*scale_x,.074,-.424),Vector3(.081*bulk,.092,.021))
		block(chest,"ivory",elbow.lerp(hand,.744),Vector3(.147*bulk,.069,.152*bulk))
		block(chest,"steel",hand+Vector3(0,-.05,.078*bulk),Vector3(.101,.062,.063)*bulk)
		block(chest,"steel",Vector3(.17*s*scale_x,-.137,-.422),Vector3(.089*bulk,.032,.03))

