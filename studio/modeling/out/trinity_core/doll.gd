extends FineFoe
## 스타폴 시티 · 트리니티가 합체를 풀고 세 기체를 내보낸 동안 남는 뼈대. trinity_2에서 날개, 포, 검, 쌍포와 색 있는 장갑을 떼어 냈다(총책임자가 Codex의 원본을 고침)
func room() -> Vector2:
	return Vector2(5.55,6.85)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f67862 b93936 75283e 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae b3c474 728847 414f30 79adff 3a63b8 213771 ff832e".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shine":[9,12,12],"red":[2,3,4],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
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


func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=12) -> void:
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
	var drop := .16*wind+.51*hit+.12*absf(step)
	var hips := joint("hips",Vector3(0,2.04-drop,.26*hit-.15*wind))
	var chest := joint("chest",Vector3(0,.94+.045*breath,0),hips)
	chest.rotation_degrees = Vector3(4+9*walk-14*wind+31*hit,7*step-20*wind+24*hit,6*step)
	block(hips,"joint",Vector3.ZERO,Vector3(.56,.24,.33))
	rod(hips,"iron",Vector3.ZERO,chest.position,.35,.47,8)
	block(chest,"joint",Vector3.ZERO,Vector3(.76,.46,.42))
	block(chest,"shine",Vector3(0,.06,.072),Vector3(.813,.323,.463))
	for side:int in [-1,1]:
		for row:int in [-1,1]:
			block(chest,"iron",Vector3(.471*side,.058+.218*row,.095),Vector3(.429,.166,.46),Vector3(0,0,side*row*7))
	for s:int in [-1,1]:
		var hip := hips.position+Vector3(s*.35,0,0)
		var foot := Vector3(s*(.68+.14*wind),.17+.43*walk*maxf(0,s*sin(turn)),s*(.67*step+.41*wind-.77*hit))
		var knee := hip.lerp(foot,.5)+Vector3(.08*s,.06,.14+drop*.72+.22*walk)
		part()
		rod(self,"joint",hip,knee,.21)
		link(self,"iron",hip.lerp(knee,.07),hip.lerp(knee,.79),.25,.27)
		rod(self,"joint",knee,foot,.22)
		link(self,"shine",knee.lerp(foot,.17),knee.lerp(foot,.85),.314,.336)
		link(self,"iron",knee.lerp(foot,.09),knee.lerp(foot,.471),.357,.389)
		link(self,"iron",knee.lerp(foot,.548),knee.lerp(foot,.894),.351,.375)
		block(self,"iron",foot+Vector3(0,0,.12),Vector3(.37,.17,.48))
		block(self,"ivory",foot+Vector3(0,-.032,.48),Vector3(.35,.136,.2))
		block(self,"iron",knee,Vector3(.28,.22,.29))
		block(self,"ivory",knee+Vector3(0,.03,.25),Vector3(.21,.24,.12),Vector3(-19,0,-s*7))
		block(hips,"iron",Vector3(.51*s,-.1,0),Vector3(.16,.32,.32),Vector3(0,0,16*s))
	part()
	block(hips,"iron",Vector3(0,-.09,.34),Vector3(.23,.32,.12))
	block(chest,"iron",Vector3(0,-.04,.5),Vector3(.36,.37,.14),Vector3(-16,0,0))
	var canopy := joint("canopy",Vector3(0,.06,.57),chest)
	canopy.rotation_degrees.x = -24
	block(canopy,"glass",Vector3.ZERO,Vector3(.292,.267,.15))
	var crack := Vector3(-.053,.047,.193)
	link(canopy,"joint",Vector3(.09,.257,.193),crack,.026,.019)
	link(canopy,"joint",crack,Vector3(.083,-.031,.193),.026,.019)
	link(canopy,"joint",Vector3(.072,-.026,.193),Vector3(-.065,-.219,.193),.019,.015)
	link(canopy,"shine",crack,Vector3(-.236,.011,.17),.019,.015)
	for s:int in [-1,1]:
		link(chest,"gold",Vector3(0,-.337,.815),Vector3(s*.665,-.005,.585),.081,.07)
	part()
	var head := joint("head",Vector3(0,.739,.14),chest)
	head.rotation_degrees = Vector3(-5+10*wind-19*hit,16*wind-20*hit,0)
	block(head,"joint",Vector3.ZERO,Vector3(.34,.34,.32))
	block(head,"ivory",Vector3(0,.148,-.057),Vector3(.386,.269,.35))
	block(head,"black",Vector3(0,.005,.286),Vector3(.35,.155,.12))
	for s:int in [-1,1]:
		block(head,"light",Vector3(.146*s,.012,.41),Vector3(.159,.045,.032),Vector3(0,0,13*s))
		block(head,"ivory",Vector3(.31*s,-.094,.12),Vector3(.079,.174,.19))
		rod(head,"gold",Vector3(.22*s,.19,.27),Vector3(.59*s,.64,.19),.12,.008,5)
	rod(head,"gold",Vector3(0,-.072,.327),Vector3(0,-.28,.58),.138,.01,5)
	rod(head,"iron",Vector3(0,.26,.335),Vector3(0,.555,-.45),.157,.012,5)
	for s:int in [-1,1]:
		part()
		block(chest,"iron",Vector3(.31*s,0,-.46),Vector3(.224,.41,.21),Vector3(0,0,11*s))
		rod(chest,"joint",Vector3(.31*s,0,-.52),Vector3(.31*s,-.32,-.78),.16,.205)
		rod(chest,"glass",Vector3(.31*s,-.3,-.77),Vector3(.31*s,-.34,-.8),.143)
		var shoulder := Vector3(s*1.026,.069,0)
		var shell := "iron" if s>0 else "iron"
		block(chest,"shine",shoulder+Vector3(.28*s,.042,0),Vector3(.122,.241,.297))
		block(chest,shell,shoulder,Vector3(.346,.32,.39),Vector3(0,0,10*s))
		block(chest,"ivory",shoulder+Vector3(s*.405,.071,0),Vector3(.073,.27,.36),Vector3(0,0,23*s))
		var elbow := shoulder+Vector3(s*.216,-.69,-.095-.31*s*step)
		if s>0:
			elbow = elbow.lerp(Vector3(1.14,.018,.72),wind).lerp(Vector3(1.41,-.51,-.19),hit)
		else:
			elbow = elbow.lerp(Vector3(-1.81,.4,.25),wind).lerp(Vector3(-1.18,-.66,.37),hit)
		rod(chest,"iron",shoulder,elbow,.196)
		orb(chest,"joint",elbow,Vector3.ONE*.224)
		if s>0:
			part()
			block(chest,"joint",elbow+Vector3(.06,-.3,.3),Vector3(.2,.2,.24),Vector3(40,0,0))
		else:
			var hand := elbow+Vector3(-.12,-.54,.52)
			hand = hand.lerp(Vector3(-1.68,1.09,.62),wind).lerp(Vector3(-.77,-.78,1.08),hit)
			link(chest,"iron",elbow.lerp(hand,.06),elbow.lerp(hand,.78),.244,.244)
			link(chest,"ivory",elbow.lerp(hand,.65),elbow.lerp(hand,.86),.25,.25)
			block(chest,"joint",hand,Vector3(.23,.225,.221))
