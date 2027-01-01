extends FineFoe
## 오숀 · 왕관을 흉내 낸 새끼 게
func room() -> Vector2:
	return Vector2(.86,.92)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f18d79 b94743 713047 ffd9ad f6a477 b75d50 171528 fff6d8 d7c8ad 968277 fff0a6 e6a63f 96522c 9bfafa 29cbd7 176283 fffff2 99d584 399d83 205661 39253b".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"belly":[5,6,7],"eye":[22,8,8],
		"ivory":[9,10,11],"gold":[12,13,14],"gem":[15,16,17],"shine":[18,18,18],"weed":[19,20,21]}
	deeper = {2:4,3:4,4:22,5:7,6:7,7:4,9:11,10:11,11:22,12:14,13:14,15:17,16:17,19:21,20:21}
	weights = {12:1.5,15:2.0,16:2.0,18:2.0,9:1.3}

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)

func arc(j:Node3D,t:String,p:Array,r:Array) -> void:
	put(rope(p,r,1.0,Vector3.BACK),t,j)

func _build(action:String,n:int) -> void:
	var walk := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if action=="run" else sin(n*PI*.5)
	var body := joint("mantle",Vector3(.032*wave*walk,.31+.018*wave,0))
	body.rotation_degrees.z = 8*walk*wave
	orb(body,"belly",Vector3(0,-.052,.06),Vector3(.301,.143,.226))
	orb(body,"shell",Vector3(0,.037,0),Vector3(.368,.181,.268))
	for s:int in [-1,1]:
		for i in 3:
			var z := float(i-1)
			var phase := turn+i*TAU/3.0+s*PI*.5
			var lift := walk*maxf(0,sin(phase))
			var hip := body.position+Vector3(.18*s,-.053,.095*z)
			var knee := Vector3((.413-.049*z-.03*absf(z))*s+.04*walk*cos(phase),.221+.064*lift,.201*z)
			var tip := Vector3((.51-.07*z-.038*absf(z))*s+.107*walk*cos(phase),.006+.135*lift,.323*z)
			part()
			arc(self,"shell",[hip,knee,knee.lerp(tip,.39)+Vector3(.032*s,.02,0),tip],[.056,.059,.049,.009])
		part()
		var eye := Vector3(.178*s,.209,.201)
		arc(body,"belly",[Vector3(.103*s,.046,.177),eye],[.049,.04])
		orb(body,"eye",eye,Vector3.ONE*.081)
		orb(body,"shine",eye+Vector3(-.022,.024,.072),Vector3.ONE*.029)
		part()
		var hand := Vector3(.49*s,.361+.046*wave*s,.32)
		arc(body,"shell",[Vector3(.203*s,-.045,.11),body.transform.affine_inverse()*hand],[.051,.067])
		var claw := joint("pincer"+str(s),hand)
		claw.rotation_degrees.z = s*(-38+9*wave)
		orb(claw,"shell",Vector3.ZERO,Vector3(.119,.126,.097))
		for k:int in [-1,1]:
			arc(claw,"belly" if k>0 else "shell",[Vector3(0,.035*k,0),Vector3(-s*.113,.108*k,0),Vector3(-s*.215,.067*k,0)],[.069,.061,.01])
	part()
	var cap := joint("scallop",Vector3(0,.161,-.04),body)
	for i:int in [-1,0,1]:
		put(ball(Vector3(.065,.122-.025*abs(i),.065)),"ivory",cap,Vector3(.097*i,.106-.028*abs(i),0),Vector3(0,0,-33*i))
