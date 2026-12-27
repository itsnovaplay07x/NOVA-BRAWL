extends Control
const Match=preload("res://battle/match.gd")
const R=preload("res://roster.gd")
const TEAM=["35ceff","ff4561","ffa624","9e60ff","10d798","f45aca","68bb39","e66b31","647afe","dd3366"]
const INK=Color("170f36")
const STEP=1./30.
var a
var s
var me
var field
var controls
var state=""
var prior=""
var focus
var saved_rim
var saved
var intro=3.
var accumulator=0.
var emote=0.
var feed=""
var lifetime=0.
var pool=[]
var effects=[]
var channels=[]
var sounds={}
var channel=0
var count
var overview=false
var editor=false
var panel
var watch
var tape=[]
var room={}
var trace=[]
var frames=0
var previous=Vector2.ZERO
var tracking=false
var ticket=""
func setup(app,editing,training=false):
	a=app
	editor=editing
	room=a.hub.room if not editor else {}
	if training:room={title="Training",mode=7,map=Match.range_map()}
	var k=a.library.index if training else R.NAMES.find(a.data.hero)
	s=Match.new(0 if editor else room.get("mode",a.data.mode),k,maxi(1,a.data.roster[R.NAMES[k]].power),room.get("skill",a.data.get("difficulty",1)),a.data.player,room.get("map",{}))
	s.training=training
	me=s.actors[0]
	if training:
		for actor in s.actors.slice(1):
			actor.name="ALLY" if actor.team==0 else "TARGET"
			if actor.team==0:actor.hp=int(actor.cap*.36)
	if not editing and room.is_empty():tracking=a.season_ui.begin(self)
	controls=preload("res://battle/controls.gd").new(self)
	saved=a.cam.transform
	saved_rim=a.rim
	saved_rim.light_energy=.41
	a.cam.get_node("Backdrop").hide()
	a.particles.hide()
	get_viewport().scaling_3d_scale=[.65,.8,1.][a.data.get("resolution",2)]
	field=preload("res://battle/field.gd").new()
	a.add_child(field)
	field.build(a,s)
	for i in 6:
		var player=AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	for i in 80:pool.append({})
	focus=me.p
	if editor:
		me.p=Vector2(0,3)
		me.charge=100
		focus=me.p
		state="edit"
		toolbar()
	else:
		a.audio.track("rush")
		if training:start()
		else:introduction()
	render(0)
func cue(key,volume=1.):
	if not a.data.sound:return
	var player=channels[channel]
	channel=(channel+1)%channels.size()
	player.volume_db=linear_to_db(a.data.sound*.008*volume)
	if not sounds.has(key):sounds[key]=load("res://"+key+".wav")
	player.stream=sounds[key]
	player.play()
func stop():
	set_process(false)
	field.queue_free()
	a.cam.transform=saved
	saved_rim.light_energy=1.24
	a.cam.get_node("Backdrop").show()
	a.particles.show()
	a.get_viewport().scaling_3d_scale=1.
	a.layout()
	if a.audio.is_inside_tree():a.audio.track("")
func leave():
	a.history.pop_back()
	a.show_page()
func clear(reset=true):
	if reset:controls.clear()
	for node in a.page.get_children():
		if node!=self:
			a.page.remove_child(node)
			node.queue_free()
func shade():
	a.place(ColorRect.new(),a.page,-1500,-900,4300,2600).color=Color("160e41cc")
func introduction():
	state="intro"
	shade()
	a.pic(a.page,a.art[s.mode],112,20,99)
	a.label(a.page,a.modes[s.mode].to_upper(),206,4,868,70,56,a.yellow,true)
	a.label(a.page,room.get("title",s.map.NAMES[s.mode]).to_upper()+"   /   "+a.summary[s.mode],0,75,1280,40,24)
	var cols=s.actors.size()/2
	for b in s.actors:
		var x=640-cols*111+b.id%cols*222
		var y=135+floori(b.id/float(cols))*222
		var card=a.tile(x,y,201,198,TEAM[b.team])
		a.pic(card,("skin" if b.id==0 and a.shop.equipped(b.k) else "portrait")+str(b.k),35,6,130)
		a.label(card,R.NAMES[b.k],0,116,201,45,30,a.yellow if b.id==0 else "ffffff",true)
		a.label(card,("YOU • " if b.id==0 else "")+b.name,3,153,195,38,18)
		card.position.x+=1500 if b.id>=cols else -1500
		card.create_tween().tween_property(card,"position:x",x,.4+b.id%cols*.07).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	count=a.label(a.page,"",0,590,1280,82,39,"ffffff",true)
func start():
	clear()
	state="fight"
	a.button("EXIT" if s.training else "II",1188,10,76,48,a.violet,back,22)
	cue("battle/start")
func back():
	if s.training:
		leave()
		return
	controls.clear()
	match state:
		"pause":
			clear()
			state=prior
			if state=="fight":a.button("II",1188,10,76,48,a.violet,back,22)
			else:introduction()
		"intro","fight":
			prior=state
			state="pause"
			clear()
			shade()
			a.label(a.page,"LEAVE THIS MATCH?",0,206,1280,92,54,"ffffff",true)
			a.button("RESUME",305,374,310,82,a.mint,back)
			a.button("EXIT TO LOBBY",660,374,310,82,"df3359",leave)
		"tune","test":
			state="edit"
			toolbar()
		_:leave()
func result():
	if state=="results" or s.training:return
	a.hub.record(self)
	if tracking:a.season_ui.finish(self)
	clear()
	state="results"
	shade()
	var tie=s.winner==-1
	var win=s.winner==0
	a.audio.track("tie" if tie else "win" if win else "loss")
	a.label(a.page,"DRAW" if tie else "VICTORY" if win else "DEFEAT",0,33,1280,110,87,a.yellow if win else "ffffff",true)
	var detail="PLACE #"+str(s.rank) if s.survival else "%d  :  %d"%s.scores
	a.label(a.page,"%s     /     %s     /     %ds"%[room.get("title",s.map.NAMES[s.mode]),detail,s.elapsed],0,145,1280,50,30)
	var frame=SubViewportContainer.new()
	a.place(frame,a.page,123,194,358,358)
	var view=SubViewport.new()
	view.size=Vector2i(358,358)
	view.own_world_3d=true
	view.transparent_bg=true
	frame.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=5.6
	cam.position=Vector3(0,3.2,10)
	cam.look_at(Vector3(0,2.3,0))
	var key=DirectionalLight3D.new()
	view.add_child(key)
	key.rotation_degrees=Vector3(-30,-25,0)
	var end_model=a.Hero.new()
	end_model.prototype=field.models[0].prototype
	end_model.index=me.k
	end_model.outcome=0 if tie else (1 if win else -1)
	end_model.spin=.24
	view.add_child(end_model)
	for i in 5:
		var row=a.tile(496,215+63*i,572,53,a.navy)
		a.label(row,["Eliminations","Damage dealt","Damage taken","Healing","Objective • "+["gems","boosts","boosts","goals","damage","wins","seconds","stars"][s.mode]][i],8,0,345,49,23)
		a.label(row,str(int([me.kills,me.dealt,me.taken,me.healed,s.scores[0] if s.mode==5 else me.obj][i])),360,0,198,49,28,a.yellow,true)
	a.button("LOBBY" if room.is_empty() else "RETURN",297,584,306,86,a.cyan,leave,34)
	a.button("PLAY AGAIN",658,584,326,86,a.yellow,a.show_page,34)
func toolbar():
	clear(false)
	a.button("CANCEL",12,9,144,48,a.violet,leave,21)
	a.button("RESET",171,9,129,48,a.violet,reset_layout,21)
	a.button("TUNE  /  "+controls.TITLES[controls.selected],317,9,310,48,a.cyan,tune,22)
	a.button("TEST CONTROLS",645,9,258,48,a.yellow,trial,22)
	a.button("MIRROR",920,9,136,48,a.violet,controls.mirror,20)
	a.button("SAVE",1074,9,188,48,a.mint,store_layout,23)
func reset_layout():
	controls.config=controls.DEFAULT.duplicate(true)
	toolbar()
func store_layout():
	a.data.controls=controls.config.duplicate(true)
	a.data.layout_dirty=true
	if a.save():
		if a.session:a.cloud.push_layout()
		leave()
	else:a.toast("Unable to save layout.")
func trial():
	clear()
	state="test"
	me.charge=100
	a.button("DONE TESTING",506,8,268,49,a.cyan,back,23)
func tune():
	clear()
	state="tune"
	var c=controls.config
	var i=controls.selected
	a.tile(340,61,600,592,a.navy)
	a.label(a.page,controls.TITLES[i]+"   /   CONTROL SETUP",340,86,600,56,31,a.yellow,true)
	var rows=[["Size",32,110,c.rad[i]],["Opacity",25,100,c.alpha[i]*100],["Movement",50,200,c.move*100],["Aim",50,200,c.aim*100],["Dead zone",0,45,c.dead*100]]
	for j in rows.size():
		var row=rows[j]
		var y=165+j*72
		a.label(a.page,row[0],350,y,173,47,21)
		var l=a.label(a.page,str(roundi(row[3])),810,y,111,47,21)
		var slider=a.place(HSlider.new(),a.page,533,y,273,50)
		slider.mouse_filter=MOUSE_FILTER_STOP
		slider.min_value=row[1]
		slider.max_value=row[2]
		slider.value=row[3]
		slider.value_changed.connect(func(val):
			l.text=str(int(val))
			match j:
				0:
					c.rad[i]=val
					c.pos[i]=controls.limit(i,c.pos[i])
				1:c.alpha[i]=val*.01
				2:c.move=val*.01
				3:c.aim=val*.01
				4:c.dead=val*.01
			)
	a.button("MOVE: FLOATING" if c.floating else "MOVE: FIXED",359,529,272,48,a.violet,flip,20)
	a.button("ATTACK: FLOATING" if c.attack_float else "ATTACK: FIXED",643,529,278,48,a.violet,flip_attack,20)
	a.button("DONE",505,589,270,48,a.mint,back,22)
func flip_attack():
	controls.config.attack_float=not controls.config.attack_float
	tune()
func flip():
	controls.config.floating=not controls.config.floating
	tune()
func events():
	for e in s.events:
		if e[0]=="break":hide_box(e[1])
		if e[0]=="out":
			feed=e[2]
			lifetime=2.
			cue("battle/out",.6)
		if e[0] in ["fire","super"]:
			field.models[e[3]].trigger(e[0]=="super")
			if e[1].distance_to(focus)<9:cue("skill%d_%d"%[e[2],int(e[0]=="super")],1. if e[3]==0 else .24)
			continue
		if e[0]=="hit" and e[3]>=0:field.models[e[3]].hurt=1.
		if e[0]=="hit" and e[1].distance_to(focus)<8:cue("battle/impact",.45)
		if pool.size():
			var fx=pool.pop_back()
			fx.e=e
			fx.life=.54
			effects.append(fx)
	s.events.clear()
func hide_box(p):
	var c=s.map.cell(p)
	if field.boxes.has(c):field.boxes[c].hide()
func _notification(what):
	if controls and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:controls.clear()
func _process(dt):
	controls.animate(dt)
	if state=="intro":
		intro-=dt
		count.text="LOCAL   /   VS AI      •      START IN   "+str(ceili(intro))
		if intro<=0:start()
	if state in ["fight","test"]:
		accumulator+=minf(.22,dt)
		lifetime-=dt
		emote-=dt
		while accumulator>=STEP:
			accumulator-=STEP
			if tracking:
				if me.move!=previous:
					trace.append([frames,0,me.move.x,me.move.y])
					previous=me.move
				frames+=1
			s.step(STEP)
			if me.hp<=0 and not controls.active.is_empty():controls.clear()
			if not s.training and state=="fight" and s.elapsed>=tape.size()*.25:
				a.hub.capture(self)
			events()
			if state=="test":
				me.hp=me.cap
				me.charge=100
				s.elapsed=0
				s.clock=150
				for b in s.actors:b.gems=0
			elif s.winner!=-2:
				result()
				break
		for i in range(effects.size()-1,-1,-1):
			effects[i].life-=dt
			if effects[i].life<=0:
				pool.append(effects[i])
				effects.remove_at(i)
	if state not in ["pause","results"]:render(dt)
func render(dt):
	watch=me
	if me.hp<=0:
		for b in s.actors:
			if b.hp>0 and (watch.hp<=0 or b.team==0):watch=b
	focus=focus.lerp(watch.p,1.-exp(-9.*dt))
	var scale_ui=get_viewport_rect().size.y/(720*a.ui.scale.y)
	a.cam.size=(31. if overview else 14.)*scale_ui
	var center=field.xyz(Vector2.ZERO if overview else focus.clamp(Vector2(-6,-11),Vector2(6,11)))
	a.cam.position=center+Vector3(0,19,11)
	a.cam.look_at(center)
	if field.ball:
		field.ball.position=field.xyz(s.ball+(s.actors[s.carrier].face*.7 if s.carrier>=0 else Vector2.ZERO))
		field.ball.rotation.x+=s.velocity.length()*dt
	field.ground.visible=not s.overtime
	for b in s.actors:
		var model=field.models[b.id]
		model.speed=b.v.length()/R.SPEED[b.k]
		model.visible=b.hp>0 and s.visible_to(watch,b)
		model.set_process(model.visible and (overview or focus.distance_to(b.p)<15))
		model.position=field.xyz(b.p,absf(sin(s.elapsed*13))*.12*b.v.length()/5.)
		model.spin=lerp_angle(model.spin,atan2(b.face.x,b.face.y),1.-exp(-28.*dt)) if dt else atan2(b.face.x,b.face.y)
	queue_redraw()
func screen(p,h=0.):
	return get_global_transform_with_canvas().affine_inverse()*a.cam.unproject_position(field.xyz(p,h))
func text(t,p,sz=20,c=Color.WHITE,w=400):
	var pos=p+Vector2(-w*.5,sz*.35)
	draw_string_outline(a.font,pos,str(t),HORIZONTAL_ALIGNMENT_CENTER,w,sz,5,INK)
	draw_string(a.font,pos,str(t),HORIZONTAL_ALIGNMENT_CENTER,w,sz,c)
func orb(p,r,c):
	draw_circle(p+Vector2.DOWN*3,r+2,INK)
	draw_circle(p,r,c)
	draw_arc(p,r*.8,PI,TAU,18,c.lightened(.45),maxf(2,r*.16),true)
func bar(p,w,ratio,c):
	draw_rect(Rect2(p-Vector2(w/2+2,2),Vector2(w+4,12)),INK)
	draw_rect(Rect2(p-Vector2(w/2,0),Vector2(w*clampf(ratio,0,1),8)),c)
func ring(q,r,c):
	var p=screen(q)
	draw_set_transform(p,0,Vector2(1,.865))
	var size_px=r*720/a.cam.size
	if c==Color.GREEN_YELLOW:
		for j in 72:
			var d=Vector2.RIGHT.rotated(TAU*j/72)
			var f=d.rotated(TAU/72)
			draw_colored_polygon(PackedVector2Array([d*maxf(.1,size_px),f*maxf(.1,size_px),f*2800,d*2800]),Color(.39,.92,.03,.33))
	else:draw_circle(Vector2.ZERO,size_px,Color(c,.16))
	draw_arc(Vector2.ZERO,size_px,0,TAU,64,c,3,true)
	draw_set_transform(Vector2.ZERO)
func _draw():
	if not s or not watch or state in ["results","intro"]:return
	if s.mode==0:
		draw_arc(screen(Vector2.ZERO,.22),58,-PI/2,TAU*(1.-s.spawn_time/4.)-PI/2,35,Color("ffdcff"),4,true)
	if s.mode==6:
		for z in s.ZONES:
			var flags=0
			for b in s.actors:
				if b.hp>0 and b.p.distance_to(z)<2.55:flags|=1<<b.team
			ring(z,2.55,[Color.WHITE,Color(TEAM[0]),Color(TEAM[1]),Color.ORANGE][flags])
			if flags==3:text("CONTESTED",screen(z),17)
	if s.mode==4:
		for i in 2:
			var p=screen(s.SAFE[i],2.42)
			bar(p,143,s.scores[i]/30000.,Color(TEAM[i]))
			text(str(s.scores[i]),p-Vector2(0,15))
	if s.mode==3:
		for signum in [-1,1]:text("SCORE" if signum<0 else "DEFEND",screen(Vector2(0,signum*15)),19)
		ring(s.ball,.66,Color.GOLD)
		if s.carrier>=0:text("BALL",screen(s.ball,3.44),17,Color.GOLD)
	if s.survival or s.mode==5:
		ring(Vector2.ZERO,s.radius,Color.GREEN_YELLOW)
		if watch.p.length()>s.radius:
			draw_rect(Rect2(-900,-500,3120,1820),Color(.4,.85,.1,.21))
			text("POISON  •  MOVE IN!",Vector2(640,129),29,Color.GREEN_YELLOW)
	for z in s.zones:ring(z[1],3.4,Color.SPRING_GREEN)
	for c in s.map.crates:
		if s.map.crates[c]<1500:bar(screen(Vector2(c)*s.map.STEP,1.5),62,s.map.crates[c]/1500.,Color.ORANGE)
	for q in s.drops:
		var p=screen(q,.61+.18*sin(s.elapsed*4+q.x))
		orb(p,15,Color.LIME_GREEN if s.survival else Color.MAGENTA)
		text("+" if s.survival else "◆",p,18)
	for i in [1,2]:
		if controls.active.has(i):
			if not controls.active[i].cancel:guide(s.preview(me,controls.direction(i),i==2),i)
	var labels=[]
	for b in s.actors:
		if not field.models[b.id].visible:continue
		var p=screen(b.p)
		if not Rect2(-110,-50,1500,900).has_point(p):continue
		var color=Color("83f849" if b.id==0 else TEAM[b.team])
		if overview:
			draw_circle(p,13,color,false,3)
			continue
		draw_arc(p,30,0,TAU,32,color,4,true)
		if b.shield>0:draw_circle(p-Vector2(0,34),52,Color(.43,.92,1,.31))
		var h=screen(b.p,2.33)
		for previous in labels:
			if absf(previous.x-h.x)<108 and absf(previous.y-h.y)<63:
				h.y=previous.y-64
		labels.append(h)
		bar(h,82,b.hp/float(b.cap),color)
		var count_item=b.bounty if s.mode==7 else b.boost if s.survival else b.gems
		text(b.name+(" • "+str(count_item) if count_item else ""),h-Vector2(0,37),17,color)
		text(b.hp,h-Vector2(0,14),16)
		if b.id==0:
			for j in 3:bar(h+Vector2((j-1)*28,12),25,b.ammo-j,Color.GOLD)
			if emote>0:text("GG!",h-Vector2(0,81),39,Color.GOLD)
			if s.map.tiles.get(s.map.cell(b.p))==3:text("COVER",p+Vector2(0,43),16)
	for shot in s.shots:
		var p=screen(shot.p,.82)
		var tint=Color(R.COLORS[s.actors[shot.id].k]).lightened(.3)
		draw_line(screen(shot.p-shot.dir*.78,.82),p,tint,10,true)
		orb(p,10,tint)
	for fx in effects:
		var e=fx.e
		var p=screen(e[1],1.)
		var t=1.-fx.life/.54
		if e[0] in ["hit","heal"]:
			text(("+" if e[0]=="heal" else "-")+str(e[2]),p-Vector2(0,64+t*58),25,Color.GREEN_YELLOW if e[0]=="heal" else Color("ffcf46"))
		else:
			var tint=Color("ffbd33") if e[3]<0 else Color(R.COLORS[s.actors[e[3]].k]).lightened(.38)
			tint.a=1.-t
			if e[0] in ["burst","punch"]:draw_line(screen(e[2],1),p,tint,27,true)
			draw_arc(p,18+99*t,0,TAU,34,tint,15*(1.-t),true)
			for j in 9:draw_circle(p+Vector2.RIGHT.rotated(j*TAU/9)*122*t,9*(1.-t),tint)
	if overview:return
	if s.training:
		draw_rect(Rect2(10,8,350,48),Color("100c38dc"))
		text("TRAINING   /   NO REWARDS",Vector2(185,32),20,Color("71ffdf"))
	elif state in ["fight","pause"]:
		var point=Vector2.ZERO
		if s.mode==3:point=s.ball
		if s.mode==4:point=s.SAFE[1]
		if s.mode in [0,1,2,3,4,5,6]:
			var target=screen(point)
			var edge=target.clamp(Vector2(82,107),Vector2(1198,605))
			if edge.distance_to(target)>8:
				var arrow=edge.direction_to(target)
				draw_colored_polygon(PackedVector2Array([edge+arrow*23,edge+arrow.rotated(2.4)*18,edge+arrow.rotated(-2.4)*18]),Color.GOLD)
		var sec=maxi(0,ceili(s.clock))
		var middle="%d:%02d"%[floori(sec/60.),sec%60]
		if s.survival:middle=str(s.teams().size())+(" TEAMS" if s.mode==2 else " LEFT")
		elif s.mode==5:middle="R%d  •  "%s.round_no+middle
		elif s.overtime:middle="OT  "+middle
		elif s.leader>=0:middle="HOLD  "+str(ceili(s.countdown))
		draw_rect(Rect2(415,0,450,60),Color("151038df"))
		text(middle,Vector2(640,29),26,Color.GOLD if s.leader>=0 else Color.WHITE)
		for i in 2:
			var val=str(int(s.scores[i]))
			if s.mode in [4,6]:val=str(ceili(s.scores[i]/(300. if s.mode==4 else 1.)))+"%"
			if s.survival:val=["KO "+str(me.kills),"+"+str(me.boost)][i]
			text(val,Vector2(474+i*332,29),27,Color(TEAM[i]))
		text(a.modes[s.mode].to_upper()+"   /   AI",Vector2(177,28),21)
		if lifetime>0:text(feed,Vector2(1071,89),18)
		if me.hp<=0:
			var msg="WATCHING  "+watch.name
			if s.mode not in [1,5] and s.teams().has(0):msg+="   •   RETURN IN "+str(ceili(me.dead))
			text(msg,Vector2(640,646),26)
			return
		if s.quiet>0:text("GOAL!" if s.mode==3 else "ROUND "+str(s.round_no),Vector2(640,262),46,Color.GOLD)
		if s.mode==3 and s.carrier==0:text("AIM TO PASS OR SHOOT",Vector2(640,671),23,Color.GOLD)
	draw_controls()
func guide(g,i):
	var tint=Color("51ffbd") if g.kind=="heal" else Color("ffe357") if i==2 else Color("ecfaff")
	var d=me.p.direction_to(g.end)
	if g.kind in ["heal","area","blast","shot","melee"]:ring(g.end,g.r,tint)
	if d.is_zero_approx():return
	var side=d.orthogonal()
	var width=.15 if g.kind=="blast" else g.r
	var points=PackedVector2Array()
	if g.kind=="cone":
		points.append(screen(me.p))
		for j in 25:points.append(screen(me.p+(g.end-me.p).rotated(g.angle*(j/12.-1.))))
	elif g.kind=="throw":
		for j in 31:
			var t=j/30.
			points.append(screen(me.p.lerp(g.end,t),4*g.height*t*(1.-t)))
		draw_polyline(points,tint,4,true)
		ring(g.end,g.r,tint)
		return
	else:
		for q in [me.p+side*width,g.end+side*width,g.end-side*width,me.p-side*width]:points.append(screen(q))
	draw_colored_polygon(points,Color(tint,.24))
	points.append(points[0])
	draw_polyline(points,Color(tint,.88),2.4,true)
	if g.kind in ["pierce","dash"]:
		ring(me.p,g.r,tint)
		ring(g.end,g.r,tint)
	for side_sign in [-1,1]:
		draw_line(screen(g.end),screen(g.end-d*.42+side*side_sign*.29),tint,4,true)
func draw_controls():
	var c=controls.config
	for i in controls.TITLES.size():
		var p=controls.center(i)
		var r=c.rad[i]*(1.+controls.glow[i]*.075)
		var opacity=c.alpha[i]*(1. if editor else .73+.27*controls.glow[i])
		if i==2 and me.charge>=100:
			for j in 3:draw_circle(p,r+8+j*6+3*sin(s.elapsed*5.),Color(1,.75,.15,opacity*.17))
		var tint=Color(["108cff","ef244b","ffb912" if me.charge==100 or editor else "514879","aa51ec"][i],opacity)
		draw_circle(p,r+5,Color(INK,opacity*.65))
		draw_circle(p,r,tint)
		draw_arc(p,r-3,0,TAU,48,Color(Color.WHITE,opacity*.77),4,true)
		if state in ["edit","tune"] and controls.selected==i:draw_arc(p,r+8,0,TAU,50,Color.GOLD,6,true)
		if i==2 and me.charge:draw_arc(p,r,-PI/2,TAU*me.charge/100.-PI/2,48,Color.GOLD,8,true)
		var q=p+controls.offsets[i]*r*.59
		if i<3:
			draw_circle(q,r*.55,Color(INK,opacity*.5))
			draw_circle(q-Vector2(0,4),r*.5,tint.lightened(.25))
		if i==1:
			draw_circle(q,r*.29,Color.WHITE,false,5,true)
			for j in 4:draw_line(q+Vector2.RIGHT.rotated(j*PI/2)*r*.19,q+Vector2.RIGHT.rotated(j*PI/2)*r*.4,Color.WHITE,4)
		if i==2:text("★" if me.charge==100 else str(me.charge)+"%",q,int(r*.38))
		if i==3:text(":D",q,int(r*.72))
		if state=="edit":text(controls.TITLES[i],p,18)
	if state=="edit":text("Drag any control  •  Select and tune",Vector2(640,670),22)
