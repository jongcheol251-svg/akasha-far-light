extends FineFoe
## 스타폴 시티 · 전격 중계기
func room() -> Vector2:
	return Vector2(2.08,2.52)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 8cbeff 476ad0 2b387a 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ffcc83 f48437 a83e26 abbaea 7989bf ff75ce".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"blue":[15,15,16],"core":[18,18,18],
		"copper":[19,20,21],"ice":[15,16,17],"pink":[24,24,24],"slate":[22,23,6]}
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
	var tower := joint("relay",Vector3(0,.607+bob-.199*wind+.115*hit,0))
	tower.rotation_degrees = Vector3(8*walk-13*wind+23*hit,0,6*step)
	rod(tower,"shell",Vector3.ZERO,Vector3(0,.588,0),.341,.209,8)
	rod(tower,"gold",Vector3(0,.049,0),Vector3(0,.133,0),.349,.339,8)
	rod(tower,"iron",Vector3(0,.531,0),Vector3(0,1.025,0),.159)
	for s:int in [-1,1]:
		var foot := Vector3(.188*s,.069+walk*maxf(0,s*sin(turn))*.153,s*.245*step)
		part()
		rod(self,"iron",foot,tower.position+Vector3(.122*s,.04,0),.077)
		block(self,"joint",foot,Vector3(.093,.072,.148))
		rod(tower,"steel",Vector3(.116*s,.636,0),Vector3((.35+.245*wind)*s,1.223-.222*wind,.168*hit),.062,.035)
		orb(tower,"core",Vector3((.35+.245*wind)*s,1.223-.222*wind,.168*hit),Vector3.ONE*.073)
	for i in 4:
		rod(tower,"copper",Vector3(0,.602+i*.116,0),Vector3(0,.688+i*.116,0),.198)
	var tip := Vector3(.35+.245*wind,1.223-.222*wind,.168*hit)
	var last := tip
	for i in range(1,7):
		var a := tip*(1-i/3.0)
		a.y = tip.y+sin(i*PI/6)*(.073+.439*wind)+.055*sin(i*2.61+n) if i<6 else tip.y
		a.z = tip.z+sin(i*PI/6)*(.882*hit+.111)
		rod(tower,"blue",last,a,.028+.024*(wind+hit))
		last = a
	block(tower,"black",Vector3(0,.331,.265),Vector3(.16,.084,.047))
	block(tower,"blue",Vector3(0,.331,.315),Vector3(.111,.021,.016))
	for s:int in [-1,1]:
		block(tower,"steel",Vector3(.272*s,.259,0),Vector3(.041,.109,.108))
	for s:int in [-1,1]:
		rod(tower,"gold",Vector3(.112*s,.056,0),Vector3(.173*s,-.062,0),.086,.069)

