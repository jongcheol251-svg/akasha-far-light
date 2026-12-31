extends SceneTree
func _initialize():
	go()

func go():
	var dir = OS.get_cmdline_user_args()[0]
	var tight = OS.get_cmdline_user_args().has("tight")
	var v = SubViewport.new()
	v.size = Vector2i(1620,920)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	root.add_child(v)
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1c1d3b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.65,.7,1)
	e.ambient_light_energy = .8
	e.glow_enabled = true
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,34,0)
	sun.shadow_enabled = true
	v.add_child(sun)
	var cam = Camera3D.new()
	cam.environment = e
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 10
	cam.rotation_degrees.x = -45
	cam.position = cam.basis.z*50
	v.add_child(cam)
	for i in 6:
		var id = ["safe_starfall","safe_ohsone","safe_mutulus","safe_akitsu","safe_outer","planet"][i]
		var doc = GLTFDocument.new()
		var state = GLTFState.new()
		assert(doc.append_from_file(dir+"/prop_"+id+".glb",state)==OK)
		var obj = doc.generate_scene(state)
		var spot = Node3D.new()
		spot.position = cam.basis.x*((i%3-1)*5.8)+cam.basis.y*(1.94-4.9*floor(i/3.0))
		v.add_child(spot)
		if i == 5:
			spot.add_child(obj)
			for j in range(1,9):
				var shard = obj.find_child("shard_"+str(j),true,false)
				assert(shard is MeshInstance3D)
				shard.position += (shard.position-Vector3.UP*.8).normalized()*.82
				shard.rotate_y(.15*j)
				print(shard.name)
			continue
		var man = MeshInstance3D.new()
		man.mesh = CapsuleMesh.new()
		man.mesh.radius = .2
		man.mesh.height = 1.8
		man.position.y = .9
		spot.add_child(man)
		var base = MeshInstance3D.new()
		base.mesh = CylinderMesh.new()
		base.mesh.top_radius = 1.29 if tight else 2.24
		base.mesh.bottom_radius = 1.29 if tight else 2.24
		base.mesh.height = .08
		base.position.y = -.04
		base.material_override = StandardMaterial3D.new()
		base.material_override.albedo_color = Color("494977")
		spot.add_child(base)
		for j in 5:
			var a = TAU*(j+(.5 if tight else 0.0))/5
			var prop = obj.duplicate()
			spot.add_child(prop)
			prop.position = Vector3(sin(a),0,cos(a))*(.9 if tight else 1.8)
			prop.rotation.y = a
		obj.free()
	for i in 8:
		await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(dir+("/compact.png" if tight else "/formation.png"))
	quit()