extends SceneTree
var app
func _initialize():
	app=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(app)
	run.call_deferred()
func press(action):
	for b in app.page.find_children("*","Button",true,false):
		if b.get_meta("action","")==action:
			b.pressed.emit()
			print("Pressed ",action)
			return
	assert(false,"Missing "+action)
func run():
	await process_frame
	if "reload" in OS.get_cmdline_user_args():
		assert(app.data.player=="Orbit" and app.data.avatar==2 and app.data.mode==7 and app.data.coins==0 and app.data.gems==0 and app.data.skin and app.data.claimed and app.data.season and app.data.hero=="PIP" and app.data.quality==2 and app.data.music==23)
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
	assert(app.battle.state=="intro")
	app.battle.leave()
	press("Brawlers")
	press("Details PIP")
	press("‹ BACK")
	press("Details PIP")
	press("SELECT")
	assert(app.data.coins==0 and app.data.gems==0)
	press("Shop")
	press("BUY   •   250 COINS")
	assert(not app.data.skin and app.data.coins==0)
	app.back()
	app.back()
	for i in 8:
		press("Modes")
		press(app.modes[i])
		assert(app.data.mode==i)
	press("Quests")
	press("CLAIM   •   100 COINS")
	app.back()
	press("Season")
	press("CLAIM   •   150 COINS")
	app.back()
	app.claim("season")
	app.claim("claimed")
	assert(app.data.coins==250)
	press("Shop")
	press("BUY   •   250 COINS")
	app.back()
	press("Profile")
	app.edit.text="Orbit"
	for a in app.avatars:press(a)
	press("SAVE PROFILE")
	app.back()
	press("Settings")
	for a in ["LOW","MEDIUM","HIGH","30","60","ON","OFF"]:press(a)
	for s in app.page.get_children():
		if s is HSlider:s.value=23
	var playback=app.audio.get_stream_playback()
	press("Music toggle")
	assert(app.audio.stream_paused and app.data.music==0)
	app.audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(app.audio.stream_paused)
	press("Music toggle")
	assert(not app.audio.stream_paused and app.data.music==23 and playback==app.audio.get_stream_playback())
	app.audio.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(app.audio.stream_paused)
	app.audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(not app.audio.stream_paused)
	app.back()
	for screen in ["Home","PIP"]:
		if screen=="PIP":press("PIP")
		var camera=app.cam.transform
		var base=app.hero.stage.transform
		var initial_time=app.hero.time
		for direction in [1,-1]:
			var sum_angle=0.0
			var touch=InputEventScreenTouch.new()
			touch.position=app.ui.get_global_transform()*Vector2(640,280)
			touch.pressed=true
			app._input(touch)
			var swipe=InputEventScreenDrag.new()
			swipe.relative=Vector2(direction*50*app.ui.scale.x,0)
			for i in 24:
				var before=app.hero.spin
				app._input(swipe)
				sum_angle+=angle_difference(before,app.hero.spin)
			assert(sum_angle*direction>2*TAU)
			touch.pressed=false
			app._input(touch)
			var speed=app.spin_speed
			assert(speed*direction>0)
			app._process(.04)
			assert(abs(app.spin_speed)<abs(speed))
			await process_frame
		assert(app.hero.time>initial_time and app.cam.transform==camera and base==app.hero.stage.transform)
		app.cancel_spin()
		app.start_spin(3,app.ui.get_global_transform()*Vector2(94,160))
		assert(app.touch_id==-1)
	print("Navigation OK")
	app.audio.stop()
	app.fx.stop()
	await create_timer(.65).timeout
	await process_frame
	quit()
