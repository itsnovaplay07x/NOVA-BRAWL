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
func pause():
	await create_timer(.32).timeout
func run():
	var rec=preload("res://record.gd")
	assert(rec.valid("Orbit") and not rec.valid("a") and not rec.valid("A@b") and not rec.valid("ADMIN") and not rec.valid("abcdefghijk"))
	var key=rec.tag("private-fixture")
	assert(key==rec.tag("private-fixture") and key!=rec.tag("other"))
	var img=preload("res://share_code.gd").image("NOVA BRAWL\n"+key+"\nPIP | 0 trophies")
	img.resize(410,410,Image.INTERPOLATE_NEAREST)
	img.save_png("user://qr.png")
	boot("orion")
	var p=a.passport
	var d=a.data
	assert(d.gems==0 and d.coins==0)
	var legacy={hero="PIP",cups=77,matches041=[{mode=1,hero="PIP",result="VICTORY",kills=3}]}
	rec.init(legacy)
	rec.init(legacy)
	assert(legacy.stats.total==1 and legacy.stats.peak==77)
	for i in 8:
		a.data.mode=i
		a.go("Battle")
		var v=a.battle
		v.s.winner=0 if i<6 else (1 if i==6 else -1)
		v.me.kills=i
		v.result()
		v.result()
		a.hub.record(v)
		v.leave()
		await process_frame
	assert(d.stats.total==8 and d.stats.wins==[1,1,1,1,1,1,0,0] and d.stats.kills==28 and d.stats.best==6 and d.stats.lost==1)
	print("PASS all eight result paths, duplicate guards, legacy import ",d.stats)
	a.go("Profile")
	await pause()
	var y=p.card.global_position
	emit_touch(Vector2(870,560),true)
	for j in 7:
		motion(Vector2(870,520-40*j),Vector2(0,-40))
		await process_frame
	emit_touch(Vector2(870,280),false)
	await pause()
	print("Scroll pixels ",p.scroll.scroll_vertical)
	assert(p.scroll.scroll_vertical>0 and p.card.global_position==y)
	p.begin()
	p.change("favorite",1)
	p.change("suit",1)
	assert(p.draft.card.favorite=="PIP" and not p.draft.card.suit)
	d.roster.TITAN.power=1
	d.suits=[1]
	p.change("favorite",1)
	p.change("suit",1)
	p.change("slot0",1)
	p.change("slot1",1)
	p.change("color",2)
	p.change("scene",1)
	p.change("title",1)
	a.edit.text="Orbit"
	p.commit()
	assert(d.card.suit and d.card.badges==[1,2] and d.card.favorite=="TITAN" and d.player=="Orbit")
	p.scroll.scroll_vertical=0
	p.slide=0
	await pause()
	emit_touch(Vector2(744,425),true)
	emit_touch(Vector2(744,425),false)
	assert(a.history.back()=="TITAN")
	a.back()
	await pause()
	var nodes=get_node_count()
	var start=Time.get_ticks_msec()
	for i in 10:
		a.back()
		a.go("Profile")
		await process_frame
		await process_frame
	await pause()
	print("10 headless switches ms ",Time.get_ticks_msec()-start-320," nodes ",nodes," -> ",get_node_count()," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(get_node_count()<=nodes+2)
	a.audio.stop()
	a.queue_free()
	await pause()
	boot("other")
	assert(a.data.player=="NovaKid" and a.data.stats.total==0)
	a.audio.stop()
	a.queue_free()
	await pause()
	boot("orion")
	assert(a.data.card==d.card and a.data.stats.total==8 and a.data.player=="Orbit")
	a.go("Profile")
	a.passport.begin()
	a.passport.change("reset",0)
	a.passport.commit()
	assert(a.data.card==rec.DEFAULT and a.data.stats.total==8 and a.data.player=="Orbit")
	print("PASS edit, badges, owned skins, isolation, restart, reset, navigation")
	a.audio.stop()
	a.queue_free()
	await create_timer(.7).timeout
	quit()
