extends FineFoe
## 스타폴 시티 · 지뢰 살포기
func room() -> Vector2:
	return Vector2(1.63,2.17)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffef99 e2aa34 9f622c 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("carrier",Vector3(0,.521+bob-.114*wind,.087*hit))
	body.rotation_degrees.x = -9*wind+11*hit
	block(body,"iron",Vector3.ZERO,Vector3(.423,.205,.414))
	block(body,"shell",Vector3(0,.041,0),Vector3(.465,.171,.441))
	var drum := joint("magazine",Vector3(0,.16+.239*hit+.168*wind,-.126),body)
	drum.rotation_degrees.x = 45*wind+71*hit
	rod(drum,"slate",Vector3.ZERO,Vector3(0,.617,0),.37)
	for s:int in [-1,1]:
		for i in 3:
			var z := (i-1)*.265
			var phase := s*(1-2*(i%2))
			var foot := Vector3(.529*s,.048+.118*walk*maxf(0,sin(turn)*phase),z*1.32+.114*step*phase)
			part()
			rod(self,"joint",body.position+Vector3(.259*s,0,z),foot,.081)
			block(self,"iron",foot,Vector3(.097,.056,.109))
			block(self,"steel",foot.lerp(body.position+Vector3(.356*s,0,z),.6),Vector3(.082,.091,.089))
	for i in 2:
		rod(drum,"iron",Vector3(0,.074+.426*i,0),Vector3(0,.146+.426*i,0),.389)
	rod(drum,"joint",Vector3(0,.616,0),Vector3(0,.652,0),.298)
	rod(drum,"steel",Vector3(0,.643,0),Vector3(0,.743+.297*hit,0),.195)
	block(body,"black",Vector3(0,.052,.441),Vector3(.216,.097,.032))
	for s:int in [-1,1]:
		orb(body,"pink",Vector3(.095*s,.059,.483),Vector3.ONE*.052)
		block(body,"black",Vector3(.454*s,.027,0),Vector3(.032,.073,.248))
		for i in 3:
			block(body,"gold",Vector3(.493*s,.029,(i-1)*.158),Vector3(.023,.076,.037),Vector3(32,0,0))
		block(drum,"steel",Vector3(.362*s,.317,0),Vector3(.049,.211,.07))
	block(drum,"joint",Vector3(0,.321,.357),Vector3(.092,.111,.047))
	orb(drum,"pink",Vector3(0,.332,.399),Vector3.ONE*.061)
	rod(drum,"pink",Vector3(0,.743+.297*hit,0),Vector3(0,.771+.297*hit,0),.092)
	rod(body,"iron",Vector3(0,.163,-.126),drum.position+Vector3.UP*.096,.176)

