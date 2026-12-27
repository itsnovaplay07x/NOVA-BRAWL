extends SceneTree
const R=preload("res://roster.gd")
var a
func _initialize():
	run.call_deferred()
func boot(path):
	a=load("res://main.tscn").instantiate()
	a.profile_path="user://qa-"+path+".cfg"
	root.add_child(a)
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
func press(tag):
	for b in a.page.find_children("*","Button",true,false):
		if b.get_meta("action","")==tag:
			b.pressed.emit()
			return
	assert(false,tag)
func run():
	boot("battle")
	await process_frame
	var before=a.data.duplicate(true)
	press("Menu")
	press("Settings")
	await create_timer(.4).timeout
	press("CONTROLS")
	press("EDIT CONTROLS")
	var v=a.battle
	for i in 4:
		var origin=v.controls.config.pos[i]
		emit_touch(origin,true,i)
		motion(origin-Vector2(32,31),Vector2(-32,-31),i)
		emit_touch(origin,false,i)
		assert(v.controls.config.pos[i].distance_to(origin-Vector2(32,31))<1)
	v.tune()
	var sliders=a.page.find_children("*","HSlider",true,false)
	sliders[0].value=49
	sliders[1].value=68
	press("MOVE: FIXED")
	press("DONE")
	press("TEST CONTROLS")
	assert(v.state=="test")
	v.back()
	press("SAVE")
	var layout=a.data.controls.duplicate(true)
	assert(layout.floating and layout.rad[3]==49 and is_equal_approx(layout.alpha[3],.68))
	a.queue_free()
	await process_frame
	boot("other")
	assert(not a.data.has("controls"))
	a.queue_free()
	await process_frame
	boot("battle")
	assert(a.data.controls==layout)
	print("4 drags, size, alpha, floating, profile restart & isolation OK")
	for m in 8:
		press("Modes")
		press(a.modes[m])
		press("PLAY")
		v=a.battle
		v.set_process(false)
		assert(v.state=="intro" and v.s.mode==m and a.audio.stream.loop_mode==1)
		v._process(3.01)
		assert(v.state=="fight")
		if m==0:
			v.me.charge=100
			for i in 3:emit_touch(layout.pos[i],true,i)
			assert(v.controls.active.size()==3)
			for i in 3:motion(layout.pos[i]+Vector2(82,0),Vector2(82,0),i)
			assert(v.me.move.x>.7)
			emit_touch(layout.pos[1]+Vector2(82,0),false,1)
			assert(v.s.shots.back().dir.x>.99)
			v.me.lock=0.
			emit_touch(layout.pos[2]+Vector2(82,0),false,2)
			assert(v.me.charge==0)
			emit_touch(layout.pos[0],false,0)
			assert(v.me.move==Vector2.ZERO)
			v.me.lock=0.
			var ammo=v.me.ammo
			emit_touch(layout.pos[1],true,1)
			motion(layout.pos[1]+Vector2(76,0),Vector2.ZERO,1)
			motion(layout.pos[1],Vector2.ZERO,1)
			emit_touch(layout.pos[1],false,1)
			assert(v.me.ammo==ammo)
			emit_touch(layout.pos[1],true,1)
			emit_touch(layout.pos[1],false,1)
			assert(v.me.ammo==ammo-1)
			a.back()
			assert(v.state=="pause")
			press("RESUME")
			print("3 touch indices, manual, Super, cancel, tap, pause OK")
		v.s.automatic=true
		var start=Time.get_ticks_msec()
		for j in 1300:
			v._process(.2)
			if v.state=="results":break
		assert(v.state=="results")
		print(a.modes[m]," winner ",v.s.winner," score ",v.s.scores," duration ",roundi(v.s.elapsed),"s / CPU ",Time.get_ticks_msec()-start,"ms")
		press("PLAY AGAIN")
		assert(a.battle.state=="intro")
		a.back()
		press("EXIT TO LOBBY")
		await process_frame
		await process_frame
		assert(a.history.back()=="Home" and a.audio.stream.resource_path=="res://neon.wav")
		assert(before.coins==a.data.coins and before.gems==a.data.gems and before.roster==a.data.roster and before.cups==a.data.cups)
		print("nodes ",get_node_count()," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," static bytes ",OS.get_static_memory_usage())
	print("Battle flow OK")
	a.queue_free()
	await create_timer(.45).timeout
	quit()
