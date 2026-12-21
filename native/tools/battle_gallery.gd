extends SceneTree
var a
func _initialize():
	run.call_deferred()
func shot(n):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/workspace/phase2/"+n+".png")
	print(n)
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.data.quality=0
	a.apply_settings()
	await process_frame
	for m in 8:
		a.data.mode=m
		a.go("Battle")
		var v=a.battle
		v.set_process(false)
		v._process(.05)
		await create_timer(.94).timeout
		await shot("intro"+str(m))
		v.start()
		v.overview=true
		v.render(0.)
		await shot("map"+str(m))
		v.overview=false
		v.s.automatic=true
		for j in 20:v._process(.171)
		await shot("fight"+str(m))
		v.leave()
		await process_frame
	a.go("Editor")
	await shot("editor")
	a.battle.tune()
	await shot("tune")
	a.battle.leave()
	await process_frame
	a.queue_free()
	await create_timer(.45).timeout
	quit()
