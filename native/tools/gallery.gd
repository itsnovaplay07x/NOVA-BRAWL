extends SceneTree
var a
func _initialize():
	run.call_deferred()
func shot(n):
	await create_timer(.38).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/workspace/phase14/"+n+".png")
	print(n)
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.go("Brawlers")
	await shot("Collection")
	a.library.scroll.scroll_vertical=450
	await shot("Unlock")
	for i in [4] if "short" in OS.get_cmdline_user_args() else range(5):
		a.library.open(i)
		await shot(a.R.NAMES[i])
		if i==4:
			a.go("Practice")
			await create_timer(.3).timeout
			a.battle.me.charge=100
			a.battle.s.fire(a.battle.me,Vector2.ZERO,true)
			a.battle.events()
			await shot("Practice")
			a.back()
		a.back()
	a.audio.stop()
	a.fx.stop()
	await create_timer(.8).timeout
	quit()
