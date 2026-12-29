extends FineFoe
## 오숀 · 작살해적
func room() -> Vector2:
	return Vector2(2.96,2.79)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 6674bc 34467f 232950 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 f48368 c04b4a 712d44 abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("coat",Vector3(0,.789+bob-.128*wind-.139*hit,.187*hit))
	body.rotation_degrees.x = 6+7*walk-12*wind+19*hit
	for s:int in [-1,1]:
		var hip := body.position+Vector3(.109*s,0,0)
		var foot := Vector3(s*(.157+.096*wind),.055+.132*walk*maxf(0,s*wave),s*(.265*step+.166*hit))
		var knee := hip.lerp(foot,.518)+Vector3(.029*s,0,.099+.071*walk)
		part()
		rod(self,"iron",hip,knee,.108,.082)
		rod(self,"ivory",foot.lerp(knee,.599),foot.lerp(knee,.759),.086)
		rod(self,"joint",knee,foot,.082,.056)
		orb(self,"joint",foot+Vector3(0,0,.058),Vector3(.089,.065,.146))
	part()
	put(loft([[Vector3(0,-.206,-.036),Vector2(.269,.196)],[Vector3(0,.115,0),Vector2(.18,.143)],[Vector3(0,.454,0),Vector2(.257,.163)],[Vector3(0,.529,0),Vector2(.142,.119)]]),"shell",body)
	var head := joint("head",Vector3(0,.674,.043),body)
	head.rotation_degrees.x = -13-14*hit
	orb(head,"ivory",Vector3.ZERO,Vector3(.188,.213,.19))
	orb(head,"joint",Vector3(0,.132,0),Vector3(.417,.044,.319))
	rod(head,"shell",Vector3(0,.113,0),Vector3(0,.319,0),.263,.181,8)
	for s:int in [-1,1]:
		part()
		var hand := Vector3(.356*s,.093,.229+step*.159*s)
		if s<0:
			hand = Vector3(-.391,.179,.237).lerp(Vector3(-.442,.478,-.236),wind).lerp(Vector3(-.262,.657,.709),hit)
		else:
			hand += Vector3(.105*hit,.195*wind+.238*hit,.217*wind-.664*hit)
		var elbow := hand.lerp(Vector3(s*.287,.457,0),.45)+Vector3(.074*s,-.098,-.071)
		trail(body,"shell",[Vector3(.198*s,.423,0),elbow,hand],[.111,.093,.075])
		orb(body,"ivory",hand,Vector3.ONE*.081)
		if s<0:
			var spear := joint("harpoon",hand,body)
			spear.rotation_degrees = Vector3(11-48*wind-34*hit,-21+13*hit,0)
			rod(spear,"gold",Vector3(0,0,-.84),Vector3(0,0,1.134),.037)
			rod(spear,"steel",Vector3(0,0,1.107),Vector3(0,0,1.591),.129,.004,6)
			for k:int in [-1,1]:
				rod(spear,"stripe",Vector3(0,0,1.301),Vector3(.17*k,0,1.049),.062,.007,6)
			rod(spear,"accent",Vector3(0,0,.926),Vector3(0,0,1.111),.061)
		rod(body,"gold",elbow.lerp(hand,.644),elbow.lerp(hand,.818),.085)
		trail(head,"joint",[Vector3(.081*s,.165,.191),Vector3(.22*s,.128,.129),Vector3(.44*s,.219,.009)],[.131,.104,.033])
		trail(head,"gold",[Vector3(.013*s,.277,.144),Vector3(.216*s,.213,.164),Vector3(.427*s,.241,.037)],[.027,.029,.016])
		trail(head,"iron",[Vector3(.144*s,.071,-.019),Vector3(.161*s,-.163,-.067),Vector3(.104*s,-.276,-.051)],[.062,.083,.012])
	rod(body,"accent",Vector3(0,.052,0),Vector3(0,.153,0),.214)
	rod(head,"accent",Vector3(0,.066,0),Vector3(0,.101,0),.198)
	orb(head,"iron",Vector3(0,-.117,.096),Vector3(.147,.109,.118))
	gaze(head,.067,-.012,.201,18)
	block(head,"gold",Vector3(0,.191,.276),Vector3(.049,.052,.023),Vector3(0,0,45))
	for s:int in [-1,1]:
		link(body,"gold",Vector3(.157*s,.467,.147),Vector3(.044*s,.155,.164),.019,.019)
		orb(body,"accent",Vector3(.203*s,.391,.071),Vector3(.084,.045,.111))

