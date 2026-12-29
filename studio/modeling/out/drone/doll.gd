extends FineFoe
## 스타폴 시티 · 경비 드론
func room() -> Vector2:
	return Vector2(1.61,1.99)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffcf6 c5cbd9 8789a3 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	var hub := joint("sphere",Vector3(0,.942+bob*2+.118*wind-.263*hit,.407*hit))
	hub.rotation_degrees.x = -16*wind+18*hit+12*walk
	orb(hub,"shell",Vector3.ZERO,Vector3.ONE*.356)
	rod(hub,"iron",Vector3(0,-.029,0),Vector3(0,.023,0),.358)
	for s in [-1,1]:
		rod(hub,"joint",Vector3(s*.281,0,0),Vector3(.679*s,.05+.192*wind,0),.066)
		var fan := joint("rotor"+str(s),Vector3(.672*s,.05+.192*wind,0),hub)
		rod(fan,"shell",Vector3(0,-.06,0),Vector3(0,.056,0),.25)
		fan.rotation_degrees.z = s*(47*wind-16*hit+6*step)
		rod(fan,"black",Vector3(0,.056,0),Vector3(0,.062,0),.209)
		block(fan,"iron",Vector3(0,.067,0),Vector3(.193,.018,.037),Vector3(0,n*71,0))
		rod(fan,"joint",Vector3(0,-.115,0),Vector3(0,-.059,0),.177,.23)
		block(fan,"blue",Vector3(0,-.077,.208),Vector3(.087,.029,.019))
	part()
	rod(hub,"iron",Vector3(0,.31,0),Vector3(0,.49,0),.032,.016)
	rod(hub,"joint",Vector3(0,0,.258),Vector3(0,0,.39+.168*hit),.182,.133)
	orb(hub,"ice",Vector3(0,0,.382+.168*hit),Vector3.ONE*(.107+.038*wind))
	rod(hub,"iron",Vector3(0,-.273,0),Vector3(0,-.387,0),.217,.138)
	rod(hub,"blue",Vector3(0,-.39,0),Vector3(0,-.435-.104*wind,0),.102,.065)
	block(hub,"iron",Vector3(0,0,-.33),Vector3(.14,.082,.047))
	block(hub,"ice",Vector3(0,0,-.38),Vector3(.098,.016,.014))
	orb(hub,"core",Vector3(-.02,.018,.479+.168*hit),Vector3.ONE*.032)

