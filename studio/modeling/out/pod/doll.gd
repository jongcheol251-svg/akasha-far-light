extends FineFoe
## 스타폴 시티 · 강습 포드
func room() -> Vector2:
	return Vector2(1.88,2.96)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffdf3 e6dac3 9396ab 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	var y := .67+.054*walk+bob-.113*wind+.142*hit
	var hull := joint("lander",Vector3(0,y,0))
	hull.rotation_degrees.z = 4*step
	rod(hull,"iron",Vector3(0,-.191,0),Vector3(0,.072,0),.573,.855)
	rod(hull,"gold",Vector3.ZERO,Vector3(0,.44,0),.957,.808,20)
	rod(hull,"shell",Vector3(0,.441,0),Vector3(0,1.171,0),.81,.49,20)
	rod(hull,"joint",Vector3(0,1.168,0),Vector3(0,1.47,0),.492,.243)
	rod(hull,"shell",Vector3(0,1.47,0),Vector3(0,1.522,0),.248,.138)
	for k in 3:
		var radial := Vector3.BACK.rotated(Vector3.UP,k*TAU/3)
		var foot := radial*(1.021+.185*wind+.083*step*cos(k*TAU/3))+Vector3.UP*.053
		part()
		rod(self,"joint",radial*.683+Vector3.UP*y,foot,.098)
		rod(self,"ivory",foot-Vector3.UP*.053,foot+Vector3.UP*.059,.203,.143)
		link(self,"ivory",radial*.789+Vector3.UP*(y-.158),foot+Vector3.UP*.094,.068,.098)
		link(hull,"shell",radial*.429+Vector3.UP*1.186,radial*.217+Vector3.UP*1.477,.061,.064)
	part()
	var front := joint("frame",Vector3(0,.399,.812),hull)
	front.rotation_degrees.x = -20
	block(front,"black",Vector3.ZERO,Vector3(.349,.456,.088))
	for s:int in [-1,1]:
		var door := joint("hatch"+str(s),Vector3(.32*s,0,.119),front)
		door.rotation_degrees.y = s*117*(.81*wind+hit)
		block(door,"shell",Vector3(-s*.159,0,0),Vector3(.139,.411,.038))
		block(door,"gold",Vector3(-s*.156,-.21,.042),Vector3(.153,.063,.011))
		block(door,"joint",Vector3(-.066*s,.001,.061),Vector3(.023,.079,.021))
		block(hull,"gold",Vector3(s*.432,.935,.446),Vector3(.081,.119,.042),Vector3(-22,s*43,0))
		block(hull,"joint",Vector3(s*.37,.581,-.659),Vector3(.156,.105,.042),Vector3(22,-s*30,0))
	rod(front,"ice",Vector3(0,0,.09),Vector3(0,0,.092+.018*wind+.446*hit),.161)

