extends Node
const PAGES=["Season","Passes","Season Quests","Sky Studio","Locker"]
const LOOKS=["Solar PIP","Polar PIP","Aurora PIP"]
const HUES=["ff9724","20b0f2","cb44ee"]
const ICONS=["Comet Icon","Solar Icon","Aurora Icon"]
const TITLES=["Sky Scout","Sun Chaser","Light Rider"]
var a
var cfg
var state={xp=0,plan=0,active=false,taken=[],bonus=0,progress=[]}
var enabled=false
var stamp=0
var http=HTTPRequest.new()
var busy=false
var request={}
var match_view
var tier=0
var xp=0
var step=0
var extra=0
var plus=false
var variant=0
var clock
var model
var frame
var rainbow
var drag=-1
var speed=0.
var scroll
var content
var first=-100
var finger=-1
var origin=Vector2.ZERO
var moving=false
var slide=0.0
var last_ms=0
var subpixel=0.
var offset=-1
func _ready():
	a=get_parent()
	cfg=JSON.parse_string(FileAccess.get_file_as_string("res://season.json"))
	add_child(http)
	http.timeout=25
	http.request_completed.connect(receive)
func wallet(d):
	if not d.has("pass_config") or not d.get("test_wallet",false):
		enabled=false
		return
	cfg=d.pass_config
	enabled=true
	a.data.cosmetics=d.wallet.get("unlocks",[])
	if state.get("id",cfg.id)!=cfg.id:
		stamp=0
		state={xp=0,plan=0,active=false,taken=[],bonus=0,progress=[]}
		if a.data.get("pass_pending",{}).get("id","")!=cfg.id:a.data.erase("pass_pending")
	if not busy and (stamp==0 or a.data.has("pass_pending")):refresh()
func owned(x):return x in a.data.get("cosmetics",[])
func style(i):
	var skin=a.data.get("sky_skin","")
	if i==0 and skin in LOOKS and owned(skin):return 2+LOOKS.find(skin)
	return a.shop.equipped(i)
func refresh():
	if not enabled:
		a.toast("Preview only • no season activated on this server")
		return
	send(a.data.get("pass_pending",{action="read",id=cfg.id}))
func send(b):
	if busy or not enabled or not a.session:return
	request=b
	if b.action!="read" and not b.has("nonce"):
		b.nonce=Crypto.new().generate_random_bytes(16).hex_encode()
		if b.action!="begin":
			a.data.pass_pending=b
			if not a.save():
				a.toast("Storage unavailable")
				return
	busy=true
	if http.request("https://nova-pass-061-stage.parshuram843121.workers.dev/"+"season",["Content-Type: application/json","Authorization: Bearer "+a.session.access],HTTPClient.METHOD_POST,JSON.stringify(b))!=OK:
		busy=false
		a.toast("Offline • Sync to retry")
func receive(result,code,_headers,body):
	busy=false
	if result!=OK or code in [401,429] or code>=500:
		a.toast("Pass offline • Sync to retry")
		return
	var d=JSON.parse_string(body.get_string_from_utf8())
	if not d is Dictionary:return
	if d.get("error")=="stale":
		a.toast("Wallet changed • Sync to retry")
		return
	a.data.erase("pass_pending")
	if code==202 or d.get("error")=="verifying":
		state.verifying=true
		a.save()
		a.toast("Replay queued • SYNC in NOVA Pass before next match")
		return
	if code!=200 or d.get("id")!=cfg.id:
		a.save()
		a.toast("Pass request declined • Refresh")
		return
	state=d
	state.taken=d.taken.map(func(x):return int(x))
	stamp=Time.get_ticks_msec()
	a.data.cosmetics=d.unlocks
	a.save()
	if request.action=="begin" and is_instance_valid(match_view) and d.has("ticket"):match_view.ticket=d.ticket
	if request.action!="begin" and (d.awards.size() or d.get("replay",false) or request.action=="read"):
		if not a.shop.busy:
			a.shop.sync()
			if a.shop.busy:
				await a.shop.request.request_completed
				await get_tree().process_frame
	if a.history.back() in PAGES:
		if is_instance_valid(scroll) and request.action!="read":offset=scroll.scroll_horizontal
		a.show_page()
		if d.awards.size():
			a.sound("pick")
			var coins=0
			var gems=0
			var cosmetics=0
			for item in d.awards:
				if item.ends_with("Coins"):coins+=item.to_int()
				elif item.ends_with("Box"):coins+=300 if item=="Nova Box" else 950
				elif item.ends_with("Gems"):gems+=item.to_int()
				else:cosmetics+=1
			var msg=d.awards[0] if d.awards.size()==1 else "%d rewards   •   +%d Coins"%[d.awards.size(),coins]
			if d.awards.size()>1 and gems:msg+="   •   +%d Gems"%gems
			if d.awards.size()>1 and cosmetics:msg+="   •   +%d cosmetics"%cosmetics
			a.toast(msg)
			if is_instance_valid(a.notice):
				a.notice.scale=Vector2.ONE*.65
				a.notice.create_tween().tween_property(a.notice,"scale",Vector2.ONE,.3).set_trans(Tween.TRANS_BACK)
func activate(plan):
	if enabled and state.active and not busy and not a.data.has("pass_pending"):
		send({action="activate",plan=plan,id=cfg.id})
func begin(v):
	if state.get("verifying",false):
		a.toast("Previous replay pending • SYNC in Pass")
		return false
	if not enabled or not state.active or busy or a.data.has("pass_pending"):return false
	match_view=v
	send({action="begin",id=cfg.id,hero=v.me.k,mode=v.s.mode,skill=v.s.difficulty})
	return busy
func finish(v):
	if v.ticket=="" or busy or v.trace.size()<3 or v.trace.size()>6400:
		a.toast("No season XP • match could not be verified")
		return
	send({action="finish",id=cfg.id,ticket=v.ticket,inputs=v.trace})
func claim(key=null):
	if busy:return
	if a.data.has("pass_pending"):
		refresh()
		return
	if key==null:send({action="all",id=cfg.id})
	else:send({action="claim",id=cfg.id,key=key})
func measure():
	tier=0
	xp=int(state.xp)
	for row in cfg.tiers:
		step=int(row[0])
		if xp<step:break
		xp-=step
		tier+=1
	extra=0
	if tier==cfg.tiers.size():
		step=int(cfg.bonusXP)
		extra=floori(float(xp)/step)
		xp%=step
func remaining():
	if not enabled or not stamp:return "PREVIEW   /   %d DAYS"%cfg.days
	if state.now<cfg.start:return "NOT STARTED"
	var left=maxi(0,int(state.end-state.now)-(Time.get_ticks_msec()-stamp)/1000)
	if not left:return "SEASON ENDED"
	return "TEST   /   %dd %02dh %02dm"%[left/86400,left/3600%24,left/60%60]
func text(p,msg,x,y,w,h,size=24,c="ffffff"):
	return a.label(p,msg,x,y,w,h,size,c,true)
func rect(p,x,y,w,h,c):
	var r=a.place(ColorRect.new(),p,x,y,w,h)
	r.color=Color(c)
	return r
func draw(n):
	scroll=null
	model=null
	frame=null
	finger=-1
	drag=-1
	slide=0.
	speed=0.
	rainbow=null
	measure()
	var p=a.page
	a.passport.gradient(p,-1500,-900,4300,2400,"300474","b900cb")
	var art=a.place(TextureRect.new(),p,0,0,1280,720)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.texture=load("res://"+cfg.art+".png")
	art.modulate=Color(.75,.42,1,.46)
	for j in 12:
		var spark=a.pic(p,"crystal",j*118-60,103+j*89%490,112)
		spark.modulate.a=.11
	rect(p,-1300,0,3900,94,"140f42ee")
	a.button("‹ BACK",18,18,125,56,a.cyan,a.back,24)
	a.pic(p,"pass",152,0,91)
	text(p,cfg.name.to_upper(),236,3,224,50,32,"ffdb48")
	clock=text(p,remaining(),221,51,251,32,18,"9afcff")
	var bar=a.tile(485,17,374,56,a.ink)
	rect(bar,12,11,maxf(1,350.*xp/step),31,"2461bc")
	text(bar,"TIER %d   /   %d   •   %d / %d XP"%[tier,cfg.tiers.size(),xp,step],2,1,370,49,21)
	a.tile(908,20,164,50,a.ink)
	a.pic(p,"gem",883,13,60)
	text(p,a.data.gems,949,14,114,55)
	a.button("HOME",1110,18,145,56,a.violet,a.library.home,24)
	match n:
		"Season":track()
		"Passes":compare()
		"Season Quests":quests()
		"Sky Studio":studio()
		"Locker":locker()
func figure(x,y,w,h):
	var p=a.page
	var holder=a.place(Control.new(),p,x,y,w,h)
	holder.clip_contents=true
	for j in 17:
		var ray=rect(holder,w*.5,h*.48,20,h,"ffffff18")
		ray.rotation=j*TAU/17
	var light=a.pic(holder,"crystal",(w-h*.82)/2,h*.07,h*.82)
	light.modulate.a=.38
	light.pivot_offset=light.size/2
	var pulse=light.create_tween().set_loops()
	pulse.tween_property(light,"scale",Vector2.ONE*1.09,1.3)
	pulse.tween_property(light,"scale",Vector2.ONE,1.3)
	frame=a.place(SubViewportContainer.new(),holder,0,0,w,h)
	var view=SubViewport.new()
	view.size=Vector2i(w,h)
	view.transparent_bg=true
	view.own_world_3d=true
	frame.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=5.25
	cam.position=Vector3(0,3.2,10)
	cam.look_at(Vector3(0,2.27,0))
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.48
	cam.environment=env
	for j in 2:
		var key=DirectionalLight3D.new()
		key.light_energy=.72
		view.add_child(key)
		key.rotation_degrees=[Vector3(-32,-30,0),Vector3(-20,155,0)][j]
		if j:key.light_color=Color("b4efff")
	a.hero.display(0,2+variant)
	model=a.Hero.new()
	model.prototype=a.hero.body
	model.index=0
	model.spin=.17
	view.add_child(model)
func shift(i):
	variant=posmod(variant+i,3)
	if is_instance_valid(scroll):offset=scroll.scroll_horizontal
	a.show_page()
func track():
	var p=a.page
	rect(p,0,94,305,626,"210952a8")
	text(p,"SEASON EXCLUSIVE",2,104,300,39,22,"ffda55")
	figure(4,148,294,334)
	a.button("‹",14,479,49,51,a.violet,shift.bind(-1),33)
	text(p,LOOKS[variant].to_upper(),62,474,181,57,25)
	a.button("›",243,479,49,51,a.violet,shift.bind(1),33)
	a.button("3D PREVIEW",33,548,238,50,a.cyan,a.go.bind("Sky Studio"),22)
	a.button("COMPARE",25,621,254,70,a.yellow,a.go.bind("Passes"),31)
	a.button("NOVA PASS",319,111,230,50,a.violet if plus else a.yellow,toggle.bind(false),24)
	rainbow=a.button("PASS PLUS",568,111,236,50,a.violet if not plus else "d146de",toggle.bind(true),24)
	text(p,["FREE PASS","PASS ACTIVE","PLUS ACTIVE"][int(state.plan)],827,109,207,55,21,"a3ffda")
	if enabled:a.button("SYNC",1076,111,168,50,a.cyan,refresh,23)
	else:text(p,"COMING SOON",1040,109,232,54,22,"ffe981")
	scroll=a.place(ScrollContainer.new(),p,313,176,948,433)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content=Control.new()
	scroll.add_child(content)
	content.custom_minimum_size=Vector2(188*(cfg.tiers.size()+1)+12,414)
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect(content,0,193,content.custom_minimum_size.x,30,"140d42")
	rect(content,0,199,tier*188,17,"ffc02b")
	var x=offset if offset>=0 else maxi(0,(tier-1)*188)
	offset=-1
	first=-100
	populate(x)
	scroll.set_deferred("scroll_horizontal",x)
	scroll.get_h_scroll_bar().value_changed.connect(populate)
	a.button("QUESTS",326,629,195,61,a.cyan,a.go.bind("Season Quests"),24)
	a.button("LOCKER",543,629,175,61,a.violet,a.go.bind("Locker"),23)
	text(p,"NEXT   %d"%(tier+1) if tier<cfg.tiers.size() else "BONUS",728,629,145,61,20)
	var any=extra>state.bonus
	for i in tier:
		for t in int(state.plan)+1:
			if not state.taken.has(i*3+t):any=true
	if any and state.active:a.button("CLAIM ALL",885,624,361,69,a.mint,claim,30)
	else:text(a.tile(885,624,361,69,a.navy),"NO CLAIMS" if enabled else "PREVIEW ONLY",0,0,361,65,25)
func toggle(value):
	plus=value
	offset=scroll.scroll_horizontal
	a.show_page()
func populate(x):
	var start=maxi(0,floori(x/188.)-1)
	if start==first:return
	first=start
	for b in content.get_children():
		if b.has_meta("tier") and (b.get_meta("tier")<start or b.get_meta("tier")>=start+8):
			content.remove_child(b)
			b.queue_free()
	for i in range(start,mini(start+8,cfg.tiers.size()+1)):
		if content.has_node("tier"+str(i)):continue
		var col=a.place(Control.new(),content,8+188*i,0,174,414)
		col.name="tier"+str(i)
		col.set_meta("tier",i)
		var bar=a.passport.box(col,46,183,82,48,a.yellow if tier>i else a.navy)
		text(bar,i+1 if i<cfg.tiers.size() else "+",0,0,82,43,27)
		if i==cfg.tiers.size():
			reward_card(col,i,-1,cfg.bonus[int(state.bonus)%cfg.bonus.size()],6)
			text(col,"REPEAT",0,253,174,47,25,"ffde63")
			text(col,"%d XP"%cfg.bonusXP,0,303,174,47)
		else:
			var t=2 if plus else 1
			reward_card(col,i,t,cfg.tiers[i][1+t],6)
			reward_card(col,i,0,cfg.tiers[i][1],244)
func reward_card(col,i,t,name,y):
	var k=i*3+t if t>=0 else -1-int(state.bonus)
	var done=k in state.taken
	var can=state.active and (i<tier if t>=0 else extra>state.bonus) and state.plan>=t and not done
	var color=["0582ce","ea8a16","c144dd","05ad8c"][t]
	var b=a.passport.box(col,0,y,171,164,color if not done else "375083",claim.bind(k) if can else null,str(k))
	var icon="coin"
	if "Gems" in name:icon="gem"
	elif "Box" in name:icon="box0" if name=="Nova Box" else "box1"
	elif name in LOOKS:icon="portrait0"
	elif name in ICONS:icon=["crystal","pass","bounty"][ICONS.find(name)]
	elif not "Coins" in name:icon="crown"
	a.pic(b,icon,37,1,96)
	if t==0:
		var free=rect(b,5,7,51,22,"132570")
		text(free,"FREE",0,0,51,21,14,"9afaff")
	text(b,name,0,87,171,33,20)
	var flag="CLAIMED" if done else ("CLAIM" if can else ("PASS LOCK" if t>state.plan else "LOCKED"))
	var ribbon=rect(b,6,121,158,31,"008f5b" if can else "171744")
	text(ribbon,flag,0,0,158,29,17,"90ffca" if done or can else "ffffff")
	if "Box" in name:text(b,"300 Coins" if icon=="box0" else "950 Coins",54,54,118,31,16,"ffe967")
func compare():
	var p=a.page
	figure(465,131,350,423)
	text(p,LOOKS[variant].to_upper(),450,544,380,46,30)
	a.button("PREVIEW",520,602,240,62,a.cyan,a.go.bind("Sky Studio"),26)
	for i in 2:
		var x=32+792*i
		var b=a.tile(x,134,422,533,"ca7318" if not i else "8039be")
		if i:rainbow=b
		text(b,["NOVA PASS","NOVA PASS PLUS"][i],0,10,422,62,37,"fff198")
		a.pic(b,"pass",142,76,137)
		var benefits=["Includes Free + premium quests","11,750 Coins  •  25 Gems","Solar PIP  /  Solar icon","Sun Chaser title","5 Nova + 6 Ultra Boxes"] if not i else ["Everything in Pass + 20% XP","13,510 Coins  •  35 Gems","Aurora + Polar PIP","Glow, icon + Light Rider title","7 Nova + 6 Ultra Boxes"]
		for j in 5:text(b,benefits[j],6,214+j*38,410,36,21)
		text(b,"Total Coins include fixed boxes",0,406,422,32,17,"ffe8ac")
		if enabled and state.active and state.plan<=i:
			a.button("QA • ACTIVATE FREE OF CHARGE",x+20,584,381,58,a.cyan,activate.bind(i+1),18)
			continue
		var off=rect(b,20,450,381,58,"190f45")
		text(off,"ACTIVE" if state.plan>i else "INR %d   /   COMING SOON"%cfg.prices[i],0,0,381,58,22)
func quests():
	for j in cfg.quests.size():
		var q=cfg.quests[j]
		var b=a.tile(65,114+71*j,1150,60,a.navy)
		a.pic(b,["ball","cup","knockout","team","portrait0","crystal","pass"][j],13,1,52)
		text(b,q[0].to_upper(),70,0,195,54,22,"ffdd56")
		text(b,q[1],262,0,319,54,22)
		var done=0 if state.progress.is_empty() else int(state.progress[j])
		var meter=rect(b,606,10,255,36,"0e1438")
		rect(meter,0,0,255.*done/q[3],36,"00a578")
		text(meter,"%d / %d"%[done,q[3]],0,0,255,36,19)
		text(b,"PASS LOCK" if q[0]=="premium" and not state.plan else ("EARNED" if done>=q[3] else "+%d XP"%q[4]),869,0,270,54,22,"92ffcf")
	text(a.page,"Verified matches only    •    70 XP per battle   /   100 per victory    •    Quest XP is automatic",50,612,1180,44,20)
	text(a.page,"STAGING" if enabled else "PREVIEW   •   XP unavailable on this server",100,660,1080,41,19,"ffdd55")
func studio():
	figure(265,96,750,512)
	a.button("‹",95,301,106,100,a.violet,shift.bind(-1),63)
	a.button("›",1082,301,106,100,a.violet,shift.bind(1),63)
	text(a.page,LOOKS[variant].to_upper(),350,596,580,66,44,"ffdd4b")
	text(a.page,"DRAG TO ROTATE    /    "+("OWNED" if owned(LOOKS[variant]) else "SEASON EXCLUSIVE"),200,664,880,42,20)
func locker():
	text(a.page,"SEASON LOCKER",100,108,1080,58,38,"ffdd42")
	var all=LOOKS+ICONS+TITLES+["Aurora Glow"]
	for i in 10:
		var x=35+i%5*246
		var y=183+211*floori(i/5.)
		var name=all[i]
		var have=owned(name)
		var slot=["sky_skin","sky_icon","sky_title","sky_effect"][i/3]
		var equipped=a.data.get(slot,"")==name
		var b=a.tile(x,y,224,185,HUES[i%3] if have else a.navy,equip.bind(slot,name) if have else null,name)
		a.pic(b,["portrait0","portrait0","portrait0","crystal","pass","bounty","crown","crown","crown","zone"][i],60,2,102)
		text(b,name,0,98,224,36,22)
		text(b,("REMOVE" if equipped else "EQUIP") if have else "LOCKED",0,137,224,34,19,"91ffdb")
	a.button("PREVIEW SKINS",422,615,436,69,a.cyan,a.go.bind("Sky Studio"),26)
func equip(slot,name):
	if not owned(name):return
	a.data[slot]="" if a.data.get(slot,"")==name else name
	a.save()
	a.show_page()
func avatar():
	var icon=a.data.get("sky_icon","")
	return ["crystal","pass","bounty"][ICONS.find(icon)] if icon in ICONS and owned(icon) else a.avatars[a.data.avatar]
func route(e):
	if is_instance_valid(frame) and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		if e is InputEventScreenTouch and e.pressed and drag<0 and frame.get_global_rect().has_point(e.position):
			drag=e.index
			speed=0.
			return true
		if e.index==drag:
			if e is InputEventScreenDrag:
				var d=e.relative.x*.016/a.ui.scale.x
				model.spin+=d
				speed=clampf(d*12,-7,7)
			else:drag=-1
			return true
	if not is_instance_valid(scroll):return false
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:
		return finger>=0 or scroll.get_global_rect().has_point(e.position)
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
	var now=Time.get_ticks_msec()
	if e is InputEventScreenTouch and e.pressed:
		if not scroll.get_global_rect().has_point(e.position):return false
		if finger!=-1:return true
		finger=e.index
		origin=e.position
		slide=0.
		subpixel=0.
		moving=false
		last_ms=now
		return true
	if finger!=e.index:return false
	if e is InputEventScreenDrag:
		if origin.distance_to(e.position)>10*a.ui.scale.x:moving=true
		if moving:
			var amount=-e.relative.x/a.ui.scale.x
			scroll.scroll_horizontal+=roundi(amount)
			slide=clampf(amount/clampf((now-last_ms)*.001,.012,.09),-1650,1650)
			last_ms=now
		return true
	finger=-1
	if now-last_ms>90:slide=0
	if not moving and not e.canceled and origin.distance_to(e.position)<12*a.ui.scale.x:
		for b in content.find_children("*","Button",true,false):
			if b is Button and b.has_meta("action") and b.get_global_rect().has_point(e.position):
				b.pressed.emit()
				break
	return true
func _process(dt):
	if a.history.back() not in PAGES:return
	if is_instance_valid(clock):
		clock.text=remaining()
		if enabled and stamp and state.active and clock.text=="SEASON ENDED" and not busy:
			state.active=false
			refresh()
	if is_instance_valid(rainbow):
		rainbow.paint=Color.from_hsv(.78+.12*sin(Time.get_ticks_msec()*.002),.69,.94).to_html(false)
		rainbow.queue_redraw()
	if is_instance_valid(model) and drag<0 and abs(speed)>.001:
		model.spin+=speed*dt
		speed*=exp(-5*dt)
	if finger!=-1 or not is_instance_valid(scroll) or abs(slide)<5:return
	subpixel+=slide*dt
	scroll.scroll_horizontal+=int(subpixel)
	subpixel-=int(subpixel)
	slide*=exp(-7*dt)
