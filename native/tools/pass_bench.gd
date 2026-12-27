extends SceneTree
func _initialize():sample.call_deferred()
func sample():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var times=[]
	var first=0
	var peak=0
	for j in 13:
		var t=Time.get_ticks_usec()
		app.go("Season")
		if j>0:times.append(Time.get_ticks_usec()-t)
		await process_frame
		await process_frame
		peak=max(peak,get_node_count())
		app.back()
		await process_frame
		await process_frame
		if not j:first=get_node_count()
	times.sort()
	print("BENCH ",ProjectSettings.get_setting("application/config/version")," median_us ",(times[5]+times[6])/2," samples ",times," peak_nodes ",peak," lobby_nodes ",first," to ",get_node_count()," orphan_nodes ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	app.audio.stop()
	app.queue_free()
	await create_timer(.5).timeout
	quit()
