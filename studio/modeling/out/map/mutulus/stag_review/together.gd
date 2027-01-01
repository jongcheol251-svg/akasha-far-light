extends SceneTree
func _initialize():
    go()
func go():
    var path = get_script().resource_path.get_base_dir()
    var v = SubViewport.new()
    v.size = Vector2i(960,400)
    v.msaa_3d = Viewport.MSAA_4X
    v.own_world_3d = true
    v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(v)
    var cam = Camera3D.new()
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = 3.55
    cam.rotation_degrees.x = -45
    cam.position = cam.basis.z * 10
    v.add_child(cam)
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("292b55")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(.6,.62,.95)
    cam.environment = env
    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-50,-30,0)
    light.light_energy = 1.5
    v.add_child(light)
    for i in 8:
        var doc = GLTFDocument.new()
        var state = GLTFState.new()
        var file = path.path_join("prop_moon.glb" if i<2 else "prop_antler_"+"abc"[(i-2)%3]+".glb")
        if not FileAccess.file_exists(file):
            file = path.get_base_dir().path_join(file.get_file())
        if doc.append_from_file(file,state)!=OK:
            quit(1)
            return
        var model = doc.generate_scene(state)
        v.add_child(model)
        if i<2:
            model.position.x = -3.36+i*1.65
            model.find_child("shade",true,false).visible = i==1
            assert(model.find_child("glow_moon",true,false))
        else:
            var sign_a = 1 if i%2==0 else -1
            model.position = Vector3(-.24+.75*(i-2),-.95,-.3*sign_a)
            model.rotation = Vector3(.28*sign_a,PI/2,.2*sign_a)
            assert(model.find_child("glow_tip",true,false))
    await process_frame
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    v.get_texture().get_image().save_png(path.path_join("together.png"))
    quit()



