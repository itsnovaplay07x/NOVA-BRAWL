extends SceneTree
const Profiles=preload("res://profiles.gd")
func _initialize():
	run.call_deferred()
func run():
	var app=load("res://gate.tscn").instantiate()
	root.add_child(app)
	assert(app.view=="splash")
	await create_timer(1.65).timeout
	assert(app.view=="email" and app.lobby==null)
	app.submit()
	assert(app.message.text.contains("valid email"))
	app.enter()
	assert(app.lobby==null)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/login.png")
	app.render("code")
	await process_frame
	await process_frame
	app.field.text="12"
	app.submit()
	assert(app.message.text.contains("six"))
	app.change()
	assert(app.view=="email")
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(Profiles.LEGACY):
		push_error("Run with isolated XDG_DATA_HOME")
		quit(1)
		return
	cfg.set_value("lobby","v1",{"player":"Legacy","cups":71,"coins":377})
	assert(cfg.save(Profiles.LEGACY)==OK)
	assert(Profiles.claim("first"))
	assert(not Profiles.claim("other"))
	assert(cfg.load(Profiles.path("first"))==OK)
	assert(cfg.get_value("lobby","v1").coins==377)
	assert(not FileAccess.file_exists(Profiles.path("other")))
	print("Gate and migration OK")
	quit()
