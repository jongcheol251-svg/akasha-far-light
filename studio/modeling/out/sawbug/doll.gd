extends FineFoe
## 스타폴 시티 · 톱니 벌레
func room() -> Vector2:
	return Vector2(1.73,1.82)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 db9672 9e5747 613549 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae fffff2 ff7464 ec4353 96374a abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("thorax",Vector3(0,.391+bob-.091*wind,.346*hit))
	body.rotation_degrees.x = 9*wind+3*hit
	block(body,"joint",Vector3.ZERO,Vector3(.258,.118,.431))
	block(body,"shell",Vector3(0,.047,-.085),Vector3(.31,.136,.416))
	block(body,"shell",Vector3(0,.031,.42),Vector3(.237,.114,.148),Vector3(22,0,0))
	for s:int in [-1,1]:
		for i in 3:
			var z := (i-1)*.299
			var phase := s*(1-2*(i%2))
			var knee := Vector3(s*(.474+.082*wind),.354,z*1.24+hit*.22)
			var foot := Vector3(s*(.657+.117*wind),.018+.13*walk*maxf(0,phase*sin(turn)),z*1.87+.175*step*phase+hit*.16)
			part()
			rod(self,"joint",body.position+Vector3(.172*s,0,z),knee,.071)
			rod(self,"shell",knee,foot,.097,.012,6)
			rod(self,"ivory",knee.lerp(foot,.62),foot,.053,.008,6)
	var axle := Vector3(0,.344-.051*wind+.013*hit,-.095+.539*wind+.781*hit)
	part()
	var saw := joint("blade",axle,body)
	saw.rotation_degrees.x = 22*n+11*wind
	rod(saw,"steel",Vector3(-.05,0,0),Vector3(.05,0,0),.307,.307,24)
	for i in 14:
		var a := i*TAU/14
		block(saw,"ivory",Vector3.UP.rotated(Vector3.RIGHT,a)*.348,Vector3(.051,.066,.039),Vector3(rad_to_deg(a)+22,0,0))
	for s:int in [-1,1]:
		var hub := axle+Vector3(.091*s,0,0)
		rod(body,"joint",axle,hub,.144)
		link(body,"iron",Vector3(.098*s,0,.045),hub,.064,.078)
		block(body,"black",Vector3(.124*s,.025,.559),Vector3(.099,.059,.049),Vector3(0,0,19*s))
		block(body,"amber",Vector3(.128*s,.037,.616),Vector3(.069,.029,.017),Vector3(0,0,22*s))
		rod(body,"gold",hub,hub+Vector3(.029*s,0,0),.056)
		block(body,"iron",Vector3(.222*s,.044,-.456),Vector3(.063,.101,.093))
	block(body,"gold",Vector3(0,-.055,.563),Vector3(.034,.043,.031))

