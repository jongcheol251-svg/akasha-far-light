extends FineHero
## 시리우스 · 작은 체구와 한 쌍의 중장갑
func _palette() -> void:
	colors.resize(32)
	var swatches := ["1a1636","f4f4fb","cdd3e6","949cbd","62647f","43435e","2c293f","ff931c","fff0de","efac99","ffb21e","ffd84a","fff3b0","ffd362","e39e29","95521e","763e42"]
	for i in swatches.size():
		colors[i+1] = Color.html(swatches[i])
	tones = {"hair":[2,3,4],"snow":[2,2,3],"yellow":[12,12,14],"skin":[9,9,10],
		"cloth":[5,6,7],"black":[6,7,7],"grey":[4,5,6],"trim":[2,3,4],
		"orange":[8,8,8],"gold":[14,15,16],"glint":[13,14,15]}
	deeper = {2:4,3:4,4:5,5:7,6:7,7:1,8:16,9:10,10:17,12:8,13:15,14:16,15:16,16:7}
	weights = {2:1.25,8:1.75,12:1.65,13:1.55}

func rest() -> Dictionary:
	return {"head":Vector3(-24,4,0),"body":Vector3(1,-4,0),"arm_r": Vector3(-23, 10, -20), "fore_r": -96.0, "arm_l": Vector3(-28, -10, 20), "fore_l": -98.0, "wrist": Vector3.ZERO}


## 바꿀 동작만 적고 나머지는 기본 동작에 맡긴다
func frame(action: String, n: int, count: int) -> Dictionary:
	if action == "idle":
		var breath := sin(float(n) / count * TAU)
		return {"lift": -0.014 + 0.014 * breath}
	match action:
		"slash_a","slash_b":
			var d := 1 if action=="slash_a" else -1
			var strike := "r" if d==1 else "l"
			var off := "l" if d==1 else "r"
			var p := _lunge({},d*[-.48,1.21,1.05,.54][n])
			p.body = Vector3([7,15,13,5][n],d*[-32,32,44,14][n],0)
			p.head = Vector3(-17-p.body.x,-p.body.y*.87,0)
			p["arm_"+strike] = Vector3([16,-99,-84,-32][n],d*[0,-36,-31,4][n],d*[-31,-7,-9,-15][n])
			p["fore_"+strike] = [-107,-4,-14,-82][n]
			p["arm_"+off] = Vector3([-45,11,19,-22][n],-14*d,22*d)
			p["fore_"+off] = [-86,-104,-92,-91][n]
			p.flare = [3,14,10,4][n]
			p.wind = Vector3(-d*.48,0,-.78)
			return p
		"smash":
			return [
				_lunge({"body":Vector3(9,-36,10),"head":Vector3(-24,34,0),"arm_r":Vector3(29,0,-45),"fore_r":-78},-.62),
				_lunge({"body":Vector3(18,-67,12),"head":Vector3(-28,55,0),"arm_r":Vector3(18,0,-84),"fore_r":-39,"arm_l":Vector3(-56,-24,10),"fore_l":-71,"lift":-.117},-.92),
				_lunge({"body":Vector3(23,49,-9),"head":Vector3(-35,-41,6),"arm_r":Vector3(-87,-5,-10),"fore_r":-23,"arm_l":Vector3(47,0,37),"fore_l":-39,"flare":24,"wind":Vector3(-1,.6,-1)},1.48),
				_lunge({"body":Vector3(29,78,-16),"head":Vector3(-36,-62,6),"arm_r":Vector3(-79,-14,14),"fore_r":-13,"arm_l":Vector3(32,0,44),"fore_l":-47,"flare":19,"wind":Vector3(-1,.4,-.6)},1.32),
				_lunge({"body":Vector3(12,29,0),"head":Vector3(-28,-24,0),"arm_r":Vector3(-45,7,-12),"fore_r":-43,"flare":8},.75)
			][n]
		"guard":
			return [
				_lunge({"arm_r":Vector3(-58,26,-9),"fore_r":-84,"arm_l":Vector3(-61,-25,11),"fore_l":-77},.46),
				_lunge({"body":Vector3(11,0,0),"head":Vector3(-22,0,0),"arm_r":Vector3(-100,25,-5),"fore_r":-37,"arm_l":Vector3(-68,-25,6),"fore_l":-59},.81),
				_lunge({"body":Vector3(12,0,0),"arm_r":Vector3(-87,-30,-30),"fore_r":-16,"arm_l":Vector3(-87,30,30),"fore_l":-16,"wind":Vector3(0,.35,-1),"flare":16},1.03)
			][n]
		"leap":
			return {"lift":[.08,.115][n],"body":Vector3(39,0,0),"head":Vector3(-48,0,0),
				"arm_r":Vector3(-115,0,[-35,-12][n]),"arm_l":Vector3(-115,0,[35,12][n]),
				"fore_r":-14,"fore_l":-14,"open_r":true,"open_l":true,
				"leg_l":Vector3(-39,0,6),"shin_l":73,"leg_r":Vector3(49,0,-6),"shin_r":23,"wind":Vector3(0,.5,-2),"flare":23}
		"burst":
			return [
				_lunge({"body":Vector3(15,-27,0),"head":Vector3(-28,17,0),"lift":-.1,"arm_r":Vector3(-35,24,-16),"fore_r":-85},.75),
				_lunge({"body":Vector3(8,24,0),"head":Vector3(-22,-21,0),"arm_r":Vector3(-92,-29,-11),"fore_r":-12,"wrist":Vector3(-41,0,0),"open_r":true,"wind":Vector3(0,.5,-1),"flare":13},.92),
				{"body":Vector3(-4,0,8),"arm_r":Vector3(-168,0,-44),"fore_r":-4,"open_r":true,"arm_l":Vector3(12,0,46),"fore_l":-26,"head":Vector3(-26,-14,8),"wind":Vector3(0,1.12,-.6),"flare":33,"lift":.05},
				{"body":Vector3(-5,0,10),"arm_r":Vector3(-176,0,-40),"fore_r":-3,"arm_l":Vector3(9,0,37),"fore_l":-44,"head":Vector3(-24,-10,10),"wind":Vector3(0,1.0,-.6),"flare":27,"lift":.04}
			][n]
	var base := super(action,n,count)
	match action:
		"run":
			var c := cos(TAU*n/count)
			base.merge({"arm_r":Vector3(-6-47*c,0,-22),"arm_l":Vector3(-6+47*c,0,22),"fore_r":-68+9*c,"fore_l":-68-9*c,"wrist":Vector3.ZERO},true)
		"dash":
			base.merge({"arm_r":Vector3(44,0,-29),"fore_r":-24,"wrist":Vector3.ZERO,"arm_l":Vector3(-64,-12,16),"fore_l":-74},true)
		"hurt":
			base.merge({"arm_r":Vector3(-15,0,-67),"fore_r":-31,"wrist":Vector3.ZERO,"arm_l":Vector3(6,0,51)},true)
		"down":
			base.merge({"fore_r":[-19,-28,-22][n],"fore_l":[-24,-17,-35][n],"wrist":Vector3.ZERO},true)
	return base


func _dress(_variant: Variant) -> void:
	for side: String in ["r", "l"]:
		var s := -1 if side == "r" else 1
		for back in [false,true]:
			var panel: Node3D = joints[("skirt_b" if back else "skirt_f")+side]
			var a := Vector2(78,183) if back else Vector2(23,104)
			var b := Vector2(76,181) if back else Vector2(26,105)
			put(gore(a*s,b*s,Vector2(.202,.176),Vector2(.31,.247),.34),"cloth",panel)
			if back:
				# 어두운 바닥에서 외투가 묻히지 않게 두른 밝은 단
				put(gore(a*s,b*s,Vector2(.202,.176),Vector2(.31,.247),.34,Vector2(.89,1),.011),"trim",panel)
			else:
				var top := Vector2(.202,.176)
				var low := Vector2(.31,.247)
				put(gore(Vector2(33,59)*s,Vector2(33,96)*s,top,low,.34,Vector2(.61,.89),.013),"trim",panel)
				put(rope([cone(32*s,.24,top,low,.34,.015),cone(61*s,.392,top,low,.34,.015),cone(94*s,.55,top,low,.34,.015)],[.021,.023,.021]),"orange",panel)
				put(gore(Vector2(22,30)*s,Vector2(25,32)*s,top,low,.34,Vector2(0,1),.012),"grey",panel)
		part()
		put(loft([[Vector3(0, 0.02, 0), Vector2(0.09, 0.1)], [Vector3(0, -0.28, 0), Vector2(0.072, 0.08)]]), "cloth", joints["leg_" + side])
		put(loft([[Vector3(0, 0.02, 0), Vector2(0.075, 0.08)], [Vector3(0, -0.2, 0), Vector2(0.066, 0.075)]]), "cloth", joints["shin_" + side])
		put(ball(Vector3(0.088, 0.064, 0.134)), "cloth", joints["shin_" + side], Vector3(0, -0.23, 0.035))
		var boot:Node3D = joints["shin_"+side]
		_band(boot,-.109,-.16,.084,.086,"grey")
		put(ball(Vector3(.086,.026,.13)),"grey",boot,Vector3(0,-.25,.038),Vector3.ZERO,.55)
		put(rope([Vector3(0,-.124,.068),Vector3(0,-.181,.115)],[.025,.028]),"orange",boot)
		put(rope([Vector3(0,-.139,-.07),Vector3(0,-.24,-.089)],[.027,.031]),"orange",boot)
	part()
	put(loft([[Vector3(0, -0.02, 0), Vector2(0.16, 0.145)], [Vector3(0, 0.28, 0), Vector2(0.2, 0.16)], [Vector3(0, 0.36, 0), Vector2(0.19, 0.14)], [Vector3(0, 0.44, 0), Vector2(0.09, 0.09)]]), "cloth", joints["body"])
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.05, 0), Vector2(0.05, 0.05)], [Vector3(0, -0.02, 0), Vector2(0.08, 0.08)], [Vector3(0, -0.18, 0), Vector2(0.066, 0.07)]]), "cloth", joints["arm_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.066, 0.07)], [Vector3(0, -0.16, 0), Vector2(0.058, 0.06)]]), "cloth", joints["fore_" + side])
		_band(joints["arm_"+side],-.033,-.123,.103,.098,"trim")
		_band(joints["arm_"+side],-.007,-.035,.089,.092,"orange")
		_gauntlet(side)
	part()
	put(ball(Vector3(0.23, 0.24, 0.225)), "skin", joints["head"], Vector3(0, 0.24, 0), Vector3.ZERO, 0.7)
	eyes(1,17,11,Vector3(.078,.182,.212))
	for s in [-1,1]:
		stamps.append({"node":joints["eye%d"%s],"least":.30,"deep":.13,"dots":[[0,-2,5],[s,-2,5]]})
	var lip := joint("lip",Vector3(0,.084,.175),joints.head)
	stamps.append({"node":lip,"least":.68,"deep":.05,"dots":[[0,0,17]]})
	part()
	var cap: Array = []
	for i in 9:
		var b := deg_to_rad(94.0 * i / 8.0)
		cap.append([Vector3(0, cos(b) * 0.268, 0), Vector2(sin(b) * 0.285, sin(b) * 0.268)])
	put(loft(cap), "hair", joints["head"], Vector3(0, 0.25, -0.02), Vector3(-36, 0, 0))


	put(loft([[Vector3(0,.34,0),Vector2(.21,.175)],[Vector3(0,-.108,0),Vector2(.183,.19)]],-33,33),"grey",joints.body,Vector3.ZERO,Vector3.ZERO,.42)

	_collar()
	var head: Node3D = joints.head
	for s: int in [-1,1]:
		put(ball(Vector3(.135,.179,.187)),"hair",head,Vector3(.146*s,.235,-.064))
		put(rope([Vector3(.11*s,.425,.12),Vector3(.206*s,.31,.142),Vector3(.225*s,.182,.128),Vector3(.165*s,.087,.16)],[.08,.078,.055,.004],.64),"snow",head)
		put(rope([Vector3(.184*s,.32,.02),Vector3(.266*s,.205,.035),Vector3(.30*s,.15,.05),Vector3(.288*s,.092,.06)],[.062,.052,.029,.005]),"hair",head)
	put(rope([Vector3(-.064,.447,.144),Vector3(-.048,.358,.224),Vector3(-.017,.271,.246),Vector3(.058,.173,.231)],[.05,.068,.047,.004],.55),"snow",head)
	put(rope([Vector3(-.067,.447,.144),Vector3(.05,.405,.211),Vector3(.174,.294,.21)],[.055,.064,.004],.55),"hair",head)

	# 귀 뒤 노란 층과 바람에 일어나는 겉머리
	for s: int in [-1,1]:
		put(rope([Vector3(.216*s,.245,.084),Vector3(.236*s,.129,.071),Vector3(.19*s,.015,.082)],[.051,.064,.014]),"yellow",head)
		put(rope([Vector3(.169*s,.196,-.143),Vector3(.173*s,.085,-.158),Vector3(.119*s,.002,-.126)],[.08,.068,.013]),"yellow",head)
		_strand(head,_skull(111*s,61),Vector3(.68*s,-1,-.38),.315,.061,"hair",.009,s)
		_strand(head,_skull(146*s,55),Vector3(.6*s,-1,-.7),.35,.084,"hair",.008,s)
	_strand(head,_skull(180,64),Vector3(0,-1,-.45),.312,.105,"hair",.01,0)
	var loop := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in 17:
		var t := PI*i/16.0
		loop.append(Vector3(.042-.119*cos(t),.48+.168*sin(t),.029*cos(t)))
		widths.append(.024-.006*i/16.0)
	put(rope(loop,widths,1,Vector3.FORWARD),"snow",head)

# 각진 금판, 손목의 검은 이음새, 네 손가락과 엄지
func _band(node:Node3D, y:float, bottom:float, r:float, end:float, tone:String) -> void:
	put(loft([[Vector3(0,y,0),Vector2.ONE*r],[Vector3(0,bottom,0),Vector2.ONE*end]],0,360,10),tone,node)

func _gauntlet(side:String) -> void:
	var s := -1 if side=="r" else 1
	var fore: Node3D = joints["fore_"+side]
	var hand: Node3D = joints["hand_"+side]
	part()
	_band(fore,-.041,-.205,.093,.084,"black")
	_band(fore,-.042,-.078,.132,.132,"glint")
	_band(fore,-.078,-.139,.132,.093,"gold")
	_band(fore,-.183,-.21,.105,.094,"glint")
	put(ball(Vector3(.028,.05,.05)),"glint",fore,Vector3(.096*s,-.169,0))
	part()
	_band(hand,.015,-.12,.088,.119,"gold")
	_band(hand,-.092,-.13,.116,.116,"black")
	var spread: bool = pose.get("open_"+side,false)
	for i in 4:
		var z := (i-1.5)*.052
		var end := Vector3(.052*s,-.235,z*1.54) if spread else Vector3(-.064*s,-.143,z)
		put(rope([Vector3(.065*s,-.107,z),Vector3(.042*s,-.153,z),end],[.036,.043,.029],1,Vector3.BACK),"glint" if i%2 else "gold",hand)
	put(rope([Vector3(-.048*s,-.035,.058),Vector3(-.094*s,-.078,.089),Vector3(-.137*s if spread else -.085*s,-.13,.095)],[.044,.047,.029]),"glint",hand)

func _collar() -> void:
	var body:Node3D = joints.body
	part()
	_band(body,.49,.358,.201,.177,"black")
	_band(body,.491,.456,.208,.205,"cloth")
	for s in [-1,1]:
		put(loft([[Vector3(0,.451,0),Vector2.ONE*.207],[Vector3(0,.394,0),Vector2.ONE*.2]],53*s,69*s,4),"orange",body)
	put(loft([[Vector3(0,.417,0),Vector2.ONE*.208],[Vector3(0,.378,0),Vector2.ONE*.202]],-14,11,4),"orange",body)
	put(plate([Vector2(-.154,.355),Vector2(.15,.359),Vector2(-.012,.195)],.034),"cloth",body,Vector3(0,0,.174))

	put(line([Vector2(-.084,.206),Vector2(.093,.055)],.039),"orange",body,Vector3(0,0,.19))
	put(line([Vector2(-.098,.047),Vector2(.084,.245)],.045),"black",body,Vector3(0,0,.183))
	part()
	put(rope([Vector3(0,.28,-.173),Vector3(0,-.16,-.242)],[.022,.024]),"orange",body)
	for s in [-1,1]:
		put(rope([Vector3(.164*s,.284,-.113),Vector3(.082*s,.15,-.158)],[.035,.013]),"trim",body)
	part()
	put(loft([[Vector3(0,.39,-.12),Vector2(.212,.102)],[Vector3(0,.27,-.162),Vector2(.166,.103)],[Vector3(0,.104,-.196),Vector2(.052,.045)]]),"grey",body,Vector3.ZERO,Vector3.ZERO,.25)
	put(rope([Vector3(-.2,.37,-.094),Vector3(-.14,.355,-.217),Vector3(0,.267,-.278),Vector3(.14,.355,-.217),Vector3(.2,.37,-.094)],[.018,.021,.022,.021,.018]),"orange",body)

