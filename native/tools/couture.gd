extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(420,420)
	root.transparent_bg=true
	var scene=Node3D.new()
	root.add_child(scene)
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.9
	cam.position=Vector3(0,3.21,9)
	cam.look_at(Vector3(0,2.32,0))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.54
	cam.environment=env
	for i in 2:
		var l=DirectionalLight3D.new()
		scene.add_child(l)
		l.rotation_degrees=Vector3(-38,[-29,144][i],0)
		l.light_energy=[.9,1.2][i]
	var actor=load("res://model.gd").new()
	scene.add_child(actor)
	actor.stage.hide()
	actor.set_process(false)
	for i in 5:
		actor.display(i,true)
		actor.spin=[.24,-.28,.24,.24,.2][i]
		actor._process(.58)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://skin%d.png"%i)
	actor.hide()
	for k in 4:
		var c=load("res://crate.gd").new()
		scene.add_child(c)
		c.build(k)
		cam.size=3.95
		cam.position.y=5.
		cam.look_at(Vector3(0,2.12,0))
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://box%d.png"%k)
		c.hide()
	quit()
