extends FineFoe
## 오숀 · 엠페러 킹크랩 · 탈피
func room() -> Vector2:
	return Vector2(2.92,3.81)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffc8b3 f77e7b b35366 ffd9ad f6a477 b75d50 171528 fff6d8 d7c8ad 968277 fff0a6 e6a63f 96522c 9bfafa 29cbd7 176283 fffff2 99d584 399d83 205661 39253b edffff 93dfe5".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"aqua":[23,24,24],"shell":[2,3,4],"edge":[2,2,3],"belly":[5,6,7],"eye":[22,8,8],
		"ivory":[9,10,11],"gold":[12,13,14],"gem":[15,16,17],"shine":[18,18,18],"weed":[19,20,21]}
	deeper = {2:4,3:4,4:22,5:7,6:7,7:4,9:11,10:11,11:22,12:14,13:14,15:17,16:17,19:21,20:21}
	weights = {12:1.5,15:2.0,16:2.0,18:2.0,9:1.3}

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)

func arc(j:Node3D,t:String,p:Array,r:Array) -> void:
	put(rope(p,r,1.0,Vector3.BACK),t,j)

func _build(action:String,n:int) -> void:
	var walk := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if action in ["idle","run"] else 0.0
	var wind:float = [.22,.64,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.84,.34][n] if action=="strike" else 0.0
	var molt := joint("molt",Vector3.ZERO)
	molt.scale = Vector3.ONE*.86
	var body := joint("mantle",Vector3(.1*walk*wave,1.19+.047*wave+.2*wind-.22*hit,.33*hit),molt)
	body.rotation_degrees = Vector3(-9*wind+11*hit,0,4*walk*wave)
	orb(body,"belly",Vector3(0,-.215,.15),Vector3(1.08,.338,.87))
	put(loft([[Vector3(0,-.31,0),Vector2.ZERO],[Vector3(0,-.25,0),Vector2(1.25,.93)],
		[Vector3.ZERO,Vector2(1.393,.96)],[Vector3(0,.41,-.05),Vector2(.969,.771)],
		[Vector3(0,.63,-.08),Vector2(.52,.42)],[Vector3(0,.65,-.08),Vector2.ZERO]],0,360,8),"shell",body)
	put(loft([[Vector3(0,-.203,0),Vector2(1.23,.905)],[Vector3(0,-.043,0),Vector2(1.456,1.026)],[Vector3(0,.072,0),Vector2(1.292,.926)]],0,360,8),"aqua",body)
	for s:int in [-1,1]:
		for i in 3:
			var z := float(i-1)
			var phase := turn+i*TAU/3.0+s*PI*.5
			var lift := walk*maxf(0,sin(phase))
			var hip := body.position+Vector3(.79*s,-.22,z*.44)
			var knee := Vector3((1.74-.19*z-.11*absf(z))*s+.13*walk*cos(phase),.92+.17*lift,z*.84+.16*hit)
			var tip := Vector3((2.17-.23*z-.11*absf(z))*s+.29*walk*cos(phase),.012+.32*lift,z*1.36+.14*hit)
			var ankle := knee.lerp(tip,.74)+Vector3(.079*s,.05,0)
			part()
			arc(molt,"shell",[hip,knee,knee.lerp(ankle,.42)+Vector3(.06*s,.045,0),ankle],[.131,.169,.121,.08])
			orb(molt,"aqua",knee,Vector3.ONE*.17)
			orb(molt,"edge",knee+Vector3(0,.052,0),Vector3.ONE*.158)
			arc(molt,"belly",[ankle.lerp(knee,.11),ankle,tip],[.107,.099,.009])
		part()
		var eye := Vector3(.645*s,.834+.03*wave, .873)
		arc(body,"belly",[Vector3(.38*s,.19,.72),eye],[.139,.095])
		orb(body,"eye",eye,Vector3.ONE*.213)
		orb(body,"shine",eye+Vector3(-.066,.05,.191),Vector3.ONE*.059)
		arc(body,"shell",[eye+Vector3(-.21*s,.115,.166),eye+Vector3(.055*s,.207,.129),eye+Vector3(.285*s,.299,0)],[.064,.098,.013])
		var size := 1.0 if s<0 else .78
		var palm := Vector3(s*(1.727+.07*wind-(1.727-1.125*size)*hit),1.31+.06*wave*s+1.53*wind-.30*hit,1.42-.58*wind+1.04*hit)
		var elbow := Vector3(s*(1.56+.31*wind-.08*hit),.83+.91*wind, .67+.79*hit)
		part()
		arc(molt,"shell",[body.position+Vector3(s*.77,-.108,.433),elbow,palm],[.22,.25,.29])
		orb(molt,"belly",elbow,Vector3.ONE*.251)
		part()
		var claw := joint("pincer"+str(s),palm,molt)
		claw.rotation_degrees = Vector3(-9,-s*(10-10*hit),-s*(19+76*wind-19*hit))
		claw.scale = Vector3.ONE*size
		orb(claw,"aqua",Vector3.ZERO,Vector3(.592,.496,.372))
		orb(claw,"shell",Vector3(0,.061,.009),Vector3(.561,.476,.43))
		var gap := .38+.15*wind-.128*hit
		arc(claw,"shell",[Vector3(-s*.21,-.14,0),Vector3(-s*.63,-gap,.02),Vector3(-s*.96,-gap+.026,.05),Vector3(-s*1.14,-gap+.228,.059)],[.329,.216,.124,.013])
		arc(claw,"belly",[Vector3(-s*.16,.22,0),Vector3(-s*.582,gap,.034),Vector3(-s*.95,gap*.77,.05),Vector3(-s*1.14,gap-.236,.059)],[.305,.243,.148,.012])
	part()
	var crown := joint("crown",Vector3(0,.519,-.12),body)
	crown.rotation_degrees.x = -7
	put(loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2(.48,.42)],[Vector3(0,.42,0),Vector2(.591,.49)],[Vector3(0,.42,0),Vector2.ZERO]],0,360,12),"gold",crown)
	var peaks := [Vector2(-.48,.08),Vector2(-.704,1.005),Vector2(-.274,.631),Vector2(0,1.269),Vector2(.274,.631),Vector2(.704,1.005),Vector2(.48,.08)]
	put(plate(peaks,.318,.058,.064),"gold",crown,Vector3(0,0,.235))
	orb(crown,"gem",Vector3(0,.493,.443),Vector3(.185,.239,.103))
	orb(crown,"shine",Vector3(-.06,.56,.535),Vector3.ONE*.045)
	# 두 쌍의 돌기와 뒤에 붙은 따개비
	for s:int in [-1,1]:
		for k:int in [-1,1]:
			var root := Vector3(.885*s,.29,.375*k)
			arc(body,"edge",[root,root+Vector3(.149*s,.198,.06*k),root+Vector3(.282*s,.46,.114*k)],[.234,.183,.016])
	for mark:Vector3 in [Vector3(-.56,.37,-.57),Vector3(-.285,.32,-.76),Vector3(.544,.338,-.615)]:
		var ring := joint("barnacle"+str(mark),mark,body)
		ring.rotation_degrees.x = signf(mark.z)*36
		put(loft([[Vector3(0,-.106,0),Vector2.ONE*.172],[Vector3(0,.142,0),Vector2.ONE*.112],[Vector3(0,.146,0),Vector2.ONE*.058],[Vector3(0,.067,0),Vector2.ZERO]],0,360,8),"ivory",ring)
	put(rope([Vector3(.22,.59,-.34),Vector3(.382,.49,-.696),Vector3(.326,.193,-.957),Vector3(.53,-.098,-.992),Vector3(.41+.06*wave,-.54,-1.087)],[.094,.117,.115,.106,.018],.42,Vector3.RIGHT),"weed",body)
