extends RefCounted
const DEFAULT={pos=[Vector2(172,539),Vector2(1110,535),Vector2(924,578),Vector2(1190,289)],rad=[90.,83.,64.,41.],alpha=[.76,.82,.9,.85],floating=false,attack_float=false,move=1.,aim=1.,dead=.14}
const TITLES=["MOVE","ATTACK","SUPER","EMOTE"]
var config
var fingers={}
var active={}
var selected=0
var glow=[0.,0.,0.,0.]
var offsets=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
func animate(dt):
	for i in TITLES.size():
		glow[i]=move_toward(glow[i],float(active.has(i)),dt*9)
		offsets[i]=direction(i) if active.has(i) else offsets[i]*exp(-25*dt)
func mirror():
	for i in TITLES.size():config.pos[i].x=1280-config.pos[i].x

var v
func _init(view):
	v=view
	config=v.a.data.get("controls",DEFAULT).duplicate(true)
	config.merge(DEFAULT.duplicate(true))
func clear():
	active.clear()
	fingers.clear()
	v.me.move=Vector2.ZERO
func center(i):
	return active[i].start if v.state!="edit" and active.has(i) else config.pos[i]
func direction(i):
	if not active.has(i):return Vector2.ZERO
	var drag=active[i].delta/config.rad[i]*(config.move if i==0 else config.aim)
	var dead=config.dead if i==0 else maxf(.12,config.dead)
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
	if not edit and v.me.hp<=0:return false
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			if p.y<68 or fingers.has(id):return false
			var chosen=-1
			var best=1.18
			for i in TITLES.size():
				var d=p.distance_to(config.pos[i])/config.rad[i]
				if d<best:
					best=d
					chosen=i
			if chosen==-1 and not edit:
				if config.floating and (p.x<640)==(config.pos[0].x<640):chosen=0
				elif config.attack_float and (p.x<640)==(config.pos[1].x<640):chosen=1
			if chosen<0 or active.has(chosen):return false
			if not edit and chosen==2 and v.me.charge<100:return true
			var floating=not edit and ((chosen==0 and config.floating) or (chosen==1 and config.attack_float))
			fingers[id]=chosen
			active[chosen]={start=p if floating else config.pos[chosen],delta=Vector2.ZERO,offset=Vector2.ZERO if floating else p-config.pos[chosen],aimed=false,cancel=false}
			if edit:
				selected=chosen
				v.toolbar()
			elif chosen==3:v.emote=2.
			return true
		elif fingers.has(id):
			var i=fingers[id]
			if not edit and i in [1,2] and (active[i].aimed or p.distance_to(active[i].start+active[i].offset)>9):
				update_drag(i,p)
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
			update_drag(i,p)
		return true
	return false
func update_drag(i,p):
	var stick=active[i]
	if i in [1,2] and not stick.aimed and p.distance_to(stick.start+stick.offset)<7:return
	stick.delta=p-stick.start
	if i==0:
		v.me.move=direction(i)
	elif i in [1,2]:
		if not direction(i).is_zero_approx():stick.aimed=true
		stick.cancel=stick.aimed and direction(i).is_zero_approx()
