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
func run():
	boot("stress064")
	await process_frame
	a.go("Practice")
	var v=a.battle
	v.set_process(false)
	for dims in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.mode=Window.MODE_WINDOWED
		root.size=dims
		await process_frame
		a.layout()
		for rate in [30,60]:
			var p=v.controls.config.pos
			var start=Time.get_ticks_usec()
			for j in 40:
				v.me.lock=0.
				v.me.ammo=3.
				v.me.charge=100
				for i in 3:emit_touch(p[i],true,i)
				assert(v.controls.active.size()==3)
				for i in 3:motion(p[i]+Vector2.UP*94,Vector2.UP*94,i)
				assert(v.me.move.y<-.99)
				motion(p[2],Vector2.DOWN*94,2)
				emit_touch(p[2],false,2)
				assert(v.me.charge==100)
				emit_touch(p[1]+Vector2.UP*94,false,1)
				emit_touch(p[1]+Vector2.UP*94,false,1)
				emit_touch(p[1],true,1)
				emit_touch(p[1],false,1)
				assert(v.me.ammo==2)
				emit_touch(p[0],false,0)
				assert(v.me.move==Vector2.ZERO and v.controls.active.is_empty())
				for frame in rate/2:v._process(1./rate)
				if j%5==4:await process_frame
			print("PASS viewport ",root.size," simulated Hz ",rate," 40 sequences, us ",Time.get_ticks_usec()-start," static bytes ",OS.get_static_memory_usage())
	assert(v.tape.is_empty() and not v.tracking)
	a.audio.stop()
	a.queue_free()
	await create_timer(.5).timeout
	quit()
