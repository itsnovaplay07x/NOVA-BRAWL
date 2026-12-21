extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.data.quality=0
	a.data.mode=1
	a.apply_settings()
	a.go("Battle")
	var v=a.battle
	v.start()
	v.s.automatic=true
	v.set_process(false)
	var samples=[]
	for i in 36:
		var start=Time.get_ticks_usec()
		v._process(1./30)
		await process_frame
		await RenderingServer.frame_post_draw
		if i>5:samples.append((Time.get_ticks_usec()-start)*.001)
	samples.sort()
	print("30 rendered frames / ",RenderingServer.get_video_adapter_name()," / 1280x720 low / median ms ",samples[15]," p95 ms ",samples[28]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	a.queue_free()
	await create_timer(.6).timeout
	quit()
