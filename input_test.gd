extends SceneTree
var app
func _initialize():
	app=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(app)
	run.call_deferred()
func tap(point):
	for down in [true,false]:
		var ev=InputEventScreenTouch.new()
		ev.pressed=down
		ev.device=0
		ev.position=root.get_final_transform()*app.ui.get_global_transform()*point
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
func run():
	await create_timer(.4).timeout
	await tap(Vector2(92,170))
	print("After touch ",app.history)
	assert(app.history.back()=="Shop")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await create_timer(.4).timeout
	await tap(Vector2(615,645))
	assert(app.history.back()=="Modes")
	await create_timer(.5).timeout
	await tap(Vector2(440,225))
	assert(app.data.mode==1 and app.history.back()=="Home")
	await create_timer(.4).timeout
	await tap(Vector2(1066,628))
	assert(app.battle.state=="intro")
	app.battle.leave()
	print("Touch routing OK")
	app.audio.stop()
	await create_timer(.7).timeout
	quit()
