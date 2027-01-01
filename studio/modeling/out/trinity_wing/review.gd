extends SceneTree
func _initialize():
	go()
func go():
	var d = get_script().resource_path.get_base_dir()
	var bake = load("res://tools/bake_dots.gd")
	var out = Image.create(3*216,4*166,false,Image.FORMAT_RGBA8)
	out.fill(Color("2b2c5c"))
	for i in 3:
		var f = d.get_base_dir().path_join("trinity_"+["wing","arm","leg"][i])
		var make = bake.maker(f,true)
		var get_pose = func(a,n,c): return make.call(a,2 if a=="windup" else 1 if a=="run" else 0,6 if a=="run" else 4 if a=="idle" else 3)
		var img = await BakeFine.sheet(root,get_pose,Vector2i(288,208),1.25,[["idle",1],["run",1],["windup",1],["strike",1]],bake.TALL_PITCH,bake.TALL_PER_METER,true)
		for j in 4:
			out.blend_rect(img,Rect2i(36+288*[7,1,0,0][j],21+j*208,216,166),Vector2i(i*216,j*166))
	out.save_png(d.path_join("review.png"))
	quit()



