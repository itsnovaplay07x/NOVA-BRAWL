extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var lobby=load("res://main.tscn").instantiate()
	root.add_child(lobby)
	var a=lobby.audio
	print("loop: ",a.stream.loop_mode," length ",a.stream.get_length()," frames ",a.stream.loop_end)
	assert(a.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	var playback=a.get_stream_playback()
	var previous=0.0
	var wraps=0
	for menu in ["Profile","Brawlers","PIP","Shop","Settings","Modes","Friends","Quests","Season","Ranks","Club","Team"]:
		lobby.go(menu)
		await create_timer(2.95).timeout
		lobby.back()
		assert(a.playing and a.get_stream_playback()==playback)
		var position=a.get_playback_position()
		if position<previous:wraps+=1
		previous=position
		print(menu," ",position)
	assert(wraps>=2)
	print("Continuous playback OK")
	a.stop()
	await create_timer(.6).timeout
	quit()
