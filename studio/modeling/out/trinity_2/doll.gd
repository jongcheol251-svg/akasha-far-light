extends FineFoe
## 스타폴 시티 · 지즈 합체 기체 트리니티 · 한계 돌파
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
			block(chest,"red",Vector3(.471*side,.058+.218*row,.095),Vector3(.429,.166,.46),Vector3(0,0,side*row*7))
	for s:int in [-1,1]:
		var hip := hips.position+Vector3(s*.35,0,0)
		var foot := Vector3(s*(.68+.14*wind),.17+.43*walk*maxf(0,s*sin(turn)),s*(.67*step+.41*wind-.77*hit))
		var knee := hip.lerp(foot,.5)+Vector3(.08*s,.06,.14+drop*.72+.22*walk)
		part()
		rod(self,"joint",hip,knee,.21)
		link(self,"green",hip.lerp(knee,.07),hip.lerp(knee,.79),.25,.27)
		rod(self,"joint",knee,foot,.22)
		link(self,"shine",knee.lerp(foot,.17),knee.lerp(foot,.85),.314,.336)
		link(self,"green",knee.lerp(foot,.09),knee.lerp(foot,.471),.357,.389)
		link(self,"green",knee.lerp(foot,.548),knee.lerp(foot,.894),.351,.375)
		block(self,"iron",foot+Vector3(0,0,.12),Vector3(.37,.17,.48))
		block(self,"ivory",foot+Vector3(0,-.032,.48),Vector3(.35,.136,.2))
		block(self,"iron",knee,Vector3(.28,.22,.29))
		block(self,"ivory",knee+Vector3(0,.03,.25),Vector3(.21,.24,.12),Vector3(-19,0,-s*7))
		block(hips,"green",Vector3(.51*s,-.1,0),Vector3(.16,.32,.32),Vector3(0,0,16*s))
	part()
	block(hips,"red",Vector3(0,-.09,.34),Vector3(.23,.32,.12))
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
	rod(head,"red",Vector3(0,.26,.335),Vector3(0,.555,-.45),.157,.012,5)
	for s:int in [-1,1]:
		part()
		block(chest,"iron",Vector3(.31*s,0,-.46),Vector3(.224,.41,.21),Vector3(0,0,11*s))
		rod(chest,"joint",Vector3(.31*s,0,-.52),Vector3(.31*s,-.32,-.78),.16,.205)
		rod(chest,"glass",Vector3(.31*s,-.3,-.77),Vector3(.31*s,-.34,-.8),.143)
		var wing := joint("wing"+str(s),Vector3(.25*s,.054,-.56),chest)
		wing.rotation_degrees = Vector3(-11,0,-s*(65+8*hit-6*wind))
		var panel := [Vector2(-.19,0),Vector2(.19,0),Vector2(.28,1.36),Vector2(.138,1.7),Vector2(-.138,1.7),Vector2(-.28,1.36)]
		put(plate(panel,.24,.055,.035),"red",wing)
		put(plate([Vector2(-.15,1.68),Vector2(.15,1.68),Vector2(0,1.92)],.225),"ivory",wing)
		part()
		var vane := joint("vane"+str(s),Vector3(0,.204,-.106),wing)
		vane.rotation_degrees.z = -s*21
		put(plate([Vector2(-.163,0),Vector2(.163,0),Vector2(.11,1.184),Vector2(0,1.536),Vector2(-.11,1.184)],.149),"red",vane)
		rod(wing,"shine",Vector3(.164*s,.54,.146),Vector3(.479*s,1.471,.065),.091,.036,5)
		var shoulder := Vector3(s*1.026,.069,0)
		var shell := "blue" if s>0 else "red"
		block(chest,"shine",shoulder+Vector3(.28*s,.042,0),Vector3(.122,.241,.297))
		block(chest,shell,shoulder,Vector3(.346,.32,.39),Vector3(0,0,10*s))
		block(chest,"ivory",shoulder+Vector3(s*.405,.071,0),Vector3(.073,.27,.36),Vector3(0,0,23*s))
		var gun := joint("turret"+str(s),shoulder+Vector3(-.135*s,.447,-.092),chest)
		gun.rotation_degrees.x = -14+6*wind-23*hit
		orb(gun,"green",Vector3(0,.034,-.06),Vector3(.343,.329,.395))
		rod(gun,"joint",Vector3(0,0,.13),Vector3(0,0,.37),.233)
		rod(gun,"iron",Vector3(0,0,.34),Vector3(0,0,.944),.159)
		rod(gun,"ivory",Vector3(0,0,.81),Vector3(0,0,.993),.185)
		rod(gun,"black",Vector3(0,0,.982),Vector3(0,0,1.012),.127)
		var elbow := shoulder+Vector3(s*.216,-.69,-.095-.31*s*step)
		if s>0:
			elbow = elbow.lerp(Vector3(1.14,.018,.72),wind).lerp(Vector3(1.41,-.51,-.19),hit)
		else:
			elbow = elbow.lerp(Vector3(-1.81,.4,.25),wind).lerp(Vector3(-1.18,-.66,.37),hit)
		rod(chest,"iron",shoulder,elbow,.196)
		orb(chest,"joint",elbow,Vector3.ONE*.224)
		if s>0:
			part()
			var rifle := joint("twin",elbow,chest)
			rifle.rotation_degrees = Vector3(29+3*breath-22*wind-28*hit,10+10*wind+21*hit,-34)
			block(rifle,"blue",Vector3(0,0,.384),Vector3(.382,.31,.5))
			block(rifle,"iron",Vector3(0,.273,.417),Vector3(.143,.111,.413))
			block(rifle,"light",Vector3(0,.283,.831),Vector3(.092,.061,.032))
			block(rifle,"light",Vector3(.38,0,.49),Vector3(.026,.045,.212))
			for i:int in [-1,1]:
				var base := Vector3(i*.206,0,0)
				rod(rifle,"joint",base+Vector3(0,0,.78),base+Vector3(0,0,1.36),.158)
				rod(rifle,"iron",base+Vector3(0,0,1.32),base+Vector3(0,0,2.47),.108)
				rod(rifle,"blue",base+Vector3(0,0,2.15),base+Vector3(0,0,2.5),.145)
				rod(rifle,"light",base+Vector3(0,0,2.49),base+Vector3(0,0,2.52),.088)
		else:
			var hand := elbow+Vector3(-.12,-.54,.52)
			hand = hand.lerp(Vector3(-1.68,1.09,.62),wind).lerp(Vector3(-.77,-.78,1.08),hit)
			link(chest,"red",elbow.lerp(hand,.06),elbow.lerp(hand,.78),.244,.244)
			link(chest,"ivory",elbow.lerp(hand,.65),elbow.lerp(hand,.86),.25,.25)
			block(chest,"joint",hand,Vector3(.23,.225,.221))
			part()
			var sword := joint("sabre",hips.position+chest.transform*hand)
			# 칼은 몸통의 회전과 무관하게 지면을 기준으로 기울인다.
			var pitch := 21.0+step*3
			var yaw := -14.0
			if wind>0:
				pitch = [-24,-87,-128][n]
				yaw = [-32,-28,31][n]
			if hit>0:
				pitch = rad_to_deg(asin((sword.position.y-.02)/3.39)) if n<2 else 16.0
				yaw = [-20,-23,-24][n]
			sword.rotation_degrees = Vector3(pitch,yaw,0)
			rod(sword,"iron",Vector3(0,0,-.43),Vector3(0,0,.53),.108)
			block(sword,"iron",Vector3(0,0,.338),Vector3(.184,.52,.105),Vector3(13,0,0))
			block(sword,"gold",Vector3(0,0,.396),Vector3(.198,.164,.122))
			rod(sword,"fire",Vector3(0,0,.45),Vector3(0,0,3.39),.294,.01,6)
			rod(sword,"core",Vector3(0,.161,.463),Vector3(0,0,3.38),.202,.005,5)
