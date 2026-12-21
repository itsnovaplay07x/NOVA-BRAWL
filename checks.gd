extends SceneTree
var app
func _initialize():
	app=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(app)
	run.call_deferred()
func press(action):
	for b in app.page.get_children():
		if b.get_meta("action","")==action:
			b.pressed.emit()
			print("Pressed ",action)
			return
	assert(false,"Missing "+action)
func run():
	await process_frame
	if "reload" in OS.get_cmdline_user_args():
		assert(app.data.player=="Orbit" and app.data.avatar==2 and app.data.mode==7 and app.data.coins==1100 and app.data.hero=="PIP" and app.data.quality==2 and app.data.music==23)
		print("Reload OK")
		app.audio.stop()
		await create_timer(.65).timeout
		await process_frame
		await process_frame
		quit()
		return
	for n in ["Inbox","Friends","Club","Team","Ranks","Profile","Quests","Shop","Season","Settings","Brawlers","PIP","Modes"]:
		press(n)
		assert(app.history.back()==n)
		app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		assert(app.history.back()=="Home")
	press("PLAY")
	assert(is_instance_valid(app.notice))
	app.back()
	press("Brawlers")
	press("Details")
	press("‹ BACK")
	press("Details")
	press("SELECT")
	press("Shop")
	press("BUY   •   250 COINS")
	app.back()
	press("Profile")
	app.edit.text="Orbit"
	for a in app.avatars:press(a)
	press("SAVE PROFILE")
	app.back()
	press("Season")
	press("CLAIM   •   50 FLUX")
	app.back()
	for i in 8:
		press("Modes")
		press(app.modes[i])
		assert(app.data.mode==i)
	press("Quests")
	press("CLAIM   •   100 COINS")
	app.back()
	press("Settings")
	for a in ["LOW","MEDIUM","HIGH","30","60","ON","OFF"]:press(a)
	for s in app.page.get_children():
		if s is HSlider:s.value=23
	app.back()
	var event=InputEventMouseButton.new()
	event.pressed=true
	app._unhandled_input(event)
	var motion=InputEventMouseMotion.new()
	motion.relative=Vector2(65,0)
	app._unhandled_input(motion)
	assert(app.hero.spin>.5)
	var touch=InputEventScreenTouch.new()
	touch.pressed=true
	app._unhandled_input(touch)
	var swipe=InputEventScreenDrag.new()
	swipe.relative=Vector2(100,0)
	app._unhandled_input(swipe)
	assert(app.hero.spin>1.9)
	print("Navigation OK")
	app.audio.stop()
	app.fx.stop()
	await create_timer(.65).timeout
	await process_frame
	quit()
