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
	if not OS.has_feature("editor") or FileAccess.file_exists("user://qa-A.cfg"):
		quit(2)
		return
	boot("A")
	await create_timer(.3).timeout
	assert(a.data.coins==0 and a.data.gems==0 and a.data.hero=="PIP")
	await tap(Vector2(106,284))
	assert(a.history.back()=="Brawlers")
	await create_timer(.25).timeout
	var list=a.library
	assert(list.content.get_children().filter(func(b):return b.has_meta("action")).size()==5)
	list.filter_text("vOl")
	assert(list.content.get_children().filter(func(b):return b.has_meta("action")).size()==1)
	list.filter_text("")
	await process_frame
	await tap(Vector2(213,370))
	print("Card tap ",a.history)
	assert(a.history.back()=="PIP")
	a.back()
	await create_timer(.25).timeout
	var p=Vector2(250,600)
	emit_touch(p,true)
	for j in 9:
		p.y-=40
		motion(p,Vector2(0,-40))
		await process_frame
	emit_touch(p,false)
	await process_frame
	print("Scroll position ",list.scroll.scroll_vertical)
	assert(list.scroll.scroll_vertical>0 and a.history.back()=="Brawlers")
	list.open(1)
	list.select()
	assert(a.data.hero=="PIP")
	list.offer()
	list.confirm()
	assert(a.data.gems==0 and not list.item(1).power)
	list.home()
	for i in 5:
		print("Testing ",R.NAMES[i])
		list.open(i)
		await check_spin()
		a.go("Preview")
		await check_spin()
		a.back()
		var snapshot=a.data.duplicate(true)
		a.go("Practice")
		var arena=a.battle
		await process_frame
		var pos=arena.controls.config.pos
		emit_touch(pos[0],true,3)
		motion(pos[0]+Vector2(70,0),Vector2(70,0),3)
		await create_timer(.15).timeout
		emit_touch(pos[0],false,3)
		assert(arena.me.p.x>0)
		a.show_page()
		arena=a.battle
		await process_frame
		await tap(pos[1])
		await create_timer(.6).timeout
		var damage=arena.me.dealt
		assert(damage>0)
		arena.me.charge=100
		await tap(pos[2])
		await create_timer(.35).timeout
		assert(arena.me.charge==0)
		if i==4:assert(arena.me.healed>0)
		else:assert(arena.me.dealt>damage)
		if i==3:assert(arena.me.p.y<0)
		if i==1:assert(arena.s.actors[3].p.y<0)
		a.back()
		assert(a.history.back()==R.NAMES[i] and snapshot==a.data)
		# Isolated offline fixture for regression. Purchases are tested against local D1.
		list.item(i).power=1
		list.item(i).cups=10*i
		list.favorite()
		list.select()
		assert(a.data.hero==R.NAMES[i])
		await check_spin()
		list.open(i)
		list.item(i).power=11
		a.save()
		assert(R.stat(R.DMG[i],11)==R.DMG[i]*2 and R.stat(R.HP[i],11)==R.HP[i]*2)
		list.home()
	a.free()
	boot("B")
	assert(a.data.gems==0 and a.data.coins==0 and a.data.hero=="PIP")
	for i in 5:assert(a.library.item(i).power==int(i==0))
	a.free()
	boot("A")
	assert(a.data.hero=="MEDIX")
	a.go("Brawlers")
	a.library.toggle_filter()
	assert(a.library.content.get_children().filter(func(b):return b.has_meta("action")).size()==5)
	for first in ["MEDIX","PIP","MEDIX","PIP"]:
		a.library.cycle()
		var cards=a.library.content.get_children().filter(func(b):return b.has_meta("action"))
		print("Sort ",a.library.order," ",cards[0].get_meta("action"))
		assert(cards[0].get_meta("action")=="Details "+first)
	a.back()
	for i in 5:
		assert(a.library.item(i).power==11 and a.library.item(i).favorite and a.library.item(i).cups==10*i)
	print("PASS input, rotation, ten abilities, level fixtures, favorites and profile isolation")
	a.free()
	await create_timer(.7).timeout
	quit()
