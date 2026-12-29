extends FineFoe
## 스타폴 시티 · 경비 포탑
func room() -> Vector2:
	return Vector2(2.1,1.94)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 80beb8 447679 294758 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	rod(self,"shell",Vector3.ZERO,Vector3(0,.219,0),.737,.62,16)
	rod(self,"iron",Vector3(0,.22,0),Vector3(0,.48,0),.52,.298)
	var head := joint("turret",Vector3(0,.811+bob-.123*wind,.09*hit))
	head.rotation_degrees.y = 21*step+110*bob
	block(head,"iron",Vector3.ZERO,Vector3(.484,.329,.361))
	block(head,"shell",Vector3(0,.03,0),Vector3(.422,.327,.412))
	var gun := joint("barrel",Vector3(0,.041,.228-.396*wind+.23*hit),head)
	gun.rotation_degrees.x = -31*wind+3*hit
	rod(gun,"joint",Vector3.ZERO,Vector3(0,0,1.28),.121)
	rod(gun,"iron",Vector3(0,0,.123),Vector3(0,0,.484),.195,.149)
	rod(gun,"steel",Vector3(0,0,1.19),Vector3(0,0,1.422),.13)
	rod(gun,"black",Vector3(0,0,1.421),Vector3(0,0,1.44),.079)
	for s:int in [-1,1]:
		part()
		block(head,"shell",Vector3(.373*s,.04,0),Vector3(.119,.255,.464))
		block(head,"blue",Vector3(.35*s,.071,.474),Vector3(.039,.105,.023))
		block(head,"ivory",Vector3(.419*s,-.131,.446),Vector3(.075,.042,.04))
	rod(head,"iron",Vector3(.302,.23,-.267),Vector3(.302,.501,-.267),.023)
	rod(self,"steel",Vector3(0,.256,0),Vector3(0,.302,0),.493,.461)
	for k in 8:
		var a := k*PI/4
		block(self,"ivory" if k%2==0 else "iron",Vector3.BACK.rotated(Vector3.UP,a)*.673+Vector3.UP*.076,Vector3(.099,.073,.069),Vector3(-22,rad_to_deg(a),0))
	for k in 4:
		block(head,"black",Vector3(0,.136-k*.092,-.422),Vector3(.256,.022,.018))
		rod(head,"steel",Vector3(.51,.143-k*.075,-.33),Vector3(.51,.143-k*.075,-.14),.016)
	rod(gun,"blue" if hit>.5 else "iron",Vector3(0,0,1.44),Vector3(0,0,1.449),.046)

