extends Control
const R=preload("res://roster.gd")
const STICK=Vector2(166,551)
const ATK=Vector2(1128,551)
const SPECIAL=Vector2(932,592)
var a
var index
var level
var player=Vector2(0,1.2)
var axis=Vector2.ZERO
var finger=-9
var targets=[]
var marks=[]
var cooldown=[0.,0.]
var ground=Node3D.new()
var restore_camera
var original_size
var bars=[]
var dash_time=0.
var dash_start
var dash_end
var zone=0.
var center
var pulse=0.
var active=false
var direction=Vector2.UP
var pads=[]
var font
var hp
var combat_sound=AudioStreamPlayer.new()

func point(pos,height=0.):
	return Vector3(pos.x,height,pos.y)
func project(pos,height=0.):
	return a.ui.get_global_transform_with_canvas().affine_inverse()*a.cam.unproject_position(point(pos,height))
func setup(app,i):
	a=app
	index=i
	level=maxi(1,a.data.roster[R.NAMES[i]].power)
	hp=R.stat(R.HP[index],level)
	font=a.font
	add_child(combat_sound)
	combat_sound.volume_db=linear_to_db(a.data.sound*.01)
	restore_camera=a.cam.transform
	original_size=a.cam.size
	a.cam.position=Vector3(0,12,8)
	a.cam.look_at(Vector3.ZERO)
	a.cam.size=10.8*original_size/6.52
	a.add_child(ground)
	a.hero.stage.hide()
	a.hero.turn.scale=Vector3.ONE*.45
	a.hero.turn.position=point(player)
	a.hero.spin=PI
	var h=a.hero
	h.holder=ground
	h.surface=SurfaceTool.new()
	h.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	h.pivot=Vector3.ZERO
	for x in range(-6,7):
		for z in range(-5,6):
			var color=["293169","252e62"][(x+z)&1]
			if abs(x)==5 or abs(z)==4:color="167fa9"
			h.band(color,x*2,-.14,z*2,.996,.135,.996,0,0,.14)
	h.finish()
	for pos in [Vector2(0,-.65),Vector2(1.55,-1.25),Vector2(.28,-3.02),Vector2(-3.75,-1.7),Vector2(-1.65,1.02)]:
		var ally=targets.size()==4
		var dummy=Node3D.new()
		ground.add_child(dummy)
		dummy.position=point(pos)
		h.holder=dummy
		h.surface=SurfaceTool.new()
		h.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		h.band(h.dark,0,.13,0,.51,.12,.51)
		h.band(h.boot,0,.5,0,.12,.5,.12)
		var paint="14bb88" if ally else "d52a46"
		h.soft(paint,0,.92,0,.5,.496,.493,0,.68)
		for part in [[h.white,.369],[paint,.252],[h.white,.118]]:
			h.band(part[0],0,1.208,.201,part[1],.11,part[1],0,.56,1)
		h.finish()
		targets.append({"node":dummy,"p":pos,"hp":1200 if ally else 6000,"ally":ally,"reset":0.})
		bars.append(a.label(a.page,"",0,0,123,36,20,"75ffbd" if ally else "ffffff"))
	a.label(a.page,"PRACTICE   /   "+R.NAMES[i],320,18,640,54,32,"ffdd53",true)
	a.label(a.page,"Auto-aim   •   No rewards",330,63,295,35,20)
	a.label(a.page,"HP   "+str(hp),1025,23,216,62,26,"6affbb")
	for c in [ATK,SPECIAL]:
		pads.append(a.label(a.page,"",c.x-84,c.y-31,168,62,23,"ffffff",true))
	a.button("RESET",555,637,170,59,a.cyan,a.show_page,23)
	active=true

func stop():
	active=false
	a.cam.transform=restore_camera
	a.cam.size=original_size
	a.hero.stage.show()
	a.hero.speed=0.
	a.hero.turn.scale=Vector3.ONE*(.93 if index==4 else 1.0)
	a.hero.turn.position=Vector3.ZERO
	a.hero.spin=0
	ground.free()
	combat_sound.stop()

func route(e):
	var id=-2
	var down=false
	var up=false
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		id=e.index
		if e is InputEventScreenTouch:
			down=e.pressed
			up=not down
	elif (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e is InputEventMouseButton:
			down=e.pressed
			up=not down
	else:return false
	var p=a.ui.get_global_transform_with_canvas().affine_inverse()*e.position
	if down:
		if p.distance_to(STICK)<136 and finger==-9:finger=id
		elif p.distance_to(ATK)<100:
			fire(false)
			return true
		elif p.distance_to(SPECIAL)<87:
			fire(true)
			return true
	if finger!=id:return false
	axis=((p-STICK)/78).limit_length()
	if up:
		axis=Vector2.ZERO
		finger=-9
	return true

func hit(t,amount):
	if t.hp<=0:return
	var value=mini(6000,t.hp-amount)
	if value==t.hp:return
	marks.append({"p":t.p,"text":("+" if amount<0 else "-")+str(abs(value-t.hp)),"time":.72,"life":.72,"color":Color("6af38a" if amount<0 else "ffd861")})
	t.hp=maxi(0,value)
	if t.hp<=0:
		t.reset=2.
		t.node.hide()

func flash(kind,p,q,color,r=0.):
	marks.append({"p":p,"q":q,"kind":kind,"color":Color(color),"radius":r,"life":.45,"time":.45})
func bounds(p):
	return Vector2(clampf(p.x,-6,6),clampf(p.y,-4.1,4.2))
func fire(special):
	if not active or cooldown[int(special)]>0 or dash_time>0:return
	cooldown[int(special)]=4. if special else R.RELOAD[index]
	var nearest
	var dist=INF
	for t in targets:
		if t.ally or t.hp<=0:continue
		var d=player.distance_to(t.p)
		if d<dist:
			nearest=t
			dist=d
	if nearest and dist>.01:direction=player.direction_to(nearest.p)
	var damage=R.stat(R.DMG[index],level)
	var reach=R.RANGE[index]
	var aim=player+direction*reach
	var contact=nearest.p if nearest and dist<=reach else aim
	a.hero.spin=atan2(direction.x,direction.y)
	a.hero.trigger(special)
	combat_sound.stream=load("res://skill%d_%d.wav"%[index,int(special)])
	combat_sound.play()
	match index:
		0:
			flash(0,player,contact,"62eeff")
			if special:
				flash(1,contact,contact,"ff8035",2.8)
				for t in targets:
					if not t.ally and t.p.distance_to(contact)<=2.8:hit(t,damage*3)
			elif nearest and dist<=reach:hit(nearest,damage)
		1:
			var radius=3.5 if special else reach
			flash(1,player,player,"ffcc45" if special else "44fbb2",radius)
			for t in targets:
				if t.ally or player.distance_to(t.p)>radius:continue
				if special or direction.dot(player.direction_to(t.p))>.44:
					hit(t,damage*(2 if special else 1))
					if special:
						t.p=bounds(t.p+player.direction_to(t.p)*1.7)
						t.node.position=point(t.p)
		2:
			var end=player+direction*12 if special else contact
			flash(2,player,end,"ffe336")
			if special:
				for t in targets:
					if not t.ally and Geometry2D.get_closest_point_to_segment(t.p,player,end).distance_to(t.p)<1.1:
						hit(t,damage*2)
						flash(2,t.p+Vector2.UP*3,t.p,"6ceaff")
			elif nearest and dist<=reach:hit(nearest,damage)
		3:
			if special:
				dash_start=player
				dash_end=bounds(player+direction*5.8)
				dash_time=.25
				flash(3,player,dash_end,"e07aff")
				for t in targets:
					if not t.ally and Geometry2D.get_closest_point_to_segment(t.p,player,dash_end).distance_to(t.p)<.94:hit(t,damage*2)
			else:
				for angle in [-.24,.24]:flash(3,player,player+direction.rotated(angle)*reach,"ff449f")
				for t in targets:
					if not t.ally and player.distance_to(t.p)<=reach and direction.dot(player.direction_to(t.p))>.81:hit(t,damage)
		4:
			if special:
				zone=3.1
				center=player
				pulse=0
			else:
				flash(0,player,contact,"20ffab")
				flash(1,contact,contact,"15fede",1.25)
				for t in targets:
					if not t.ally and contact.distance_to(t.p)<=1.25:hit(t,damage)

func _process(dt):
	if not active:return
	if dash_time>0:
		dash_time=maxf(0,dash_time-dt)
		player=dash_start.lerp(dash_end,1-dash_time/.25)
	else:
		var move=(axis+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
		a.hero.speed=move.length()
		if move.length()>.12:
			player=bounds(player+move*R.SPEED[index]*dt)
			if a.hero.action<=0:a.hero.spin=atan2(move.x,move.y)
	a.hero.turn.position=point(player)
	for k in 2:
		cooldown[k]=maxf(0,cooldown[k]-dt)
		pads[k].text="%.1fs"%cooldown[k] if cooldown[k]>0 else ["ATTACK","SUPER"][k]
	if zone>0:
		zone-=dt
		pulse-=dt
		if pulse<=0:
			pulse+=.75
			for t in targets:
				if t.ally and center.distance_to(t.p)<3.2:hit(t,-R.stat(500,level))
	for k in targets.size():
		var t=targets[k]
		if t.reset>0:
			t.reset-=dt
			if t.reset<=0:
				t.node.show()
				t.hp=6000
		bars[k].position=project(t.p,1.9)-Vector2(61,33)
		bars[k].text=("ALLY " if t.ally else "")+str(t.hp)
	for k in range(marks.size()-1,-1,-1):
		marks[k].time-=dt
		if marks[k].time<=0:marks.remove_at(k)
	queue_redraw()

func ring(p,r,c):
	var pts=PackedVector2Array()
	for j in 32:pts.append(project(p+Vector2.from_angle(TAU*j/32)*r))
	draw_colored_polygon(pts,Color(c,.13*c.a))
	pts.append(pts[0])
	draw_polyline(pts,c,5,true)
func _draw():
	if not active:return
	if zone>0:ring(center,3.2,Color("44ff9a"))
	for t in targets:
		var pos=project(t.p,1.9)
		draw_rect(Rect2(pos-Vector2(43,0),Vector2(86,9)),Color("191634"))
		draw_rect(Rect2(pos-Vector2(42,-1),Vector2(84*t.hp/6000.,7)),Color("53ff99" if t.ally else "ff4569"))
	for m in marks:
		var weight=m.time/m.life
		var c=Color(m.color,weight)
		if m.has("text"):
			var pos=project(m.p,2.3)-Vector2(52,45*(1-weight))
			draw_string_outline(font,pos,m.text,HORIZONTAL_ALIGNMENT_CENTER,104,29,6,Color.BLACK)
			draw_string(font,pos,m.text,HORIZONTAL_ALIGNMENT_CENTER,104,29,c)
		elif m.kind==1:ring(m.p,m.radius*(1.07-weight),c)
		else:
			var start=project(m.p,1.12)
			var end=project(m.q,1.12)
			var path=PackedVector2Array([start])
			if m.kind==2:
				for j in range(1,10):path.append(start.lerp(end,j*.1)+Vector2(12*(-1 if j%2 else 1),6))
			path.append(end)
			draw_polyline(path,c,20*weight+2,true)
			draw_polyline(path,Color(1,1,1,weight),4,true)
			if m.kind==0:draw_circle(start.lerp(end,minf(1,(1-weight)*4)),13,c)
	for i in 3:
		var p=[STICK,ATK,SPECIAL][i]
		var size=[96,89,77][i]
		draw_circle(p,size+6,Color("191834"))
		draw_circle(p,size,Color(["222854","ed4262","e69217"][i]))
		draw_arc(p,size-6,0,TAU,48,Color(1,1,1,.37),4,true)
	draw_circle(STICK+axis*68,42,Color("66e9ff"))
