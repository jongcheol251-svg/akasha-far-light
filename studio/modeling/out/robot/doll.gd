extends FineFoe
## 스타폴 시티 · 정비 로봇
func room() -> Vector2:
	return Vector2(1.64,2.4)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffbc56 e27a23 93432b 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("chassis",Vector3(0,.923+bob*.69-.11*wind-.05*hit,.115*hit))
	body.rotation_degrees.x = -12*wind+16*hit+6*walk
	block(body,"joint",Vector3.ZERO,Vector3(.424,.316,.244))
	block(body,"shell",Vector3(0,.034,.042),Vector3(.364,.356,.265))
	block(body,"shell",Vector3(0,.02,.307),Vector3(.248,.376,.06))
	for s in [-1,1]:
		var hip := Vector3(.255*s,.665+bob*.5-.09*wind,0)
		var foot := Vector3(.303*s,.087+maxf(0,s*sin(turn))*walk*.124,.207*step*s+.162*hit*s)
		part()
		rod(self,"joint",hip,foot,.106)
		block(self,"iron",foot,Vector3(.156,.087,.201))
		block(self,"shell",hip.lerp(foot,.45)+Vector3(0,0,.047),Vector3(.119,.118,.128))
		block(self,"ivory",foot+Vector3(0,-.019,.145),Vector3(.139,.058,.098))
	part()
	block(body,"black",Vector3(0,.117,.369),Vector3(.269,.113,.031))
	for s:int in [-1,1]:
		block(body,"amber",Vector3(.122*s,.127,.405),Vector3(.085,.021,.015))
		rod(body,"iron",Vector3(.139*s,.35,0),Vector3(.139*s,.537,0),.029)
		var arm := joint("arm"+str(s),Vector3(.518*s,.182,0),body)
		arm.rotation_degrees = Vector3(-154*wind-91*hit+24*step*s,0,s*(13+24*wind+18*hit))
		part()
		rod(arm,"joint",Vector3.ZERO,Vector3(0,-.527,0),.082)
		block(arm,"shell",Vector3.ZERO,Vector3(.132,.135,.156))
		block(arm,"shell",Vector3(0,-.367,0),Vector3(.131,.139,.14))
		for k:int in [-1,1]:
			var bend := Vector3(k*(.145+.06*wind),-.639,.023)
			link(arm,"steel",Vector3(0,-.49,0),bend,.047,.068)
			rod(arm,"ivory",bend,Vector3(k*(.029+.11*wind),-.885,.078),.069,.015)
	rod(body,"ivory",Vector3(-.166,.535,0),Vector3(.166,.535,0),.034)
	part()
	block(body,"gold",Vector3(0,-.233,.377),Vector3(.235,.064,.022))
	for i in 3:
		block(body,"joint",Vector3((i-1)*.15,-.233,.403),Vector3(.028,.079,.009),Vector3(0,0,-37))
		block(body,"steel",Vector3(0,.115*i-.057,-.26),Vector3(.251,.034,.029))
	for s:int in [-1,1]:
		rod(body,"iron",Vector3(.311*s,.307,0),Vector3(.311*s,.471,0),.035)
		block(body,"ivory",Vector3(.351*s,-.04,.289),Vector3(.028,.146,.042))

