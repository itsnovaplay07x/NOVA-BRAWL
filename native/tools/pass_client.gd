extends SceneTree
var a
var p
func _initialize():run.call_deferred()
func hold(n):
	for j in n:await process_frame
func snap(n):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/workspace/v060/"+n+".png")
	print("Captured ",n)
class Session:
	var URL=OS.get_environment("QA_BASE")
	var access=OS.get_environment("QA_SESSION")
	var uid="local-test"
func boot(n):
	var app=load("res://main.tscn").instantiate()
	app.session=Session.new()
	assert(OS.has_feature("editor") and app.session.URL.begins_with("http://127.0.0.1:"))
	app.profile_path="user://"+n+".cfg"
	root.add_child(app)
	await app.shop.request.request_completed
	await process_frame
	while app.shop.busy or app.season_ui.busy:await process_frame
	assert(app.season_ui.enabled and app.season_ui.state.xp==5400)
	return app
func emit_touch(pos,down,index=0):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.pressed=down
	e.position=root.get_final_transform()*a.ui.get_global_transform()*pos
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func motion(pos,rel,index=0):
	var e=InputEventScreenDrag.new()
	var tr=root.get_final_transform()*a.ui.get_global_transform()
	e.index=index
	e.position=tr*pos
	e.relative=tr.basis_xform(rel)
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func run():
	a=await boot("demo")
	p=a.season_ui
	a.go("Season")
	await hold(7)
	assert(p.tier==21 and p.scroll.scroll_horizontal>0)
	var capture="capture" in OS.get_cmdline_user_args()
	if capture:
		await snap("Pass")
		p.toggle(true)
		await hold(8)
		await snap("Plus")
		p.claim()
		await hold(10)
		a.go("Passes")
		await hold(8)
		await snap("Compare")
		a.back()
		a.go("Sky Studio")
		await hold(6)
		p.shift(1)
		await hold(7)
		await snap("Polar")
		p.shift(1)
		await hold(7)
		await snap("Aurora")
		emit_touch(Vector2(381,292),true)
		for j in 12:
			motion(Vector2(421+j*40,292),Vector2(40,0))
			await process_frame
		emit_touch(Vector2(861,292),false)
		a.back()
		a.go("Locker")
		await hold(6)
		await snap("Locker")
		a.back()
		a.go("Season Quests")
		await hold(7)
		await snap("Quests")
		a.back()
		p.offset=11000
		a.show_page()
		await hold(7)
		await snap("Bonus")
		await hold(4)
	else:
		await create_timer(.35).timeout
		var start=p.scroll.scroll_horizontal
		emit_touch(Vector2(1010,257),true)
		for j in 5:motion(Vector2(930-80*j,257),Vector2(-80,0))
		emit_touch(Vector2(610,257),false)
		assert(p.scroll.scroll_horizontal>start)
		print("PASS horizontal drag ",p.scroll.scroll_horizontal-start)
		p.slide=0
		for i in 60:
			p.scroll.scroll_horizontal=i*188
			await process_frame
			assert(p.content.get_child_count()<=10)
		p.scroll.scroll_horizontal=0
		await process_frame
		emit_touch(Vector2(573,492),true)
		emit_touch(Vector2(573,492),false)
		await hold(2)
		while p.busy or a.shop.busy:await process_frame
		if OS.get_environment("QA_DROP")=="yes":
			assert(a.data.has("pass_pending") and a.data.coins==0)
			a.audio.stop()
			a.queue_free()
			await create_timer(.6).timeout
			a=await boot("demo")
			p=a.season_ui
			assert(not a.data.has("pass_pending") and p.state.taken.size()==1)
			a.go("Season")
			print("PASS interrupted claim persisted across restart, one server award")
		assert(a.data.coins==20)
		p.claim()
		while p.busy or a.shop.busy:await process_frame
		assert(p.state.taken.size()==63 and p.owned("Aurora Glow"))
		a.go("Sky Studio")
		await create_timer(.35).timeout
		var before=p.model.spin
		emit_touch(Vector2(500,322),true)
		for j in 10:motion(Vector2(540+j*40,322),Vector2(40,0))
		emit_touch(Vector2(900,322),false)
		assert(p.model.spin-before>6.28)
		print("PASS preview turn ",rad_to_deg(p.model.spin-before)," degrees")
		var coins=a.data.coins
		a.audio.stop()
		a.queue_free()
		await create_timer(.6).timeout
		a=await boot("fresh")
		assert(a.data.coins==coins and a.season_ui.state.taken.size()==63)
		print("PASS virtual list 60 tiers, single claim, all 63 grants, second client recovery")
	a.audio.stop()
	a.queue_free()
	await hold(4)
	quit()
