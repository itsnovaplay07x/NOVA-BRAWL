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
var requested=false
func tap(x,y):
	emit_touch(Vector2(x,y),true)
	emit_touch(Vector2(x,y),false)
func wait_ui():
	await create_timer(.38).timeout
	await process_frame
func back():
	a.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
func run():
	boot("menu")
	var h=a.hub
	a.account_requested.connect(func():requested=true)
	await wait_ui()
	for k in 11:
		tap(1192,57)
		await wait_ui()
		assert(h.opened and abs(h.panel.position.x-860-h.edge)<1)
		if k==9:back()
		elif k==10:tap(425,200)
		else:tap(1056+h.edge,96+72*k)
		await wait_ui()
		assert(not h.opened)
		if k<8:
			print(h.ITEMS[k]," ",a.history.back())
			assert(a.history.back()==h.ITEMS[k])
			if k==4:assert(a.data.news041)
			if k==5:
				h.set_mode(1)
				h.set_skill(2)
				h.start(false)
				assert(a.battle.s.actors.size()==10 and a.battle.s.difficulty==2)
				a.battle.leave()
			if k==6:
				await wait_ui()
				tap(162,131)
				assert(h.draft.tiles.get(Vector2i(-9,-11))==1)
				h.choose(5)
				await wait_ui()
				tap(186,131)
				assert(h.draft.starts[0]==Vector2i(-8,-11))
				h.validate(false)
				h.reload_map()
				h.validate(true)
				assert(a.battle.s.map.tiles.size()==1)
				a.battle.start()
				a.battle._process(.21)
				a.battle.leave()
			back()
			await wait_ui()
		assert(a.history.back()=="Home")
	assert(requested)
	print("Account signal, outside, Back, editor and bot configuration OK")
	for i in 5:
		a.go("Battle")
		var v=a.battle
		v.start()
		v._process(.21)
		v._process(.21)
		v.s.winner=0
		v._process(.08)
		v.leave()
	a.go("Battle Log")
	await wait_ui()
	var sc=a.page.find_children("*","ScrollContainer",true,false)[0]
	emit_touch(Vector2(640,580),true)
	for j in 6:
		motion(Vector2(640,580-40*(j+1)),Vector2(0,-40))
		await process_frame
	emit_touch(Vector2(640,340),false)
	await wait_ui()
	print("Log scroll ",sc.scroll_vertical)
	assert(sc.scroll_vertical>0)
	back()
	a.go("NOVA TV")
	await wait_ui()
	tap(1050,235)
	assert(a.history.back()=="Replay")
	await wait_ui()
	assert(h.cursor>0)
	h.cycle()
	back()
	a.audio.stop()
	a.queue_free()
	await create_timer(.7).timeout
	boot("menu")
	assert(a.data.matches041.size()==5 and a.data.matches041[3].tape.is_empty() and a.data.arena041.tiles.size()==1 and a.data.news041)
	print("PASS 9 routes, map, scroll, replay retention and reload")
	a.audio.stop()
	a.queue_free()
	await create_timer(.7).timeout
	quit()
