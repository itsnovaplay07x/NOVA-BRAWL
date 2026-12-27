extends SceneTree
func _initialize():run.call_deferred()
func run():
	var kind=OS.get_environment("COLD_TEST")
	var address=OS.get_environment("QA_BASE")
	assert(OS.has_feature("editor") and address.begins_with("http://127.0.0.1:"))
	var script=GDScript.new()
	script.source_code=FileAccess.get_file_as_string("res://gate.gd").replace("https://nova-id.parshuram843121.workers.dev/v1/nova-brawl/",address)
	assert(script.reload()==OK)
	var app=script.new()
	assert(app.URL==address)
	if kind!="first":
		var token=OS.get_environment("QA_SEED")
		if kind=="restart":token=FileAccess.get_file_as_string("user://rotated")
		app.saved={"refresh":token,"email":"fixture@example.invalid"}
	var cfg=ConfigFile.new()
	var file=app.Profiles.path("local-test")
	if kind=="first":
		cfg.set_value("lobby","v1",{"player":"Fixture","music":0,"avatar":1})
		assert(cfg.save(file)==OK)
	root.add_child(app)
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var last=0.
	var full=false
	var retried=false
	while app.boot:
		var b=app.boot
		assert(b.shown>=last and b.shown<=b.target and b.target<=100.)
		if b.stage=="company":assert(b.shown==0. and (b.departing or b.veil.modulate.a==1.))
		if b.stage=="resources":assert(b.target<=70.*b.resources.size()/b.FILES.size())
		if b.stage=="retry":
			assert(kind=="offline" and not retried and app.saved.has("refresh") and app.lobby==null)
			assert(app.saved.refresh==OS.get_environment("QA_SEED"))
			retried=true
			b.retry_button.pressed.emit()
		if b.shown==100.:
			assert(not app.busy and app.view!="splash" and b.resources.size()==b.FILES.size())
			full=true
		last=b.shown
		await process_frame
	assert(full and retried==(kind=="offline"))
	assert(cfg.load(file)==OK and cfg.get_value("lobby","v1").avatar==1)
	if kind in ["first","expired"]:assert(app.view=="email" and app.saved.is_empty())
	else:
		assert(app.lobby and app.view=="lobby" and not app.music.enabled)
		assert(app.lobby.shop.connected and app.uid=="local-test" and app.lobby.data.player=="Fixture")
		if kind=="existing":
			var f=FileAccess.open("user://rotated",FileAccess.WRITE)
			f.store_string(app.saved.refresh)
			f.close()
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await process_frame
	assert(not app.boot)
	print("PASS ",kind," ",app.view," progress ",last," resume")
	app.close_lobby()
	app.queue_free()
	await create_timer(.3).timeout
	quit()
