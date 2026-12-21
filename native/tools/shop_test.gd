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
func tap(p):
	emit_touch(p,true)
	await process_frame
	emit_touch(p,false)
	await process_frame
	await process_frame
func check_spin():
	var initial_camera=a.cam.transform
	var stage=a.hero.stage.transform
	var initial_time=a.hero.time
	var measured=[]
	for signum in [1,-1]:
		var total=0.0
		for swipe in 4:
			var p=Vector2(410 if signum==1 else 870,316)
			emit_touch(p,true,2)
			assert(a.touch_id==2)
			var before=a.hero.spin
			motion(p,Vector2(40,0),4)
			assert(a.hero.spin==before)
			for j in 5:
				var d=Vector2(signum*92,0)
				p+=d
				var b=a.hero.turn.transform.basis.z
				motion(p,d,2)
				total+=b.signed_angle_to(a.hero.turn.transform.basis.z,Vector3.UP)
			emit_touch(p,false,2)
			assert(a.touch_id==-1)
			await process_frame
		assert(total*signum>=TAU*3)
		measured.append(snappedf(rad_to_deg(total),.1))
	assert(a.hero.stage.transform==stage and a.cam.transform==initial_camera)
	assert(a.hero.time>initial_time)
	print(R.NAMES[a.hero.index]," | ",a.history.back()," | pivot degrees ",measured)
func run():
	boot("wardrobe")
	var shop=a.shop
	shop.apply(JSON.parse_string(FileAccess.get_file_as_string("/workspace/phase3/fixture2")))
	a.go("Shop")
	shop.set_tab(2)
	await process_frame
	await process_frame
	var p=Vector2(1044,364)
	emit_touch(p,true)
	for i in 6:
		p.x-=105
		motion(p,Vector2(-105,0))
		await process_frame
	emit_touch(p,false)
	assert(shop.scroll.scroll_horizontal>200 and a.history.back()=="Shop")
	print("shop drag ",shop.scroll.scroll_horizontal)
	for i in 5:
		a.library.index=i
		shop.choose_skin(true,false)
		assert(shop.status(shop.chosen)=="OWNED" and shop.equipped(i))
		a.go("Wardrobe")
		await check_spin()
		a.back()
	a.back()
	for i in 8:
		a.data.hero=R.NAMES[i%5]
		a.data.mode=i
		a.go("Battle")
		var b=a.battle
		assert(b.field.models[0].prototype==a.hero.cache[5+i%5])
		assert(b.me.dmg==R.stat(R.DMG[i%5],2))
		b.start()
		b._process(.12)
		b.leave()
		await process_frame
	print("PASS premium model and unchanged attack in eight modes")
	a.queue_free()
	await create_timer(.6).timeout
	quit()
