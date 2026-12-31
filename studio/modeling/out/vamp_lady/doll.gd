extends FineFoe
## 카밀라 · 집행이사


func room() -> Vector2:
	return Vector2(3.15, 2.45)

func _palette() -> void:
	colors.resize(32)
	var swatches := ["0d0b18","49516a","25293e","151626","596890","354166","20253e",
		"fafaff","c7d6ed","838daf","fff5ea","f2d6cf","d7a6ad","ff5060","ad203f","601c38",
		"ffffff","adbed6","627596","ff233f"]
	for i in swatches.size():
		colors[i+1] = Color.html(swatches[i])
	tones = {"coat":[2,3,4],"navy":[5,6,7],"silver":[17,18,19],"hair":[8,9,10],
		"skin":[11,12,13],"wine":[14,15,16],"tip":[14,20,15],"edge":[17,17,18]}
	deeper = {2:3,3:4,4:1,5:6,6:7,7:1,8:10,9:10,11:13,12:13,14:15,15:16,17:19,18:19}
	weights = {20:2.0,14:1.6,17:1.35,18:1.2}

func sweep(parent: Node3D, mat: String, path: Array, widths: Array, flat := 1.0) -> void:
	put(rope(path,widths,flat),mat,parent)

func _build(action: String, n: int) -> void:
	var breath := sin(turn)*0.016
	var root := joint("root",Vector3.ZERO)
	var hip := Vector3(0,1.015+breath,0)
	var lean := 5.0
	var twist := 22.0
	var charge := 0.0
	var thrust := 0.0
	var stride := 0.0
	var air := 0.0
	var flow := 0.0
	var flare := 0.0
	var aim := Vector3(-40+sin(turn)*2,-20,0)
	match action:
		"windup":
			charge = [.28,.68,1.0][n]
			hip = Vector3(0,1.015-.36*charge,-.16*charge)
			lean = 5+26*charge
			twist = 22-49*charge
			aim = aim.lerp(Vector3(5,-2,0),charge)
			flow = 20*charge
			flare = 39*charge
		"strike":
			thrust = [1.0,.81,.32][n]
			hip = Vector3(0,1.015-.43*thrust,.247*thrust)
			lean = 5+64*thrust
			twist = 22-19*thrust
			aim = aim.lerp(Vector3(-4,1,0),thrust)
			flow = 50*thrust
			flare = 59*thrust
		"run":
			stride = cos(turn)
			air = sin(turn)
			hip.y = .91+.075*absf(air)
			lean = 24
			twist = 13+stride*13
			aim = Vector3(-15+stride*6,-21,0)
			flow = 38+8*air
			flare = 46+7*air
	var body := joint("body",hip,root)
	body.rotation_degrees = Vector3(lean,twist,0)
	for s: float in [-1.0,1.0]:
		part()
		var a := hip+Vector3(.108*s,0,-.05*s)
		var b := Vector3(.19*s,.10,-.245*s)
		if action == "run":
			b = Vector3(.15*s,.1+.30*maxf(0,s*air),-.39*s*stride-.055)
		else:
			b.z += (.09 if s<0 else -.65)*charge
			b.z += (.53 if s<0 else -.37)*thrust
		var delta := b-a
		var bend := Vector3(0,delta.z,-delta.y).normalized()
		var k := (a+b)*.5+bend*sqrt(maxf(0,.48*.48-delta.length_squared()*.25))
		sweep(root,"navy",[a+Vector3.UP*.07,a,a.lerp(k,.45),k,k+Vector3.DOWN*.04],[.06,.115,.107,.078,.04])
		sweep(root,"coat",[k+Vector3.UP*.04,k,k.lerp(b,.35),b,b+Vector3.DOWN*.05],[.05,.091,.094,.062,.045])
		sweep(root,"silver",[k,k.lerp(b,.17)],[.098,.097])
		put(ball(Vector3(.082,.079,.151)),"coat",root,b+Vector3(0,-.021,.047))
	part()
	sweep(body,"coat",[Vector3(0,-.11,0),Vector3.ZERO,Vector3(0,.19,0),Vector3(0,.44,.025),Vector3(0,.555,0),Vector3(0,.63,0),Vector3(0,.72,0)],
		[.21,.226,.147,.235,.262,.105,.084],.76)
	part()
	var head := joint("head",hip+body.basis*Vector3(0,.68,0),root)
	put(ball(Vector3(.246,.256,.238)),"skin",head,Vector3(0,.24,0),Vector3.ZERO,.18)
	head.rotation_degrees.x = -6+charge*12+thrust*14
	head.position.y += thrust*.116
	for s: float in [-1.0,1.0]:
		var eye := joint("eye%d" % int(s),Vector3(.094*s,.185,.222),head)
		eye.rotation_degrees.y = 23*s
		var d := int(s)
		stamps.append({"node":eye,"least":.25,"deep":.13,"dots":[[-d,-1,1],[0,-1,1],[d,-1,1],[2*d,-2,1],[-d,0,15],[0,0,20],[d,0,15],[0,1,14],[d,1,15]]})
	part()
	put(ball(Vector3(.277,.222,.27)),"hair",head,Vector3(0,.337,-.026))
	put(ball(Vector3(.26,.226,.204)),"hair",head,Vector3(0,.237,-.086))
	for s: float in [-1.0,1.0]:
		sweep(head,"hair",[Vector3(.12*s,.46,.096),Vector3(.21*s,.34,.114),Vector3(.232*s,.17,.114),Vector3(.203*s,.009,.185)],[.09,.085,.054,.004])
	sweep(head,"hair",[Vector3(-.12,.46,.108),Vector3(-.048,.414,.189),Vector3(.045,.346,.242),Vector3(.171,.248,.203)],[.089,.105,.071,.002],.64)
	sweep(head,"hair",[Vector3(-.05,.442,.174),Vector3(-.124,.355,.202),Vector3(-.197,.232,.175)],[.09,.072,.003],.7)
	var tie := Vector3(0,.43,-.244)
	sweep(head,"wine",[tie+Vector3(0,-.03,.07),tie+Vector3(0,.021,-.08)],[.126,.122])
	put(ball(Vector3(.097,.097,.097)),"wine",head,tie)
	var pony := joint("pony",tie,head)
	pony.rotation_degrees.x = flow+sin(turn)*3
	sweep(pony,"hair",[Vector3(0,0,-.061),Vector3(0,.044,-.19),Vector3(0,-.036,-.34),Vector3(0,-.286,-.41),Vector3(.026,-.58,-.422),Vector3(.04,-.82,-.52),Vector3(.03,-1.015,-.58)],[.085,.166,.19,.172,.161,.113,.005],.81)
	for s: float in [-1.0,1.0]:
		sweep(pony,"hair",[Vector3(.08*s,-.41,-.41),Vector3(.095*s+.027,-.65,-.46),Vector3(.21*s+.024,-.84+.055*s,-.575)],[.084,.078,.002],.85)
	# 재킷 깃과 크라바트
	part()
	for s: float in [-1.0,1.0]:
		sweep(body,"silver",[Vector3(.12*s,.64,.052),Vector3(.114*s,.55,.128),Vector3(.073*s,.44,.196),Vector3(0,.25,.144)],[.045,.054,.038,.005],.5)
	sweep(body,"wine",[Vector3(0,.61,.117),Vector3(0,.527,.186),Vector3(0,.435,.216),Vector3(0,.33,.184)],[.058,.045,.051,.004],.68)
	var sword_hand := Vector3(-.435,.225,.514)
	var right_elbow := Vector3(-.393,.247,.169)
	if action == "run":
		sword_hand += Vector3(0,.035,.067*stride)
		right_elbow += Vector3(0,0,.092*stride)
	sword_hand = hip+sword_hand.lerp(Vector3(-.484,.651,.271),charge).lerp(Vector3(-.325,.247,1.166),thrust)
	right_elbow = hip+right_elbow.lerp(Vector3(-.523,.49,-.041),charge).lerp(Vector3(-.305,.204,.837),thrust)
	for s: float in [-1.0,1.0]:
		part()
		var shoulder := hip+body.basis*Vector3(.233*s,.528,0)
		var elbow := hip+body.basis*Vector3(.392,.29,-.15)
		var hand := hip+body.basis*Vector3(.104,.167,-.214)
		if s < 0:
			elbow = right_elbow
			hand = sword_hand
		sweep(root,"coat",[shoulder+Vector3.UP*.073,shoulder,shoulder.lerp(elbow,.45),elbow,elbow.lerp(hand,.74),hand],[.049,.109,.09,.069,.086,.049])
		sweep(root,"silver",[elbow.lerp(hand,.67),elbow.lerp(hand,.84)],[.09,.084])
		put(ball(Vector3(.083,.086,.088)),"wine",root,hand)
	part()
	for s: float in [-1.0,1.0]:
		var tail := joint("tail%d" % int(s),hip+Vector3(.098*s,.087,-.092),root)
		tail.rotation_degrees.x = flare+2*sin(turn)
		var cloth := [Vector3.ZERO,Vector3(.042*s,-.19,-.122),Vector3(.127*s,-.467,-.267),Vector3(.245*s,-.78,-.43)]
		sweep(tail,"coat",cloth,[.097,.141,.139,.004],.34)
		var lining := []
		for p: Vector3 in cloth:
			lining.append(p+Vector3(.024*s,-.02,.044))
		sweep(tail,"wine",lining,[.052,.102,.116,.002],.25)
	part()
	var sword := joint("rapier",sword_hand,root)
	sword.rotation_degrees = aim
	sweep(sword,"coat",[Vector3(0,0,-.175),Vector3(0,0,.15)],[.034,.034])
	put(ball(Vector3(.053,.053,.061)),"silver",sword,Vector3(0,0,-.163))
	sweep(sword,"silver",[Vector3(0,0,.057),Vector3(0,0,.078),Vector3(0,0,.153),Vector3(0,0,.2)],[.145,.151,.116,.039])
	for s: float in [-1.0,1.0]:
		sweep(sword,"edge",[Vector3(0,0,-.143),Vector3(.095*s,-.075,-.098),Vector3(.114*s,-.085,.023),Vector3(.092*s,-.066,.12)],[.025,.029,.028,.023])
	sweep(sword,"edge",[Vector3(0,0,.175),Vector3(0,0,1.20)],[.034,.024])
	sweep(sword,"tip",[Vector3(0,0,1.20),Vector3(0,0,1.4),Vector3(0,0,1.50)],[.029,.023,.004])
