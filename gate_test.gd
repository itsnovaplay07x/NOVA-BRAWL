extends SceneTree
const Profiles=preload("res://profiles.gd")
func _initialize():
	run.call_deferred()
func run():
	var app=load("res://gate.tscn").instantiate()
	root.add_child(app)
	assert(app.view=="splash")
	while app.boot:await process_frame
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
	cfg.set_value("lobby","v1",{"player":"Legacy","cups":71,"coins":377,"gems":49,"flux":350,"music":0,"season":true})
	assert(cfg.save(Profiles.LEGACY)==OK)
	assert(Profiles.claim("first"))
	assert(not Profiles.claim("other"))
	assert(cfg.load(Profiles.path("first"))==OK)
	assert(cfg.get_value("lobby","v1").coins==377)
	assert(not FileAccess.file_exists(Profiles.path("other")))
	# Exercise the released save format independently of authentication.
	for id in ["first","other","first","other"]:
		var lobby=load("res://main.tscn").instantiate()
		lobby.profile_path=Profiles.path(id)
		root.add_child(lobby)
		if id=="first":
			assert(lobby.data.coins==377 and lobby.data.gems==49)
			assert(lobby.data.player=="Legacy" and lobby.data.cups==71 and lobby.data.season)
			assert(not lobby.data.has("flux") and not lobby.audio.playing)
		else:
			assert(lobby.data.coins==0 and lobby.data.gems==0 and not lobby.data.season)
			assert(lobby.audio.playing)
		lobby.save()
		lobby.free()
	assert(cfg.load(Profiles.path("first"))==OK)
	assert(not cfg.get_value("lobby","v1").has("flux"))
	await create_timer(.65).timeout
	print("Gate and migration OK")
	quit()
