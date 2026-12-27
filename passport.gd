extends Node
const Record=preload("res://record.gd")
const R=preload("res://roster.gd")
const INKS=["ffffff","ffd746","54ffeb","ff92c9","b8fb51","ccaaff"]
const BG=["1261dd","7232d0","097f89","c52b64"]
const TITLES=["Star Pilot","Sky Rider","Nova Ace","Trailblazer"]
const MARKS=["","crew","cup","knockout","crown","ranks"]
const TASKS=["Empty","First battle","First win","10 KOs","3 win streak","Own all five"]
var a
var draft
var scroll
var card
var editor
var tag=""
var stats
var http=HTTPRequest.new()
var enabled=false
var pending=false
var conflict
var sent
func setup():
	if not a.data.has("stats") and FileAccess.file_exists(a.profile_path):
		a.data.profile_dirty=true
		# Keep rollback data within the same account file and deletion lifecycle.
		a.config.set_value("recovery","pre050",a.data.duplicate(true))
	Record.init(a.data)
	stats=a.data.stats
	if a.session and "uid" in a.session:tag=Record.tag(a.session.uid)
	http.timeout=8
	add_child(http)
	http.request_completed.connect(response)
func available():
	return [true,stats.total>0,stats.wins.reduce(sum,0)>0,stats.kills>=10,stats.best>=3,owned().size()==5]
func sum(x,y):return x+y
func owned():return R.NAMES.filter(func(n):return a.data.roster[n].power>0)
func skins():return a.data.get("suits",[])+a.data.get("equipped",[])
func clean(c):
	if c.favorite not in owned():c.favorite="PIP"
	if R.NAMES.find(c.favorite) not in skins():c.suit=false
	for i in 2:
		if not available()[c.badges[i]]:c.badges[i]=0
	return c
func gradient(p,x,y,w,h,top,bottom):
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color(top),Color(bottom)])
	tex.fill_to=Vector2(.28,1)
	var r=a.place(TextureRect.new(),p,x,y,w,h)
	r.texture=tex
	return r
func box(p,x,y,w,h,c,cb=null,id=""):
	var b=a.tile(x,y,w,h,c,cb,id)
	if p!=a.page:b.reparent(p,false)
	return b
func txt(p,v,x,y,w,h,size=23,c="ffffff"):
	return a.label(p,v,x,y,w,h,size,c,true)
func render(n):
	finger=-1
	slide=0.0
	scroll=null
	var p=a.page
	var d=a.data
	gradient(p,-1500,-100,4300,930,"126bea","2d116e")
	gradient(p,-1100,0,1616,720,"00aff8","2543c6")
	for j in 8:
		var star=a.pic(p,"crystal",30+j*175,80+(j*143)%460,132)
		star.modulate.a=.065
	a.button("‹ BACK",22,16,133,53,a.cyan,a.back,24)
	txt(p,"PLAYER PROFILE" if n=="Profile" else ("BATTLE CARD" if n=="Customize" else "SHARE PROFILE"),162,8,925,67,41,"ffde45")
	a.button("HOME",1120,16,137,53,a.violet,a.library.home,24)
	if n=="Share":
		share()
		return
	if n=="Profile":draft={card=d.card.duplicate(true),player=d.player,avatar=d.avatar}
	clean(draft.card)
	left()
	if n=="Customize":customize()
	else:overview()
	if conflict!=null and n=="Profile":
		box(p,540,410,700,184,a.ink)
		txt(p,"PROFILE CONFLICT   /   BOTH COPIES WILL BE BACKED UP",551,425,670,51,20)
		a.button("KEEP DEVICE",566,490,300,69,a.cyan,resolve.bind(true),23)
		a.button("USE CLOUD",893,490,310,69,a.violet,resolve.bind(false),23)
func left():
	var p=a.page
	var d=a.data
	var edit=a.history.back()=="Customize"
	var av=box(p,35,100,116,113,a.navy)
	a.pic(av,a.avatars[draft.avatar] if edit else a.season_ui.avatar(),7,4,101)
	txt(p,"LV %d   •   %d XP"%[d.level,d.xp],11,215,168,34,17,"ffed91")
	txt(p,draft.player,158,83,331,59,36,INKS[draft.card.color])
	txt(p,"NOVA ID   •   "+("SIGNED IN" if tag else "OFFLINE"),159,136,328,32,19,"82ffde")
	if tag:
		a.label(p,tag,150,166,348,30,17)
		a.button("COPY TAG",181,202,173,42,a.navy,copy_tag,18)
		a.button("QR",368,202,98,42,a.violet,a.go.bind("Share"),20)
	card=a.place(Control.new(),p,35,268,430,337)
	preview()
	a.button("SAVE PROFILE" if edit else "CUSTOMIZE",54,625,394,65,a.mint if edit else a.yellow,commit if edit else begin,31)
func copy_tag():
	DisplayServer.clipboard_set(tag)
	a.toast("Player tag copied")
func begin():
	a.go("Customize")
func preview():
	var c=draft.card
	var i=R.NAMES.find(c.favorite)
	var bg=BG[c.scene]
	box(card,0,0,430,337,"131439")
	var art=gradient(card,9,7,412,318,Color(bg).lightened(.3).to_html(false),bg)
	art.clip_contents=true
	for j in 15:
		var ray=a.place(ColorRect.new(),art,206,178,35,300)
		ray.rotation=j*TAU/15
		ray.color=Color(1,1,1,.085)
	var glow=a.pic(art,"crystal",62,6,283)
	glow.modulate.a=.22
	var frame=a.place(SubViewportContainer.new(),card,9,7,412,273)
	var view=SubViewport.new()
	view.size=Vector2i(412,273)
	view.own_world_3d=true
	view.transparent_bg=true
	frame.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.45
	cam.position=Vector3(0,3,10)
	cam.look_at(Vector3(0,1.98,0))
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.65
	cam.environment=env
	for j in 2:
		var key=DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees=[Vector3(-32,-30,0),Vector3(-20,155,0)][j]
		if j:key.light_color=Color("74e3ff")
	a.hero.display(i,c.suit)
	var actor=a.Hero.new()
	actor.prototype=a.hero.body
	actor.index=i
	actor.spin=.16
	view.add_child(actor)
	var rank=box(card,17,17,103,51,R.COLORS[i])
	txt(rank,"PWR "+str(a.data.roster[c.favorite].power),0,0,103,46,22)
	txt(card,c.favorite,285,12,137,40,24)
	var bar=box(card,4,267,421,64,"121437")
	txt(bar,draft.player,7,1,255,36,26,INKS[c.color]).set_meta("player",true)
	var title=a.data.get("sky_title","")
	if not a.season_ui.owned(title):title=TITLES[c.title]
	if a.data.get("sky_effect","")=="Aurora Glow" and a.season_ui.owned("Aurora Glow"):
		var pulse=art.create_tween().set_loops()
		pulse.tween_property(art,"modulate",Color("ffa8ff"),.85)
		pulse.tween_property(art,"modulate",Color("90ffff"),.85)
	txt(bar,title.to_upper(),7,32,255,23,16,"ffe274")
	for j in 2:
		var b=box(bar,282+j*68,5,52,50,a.violet)
		if c.badges[j]:a.pic(b,MARKS[c.badges[j]],2,0,48)
		else:txt(b,"+",0,0,52,46,30)
func overview():
	var d=a.data
	stats.peak=maxi(stats.peak,d.cups)
	scroll=a.place(ScrollContainer.new(),a.page,527,85,739,622)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=10
	var p=Control.new()
	scroll.add_child(p)
	p.custom_minimum_size=Vector2(712,1330)
	p.mouse_filter=Control.MOUSE_FILTER_PASS
	var road=box(p,10,7,367,150,"2545a5")
	a.pic(road,"cup",12,12,91)
	txt(road,"TROPHY ROAD",91,6,261,38,24,"ffdd56")
	txt(road,"%d   /   BEST  %d"%[d.cups,stats.peak],93,44,260,46,26)
	var next=(floori(d.cups/100.)+1)*100
	var bar=a.place(ColorRect.new(),road,26,100,314,12)
	bar.color=Color(a.ink)
	a.place(ColorRect.new(),bar,0,0,314*(d.cups%100)/100.,12).color=Color(a.yellow)
	txt(road,"NEXT MARK   "+str(next),0,113,367,30,17)
	var rank=box(p,395,7,310,150,"5234ac")
	a.pic(rank,"ranks",9,24,86)
	txt(rank,"RANKED",88,8,205,41,26,"ffdd56")
	txt(rank,"UNRANKED",88,51,205,39,23)
	txt(rank,"BEST  /  UNRANKED",79,96,222,32,17,"b4c7ff")
	var area=box(p,10,179,695,269,"141b55")
	txt(area,"BRAWLERS",9,2,183,46,26)
	txt(area,"%d / 5   OWNED"%owned().size(),456,3,230,44,23,"73fbea")
	for i in 5:
		var n=R.NAMES[i]
		var row=d.roster[n]
		var b=box(area,16+i*134,52,124,195,R.COLORS[i],a.go.bind(n) if row.power else null,n)
		var fancy=a.shop.equipped(i)
		a.pic(b,("skin" if fancy else "portrait")+str(i),5,0,114)
		txt(b,n,0,85,124,35,22)
		txt(b,R.RARITY[i],0,117,124,22,16)
		if row.power:
			a.pic(b,"cup",19,139,24)
			txt(b,row.cups,43,137,57,29,18)
			txt(b,a.shop.SKINS[i].split(" ")[0] if fancy else "Default",0,162,124,22,15,"beffff")
		else:
			txt(b,"LOCKED",0,140,124,38,18,"efeeff")
			b.modulate=Color(.69,.72,.86)
	txt(p,"OFFLINE   /   AI BATTLES",12,460,370,51,27)
	txt(p,"ONLINE   •   UNAVAILABLE",393,464,310,43,19,"b2c9ff")
	var s=stats
	var wins=s.wins.reduce(sum,0)
	var most=R.NAMES[s.plays.find(s.plays.max())] if s.total else "—"
	var values=[s.total,wins,s.lost,"%d%%"%roundi(100.*wins/maxi(1,s.total)),s.wins[1],wins-s.wins[1],s.kills,s.best,most,d.card.favorite,s.total-wins-s.lost]
	for j in 11:
		var b=box(p,12+j%4*177,521+floori(j/4.)*92,161,78,"272e81")
		txt(b,["BATTLES","VICTORIES","DEFEATS","WIN RATE","SOLO WINS","TEAM WINS","KOs","BEST STREAK","MOST PLAYED","FAVORITE","DRAWS"][j],0,4,161,27,17,"9fdaff")
		txt(b,values[j],0,29,161,42,27)
	txt(p,"WINS BY MODE",10,798,699,43,26,"ffe577")
	for i in 8:
		var r=box(p,11+i%2*354,848+floori(i/2.)*55,336,45,a.colors[i])
		a.pic(r,a.art[i],4,0,42)
		txt(r,a.modes[i],41,0,219,40,20)
		txt(r,s.wins[i],254,0,75,40,23)
	var club=box(p,10,1081,694,66,a.navy)
	a.pic(club,"club",25,0,58)
	txt(club,"NOT IN A CLUB",100,0,520,61,24)
	txt(p,"ACHIEVEMENTS",10,1156,700,40,24)
	for j in range(1,6):
		var b=box(p,12+(j-1)*140,1207,126,96,a.violet if available()[j] else a.navy)
		a.pic(b,MARKS[j],35,2,53)
		txt(b,TASKS[j],0,54,126,30,16)
		if not available()[j]:b.modulate=Color(.55,.6,.75)
func customize():
	var c=draft.card
	var p=a.page
	box(p,525,92,723,601,"1c2066")
	a.edit=a.place(LineEdit.new(),p,554,116,342,62)
	a.edit.mouse_filter=Control.MOUSE_FILTER_STOP
	a.edit.max_length=10
	a.edit.add_theme_font_override("font",a.font)
	a.edit.add_theme_font_size_override("font_size",27)
	a.edit.text=draft.player
	a.edit.text_changed.connect(rename_preview)
	for i in 4:
		if i==2 and not a.data.skin:continue
		var b=box(p,923+i*76,115,63,62,a.yellow if draft.avatar==i else a.violet,change.bind("avatar",i),a.avatars[i])
		a.pic(b,a.avatars[i],4,1,55)
	txt(p,"NAME COLOR",543,197,178,50,21)
	for j in INKS.size():
		var b=box(p,750+76*j,201,58,42,INKS[j],change.bind("color",j),"color"+str(j))
		if j==c.color:txt(b,"•",0,-4,58,42,28)
	var suits=R.NAMES.find(c.favorite) in skins()
	var rows=[["FAVORITE",c.favorite,"favorite"],["SKIN",a.shop.SKINS[R.NAMES.find(c.favorite)] if c.suit else ("Default" if suits else "Default  /  only"),"suit"],["BACKGROUND",["Skyline","Nebula","Reef","Solar"][c.scene],"scene"],["TITLE",TITLES[c.title],"title"],["BADGE 1",TASKS[c.badges[0]],"slot0"],["BADGE 2",TASKS[c.badges[1]],"slot1"]]
	for j in 6:
		var row=rows[j]
		var y=265+57*j
		txt(p,row[0],538,y,211,43,20,"b6dfff")
		var b=box(p,829,y,310,42,"304296")
		txt(b,row[1],0,0,310,39,20)
		if j==1 and not suits or j==0 and owned().size()==1:continue
		for step in [-1,1]:
			a.button("‹" if step<0 else "›",757 if step<0 else 1156,y,54,42,a.cyan,change.bind(row[2],step),30).set_meta("action",row[2]+str(step))
	a.button("RESET LOOK",555,622,196,48,"c92e62",change.bind("reset",0),20)
	txt(p,"Only unlocked items are selectable",757,619,481,54,19,"92ffea")
func rename_preview(n):
	draft.player=n
	for l in card.find_children("*","Label",true,false):
		if l.has_meta("player"):l.text=n
func change(key,v):
	draft.player=a.edit.text
	var c=draft.card
	match key:
		"avatar":draft.avatar=v
		"favorite":
			var names=owned()
			c.favorite=names[posmod(names.find(c.favorite)+v,names.size())]
			c.suit=a.shop.equipped(R.NAMES.find(c.favorite))
		"suit":c.suit=not c.suit
		"scene","title":c[key]=posmod(c[key]+v,4)
		"color":c.color=v
		"reset":
			draft.card=Record.DEFAULT.duplicate(true)
			draft.avatar=3
		_:
			var slot=int(key.right(1))
			for j in 6:
				var i=posmod(c.badges[slot]+v,6)
				c.badges[slot]=i
				if not i or (available()[i] and i!=c.badges[1-slot]):break
	a.show_page()
func commit():
	var n=a.edit.text.strip_edges()
	if not Record.valid(n):
		a.toast("Choose a suitable name • 2–10 letters or digits")
		return
	if draft.avatar==2 and not a.data.skin and a.data.avatar!=2:return
	var previous=snapshot()
	a.data.player=n
	a.data.avatar=draft.avatar
	a.data.card=clean(draft.card).duplicate(true)
	a.data.profile_dirty=true
	if not a.save():
		a.data.player=previous.player
		a.data.avatar=previous.avatar
		a.data.card=previous.card
		a.toast("Could not save • check storage")
		return
	a.back()
	sync()
func share():
	if tag=="":return
	var img=preload("res://share_code.gd").image("NOVA BRAWL\n"+tag+"\n"+a.data.card.favorite+" | "+str(a.data.cups)+" trophies")
	var qr=a.place(TextureRect.new(),a.page,435,123,410,410)
	qr.texture=ImageTexture.create_from_image(img)
	qr.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	txt(a.page,tag,130,550,1020,60,31,"7fffee")
	txt(a.page,"Scan to share your tag, favorite and trophy snapshot",100,610,1080,60,23)
func snapshot():
	return {player=a.data.player,avatar=a.data.avatar,card=a.data.card,stats=stats}.duplicate(true)
func sync():
	if not enabled or not a.session or pending or conflict!=null:return
	sent=snapshot() if a.data.get("profile_dirty",false) else null
	var payload={revision=a.data.get("profile_rev",0)}
	if sent:payload.snapshot=sent
	pending=http.request(a.session.URL+"profile",["Content-Type: application/json","Authorization: Bearer "+a.session.access],HTTPClient.METHOD_POST,JSON.stringify(payload))==OK
func response(result,code,_h,body):
	pending=false
	if result!=OK or code not in [200,409]:return
	var reply=JSON.parse_string(body.get_string_from_utf8())
	if not reply is Dictionary or not reply.has("revision"):return
	if code==409 or (not sent and a.data.get("profile_dirty",false) and reply.snapshot!=null):
		conflict=reply
		if a.history.back()=="Profile" and not a.hub.opened:a.show_page()
		return
	if sent:
		a.data.profile_dirty=sent!=snapshot()
	elif reply.snapshot!=null and int(reply.revision)>a.data.get("profile_rev",0):
		if a.history.back()=="Customize":
			conflict=reply
			return
		if not restore(reply.snapshot):return
	a.data.profile_rev=int(reply.revision)
	a.save()
	if a.history.back()=="Profile" and not a.hub.opened:a.show_page()
	if a.data.get("profile_dirty",false):sync()
func restore(s):
	if not Record.valid(s.player):return false
	a.data.player=s.player
	if s.avatar!=2 or a.data.skin:a.data.avatar=int(s.avatar)
	for k in ["color","scene","title"]:s.card[k]=int(s.card[k])
	s.card.badges=s.card.badges.map(func(x):return int(x))
	stats=s.stats
	for k in stats:
		if stats[k] is Array:stats[k]=stats[k].map(func(x):return int(x))
		else:stats[k]=int(stats[k])
	stats.peak=maxi(stats.peak,a.data.cups)
	a.data.stats=stats
	a.data.card=clean(s.card)
	return true
func resolve(local):
	if conflict==null:return
	a.config.set_value("recovery","conflict_"+str(Time.get_unix_time_from_system()),[snapshot(),conflict.snapshot])
	if not a.save():
		a.toast("Unable to back up both copies")
		return
	if not local and not restore(conflict.snapshot):return
	a.data.profile_rev=int(conflict.revision)
	a.data.profile_dirty=local
	conflict=null
	a.save()
	a.show_page()
	if local:sync()
var finger=-1
var origin=Vector2.ZERO
var moving=false
var slide=0.0
var last_ms=0
var subpixel=0.
func route(e):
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
		if origin.distance_to(e.position)>10*a.ui.scale.y:moving=true
		if moving:
			var amount=-e.relative.y/a.ui.scale.y
			scroll.scroll_vertical+=roundi(amount)
			slide=clampf(amount/clampf((now-last_ms)*.001,.012,.09),-1650,1650)
			last_ms=now
		return true
	finger=-1
	if now-last_ms>90:slide=0
	if not moving and not e.canceled and origin.distance_to(e.position)<12*a.ui.scale.y:
		for b in scroll.find_children("*","Button",true,false):
			if b.get_meta("action","") in R.NAMES and b.get_global_rect().has_point(e.position):
				b.pressed.emit()
				break
	return true
func _process(dt):
	if finger!=-1 or not is_instance_valid(scroll) or abs(slide)<5:return
	subpixel+=slide*dt
	scroll.scroll_vertical+=int(subpixel)
	subpixel-=int(subpixel)
	slide*=exp(-7*dt)
