extends FineFoe
## 오숀 · 수색자
func room() -> Vector2:
	return Vector2(2.46,3.1)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 54838b 24516a 172e46 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 fff7b2 ffb445 ab562b abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("mantle",Vector3(0,.739+bob-.184*wind-.086*hit,.128*hit))
	body.rotation_degrees.x = 6+7*walk-14*wind+14*hit
	for s:int in [-1,1]:
		var hip := body.position+Vector3(.109*s,0,0)
		var foot := Vector3(s*(.157+.096*wind),.055+.132*walk*maxf(0,s*wave),s*(.265*step+.166*hit))
		var knee := hip.lerp(foot,.518)+Vector3(.029*s,0,.099+.071*walk)
		part()
		rod(self,"iron",hip,knee,.108,.082)
		rod(self,"joint",knee,foot,.082,.056)
		orb(self,"joint",foot+Vector3(0,0,.058),Vector3(.089,.065,.146))
	part()
	put(loft([[Vector3(0,-.441,-.084-.124*walk),Vector2(.456,.322)],[Vector3(0,.107,0),Vector2(.26,.203)],[Vector3(0,.494,0),Vector2(.362,.227)],[Vector3(0,.614,0),Vector2(.206,.182)]]),"shell",body)
	var head := joint("hood",Vector3(0,.837,.066),body)
	orb(head,"shell",Vector3(0,0,-.041),Vector3(.355,.355,.309))
	orb(head,"gold",Vector3(0,0,.111),Vector3(.269,.296,.266))
	rod(head,"gold",Vector3(0,0,.291),Vector3(0,0,.389),.237,.206)
	rod(head,"black",Vector3(0,0,.386),Vector3(0,0,.398),.158)
	for s:int in [-1,1]:
		rod(head,"gold",Vector3(s*.051,-.15,.404),Vector3(s*.051,.15,.404),.015)
		rod(head,"gold",Vector3(-.15,s*.051,.405),Vector3(.15,s*.051,.405),.015)
		trail(head,"edge",[Vector3(.336*s,-.099,.15),Vector3(.304*s,.144,.192),Vector3(.033*s,.387,.142)],[.041,.052,.056])
		part()
		var arm := Vector3(.291*s,.454,0)
		var hand := Vector3(.455*s,.016,.292+.214*s*step)
		if s<0:
			hand = Vector3(-.511,.349,.392).lerp(Vector3(-.71,.851,.211),wind).lerp(Vector3(-.454,.672,.679),hit)
		rod(body,"shell",arm,hand,.16,.119)
		orb(body,"ivory",hand,Vector3.ONE*.099)
		if s<0:
			var staff := joint("lantern",hand,body)
			staff.rotation_degrees.x = -2-17*wind+55*hit
			rod(staff,"ivory",Vector3(0,-.966,0),Vector3(0,.686,0),.043)
			trail(staff,"gold",[Vector3(0,.619,0),Vector3(-.035,.837,0),Vector3(-.216,.899,0),Vector3(-.292,.706,0)],[.048,.047,.044,.032])
			orb(staff,"light",Vector3(-.292,.493,0),Vector3(.143,.224,.143))
			for k:int in [-1,1]:
				rod(staff,"gold",Vector3(-.292,.493+.166*k,0),Vector3(-.292,.493+.227*k,0),.121,.063)
				rod(staff,"iron",Vector3(-.292+.09*k,.327,.071),Vector3(-.292+.09*k,.654,.071),.017)
			rod(staff,"gold",Vector3(-.292,.493,0),Vector3(-.292,.529,0),.148)
		rod(body,"gold",arm.lerp(hand,.756),arm.lerp(hand,.852),.138)
		trail(body,"gold",[Vector3(.069*s,.551,.232),Vector3(.341*s,.44,.128),Vector3(.385*s,.349,-.108)],[.052,.043,.023])
		orb(body,"gold",Vector3(.174*s,-.342,.195),Vector3(.109,.068,.041))
	part()
	rod(body,"gold",Vector3(0,.052,0),Vector3(0,.115,0),.279)
	rod(body,"iron",Vector3(0,.261,-.313),Vector3(0,.816,-.313),.161)
	for i in 2:
		rod(body,"gold",Vector3(0,.322+i*.386,-.313),Vector3(0,.366+i*.386,-.313),.176)
	trail(body,"edge",[Vector3(0,.146,.224),Vector3(0,-.194,.244),Vector3(0,-.452,.261)],[.075,.113,.035],.4)
	for s:int in [-1,1]:
		trail(body,"shell",[Vector3(.21*s,.538,-.085),Vector3(.342*s,.161,-.218),Vector3(.415*s,-.234,-.289-.172*walk),Vector3(.468*s,-.532,-.39-.232*walk)],[.139,.158,.107,.009],.578)

