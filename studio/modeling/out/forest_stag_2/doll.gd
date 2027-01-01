extends FineFoe
## 무툴루스 · 숲의 신수 케르누스 · 만월의 뿔
func room() -> Vector2:
	return Vector2(3.45,5.18)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 469c91 206266 183748 f3fff0 b9f2dc 70b4ac 131d30 ffffff e5f8ff b3ccec e7ff91 b6eb5d 669641 84fff1 20d4cd abcf60 619840 306048 ffdbbb ff8b81 b84951 fff47a fffcec".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"moon":[24,24,24],"coat":[2,3,4],"mane":[5,6,7],"nose":[4,8,8],"ivory":[9,10,11],"bud":[9,9,10],"silver":[9,10,11],"eye":[15,15,16],"glow":[12,12,13],"moss":[17,18,19],"petal":[20,21,22],"pollen":[23,23,23]}
	deeper = {2:4,3:4,4:8,5:7,6:7,7:4,9:11,10:11,12:14,13:14,17:19,18:19,20:22,21:22}
	weights = {24:2.0,10:1.8,12:1.6,15:2.0,16:2.0,23:2.0}

func oval(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	put(ball(r),t,j,p,rot)

func sweep(j:Node3D,t:String,path:Array,width:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(path,width,flat,axis),t,j)

func _build(action:String,n:int) -> void:
	var run := 1.0 if action=="run" else 0.0
	var breath := sin(turn) if action=="idle" else 0.0
	var wind:float = [.24,.68,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.7,.17][n] if action=="strike" else 0.0
	var root := joint("stag",Vector3.ZERO)
	root.scale = Vector3.ONE*1.0
	var body := joint("back",Vector3(0,1.57+.033*breath+.092*run*cos(2*turn)-.19*wind+.47*hit,.15*wind+.32*hit),root)
	body.rotation_degrees.x = 4*run*sin(2*turn)+10*wind-27*hit
	oval(body,"coat",Vector3.ZERO,Vector3(.432,.427,1.077))
	oval(body,"coat",Vector3(0,.03,-.658),Vector3(.453,.47,.542))
	oval(body,"coat",Vector3(0,.017,.601),Vector3(.484,.586,.538))
	var neck := joint("neck",Vector3(0,.088,.616),body)
	neck.rotation_degrees.x = 2*breath+9*run+64*wind+13*hit
	sweep(neck,"coat",[Vector3.ZERO,Vector3(0,.37,.16),Vector3(0,.898,.491)],[.412,.319,.215],1.12)
	var head := joint("head",Vector3(0,.885,.496),neck)
	head.rotation_degrees.x = -breath+4*run+4*wind-7*hit
	oval(head,"coat",Vector3.ZERO,Vector3(.296,.329,.34))
	oval(head,"coat",Vector3(0,-.164,.298),Vector3(.197,.18,.342),Vector3(31,0,0))
	for s:int in [-1,1]:
		for end:int in [-1,1]:
			part()
			var front := end>0
			var anchor := body.transform*Vector3(.268*s,0,.664*end)
			# 대각선의 두 다리가 함께 움직인다.
			var phase := turn+(0.0 if front else PI)+(0.0 if s>0 else PI)
			var kick := maxf(0,sin(phase))*run
			var scrape := wind if front and s<0 else 0.0
			var rise := hit if front else 0.0
			var foot := Vector3((.318 if front else .494)*s,.113+.43*kick+1.18*rise+.17*sin(PI*scrape),.807*end+.119*s*end+.449*run*cos(phase)+.54*sin(TAU*scrape)*scrape+.8*rise)
			var bend := anchor.lerp(foot,.516)+Vector3(.035*s,.082,.038 if front else -.195)
			if front:
				bend.z += .32*kick+.48*rise+.18*wind
			var upper := anchor.lerp(bend,.59)+Vector3(0,0,-.084 if front else .257)
			sweep(root,"coat",[anchor,upper,bend,foot+Vector3(0,.13,-.067),foot],[.219 if front else .273,.173 if front else .222,.123,.105,.108])
			oval(root,"nose",foot+Vector3(0,0,.051),Vector3(.136,.113,.183))
			var ankle := foot+Vector3(0,.135,-.052)
			sweep(root,"glow",[ankle+Vector3(0,-.044,0),ankle+Vector3(0,.048,0)],[.141,.132])
			sweep(root,"bud",[ankle,ankle+Vector3(.099*s,.076,-.057),ankle+Vector3(.174*s,.243,-.139)],[.069,.071,.009],.66,Vector3.UP)
	part()
	oval(head,"mane",Vector3(0,-.259,.373),Vector3(.17,.134,.256),Vector3(26,0,0))
	oval(head,"nose",Vector3(0,-.278,.572),Vector3(.139,.094,.092))
	for s:int in [-1,1]:
		var axis := Vector3.BACK
		sweep(head,"coat",[Vector3(.172*s,.107,-.024),Vector3(.412*s,.166,-.07),Vector3(.659*s,.317,-.201)],[.082,.156,.008],.79,axis)
		oval(head,"mane",Vector3(.409*s,.187,.051),Vector3(.177,.073,.043),Vector3(0,18*s,23*s))
		oval(head,"nose",Vector3(.192*s,.014,.217),Vector3(.139,.085,.069),Vector3(0,38*s,19*s))
		oval(head,"eye",Vector3(.213*s,.003,.261),Vector3(.109,.044,.044),Vector3(0,38*s,19*s))
		part()
		var base := Vector3(.165*s,.201,-.008)
		var fork := Vector3(.477*s,.564,-.166)
		var elbow := Vector3(.921*s,.732,-.458)
		var top := Vector3(.834*s,1.244,-.786)
		sweep(head,"silver",[base,fork,elbow,top],[.127,.113,.091,.049],1,axis)
		tip(head,top,Vector3(.902*s,1.455,-.826))
		branch(head,fork,Vector3(.407*s,.909,.005),Vector3(.462*s,1.212,.158))
		branch(head,elbow,Vector3(1.172*s,.978,-.515),Vector3(1.243*s,1.272,-.504))
		branch(head,base.lerp(fork,.49),Vector3(.595*s,.471,.214),Vector3(.768*s,.721,.387))
		branch(head,elbow.lerp(top,.45),Vector3(.67*s,1.098,-.612),Vector3(.573*s,1.335,-.643))

	part()
	var path := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in 41:
		var a := TAU*i/40.0
		path.append(Vector3(.286*cos(a),1.008+.286*sin(a),-.184-.081*sin(a)))
		widths.append(.039)
	put(rope(path,widths,1.0,Vector3.BACK),"moon",head)
	part()
	sweep(neck,"mane",[Vector3(0,.724,.628),Vector3(0,.34,.503),Vector3(0,-.078,.447),Vector3(0,-.874,.382)],[.17,.279,.361,.015],.75)
	for side:int in [-1,1]:
		sweep(neck,"mane",[Vector3(.114*side,.555,.393),Vector3(.255*side,.146,.351),Vector3(.511*side,-.153,.12),Vector3(.738*side,-.374+.104*breath+.12*hit,-.862-.37*run)],[.149,.216,.145,.008],.87)
	part()
	for side:int in [-1,1]:
		var gust := .093*sin(turn+side)+.19*hit
		sweep(neck,"mane",[Vector3(.134*side,.625,.391),Vector3(.348*side,.392,.22),Vector3(.481*side,.262,-.074),Vector3(.651*side,.189+gust,-.697-.245*run)],[.151,.169,.108,.008])
	sweep(body,"mane",[Vector3(0,.175,-.968),Vector3(0,.115,-1.235),Vector3(0,-.232,-1.422)],[.113,.156,.009])

	part()
	oval(body,"moss",Vector3(0,.393,-.254),Vector3(.402,.171,.858))
	oval(body,"moss",Vector3(0,.431,-.712),Vector3(.394,.156,.461))
	for side:int in [-1,1]:
		sweep(body,"moss",[Vector3(.211*side,.452,-.551),Vector3(.379*side,.301,-.614),Vector3(.455*side,.012,-.493+.17*side)],[.173,.152,.013])

	# 세 송이를 비대칭으로 놓아 옆과 뒤에서 겹치지 않게 한다.
	for p:Vector3 in [Vector3(.346,.441,-.631),Vector3(-.34,.423,-.882),Vector3(-.321,.45,-.216)]:
		var flower := joint("flower"+str(p),p,body)
		flower.rotation_degrees.z = -signf(p.x)*49
		for k in 5:
			var a := k*TAU/5.0
			var center := Vector3(sin(a)*.085,0,cos(a)*.085)
			put(loft([[Vector3.DOWN*.055,Vector2.ZERO],[Vector3.ZERO,Vector2(.074,.102)],[Vector3.UP*.059,Vector2.ZERO]],0,360,8),"petal",flower,center,Vector3(0,rad_to_deg(a),0))
		oval(flower,"pollen",Vector3(0,.052,0),Vector3.ONE*.062)
	for k:int in [0,1]:
		var cap := joint("cap"+str(k),Vector3(.16+.145*k,.492,-.339+.278*k),body)
		cap.rotation_degrees.z = 9-37*k
		cap.scale = Vector3.ONE*(1.0-.27*k)
		sweep(cap,"ivory",[Vector3(0,-.101,0),Vector3(0,.23,0)],[.081,.061])
		put(loft([[Vector3(0,.166,0),Vector2.ZERO],[Vector3(0,.172,0),Vector2(.192,.192)],[Vector3(0,.271,0),Vector2(.131,.131)],[Vector3(0,.307,0),Vector2.ZERO]],0,360,10),"petal",cap)

func tip(j:Node3D,a:Vector3,b:Vector3) -> void:
	sweep(j,"bud",[a.lerp(b,-.12),a.lerp(b,.4),b],[.053,.047,.008],1,Vector3.BACK)

func branch(j:Node3D,a:Vector3,b:Vector3,c:Vector3) -> void:
	var end := b.lerp(c,.43)
	sweep(j,"silver",[a,b,end],[.083,.066,.039],1,Vector3.BACK)
	tip(j,end,c)
