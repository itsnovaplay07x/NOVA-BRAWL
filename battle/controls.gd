extends RefCounted
const DEFAULT={pos=[Vector2(172,539),Vector2(1110,535),Vector2(924,578),Vector2(1190,289)],rad=[90.,83.,64.,41.],alpha=[.76,.82,.9,.85],floating=false,move=1.,aim=1.,dead=.14}
const TITLES=["MOVE","ATTACK","SUPER","EMOTE"]
var config
var fingers={}
var active={}
var selected=0
var v
func _init(view):
	v=view
	config=v.a.data.get("controls",DEFAULT).duplicate(true)
func clear():
	active.clear()
	fingers.clear()
	v.me.move=Vector2.ZERO
func center(i):
	return active[i].start if active.has(i) else config.pos[i]
func direction(i):
	if not active.has(i):return Vector2.ZERO
	var drag=active[i].delta/config.rad[i]*(config.move if i==0 else config.aim)
	var dead=config.dead if i==0 else .15
	if drag.length()<=dead:return Vector2.ZERO
	return drag.normalized()*minf(1.,(drag.length()-dead)/(1.-dead))
func limit(i,p):
	var r=config.rad[i]+8
	return p.clamp(Vector2(r,r+64),Vector2(1280-r,720-r))
func route(e):
	if v.state not in ["fight","edit","test"]:return false
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch and (e.device==InputEvent.DEVICE_ID_EMULATION or not (e is InputEventMouseButton or e is InputEventMouseMotion)):return false
	var id=e.index if touch else -2
	var p=v.a.ui.get_global_transform_with_canvas().affine_inverse()*e.position
	var edit=v.state=="edit"
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			if p.y<68 or fingers.has(id):return false
			var chosen=-1
			var best=1.18
			for i in 4:
				var d=p.distance_to(config.pos[i])/config.rad[i]
				if d<best:
					best=d
					chosen=i
			if chosen==-1 and not edit and config.floating and p.x<640:chosen=0
			if chosen<0 or active.has(chosen):return false
			fingers[id]=chosen
			active[chosen]={start=limit(0,p) if chosen==0 and config.floating and not edit else config.pos[chosen],delta=Vector2.ZERO,offset=p-config.pos[chosen],cancel=false}
			if edit:
				selected=chosen
				v.toolbar()
			elif chosen==3:v.emote=2.
			return true
		elif fingers.has(id):
			var i=fingers[id]
			if not edit and i in [1,2] and not e.canceled and not active[i].cancel:
				var aim=direction(i)
				if v.tracking:v.trace.append([v.frames,i,aim.x,aim.y])
				v.s.fire(v.me,aim,i==2)
				v.events()
			fingers.erase(id)
			active.erase(i)
			if i==0:v.me.move=Vector2.ZERO
			return true
	elif fingers.has(id):
		var i=fingers[id]
		if edit:config.pos[i]=limit(i,p-active[i].offset)
		else:
			active[i].delta=p-center(i)
			if i==0:v.me.move=direction(i)
			else:active[i].cancel=p.y<90 or (p-Vector2(640,182)).length()<57
		return true
	return false
