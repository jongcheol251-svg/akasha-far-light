extends FineFoe
## 무툴루스 · 사슴의 혼
func room() -> Vector2:
	return Vector2(1.08,2.0)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 caffee 79e5d6 409ba5 ecfffa acfcee 67cecb 225668".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"coat":[2,3,4],"mane":[5,6,7],"nose":[8,8,8],"ivory":[5,6,7],"bud":[5,6,7],"eye":[5,5,6]}
	deeper = {2:4,3:4,4:8,5:7,6:7,7:4}
	weights = {5:2.0,6:1.5}

func oval(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	put(ball(r),t,j,p,rot)

func sweep(j:Node3D,t:String,path:Array,width:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(path,width,flat,axis),t,j)

func _build(action:String,n:int) -> void:
	var run := 1.0 if action=="run" else 0.0
	var breath := sin(turn) if action=="idle" else 0.0
	var wind:float = [.08,.17,.26][n] if action=="windup" else 0.0
	var hit:float = [.46,.34,.1][n] if action=="strike" else 0.0
	var root := joint("stag",Vector3.ZERO)
	root.scale = Vector3.ONE*.4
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
			var phase := turn+(0.0 if front else PI)+(0.0 if s>0 else PI)
			var kick := maxf(0,sin(phase))*run
			var scrape := wind if front and s<0 else 0.0
			var rise := hit if front else 0.0
			var foot := Vector3((.318 if front else .494)*s,.113+.48*kick+1.18*rise+.17*sin(PI*scrape),.853*end+.126*s*end+.569*run*cos(phase)+.54*sin(TAU*scrape)*scrape+.8*rise)
			var bend := anchor.lerp(foot,.516)+Vector3(.035*s,.082,.038 if front else -.195)
			if front:
				bend.z += .32*kick+.48*rise+.18*wind
			var upper := anchor.lerp(bend,.59)+Vector3(0,0,-.084 if front else .257)
			sweep(root,"coat",[anchor,upper,bend,foot+Vector3(0,.13,-.067),foot],[.219 if front else .273,.173 if front else .222,.123,.105,.108])
			oval(root,"nose",foot+Vector3(0,0,.051),Vector3(.136,.113,.183))
	part()
	oval(head,"mane",Vector3(0,-.259,.373),Vector3(.17,.134,.256),Vector3(26,0,0))
	oval(head,"nose",Vector3(0,-.278,.572),Vector3(.139,.094,.092))
	for s:int in [-1,1]:
		var axis := Vector3.BACK
		sweep(head,"coat",[Vector3(.172*s,.107,-.024),Vector3(.412*s,.166,-.07),Vector3(.659*s,.317,-.201)],[.082,.156,.008],.79,axis)
		oval(head,"mane",Vector3(.409*s,.187,.028),Vector3(.177,.073,.043),Vector3(0,18*s,23*s))
		oval(head,"nose",Vector3(.192*s,.014,.217),Vector3(.176,.132,.09),Vector3(0,38*s,19*s))
		oval(head,"eye",Vector3(.225*s,.008,.282),Vector3(.088,.053,.059),Vector3(0,38*s,19*s))
		part()
		var base := Vector3(.165*s,.201,-.008)
		var fork := Vector3(.477*s,.564,-.166)
		var elbow := Vector3(.921*s,.732,-.458)
		var top := Vector3(.834*s,1.244,-.786)
		sweep(head,"ivory",[base,fork,elbow,top],[.136,.128,.11,.064],1,axis)
		tip(head,top,Vector3(.902*s,1.455,-.826))
		branch(head,fork,Vector3(.314*s,.909,.005),Vector3(.364*s,1.195,.158))
		branch(head,elbow,Vector3(1.172*s,.978,-.515),Vector3(1.243*s,1.272,-.504))

	part()
	sweep(neck,"mane",[Vector3(0,.724,.628),Vector3(0,.34,.503),Vector3(0,-.078,.447),Vector3(0,-.66,.36)],[.17,.279,.361,.015],.75)
	for side:int in [-1,1]:
		sweep(neck,"mane",[Vector3(.114*side,.555,.393),Vector3(.255*side,.146,.351),Vector3(.507*side,-.318,.138)],[.149,.216,.008],.87)
	part()
	for side:int in [-1,1]:
		var flutter := .16*sin(turn+side)*run
		sweep(body,"coat",[Vector3(.229*side,.075,-.53),Vector3(.32*side,.232,-1.218),Vector3(.47*side,.197+flutter,-1.62),Vector3(.728*side,.381+flutter,-2.146)],[.224,.209,.126,.008],.69,Vector3.UP)
		sweep(body,"mane",[Vector3(.224*side,-.037,-.741),Vector3(.342*side,-.14,-1.193),Vector3(.534*side,-.166+flutter,-1.797)],[.144,.119,.008],.76,Vector3.UP)
	sweep(body,"mane",[Vector3(0,.21,-.705),Vector3(0,.348,-1.277),Vector3(0,.614,-1.686),Vector3(0,.55+.117*sin(turn)*run,-2.33)],[.181,.164,.106,.008],.74,Vector3.UP)

func tip(j:Node3D,a:Vector3,b:Vector3) -> void:
	sweep(j,"bud",[a.lerp(b,-.12),a.lerp(b,.4),b],[.082,.067,.008],1,Vector3.BACK)

func branch(j:Node3D,a:Vector3,b:Vector3,c:Vector3) -> void:
	var end := b.lerp(c,.43)
	sweep(j,"ivory",[a,b,end],[.11,.092,.071],1,Vector3.BACK)
	tip(j,end,c)
