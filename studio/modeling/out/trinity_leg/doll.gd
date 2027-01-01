extends FineFoe
## 스타폴 시티 · 트리니티 분리 기체 leg
func room() -> Vector2:
	return Vector2(3.65,3.65)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f67862 b93936 75283e 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae b3c474 728847 414f30 79adff 3a63b8 213771 ff832e".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"red":[2,3,4],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"gold":[12,13,14],"light":[15,15,16],"glass":[15,16,17],
		"green":[18,19,20],"blue":[21,22,23],"fire":[24,24,24],"core":[9,12,12]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,18:20,19:20,21:23,22:23}
	weights = {12:2.0,15:2.0,16:2.0,24:2.0,9:1.3}

func block(j:Node3D,t:String,p:Vector3,r:Vector3,angle:=Vector3.ZERO) -> void:
	var x := r.x
	var y := r.y
	var c := minf(x,y)*.37
	var shape := [Vector2(-x+c,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,-y+c),Vector2(x-c,-y),Vector2(-x+c,-y),Vector2(-x,-y+c),Vector2(-x,y-c)]
	put(plate(shape,2*r.z,c*.57,minf(.024,r.z*.26)),t,j,p,angle)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)


func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=8) -> void:
	var y := a.distance_to(b)
	var q := end if end>=0 else r
	var mesh := loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[Vector3.UP*y,Vector2.ONE*q],[Vector3.UP*y,Vector2.ZERO]],0,360,sides)
	put(mesh,t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func link(j:Node3D,t:String,a:Vector3,b:Vector3,w:float,d:float) -> void:
	block(j,t,(a+b)*.5,Vector3(w,a.distance_to(b)*.5,d),Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()*180.0/PI)


func _build(action:String,n:int) -> void:
	var wind:float = [.25,.66,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.76,.29][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var step := walk*cos(turn)
	var breath := sin(turn) if action=="idle" else 0.0
	var hips := joint("hips",Vector3(0,1.01-.21*wind+.09*hit+.028*breath,.91*hit))
	var chest := joint("chest",Vector3(0,.25,0),hips)
	block(hips,"joint",Vector3.ZERO,Vector3(.77,.245,.51))
	block(chest,"green",Vector3.ZERO,Vector3(.787,.265,.588))
	block(chest,"black",Vector3(0,.033,.575),Vector3(.437,.171,.097))
	block(chest,"light",Vector3(0,.033,.663),Vector3(.284,.062,.027))
	for s:int in [-1,1]:
		for z:int in [-1,1]:
			var hip := hips.position+Vector3(s*.46,0,z*.305)
			var foot := Vector3(s*(.868+.206*wind-.156*hit),.17+.224*walk*maxf(0,s*z*sin(turn))+.345*hit,z*(.724+.21*wind-.135*hit)+s*z*.27*step+.17*hit)
			var knee := hip.lerp(foot,.5)+Vector3(.16*s,.144,z*.187)
			part()
			rod(self,"joint",hip,knee,.21)
			link(self,"green",hip.lerp(knee,.07),hip.lerp(knee,.79),.25,.27)
			rod(self,"joint",knee,foot,.22)
			link(self,"green",knee.lerp(foot,.12),knee.lerp(foot,.87),.337,.35)
			block(self,"iron",foot+Vector3(0,0,.12*z),Vector3(.37,.17,.48))
			block(self,"ivory",foot+Vector3(0,-.032,.48*z),Vector3(.35,.136,.2))
			block(self,"iron",knee,Vector3(.28,.22,.29))
			block(self,"ivory",knee+Vector3(0,.03,.25*z),Vector3(.21,.24,.12),Vector3(-19,0,-s*7))
		block(hips,"green",Vector3(.51*s,-.1,0),Vector3(.16,.32,.32),Vector3(0,0,16*s))
		block(chest,"iron",Vector3(.56*s,.238,-.21),Vector3(.266,.177,.284))
		block(chest,"joint",Vector3(.38*s,-.03,-.585),Vector3(.196,.176,.137))
		rod(chest,"glass",Vector3(.38*s,-.03,-.677),Vector3(.38*s,-.03,-.80-.83*hit),.13,.021,8)
		var shoulder := Vector3(.75*s,.066,-.128)
		var gun := joint("turret"+str(s),shoulder+Vector3(-.135*s,.447,-.092),chest)
		gun.rotation_degrees = Vector3(-13+12*wind+19*hit+3*step*s,-s*9*wind,0)
		orb(gun,"green",Vector3(0,.034,-.06),Vector3(.343,.329,.395))
		rod(gun,"joint",Vector3(0,0,.13),Vector3(0,0,.37),.233)
		rod(gun,"iron",Vector3(0,0,.34),Vector3(0,0,.944),.159)
		rod(gun,"ivory",Vector3(0,0,.81),Vector3(0,0,.993),.185)
		rod(gun,"black",Vector3(0,0,.982),Vector3(0,0,1.012),.127)
		rod(gun,"light",Vector3(0,0,1.01),Vector3(0,0,1.035+.155*wind),.076+.038*wind)

