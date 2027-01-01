extends SceneTree
func _initialize():
	var d = get_script().resource_path.get_base_dir()
	var comp = Image.create(960,300,false,Image.FORMAT_RGBA8)
	comp.fill(Color("2b2c5c"))
	var phases = Image.create(936,570,false,Image.FORMAT_RGBA8)
	phases.fill(Color("2b2c5c"))
	for i in 4:
		var base = d.get_base_dir().path_join(["trinity","trinity_wing","trinity_arm","trinity_leg"][i])
		var sheet = Image.load_from_file(base.path_join("sheet.png"))
		var w = sheet.get_width()/8
		var h = sheet.get_height()/16
		var pose = sheet.get_region(Rect2i(w,0,w,h))
		var rect = pose.get_used_rect()
		comp.blend_rect(pose,rect,Vector2i([138,409,638,844][i]-rect.size.x/2,255-rect.size.y))
		if i>0:
			for j in 3:
				var cell = sheet.get_region(Rect2i(w,[0,12,13][j]*h,w,h))
				var box = cell.get_used_rect()
				phases.blend_rect(cell,box,Vector2i(156+(i-1)*312-box.size.x/2,95+j*190-box.size.y/2))
	comp.save_png(d.path_join("trinity_compare.png"))
	phases.save_png(d.path_join("poses.png"))
	quit()
