extends TallHero
## 체셔 · 카드와 사파이어 지팡이를 쓰는 마술사

func room() -> Vector2:
	return Vector2(1.74,2.42)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fff6f4 cdd8f3 8a98c4 505471 303047 19192b 181827 ffe7d9 f3b7a6 b96e70 5b6891 303651 15192d 82dbff 2781ff 1347d9 142983 6c7095 44445f 26243a 584159 164ec2 282345".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"hair":[12,13,14],"cloth":[5,6,7],"lapel":[19,20,21],"trim":[2,2,3],"silver":[2,3,4],"skin":[9,9,10],"boot":[5,21,8],"black":[6,7,8],"blue":[16,17,18],"sapphire":[15,16,17],"ear":[19,22,14],"card":[2,2,3]}
	deeper = {2:4,3:5,4:6,5:7,6:8,7:1,8:1,9:10,10:11,12:13,13:14,14:1,15:17,16:18,17:18,18:8,19:6,20:7,21:8}
	weights = {2:1.45,3:1.25,15:2.0,16:1.74,17:1.4,9:1.42}

func rest() -> Dictionary:
	return {"arm_r":Vector3(-19,0,-29),"fore_r":-88.0,"arm_l":Vector3(-9,0,19),"fore_l":-31.0,"wrist":Vector3.ZERO}

var move_name := ""
var phase := 0

func _cast(yaw:float,lean:float,right:Vector3,elbow:float,left:Vector3,bend:float,power:float,roll:float) -> Dictionary:
	return {"body":Vector3(lean,yaw,0),"head":Vector3(-15-lean*.76,-yaw*.66,-3),"arm_r":right,"fore_r":elbow,"arm_l":left,"fore_l":bend,
		"lift":-.073*power,"leg_r":Vector3(-34*power,0,-7),"leg_l":Vector3(28*power,0,9),"shin_r":26*power,"shin_l":15*power,
		"flare":power*28,"wind":Vector3(-yaw*.018,0,-power*.73),"shift":Vector3(0,0,.19*power),"fan":roll,"wave":phase*1.35}

func frame(action:String,n:int,count:int) -> Dictionary:
	move_name = action
	phase = n
	var t := TAU*n/count
	var left := Vector3(-9,0,19)
	match action:
		"idle":
			return {"lift":-.009+.011*sin(t),"wave":t,"fore_r":-86+sin(t)*5,"head":Vector3(-17,9,3*cos(t))}
		"run":
			var q := cos(t)
			return {"body":Vector3(21,12*q,0),"head":Vector3(-31,-9*q,0),"lift":.041*absf(sin(t))-.029,"wave":t,
				"arm_r":Vector3(29-31*q,0,-27),"fore_r":-36.0,"arm_l":Vector3(-17+28*q,0,23),"fore_l":-53.0,
				"leg_r":Vector3(43*q,0,-4),"leg_l":Vector3(-43*q,0,4),"shin_r":16+74*maxf(sin(t),0),"shin_l":16+74*maxf(-sin(t),0),
				"flare":29.0,"wind":Vector3(0,.12,-1.3),"cane":Vector3(56,0,-19),"fan":-41.0}
		"slash_a":
			return [
				_cast(-39,3,Vector3(-44,51,5),-68,left,-48,.22,-56),
				_cast(34,21,Vector3(-91,-68,-12),-6,Vector3(39,0,48),-14,1,66),
				_cast(55,18,Vector3(-59,-94,-23),-9,Vector3(18,0,58),-28,.82,99),
				_cast(12,9,Vector3(-21,-42,-21),-44,left,-37,.35,36)][n]
		"slash_b":
			return [
				_cast(36,4,Vector3(-51,-82,-41),-28,left,-48,.24,76),
				_cast(-32,19,Vector3(-94,86,8),-5,Vector3(19,0,58),-14,1,-63),
				_cast(-54,15,Vector3(-76,103,11),-12,Vector3(27,0,38),-13,.75,-85),
				_cast(-21,5,Vector3(-36,28,0),-66,left,-29,.23,-18)][n]
		"smash":
			var spread:float = [27,55,-80,-103,-32][n]
			var f:float = [.32,.59,1,.76,.31][n]
			var angle:float = [-41,-52,-105,-71,-39][n]
			var bend:float = [-54,-72,-5,-14,-32][n]
			return _cast(5,[-2,-12,19,14,6][n],Vector3(angle,spread,-6),bend,Vector3(angle+14,-spread,6),bend,f,-spread)
		"guard":
			return _cast(-19,8,Vector3(-32,21 if n<2 else -36,-17),-68 if n<2 else -36,Vector3(-24,0,15),-41,.41,22).merged({"cane":Vector3.ZERO})
		"throw":
			return _cast(-12,[12,56,31][n],Vector3(-9,65,14),-102,Vector3(28,0,26),-22,.2,0).merged({"shut":n==1,"cane":Vector3(32,0,-25)})
		"dash":
			if n==0:
				return {"body":Vector3(42,-24,0),"head":Vector3(5,12,0),"lift":-.238,"leg_r":Vector3(-62,0,-9),"leg_l":Vector3(-61,0,9),"shin_r":119.0,"shin_l":123.0,"arm_r":Vector3(-29,52,3),"arm_l":Vector3(-32,-52,-3),"fore_r":-88.0,"fore_l":-74.0}
			return _cast(22,17,Vector3(-124,-48,-36),-13,Vector3(-55,32,41),-15,1,42).merged({"cane":Vector3(32,0,-43)})
		"leap":
			return {"lift":.487,"tilt":Vector3(102 if n==0 else 272,0,0),"body":Vector3(31,14,0),"head":Vector3(4,0,0),
				"arm_r":Vector3(-37,0,-14),"fore_r":-27.0,"arm_l":Vector3(-28,0,18),"fore_l":-48.0,"leg_r":Vector3(-83,0,-8),"leg_l":Vector3(-62,0,8),"shin_r":125.0,"shin_l":112.0,"cane":Vector3(87,0,15)}
		"burst":
			return _cast([3,27,35,8][n],-9,Vector3([-67,-153,-169,-116][n],0,-29),[-65,-21,-5,-41][n],Vector3(15,0,31),-18,.26,0)
		"hurt":
			return {"body":Vector3(-21,28,-11),"arm_r":Vector3(11,0,-52),"fore_r":-46.0,"arm_l":Vector3(39,0,45),"shut":true,"lift":-.075}
		"down":
			return {"tilt":Vector3([-24,-63,-88][n],0,0),"lift":[-.12,-.303,-.425][n],"arm_r":Vector3(-20,0,-54),"fore_r":-15.0,"arm_l":Vector3(-15,0,58),"shut":true,"cane":Vector3(-89,0,-37)}
	return {}

func _dress(_variant: Variant) -> void:
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.088, 0.1)], [Vector3(0, -0.4, 0), Vector2(0.06, 0.07)]]), "cloth", joints["leg_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.062, 0.07)], [Vector3(0, -0.12, -0.005), Vector2(0.066, 0.076)], [Vector3(0, -0.33, 0), Vector2(0.052, 0.058)]]), "boot", joints["shin_" + side])
		put(ball(Vector3(0.073, 0.057, 0.141)), "boot", joints["shin_" + side], Vector3(0, -0.36, 0.035))
		put(loft([[Vector3(0,-.246,0),Vector2(.064,.073)],[Vector3(0,-.293,0),Vector2(.061,.071)]]),"silver",joints["shin_"+side])
	part()
	put(loft([[Vector3(0, -0.06, 0), Vector2(0.148, 0.12)], [Vector3(0, 0.12, 0), Vector2(0.124, 0.1)], [Vector3(0, 0.34, 0), Vector2(0.168, 0.12)], [Vector3(0, 0.45, 0), Vector2(0.15, 0.1)], [Vector3(0, 0.52, 0), Vector2(0.055, 0.055)]]), "cloth", joints["body"])
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.06, 0), Vector2(0.04, 0.04)], [Vector3(0, 0.0, 0), Vector2(0.083, 0.082)], [Vector3(0, -0.25, 0), Vector2(0.05, 0.054)]]), "cloth", joints["arm_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.052, 0.056)], [Vector3(0, -0.15, 0), Vector2(0.056, 0.058)]]), "cloth", joints["fore_" + side])
		put(loft([[Vector3(0, -0.117, 0), Vector2(0.06, 0.062)], [Vector3(0, -0.2, 0), Vector2(0.062, 0.064)]]), "trim", joints["fore_" + side])
		put(ball(Vector3(0.06, 0.068, 0.066)), "boot", joints["hand_" + side], Vector3(0, -0.03, 0), Vector3.ZERO, 0.4)
	part()
	put(ball(Vector3(0.18, 0.198, 0.182)), "skin", joints["head"], Vector3(0, 0.19, 0), Vector3.ZERO, 0.7)
	eyes(1,23,16,Vector3(.062,.153,.164))

	var b:Node3D = joints.body
	var h:Node3D = joints.head
	put(plate([Vector2(-.124,.457),Vector2(.124,.457),Vector2(0,.165)],.034),"trim",b,Vector3(0,0,.111))
	for s:int in [-1,1]:
		put(rope([Vector3(.109*s,.422,-.026),Vector3(.206*s,.551,-.069),Vector3(.286*s,.592,-.095)],[.094,.084,.005],.64,Vector3.BACK),"lapel",b)
		put(rope([Vector3(.142*s,.413,.081),Vector3(.122*s,.294,.107),Vector3(.018*s,.139,.123)],[.051,.054,.014],.49),"lapel",b)
	put(ball(Vector3(.209,.199,.201)),"hair",h,Vector3(0,.234,-.05))
	for m:Dictionary in stamps:
		m.least = .22
		if not pose.shut:
			var k:int = m.dots[1][0]
			m.dots.append([k*2,-1,1])
			m.dots[4][2] = 15
	part()
	# 비대칭 가르마와 네 갈래 앞머리
	for lock in [[-.115,-.196,.113,.116],[-.057,-.132,.171,.167],[.001,-.023,.142,.201],[.061,.174,.188,.139]]:
		put(rope([Vector3(lock[0],.375,.063),Vector3(lock[1]*.74,.276,lock[3]-.019),Vector3(lock[1],lock[2],lock[3])],[.071,.068,.003],.57),"hair",h)
	for s:int in [-1,1]:
		put(rope([Vector3(s*.138,.29,.05),Vector3(s*.196,.207,.065),Vector3(s*.181,.075,.082)],[.083,.061,.006],.79),"hair",h)
		for i in 3:
			var a := .52+i*.47
			var v := Vector3(sin(a)*s,0,-cos(a))
			put(rope([v*.112+Vector3(0,.286,-.027),v*.177+Vector3(0,.168,-.044),v*(.188+.027*i)+Vector3(0,.011+.031*i,-.059)],[.103,.092,.005],.63,v.cross(Vector3.UP)),"hair",h)
	put(rope([Vector3(.062,.386,.064),Vector3(.14,.31,.141),Vector3(.232,.207,.116)],[.069,.073,.004],.54),"hair",h)
	for s:int in [-1,1]:
		var ear := [Vector2(.042*s,.342),Vector2(.217*s,.532),Vector2(.206*s,.26)]
		put(plate(ear,.089,.034,.029),"hair",h,Vector3(0,0,-.009))
		put(plate([Vector2(.116*s,.356),Vector2(.202*s,.494),Vector2(.18*s,.319)],.015),"ear",h,Vector3(0,0,.059))
		put(rope([Vector3(0,.396,.152),Vector3(.096*s,.399,.146)],[.026,.061],.57,Vector3.UP),"blue",b)
	put(ball(Vector3(.038,.042,.036)),"sapphire",b,Vector3(0,.396,.165))
	put(rope([Vector3(-.102,.154,.084),Vector3(-.036,.088,.123),Vector3(.059,.121,.12),Vector3(.145,.192,.077)],[.017,.019,.018,.017]),"silver",b)
	put(ball(Vector3(.034,.044,.028)),"sapphire",b,Vector3(.146,.308,.128))
	_coat()
	_props()
	
func _coat() -> void:
	if move_name=="dash" and phase==0:
		part()
		var wrap:Node3D = joints.hip
		wrap.scale = Vector3.ONE*.84
		for s:int in [-1,1]:
			var j := joint("wrap"+str(s),Vector3(0,0,.138),wrap)
			j.rotation_degrees.y = 21
			var folds := [[Vector3(0,-.419,-.114),Vector2(.213,.234)],[Vector3(0,-.187,0),Vector2(.458,.432)],[Vector3(0,.256,.106),Vector2(.491,.537)],[Vector3(0,.558,.231),Vector2(.355,.382)],[Vector3(0,.761,.388),Vector2(.114,.126)]]
			put(loft(folds,-8*s,182*s),"cloth",j)
			put(loft(folds,-16*s,19*s),"blue",j,Vector3(0,0,.021))
			var seam := joint("seam"+str(s),Vector3(0,.019,0),j)
			seam.rotation_degrees.z = -24*s
			put(loft([[Vector3(0,.012,.056),Vector2(.497,.535)],[Vector3(0,.134,.077),Vector2(.51,.563)]],-4*s,181*s),"blue",seam)
		return
	for s:int in [-1,1]:
		part()
		var panel:Node3D = joints.skirt_br if s<0 else joints.skirt_bl
		var leaf := joint("fold"+str(s),Vector3(.067*s,.023,-.084),panel)
		leaf.rotation_degrees = Vector3(16+sin(pose.wave)*4,-s*(16-pose.flare*1.03),s*(5+pose.flare*.45))
		if move_name=="down":
			leaf.rotation_degrees = Vector3(-3,0,12*s)
		if move_name=="dash":
			leaf.rotation_degrees = Vector3(-35,-s*6,s*47)
		var shape := [Vector2(-.082*s,.021),Vector2(.095*s,.027),Vector2(.227*s,-.321),Vector2(.319*s,-.637),Vector2(-.023*s,-.503)]
		put(plate(shape,.044,.039,.013),"blue" if move_name in ["dash","run"] else "cloth",leaf)
		put(plate(shape,.023),"sapphire" if move_name=="dash" else "blue",leaf,Vector3(.008*s,-.013,.034))
		put(rope([Vector3(-.012*s,-.498,-.019),Vector3(.31*s,-.636,-.019)],[.028,.024]),"sapphire",leaf)
	part()
	var t:Node3D = joints.tail
	if move_name=="down" and phase>0:
		t.rotation_degrees = Vector3.ZERO
		put(rope([Vector3.ZERO,Vector3(-.236,-.081,.014),Vector3(-.514,-.193,.056),Vector3(-.77,-.127,.071),Vector3(-.858,.059,.088),Vector3(-.79,.203,.092),Vector3(-.68,.209,.092)],[.054,.053,.052,.05,.05,.047,.023],1,Vector3.BACK),"hair",t)
		return
	var curl := sin(pose.wave)*.071
	put(rope([Vector3.ZERO,Vector3(-.146,-.069,-.305),Vector3(-.42,-.301,-.491),Vector3(-.615,-.278,-.493),Vector3(-.704,-.071,-.448),Vector3(-.724,.083+curl,-.398),Vector3(-.656,.151+curl,-.366),Vector3(-.599,.108+curl,-.352)],[.057,.054,.052,.051,.054,.059,.052,.023],1,Vector3.BACK),"hair",t)

func _props() -> void:
	if move_name=="dash" and phase==0:
		return
	var hand:Node3D = joints.hand_l
	var cane := joint("cane",Vector3(0,-.022,0),hand)
	cane.basis = _world(hand).basis.inverse()*Basis.from_euler((pose.get("cane",Vector3(7,0,-23)) as Vector3)*PI/180)
	part()
	put(loft([[Vector3.DOWN*.609,Vector2.ONE*.023],[Vector3.UP*.076,Vector2.ONE*.038]]),"boot",cane)
	put(loft([[Vector3.DOWN*.627,Vector2.ONE*.023],[Vector3.DOWN*.562,Vector2.ONE*.034]]),"silver",cane)
	put(loft([[Vector3.UP*.034,Vector2.ONE*.04],[Vector3.UP*.088,Vector2.ONE*.085]]),"silver",cane)
	put(loft([[Vector3.UP*.07,Vector2.ONE*.056],[Vector3.UP*.149,Vector2.ONE*.102],[Vector3.UP*.23,Vector2.ONE*.004]],0,360,6),"sapphire",cane)
	var palm:Node3D = joints.hand_r
	if move_name=="burst" or move_name=="throw" or (move_name=="guard" and phase==2):
		for i in 3:
			var p := Vector3(.039*(i-1),-.061,0)
			var tip := Vector3((i-1)*.062,-.184 if i==0 else -.139,.029 if phase==2 else 0.0)
			if move_name=="burst" and phase==1:
				tip = Vector3((i-1)*.014,-.108,.067)
			put(rope([p,tip],[.026,.016]),"lapel",palm)
		return
	var fan := joint("cards",Vector3(0,-.032,0),palm)
	fan.basis = _world(palm).basis.inverse()*Basis.from_euler(Vector3(-12,8,pose.get("fan",9))*PI/180)
	for i in [-1,0,1]:
		part()
		var card := joint("leaf"+str(i),Vector3(-.011*i,0,.029*i),fan)
		card.rotation_degrees.z = i*43
		var shape := [Vector2(-.065,-.017),Vector2(.065,-.017),Vector2(.065,.173),Vector2(-.065,.173)]
		put(plate(shape,.015),"card" if i==0 else "silver",card,Vector3.ZERO,Vector3.ZERO,0.19 if i==0 else -.25)
		put(plate(shape,.008),"blue",card,Vector3(0,0,-.012))

