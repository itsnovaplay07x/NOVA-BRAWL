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
	boot("touch064")
	await process_frame
	var prior=a.data.duplicate(true)
	var stats=[]
	for k in 5:
		a.library.index=k
		a.go("Practice")
		var v=a.battle
		v.set_process(false)
		assert(v.s.training and v.me.k==k and not v.tracking)
		var c=v.controls
		var p=c.config.pos
		var other=v.Match.new(7,k,1,1,"Reference",v.Match.range_map())
		for actor in other.actors:
			actor.think=999.
			if actor.team==0 and actor.id:actor.hp=int(actor.cap*.36)
		var base=other.actors[0]
		for special in [false,true]:
			if special:
				v.me.charge=100
				base.charge=100
			var i=2 if special else 1
			var ammo=v.me.ammo
			emit_touch(p[i],true,i)
			motion(p[i]+Vector2.UP*80,Vector2.UP*80,i)
			motion(p[i],Vector2.DOWN*80,i)
			emit_touch(p[i],false,i)
			assert(v.me.ammo==ammo and v.me.charge==base.charge)
			emit_touch(p[i],true,i)
			motion(p[i]+Vector2.UP*80,Vector2.UP*80,i)
			var shape=v.s.preview(v.me,Vector2.UP,special)
			emit_touch(p[i]+Vector2.UP*80,false,i)
			assert(other.fire(base,Vector2.UP,special))
			assert(v.me.ammo==base.ammo and v.me.charge==base.charge)
			for j in 16:
				other.step(1./30.)
				v.s.step(1./30.)
			for key in ["dealt","healed","charge","ammo","p","lock"]:
				if key=="p":
					print("positions ",v.me.p," vs ",base.p)
					assert(v.me.p.distance_to(base.p)<.0001)
					continue
				assert(v.me[key]==base[key],key)
			assert(v.me.dealt>0)
			if special and k==4:assert(v.me.healed>0)
			print(R.NAMES[k]," ",shape.kind," cumulative damage=",v.me.dealt," heal=",v.me.healed," charge=",v.me.charge," ammo=",v.me.ammo)
		for j in 90:
			var d=Vector2.RIGHT.rotated(j*TAU/90.)
			var begin=Time.get_ticks_usec()
			emit_touch(p[0],true,8)
			motion(p[0]+d*90,d*90,8)
			stats.append(Time.get_ticks_usec()-begin)
			assert(v.me.move.dot(d)>.99)
			emit_touch(p[0],false,8)
			assert(v.me.move==Vector2.ZERO)
		c.mirror()
		c.config.floating=true
		c.config.attack_float=true
		emit_touch(Vector2(980,366),true,5)
		emit_touch(Vector2(390,369),true,6)
		assert(c.fingers[5]==0 and c.fingers[6]==1)
		v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		assert(c.active.is_empty() and c.fingers.is_empty())
		v.back()
		await process_frame
		for key in ["coins","gems","stats","xp","cups","roster","matches041","pass_pending"]:
			assert(a.data.get(key)==prior.get(key),key)
	stats.sort()
	print("PASS 10 comparisons, no progression, mirror, focus loss; ",stats.size()," press+drag dispatches microseconds median=",stats[225]," p95=",stats[427])
	a.audio.stop()
	a.queue_free()
	await create_timer(.5).timeout
	quit()
