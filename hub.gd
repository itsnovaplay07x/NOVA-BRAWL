extends Node
const Maps=preload("res://battle/maps.gd")
const ITEMS=["Settings","Battle Log","Leaderboards","NOVA TV","Inbox","Friendly Battle","Map Maker","Help & Support","NOVA ID"]
const ICON=["gear","tasks","ranks","pass","bell","duo","city","ghost","icon"]
const NEWS=[
	["INBOX  /  01","New in 0.4.1","Your menu now includes local replays and Map Maker."],
	["SYSTEM","Playing offline","Bot matches award no permanent currency or trophies."],
	["ACCOUNT","Protect your NOVA ID","Enter codes only on the sign-in screen. Never share an OTP."]]
var a
var opened=false
var edge=0.
var redraw_balance=false
var panel
var dim
var tween
var room={}
var mode=0
var skill=1
var draft={}
var tool=1
var spawn=0
var current={}
var board
var cursor=0.
var playing=false
var focus=-1
var scrub
var feed
func reset_view():
	redraw_balance=false
	finger=-1
	scroll=null
	opened=false
	playing=false
	board=null
	if a.history.back()!="Battle":room={}
func hamburger():
	var b=a.tile(1142,22,104,68,"383978",show_menu,"Menu")
	for i in 3:
		var line=a.place(ColorRect.new(),b,26,14+i*14,53,7)
		line.color=Color.WHITE
	if not a.data.get("news041",false):
		var dot=a.place(a.Tile.new(),b,78,-9,36,33)
		dot.paint="f03259"
		a.label(dot,"3",0,-2,36,32,20)
func show_menu():
	if opened:return
	a.cancel_spin()
	opened=true
	dim=a.place(ColorRect.new(),a.page,-2000,-1000,5280,2720)
	dim.color=Color("090827")
	dim.modulate.a=0
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(outside)
	panel=a.place(ColorRect.new(),a.page,2000,0,420,720)
	panel.color=Color("141234")
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	a.place(ColorRect.new(),panel,0,0,5,720).color=Color("67eaff")
	a.label(panel,"NOVA   /   MENU",16,6,273,52,31,"ffe267",true)
	var x=a.button("×",329,10,63,45,"e83a61",close,32)
	x.reparent(panel,false)
	for i in 9:
		var b=a.tile(35,66+i*72,356,60,["405699","5440ae","2467ac"][i%3],select.bind(i),ITEMS[i])
		b.reparent(panel,false)
		if i in [3,6,7]:
			var emblem=a.place(a.Tile.new(),b,-6,3,54,50)
			emblem.paint={3:"0dbacd",6:"17af69",7:"ad3bef"}[i]
			emblem.rotation=-.08
			if i==3:
				var tri=a.place(Control.new(),emblem,0,0,54,50)
				tri.draw.connect(func():tri.draw_colored_polygon(PackedVector2Array([Vector2(17,8),Vector2(43,23),Vector2(17,38)]),Color.WHITE))
			else:a.label(emblem,"+" if i==6 else "?",0,-4,54,51,40,"ffffff",true)
		else:a.pic(b,ICON[i],-9,-2,64)
		a.label(b,ITEMS[i].to_upper(),50,0,278,55,25,"ffffff",true)
		a.label(b,"›",312,0,38,51,35,"80edff")
	tween=a.page.create_tween().set_parallel()
	tween.tween_property(panel,"position:x",860.+edge,.23).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(dim,"modulate:a",.56,.2)
func outside(e):
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:close()
func close(next=-1):
	if not opened or panel.has_meta("closing"):return
	panel.set_meta("closing",true)
	tween.kill()
	tween=a.page.create_tween().set_parallel()
	tween.tween_property(panel,"position:x",2000.,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(dim,"modulate:a",0.,.18)
	tween.chain().tween_callback(finish.bind(next))
func finish(next):
	panel.queue_free()
	dim.queue_free()
	opened=false
	if next==-1:
		if redraw_balance:a.show_page()
		return
	if next==8 and a.account_requested.has_connections():
		a.account_requested.emit()
		return
	if next==5:
		mode=a.data.mode
		skill=a.data.get("difficulty",1)
	if next==6:draft=a.data.get("arena041",blank()).duplicate(true)
	if next==4:
		a.data.news041=true
		a.save()
	a.go(ITEMS[next])
func select(i):close(i)
func line(text,y,size=26,color="ffffff"):
	return a.label(a.page,text,30,y,1220,48,size,color)
func card(y,tag,title,body):
	var row=a.tile(84,y,1110,140,a.navy)
	a.label(row,tag,18,16,205,102,22,"60efff",true)
	a.label(row,title,225,10,855,49,31,"ffdc53",true)
	a.label(row,body,213,62,884,57,23)
func screen(n):
	match n:
		"Inbox":
			for i in 3:card(151+i*171,NEWS[i][0],NEWS[i][1],NEWS[i][2])
		"Help & Support":
			card(121,"SIGN IN","Code missing?","Check spam and your email address. Wait 60 seconds before resending.")
			card(276,"WALLET","Balance missing?","Check your NOVA ID and connection. Open Shop to refresh your wallet.")
			card(431,"PERFORMANCE","Slow battles?","Use Low graphics and 30 FPS. Avoid clearing storage to protect local saves.")
			a.button("REPORT A BUG  •  PUBLIC GITHUB ISSUES",254,593,772,61,a.cyan,issues,24)
			line("Never post email addresses, codes or payment details.",657,20)
		"NOVA ID":line("Account management requires a signed-in app session.",299)
		"Battle Log","NOVA TV":logs(n)
		"Leaderboards","Ranks":
			line("YOUR BRAWLERS    /    LOCAL TROPHIES    •    Global rankings unavailable",125,24)
			var names=a.R.NAMES.duplicate()
			names.sort_custom(func(x,y):return a.data.roster[x].cups>a.data.roster[y].cups)
			for i in names.size():
				var k=names[i]
				var row=a.tile(224,194+i*94,832,77,a.navy)
				a.pic(row,"portrait"+str(a.R.NAMES.find(k)),70,-2,79)
				a.label(row,str(i+1),9,0,58,73,31,a.yellow)
				a.label(row,k,157,0,307,73,30,"ffffff",true)
				a.pic(row,"cup",526,9,54)
				a.label(row,str(a.data.roster[k].cups) if a.data.roster[k].power else "LOCKED",591,0,219,71,26)
		"Friendly Battle":friendly()
		"Map Maker":maker()
		"Replay":replay()
		_:return false
	return true
func issues():OS.shell_open("https://github.com/itsnovaplay07x/NOVA-BRAWL/issues/new")
func friendly():
	line("PRIVATE   /   OFFLINE     •     You + %d AI     •     Online invitations unavailable"% (9 if mode in [1,2] else 5),116,24)
	for i in 8:
		var b=a.tile(62+294*(i%4),185+135*(i/4),270,116,a.colors[i] if mode==i else a.navy,set_mode.bind(i),a.modes[i])
		a.pic(b,a.art[i],4,13,75)
		a.label(b,a.modes[i],76,9,184,44,22,"ffffff",true)
		a.label(b,Maps.NAMES[i],70,53,199,40,20,"77ffff")
		if mode==i:a.label(b,"SELECTED",77,85,180,24,15,a.yellow)
	for i in 3:a.button(["EASY","NORMAL","HARD"][i],277+249*i,477,229,63,a.mint if skill==i else a.violet,set_skill.bind(i))
	a.button("START  •  "+a.data.hero,388,581,504,86,a.yellow,start.bind(false))
func set_mode(i):
	mode=i
	a.show_page()
func set_skill(i):
	skill=i
	a.show_page()
func start(custom):
	room={mode=0 if custom else mode,skill=skill}
	if custom:
		room.map=draft.duplicate(true)
		room.title="My Arena"
	a.go("Battle")
func capture(v):
	var frame=PackedFloat32Array()
	for b in v.s.actors:frame.append_array(PackedFloat32Array([b.p.x,b.p.y,b.hp/float(b.cap)]))
	v.tape.append(frame)
func record(v):
	if v.has_meta("logged"):return
	v.set_meta("logged",true)
	var s=v.s
	var rows=a.data.get("matches041",[])
	rows.push_front({mode=s.mode,title=v.room.get("title",Maps.NAMES[s.mode]),hero=a.data.hero,kills=v.me.kills,deaths=v.me.deaths,
		result="DRAW" if s.winner<0 else "VICTORY" if s.winner==0 else "DEFEAT",date=Time.get_datetime_string_from_system(false,true),
		tape=v.tape,teams=s.actors.map(func(b):return b.team),names=s.actors.map(func(b):return b.name),custom=v.room.get("map",{})})
	if rows.size()>12:rows.pop_back()
	if rows.size()>3:
		rows[3].tape=[]
		rows[3].custom={}
	a.data.matches041=rows
	preload("res://record.gd").add(a.data,rows[0])
	a.save()
	a.passport.sync()
	if a.session:a.cloud.invalidate()
func logs(n):
	var rows=a.data.get("matches041",[])
	var tv=n=="NOVA TV"
	line("LOCAL   /   Last 3 tactical recordings   •   No live broadcasts" if tv else "RECENT   /   Last 12 offline matches   •   No permanent rewards",112,23,"76f8ff")
	if not rows:
		line("Finish a battle to see it here.",328,34)
		return
	var sc=a.place(ScrollContainer.new(),a.page,71,175,1138,500)
	scroll=sc
	sc.mouse_filter=Control.MOUSE_FILTER_STOP
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var stack=Control.new()
	sc.add_child(stack)
	var count=mini(3,rows.size()) if tv else rows.size()
	stack.custom_minimum_size=Vector2(1114,126*count)
	for i in count:
		var r=rows[i]
		var b=a.tile(12,9+i*126,1088,103,a.navy)
		b.reparent(stack,false)
		a.pic(b,"portrait"+str(a.R.NAMES.find(r.hero)),8,0,97)
		a.label(b,r.result+"   /   "+r.hero,102,6,320,45,26,"ffde61",true)
		a.label(b,r.date,100,47,320,42,19)
		a.label(b,a.modes[r.mode]+"  •  "+r.title,421,7,449,41,23,"7fffff")
		a.label(b,"%d kills    %d deaths    Rewards: none"%[r.kills,r.deaths],421,47,449,41,21)
		if r.tape.size():
			var watch=a.button("WATCH",891,22,171,59,a.cyan,watch_match.bind(r),24)
			watch.reparent(b,false)
func watch_match(r):
	current=r
	a.go("Replay")

const PAINT=["244573","ab86eb","198ee5","13bb80","ed983e"]
func blank():
	var m=Maps.new(0)
	return {tiles={},starts=m.spawns.map(func(p):return m.cell(p))}
func make_board():
	board=a.place(Control.new(),a.page,150,119,456,552)
	board.mouse_filter=Control.MOUSE_FILTER_STOP
	board.draw.connect(paint)
func center(p):return (Vector2(p)+Vector2(9.5,11.5))*24
func paint():
	board.draw_rect(Rect2(-6,-6,468,564),Color(a.ink))
	for x in range(-9,10):
		for y in range(-11,12):
			var p=Vector2i(x,y)
			var point=center(p)
			var k=draft.tiles.get(p,0)
			board.draw_rect(Rect2(point-Vector2(11,11),Vector2(22,22)),Color(PAINT[k]))
			if k==4:board.draw_line(point-Vector2(7,7),point+Vector2(7,7),Color("ffe499"),3)
	if a.history.back()=="Map Maker":
		board.draw_circle(center(Vector2i.ZERO),10,Color("ff66dc"))
		for i in 6:marker(center(draft.starts[i]),i,i/3,1.)
	else:
		var frame=current.tape[int(cursor)]
		for i in current.teams.size():
			var p=Vector2(frame[3*i],frame[3*i+1])
			marker(center(p/Maps.STEP),i,current.teams[i],frame[3*i+2])
func marker(p,i,team,hp):
	if hp<=0:return
	var c=Color.from_hsv(fmod(.55+team*.47,1.),.82,1.)
	board.draw_circle(p,13,Color.WHITE if i==focus else Color(a.ink))
	board.draw_circle(p,10,c)
	board.draw_string(a.font,p+Vector2(-8,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,16,14)
	board.draw_rect(Rect2(p-Vector2(11,16),Vector2(22*hp,3)),Color("7bff80"))
func maker():
	make_board()
	board.gui_input.connect(edit_cell)
	a.label(a.page,"GEM BATTLE   /   3 vs 3",632,115,520,57,32,"77ffff",true)
	for i in 6:
		var b=a.button(["GROUND","WALL","WATER","BUSH","CRATE","SPAWN "+str(spawn+1)][i],652+253*(i%2),190+83*(i/2),234,66,PAINT[i] if i<5 else a.violet,choose.bind(i),24)
		if i==tool:a.label(b,"›",7,0,35,54,38,"ffec64")
	a.label(a.page,"Tap cells to paint. Spawn advances after placement.",610,437,613,44,20)
	a.label(a.page,"Blue 1–3    /    Red 4–6    /    Pink gem mine",610,482,613,44,22,"ffd650")
	a.button("RELOAD",650,548,226,64,a.violet,reload_map,24)
	a.button("SAVE MAP",904,548,226,64,a.mint,validate.bind(false),24)
	a.button("TEST WITH AI",650,630,480,61,a.yellow,validate.bind(true))
func reload_map():
	draft=a.data.get("arena041",blank()).duplicate(true)
	a.show_page()
func choose(i):
	if i==5 and tool==5:spawn=(spawn+1)%6
	tool=i
	a.show_page()
func edit_cell(e):
	if not (e is InputEventScreenTouch or (e is InputEventMouseButton and e.device!=-1 and e.button_index==1)):return
	if not e.pressed:return
	var p=Vector2i((e.position/24.).floor())-Vector2i(9,11)
	if p==Vector2i.ZERO or p in draft.starts:return
	draft.tiles.erase(p)
	if tool==5:
		draft.starts[spawn]=p
		spawn=(spawn+1)%6
		a.show_page()
	elif tool:draft.tiles[p]=tool
	board.queue_redraw()
func validate(test):
	var m=Maps.new(0,draft)
	for p in draft.starts:
		if m.grid.get_id_path(p,Vector2i.ZERO).is_empty():
			a.toast("Every spawn needs a clear path to the mine.")
			return
	if test:
		start(true)
		return
	a.data.arena041=draft.duplicate(true)
	a.toast("Map saved on this device." if a.save() else "Save failed.")
func replay():
	draft={tiles=Maps.new(current.mode,current.custom).tiles}
	cursor=0.
	focus=0
	make_board()
	a.label(a.page,current.title,620,151,600,69,39,a.yellow,true)
	a.label(a.page,"TACTICAL REPLAY  /  STARTING TERRAIN",620,225,600,49,22)
	feed=a.label(a.page,"",622,300,595,75,25,"74ffff")
	scrub=a.place(HSlider.new(),a.page,680,399,471,49)
	scrub.mouse_filter=Control.MOUSE_FILTER_STOP
	scrub.max_value=current.tape.size()-1
	scrub.value_changed.connect(seek)
	a.button("PLAY / PAUSE",676,493,476,69,a.mint,toggle)
	a.button("NEXT PLAYER",676,581,476,69,a.violet,cycle)
	playing=true
	refresh()
func cycle():
	focus=(focus+1)%current.teams.size()
	refresh()
func toggle():
	if cursor>=scrub.max_value:cursor=0.
	playing=not playing
func seek(v):
	cursor=v
	refresh()
func refresh():
	var hp=current.tape[int(cursor)][focus*3+2]
	feed.text="%.1fs    •    %d  %s    •    %d%% HP"%[cursor*.25,focus+1,current.names[focus],roundi(hp*100)]
	board.queue_redraw()
func _process(dt):
	if not playing:return
	cursor=minf(scrub.max_value,cursor+dt*4.)
	scrub.set_value_no_signal(int(cursor))
	if cursor>=scrub.max_value:playing=false
	refresh()
var scroll
var finger=-1
var origin
var offset
var sliding=false
func route(e):
	if not is_instance_valid(scroll):return false
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
	var p=scroll.get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenTouch and e.pressed:
		if finger!=-1 or not Rect2(Vector2.ZERO,scroll.size).has_point(p):return false
		origin=p
		offset=scroll.scroll_vertical
		sliding=false
		finger=e.index
		return true
	if finger!=e.index:return false
	if e is InputEventScreenDrag:
		if abs(p.y-origin.y)>9:sliding=true
		if sliding:scroll.scroll_vertical=roundi(offset+origin.y-p.y)
	else:
		finger=-1
		if not sliding and not e.canceled:
			for b in scroll.find_children("*","Button",true,false):
				if b.get_meta("action","")=="WATCH" and b.get_global_rect().has_point(e.position):
					b.pressed.emit()
					break
	return true
