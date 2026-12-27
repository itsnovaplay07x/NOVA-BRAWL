extends Node3D
const R=preload("res://roster.gd")
var library=preload("res://collection.gd").new()
var shop=preload("res://shop.gd").new()
var session
var battle
var hub=preload("res://hub.gd").new()
var arena
const Hero=preload("res://model.gd")
const Tile=preload("res://tile.gd")
const font=preload("res://bold.ttf")
const big=preload("res://title.ttf")
const ink="181539"
const navy="262456"
const violet="7440ed"
const cyan="048eda"
const yellow="ffbf12"
const mint="06bd83"
const modes=["Gem Battle","Solo Survival","Duo Survival","Battle Ball","Vault Raid","Knockout","Control Zone","Bounty Hunt"]
const art=["crystal","solo","duo","ball","vault","knockout","zone","bounty"]
const colors=["9933e4","37b756","009f9b","f58012","2772dc","e13266","009ed9","833ed3"]
const summary=["Hold ten crystals until time runs out.","Outlast every rival in a shrinking arena.","Protect your partner and survive together.","Score two goals before the other side.","Break the enemy vault. Guard your own.","Win two rounds with no respawns.","Stay inside the rings to claim territory.","Collect stars by taking down rivals."]
const avatars=["fox","crown","ghost","icon"]
var data={"player":"NovaKid","avatar":3,"xp":240,"level":1,"coins":0,"gems":0,"cups":0,"hero":"PIP","mode":0,"sound":80,"music":45,"vibrate":false,"quality":1,"fps":60,"claimed":false,"used":[],"season":false,"skin":false}
var hero=Hero.new()
var cam=Camera3D.new()
var ui=Control.new()
var page:Control
var history=["Home"]
var audio
var fx=AudioStreamPlayer.new()
var particles=CPUParticles2D.new()
var rim
var light=DirectionalLight3D.new()
var t=0.
var spin_speed=0.0
var last_drag=0
var touch_id=-1
var play
var notice
var edit
var test=OS.is_debug_build() and OS.get_cmdline_user_args().has("test")
var config=ConfigFile.new()
signal account_requested
var profile_path="user://nova.cfg"
func save():
	config.set_value("lobby","v1",data)
	if config.save(profile_path+".new")==OK:
		return DirAccess.rename_absolute(profile_path+".new",profile_path)==OK
	return false
func _ready():
	get_tree().quit_on_go_back=false
	if config.load(profile_path)==OK:
		data.merge(config.get_value("lobby","v1",{}),true)
		data.erase("flux")
	R.normalize(data)
	if not data.has("legacy_levels"):
		if FileAccess.file_exists(profile_path) and not FileAccess.file_exists(profile_path+".v020"):
			if DirAccess.copy_absolute(profile_path,profile_path+".v020")!=OK:
				session=null
				push_warning("Wallet sync paused: unable to back up profile.")
		if session:
			data.legacy_levels=R.NAMES.map(func(n):return data.roster[n].power)
			data.review=data.coins>0 or data.gems>0 or data.legacy_levels!=[1,0,0,0,0]
			data.legacy_coins=data.coins
			data.legacy_gems=data.gems
	hub.a=self
	add_child(hub)
	add_child(shop)
	library.a=self
	add_child(library)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var layer:CanvasLayer
	var bg=MeshInstance3D.new()
	bg.name="Backdrop"
	bg.mesh=QuadMesh.new()
	var bgmat=StandardMaterial3D.new()
	bgmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.albedo_texture=preload("res://city.png")
	bg.material_override=bgmat
	cam.add_child(bg)
	bg.position.z=-32
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffedff")
	env.ambient_light_energy=.58
	cam.environment=env
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position=Vector3(0,4.15,12)
	cam.look_at(Vector3(0,1.81,0))
	add_child(light)
	light.rotation_degrees=Vector3(-48,-27,0)
	light.light_energy=.89
	light.shadow_opacity=.46
	light.shadow_blur=2.5
	rim=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-20,152,0)
	rim.light_color=Color("70eeff")
	rim.light_energy=1.24
	add_child(hero)
	layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(particles)
	particles.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents=Vector2(1000,400)
	particles.direction=Vector2.UP
	particles.gravity=Vector2(8,-9)
	particles.initial_velocity_min=26
	particles.initial_velocity_max=44
	particles.scale_amount_min=2
	particles.scale_amount_max=6
	particles.angle_min=45
	particles.angle_max=45
	particles.color=Color(1,1,.85,.74)
	particles.lifetime=5
	particles.preprocess=5
	layer.add_child(ui)
	if not audio:
		audio=preload("res://music.gd").new()
		add_child(audio)
	add_child(fx)
	apply_settings()
	get_viewport().size_changed.connect(layout)
	layout()
	show_page()
	save()
	if test:run_tests()
func layout():
	var s=get_viewport().get_visible_rect().size
	var safe=Rect2(Vector2.ZERO,s)
	if OS.has_feature("android"):
		var area=DisplayServer.get_display_safe_area()
		var ratio=s/Vector2(DisplayServer.window_get_size())
		if area.has_area():safe=Rect2(Vector2(area.position)*ratio,Vector2(area.size)*ratio)
	hub.edge=(safe.size.x/min(safe.size.x/1280,safe.size.y/720)-1280)*.5
	var scale_ui=min(safe.size.x/1280,safe.size.y/720)
	ui.scale=Vector2.ONE*scale_ui
	ui.size=Vector2(1280,720)
	ui.position=safe.get_center()-ui.size*scale_ui/2
	cam.size=6.52*s.y/(720*scale_ui)
	cam.get_node("Backdrop").mesh.size=Vector2(cam.size*s.x/s.y,cam.size)*1.01
	cam.h_offset=(s.x*.5-safe.get_center().x)*cam.size/s.y
	cam.v_offset=(safe.get_center().y-s.y*.5)*cam.size/s.y
	particles.position=s/2
func apply_settings():
	Engine.max_fps=data.fps
	audio.configure(data.music)
	fx.volume_db=linear_to_db(data.sound*.01)
	light.shadow_enabled=data.quality>0
	get_viewport().msaa_3d=[0,1,2][data.quality]
	particles.amount=[12,38,72][data.quality]
	for tower in hero.towers:tower.visible=data.quality>0
func sound(name):
	fx.stream=load("res://"+name+".wav")
	fx.play()
func _process(delta):
	t+=delta
	if can_spin():
		if touch_id==-1 and spin_speed!=0:
			var decay=exp(-5.4*delta)
			hero.spin+=spin_speed*(1.0-decay)/5.4
			spin_speed*=decay
			if abs(spin_speed)<.015:spin_speed=0
		if is_instance_valid(play) and history.back()=="Home":play.scale=Vector2.ONE*(1+.025*sin(t*4))
func cancel_spin():
	touch_id=-1
	spin_speed=0.0

func can_spin():
	return history.back() in R.NAMES or history.back() in ["Home","Preview","Wardrobe"]

func start_spin(id,point):
	if touch_id!=-1 or not can_spin():return
	var local=ui.get_global_transform_with_canvas().affine_inverse()*point
	if not Rect2(384,97,505,498).has_point(local):return
	for control in page.get_children():
		if control is Button and control.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
			if control.get_global_rect().has_point(point):return
	touch_id=id
	spin_speed=0.0
	last_drag=Time.get_ticks_msec()

func move_spin(id,dx):
	if touch_id!=id:return
	var now=Time.get_ticks_msec()
	var elapsed=clampf((now-last_drag)*.001,1.0/120.0,.08)
	var angle=dx*.012/ui.scale.x
	hero.spin+=angle
	spin_speed=lerpf(spin_speed,clampf(angle/elapsed,-11,11),1-exp(-34*elapsed))
	last_drag=now

func end_spin(id,canceled):
	if touch_id!=id:return
	touch_id=-1
	if canceled or Time.get_ticks_msec()-last_drag>95:spin_speed=0.0

func _input(event):
	if session is Node and session.get("boot")!=null:return
	if hub.opened:return
	if hub.route(event):
		get_viewport().set_input_as_handled()
		return
	if history.back()=="Shop" and shop.route(event):
		get_viewport().set_input_as_handled()
		return
	if battle:
		if battle.controls.route(event):get_viewport().set_input_as_handled()
		return
	if history.back()=="Brawlers" and library.route(event):
		get_viewport().set_input_as_handled()
		return
	if arena:
		if arena.route(event):get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed:start_spin(event.index,event.position)
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:start_spin(-2,event.position)
	if touch_id==-1:return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.index!=touch_id:return
		get_viewport().set_input_as_handled()
	if event is InputEventScreenDrag:move_spin(event.index,event.relative.x)
	elif event is InputEventScreenTouch and not event.pressed:end_spin(event.index,event.canceled)
	elif event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:move_spin(-2,event.relative.x)
		elif event is InputEventMouseButton and not event.pressed:end_spin(-2,event.canceled)

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):back()
func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and page:
		if session is Node and session.get("boot")!=null:return
		back()
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if battle and battle.state=="fight":battle.back()
		save()
		cancel_spin()
func back():
	if hub.opened:
		hub.close()
		return
	if battle:
		battle.back()
		return
	if is_instance_valid(notice):
		notice.free()
	elif history.size()>1:
		history.pop_back()
		show_page()
	elif OS.has_feature("android"):get_tree().quit()
func go(n):
	if n=="Shop" and session and not shop.connected:shop.sync()
	if n=="Brawlers":library.reset()
	history.append(n)
	show_page()
func place(obj,parent,x,y,w,h):
	parent.add_child(obj)
	obj.position=Vector2(x,y)
	obj.size=Vector2(w,h)
	obj.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return obj
func label(parent,txt,x,y,w,h,sz,c="ffffff",title=false):
	var l=place(Label.new(),parent,x,y,w,h)
	l.add_theme_font_override("font",big if title else font)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(c))
	l.add_theme_color_override("font_outline_color",Color(ink))
	l.add_theme_constant_override("outline_size",max(4,int(sz*.18)))
	l.add_theme_color_override("font_shadow_color",Color(ink))
	l.add_theme_constant_override("shadow_offset_y",int(sz*.08))
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.clip_text=true
	l.text=str(txt)
	return l
func pic(parent,n,x,y,s):
	var img=place(TextureRect.new(),parent,x,y,s,s)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.texture=load("res://"+n+".png")
	return img
func tile(x,y,w,h,c,action=null,tag=""):
	var b=place(Tile.new(),page,x,y,w,h)
	b.paint=c
	b.pivot_offset=b.size/2
	if action!=null:
		b.mouse_filter=Control.MOUSE_FILTER_STOP
		b.set_meta("action",tag)
		b.pressed.connect(func():
			sound("tap")
			if data.vibrate:Input.vibrate_handheld(22)
			action.call())
	return b
func button(txt,x,y,w,h,c,action,sz=29):
	var b=tile(x,y,w,h,c,action,txt)
	label(b,txt,0,0,w,h-3,sz,"ffffff",true)
	return b
func toast(msg):
	if is_instance_valid(notice):notice.free()
	notice=tile(255,452,770,74,ink)
	label(notice,msg,0,0,770,70,26,"ffdf54")
	var tw=notice.create_tween()
	tw.tween_interval(2.8)
	tw.tween_property(notice,"modulate:a",0.,.18)
	tw.tween_callback(notice.queue_free)
func home():
	if data.get("test_wallet",false):label(page,"TEST WALLET",690,85,369,35,19,"ffed89")
	var b=tile(28,25,248,67,navy,go.bind("Profile"),"Profile")
	pic(b,avatars[data.avatar],-8,-10,87)
	label(b,data.player,71,0,166,35,26)
	label(b,"LV "+str(data.level)+"   •   "+str(data.xp)+" XP",70,31,165,30,18,"59f5ff")
	for a in [["cup",data.cups,296],["coin",data.coins,696],["gem",data.gems,894]]:
		var width=121 if a[0]=="cup" else 164
		b=tile(a[2],32,width,49,ink)
		pic(b,a[0],-14,-9,62)
		label(b,a[1],40,0,width-44,46,25)
	hub.hamburger()
	pic(page,"icon",488,17,87)
	var i=0
	for n in ["Shop","Brawlers","Quests","Ranks","Friends","Club","Team"]:
		var x=38 if i<4 else 1097
		var y=126+(i%4)*110
		b=tile(x,y,143,86,[mint,violet,"ef5c28",cyan,cyan,violet,mint][i],go.bind(n),n)
		pic(b,["shop","crew","tasks","ranks","pals","club","team"][i],33,-17,76)
		label(b,n.to_upper(),-16,49,175,40,25,"ffffff",true)
		i+=1
	b=tile(751,495,211,56,ink,go.bind(data.hero),data.hero)
	label(b,data.hero+"   ›",0,1,211,52,30,"ffdc39",true)
	b=tile(33,602,287,92,"ce348e",go.bind("Season"),"Season")
	pic(b,"pass",-6,2,83)
	label(b,"NOVA PASS",67,8,209,48,31,"ffdf35",true)
	label(b,"S01   •   SKY RUSH",67,48,209,33,19)
	var m=data.mode
	b=tile(346,602,543,92,navy,go.bind("Modes"),"Modes")
	pic(b,art[m],6,0,87)
	label(b,"SELECT MODE",83,6,383,28,18,"68ffff")
	label(b,modes[m].to_upper(),81,30,388,54,35,"ffffff",true)
	label(b,"›",458,1,69,78,56)
	play=button("PLAY",918,585,326,106,yellow,go.bind("Battle"),65)
func show_page():
	hub.reset_view()
	notice=null
	shop.clear()
	if battle:
		battle.stop()
		battle=null
	if arena:
		arena.stop()
		arena=null
	if page:
		ui.remove_child(page)
		page.queue_free()
		sound("whoosh")
	cancel_spin()
	page=place(Control.new(),ui,0,0,1280,720)
	var n=history.back()
	hero.visible=can_spin() or n=="Practice"
	if n in R.NAMES:library.index=R.NAMES.find(n)
	if hero.visible:
		var which=R.NAMES.find(data.hero) if n=="Home" else library.index
		hero.display(which,shop.fancy if n=="Wardrobe" else shop.equipped(which))
	hero.set_process(hero.visible)
	page.position.y=22
	page.create_tween().tween_property(page,"position:y",0.,.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if n in ["Battle","Editor"]:
		battle=place(preload("res://battle/view.gd").new(),page,0,0,1280,720)
		battle.setup(self,n=="Editor")
		return
	if n=="Home":
		home()
		return
	if not hero.visible and n!="Reveal":
		var shade=place(ColorRect.new(),page,-1500,-900,4300,2600)
		shade.color=Color("181051cd")
	button("‹ BACK",35,31,164,64,cyan,back)
	if n in shop.PAGES:
		shop.draw(n)
		return
	if n in R.NAMES or n in ["Brawlers","Preview","Confirm"]:
		button("HOME",1070,31,165,64,violet,library.home)
	if n=="Brawlers":
		library.draw_list()
		return
	if n in R.NAMES:
		library.details(library.index)
		return
	if n=="Confirm":
		library.confirmation()
		return
	if n=="Preview":
		label(page,R.NAMES[library.index],395,15,490,76,52,"ffdc33",true)
		button("ATTACK",248,610,278,75,cyan,preview.bind(false))
		button("SUPER",757,610,278,75,violet,preview.bind(true))
		return
	if n=="Practice":
		arena=place(preload("res://practice.gd").new(),page,0,0,1280,720)
		arena.setup(self,library.index)
		return
	label(page,n.to_upper(),220,25,840,88,57,"ffdc33",true)
	if not hub.screen(n):details(n)
func update(key,value):
	data[key]=value
	save()
	apply_settings()
	show_page()
func choose(i):
	data.mode=i
	shop.record(i)
	save()
	back()
	sound("pick")
func rename_player(index):
	var value=edit.text.strip_edges()
	if value!="":data.player=value
	data.avatar=index
	save()
	show_page()
func toggle_music():
	if data.music>0:
		data.last_music=data.music
		data.music=0
	else:data.music=maxi(1,int(data.get("last_music",45)))
	audio.configure(data.music)
	save()
	show_page()

func claim(kind):
	shop.buy(kind)
func details(n):
	match n:
		"Modes":
			for i in 8:
				var b=tile(43+302*(i%4),140+242*floor(i/4.),284,217,colors[i],choose.bind(i),modes[i])
				pic(b,art[i],88,0,108)
				label(b,modes[i].to_upper(),0,101,284,44,29,"ffde45" if i==data.mode else "ffffff",true)
				var l=label(b,summary[i],12,141,260,63,20)
				l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				if i==data.mode:label(b,"ACTIVE",4,7,87,29,18,"ffdc33")
				b.scale=Vector2.ONE*.82
				b.create_tween().tween_property(b,"scale",Vector2.ONE,.19+i*.025).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			label(page,"OFFLINE   •   Choose a mode, then press PLAY to face bots",0,636,1280,56,26)
		"Profile":
			var b=tile(214,149,852,438,navy)
			pic(b,avatars[data.avatar],61,48,175)
			label(b,"LEVEL "+str(data.level),33,222,235,63,37,"ffce25",true)
			label(b,str(data.xp)+" XP    •    "+str(data.cups)+" trophies",20,286,260,51,24)
			edit=place(LineEdit.new(),b,308,57,465,74)
			edit.mouse_filter=Control.MOUSE_FILTER_STOP
			edit.max_length=10
			edit.add_theme_font_override("font",font)
			edit.add_theme_font_size_override("font_size",34)
			edit.text=data.player
			edit.text_submitted.connect(func(_v):rename_player(data.avatar))
			for i in avatars.size():
				if i==2 and not data.skin:continue
				var pick=tile(526+i*125,324,109,103,yellow if i==data.avatar else violet,rename_player.bind(i),avatars[i])
				pic(pick,avatars[i],10,4,89)
			button("SAVE PROFILE",536,472,436,77,mint,rename_player.bind(data.avatar))
		"Controls":
			tile(244,155,792,450,navy)
			button("EDIT CONTROLS",375,197,530,86,mint,go.bind("Editor"),39)
			for row in 2:
				var k=["difficulty","resolution"][row]
				label(page,["BOT SKILL","3D SCALE"][row],258,335+row*106,205,64,25)
				for i in 3:
					button([["EASY","NORMAL","HARD"],["65%","80%","100%"]][row][i],470+i*177,335+row*106,159,64,mint if data.get(k,row+1)==i else violet,update.bind(k,i),23)
		"Art credits":
			tile(117,124,1045,528,navy)
			var credits=[["PIP", "Game Ready Low Poly Tactical Character", "DanlyVostok", "https://sketchfab.com/3d-models/game-ready-low-poly-tactical-character-68213c7d97a04b1b963599180210f5bd", "CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"], ["TITAN", "Bull Knight", "Vlad Chok", "https://sketchfab.com/3d-models/bull-knight-a8a7c1ad3b844b769a55580810a90aa0", "CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"], ["VOLT", "Blue_Soldier", "fnazareno", "https://sketchfab.com/3d-models/blue-soldier-46fe7a6424a24cd3a394b81096d98a08", "CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"], ["SHADOW", "Tiny assassin", "nixflix", "https://sketchfab.com/3d-models/tiny-assassin-fa726f50f17f4793a15f36189aafe164", "CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"], ["MEDIX", "Exobiologist", "Pino_156", "https://sketchfab.com/3d-models/exobiologist-9773970e2d414f03815457e2cf2a9994", "CC BY-SA 4.0", "https://creativecommons.org/licenses/by-sa/4.0/"]]
			for i in credits.size():
				var c=credits[i]
				var y=145+i*79
				label(page,c[0]+"   /   "+c[2],151,y,353,40,22,"63faff",true)
				label(page,c[1],151,y+35,553,33,19)
				button("SOURCE",715,y+3,153,55,cyan,OS.shell_open.bind(c[3]),20)
				button(c[4],884,y+3,247,55,violet,OS.shell_open.bind(c[5]),19)
			label(page,"Adapted meshes, textures, equipment and rigs by NOVA. MEDIX adaptation under CC BY-SA 4.0.",128,561,1024,55,19)
		"About":
			tile(236,155,808,452,navy)
			pic(page,"icon",551,192,178)
			label(page,"NOVA BRAWL",260,379,760,82,59,"ffdc37",true)
			label(page,"ONTRIVIA    /    v"+ProjectSettings.get_setting("application/config/version"),260,462,760,55,27,"8aefff")
			button("ART CREDITS",506,526,268,55,violet,go.bind("Art credits"),22)
		"Settings":
			var about=tile(1102,339,164,64,navy,go.bind("About"),"ABOUT")
			pic(about,"icon",9,5,48)
			label(about,"ABOUT",57,0,98,59,21,"ffffff",true)
			button("ART CREDITS",1102,249,164,64,violet,go.bind("Art credits"),19)
			button("CONTROLS",1102,163,164,64,cyan,go.bind("Controls"),21)
			if account_requested.has_connections():button("NOVA ID",1030,35,203,63,violet,account_requested.emit,25)
			tile(192,131,896,530,navy)
			for i in 2:
				var key=["music","sound"][i]
				var y=173+i*90
				label(page,key.to_upper(),221,y,190,57,27)
				var s=place(HSlider.new(),page,464,y,318 if i==0 else 424,54)
				s.mouse_filter=Control.MOUSE_FILTER_STOP
				s.value=data[key]
				if i==0:
					button("OFF" if data.music==0 else "ON",799,y,103,54,violet if data.music==0 else mint,toggle_music,21).set_meta("action","Music toggle")
				var l=label(page,str(int(s.value))+"%",918,y,110,59,28)
				s.value_changed.connect(func(val):
					l.text=str(int(val))+"%"
					var muted=data.music==0
					data[key]=int(val)
					if data.music>0:data.last_music=data.music
					if muted!=(data.music==0):
						for toggle in page.get_children():
							if toggle.get_meta("action","")=="Music toggle":
								toggle.paint=mint if data.music else violet
								toggle.get_child(0).text="ON" if data.music else "OFF"
								toggle.queue_redraw()
					audio.configure(data.music)
					fx.volume_db=linear_to_db(data.sound*.01)
					save())
			for row in [["quality","GRAPHICS",["Low","Medium","High"]],["fps","FRAME RATE",[30,60]],["vibrate","VIBRATION",[false,true]]]:
				var y=353+["quality","fps","vibrate"].find(row[0])*94
				label(page,row[1],205,y,231,57,26)
				for i in row[2].size():
					var val=i if row[0]=="quality" else row[2][i]
					var txt=str(row[2][i]).to_upper()
					if row[0]=="vibrate":txt=["OFF","ON"][i]
					button(txt,461+193*i,y,170,62,mint if data[row[0]]==val else violet,update.bind(row[0],val),24)
		"Season","Quests":
			var season=n=="Season"
			var key=("season" if season else "claimed")
			var b=tile(266,148,748,431,navy)
			pic(b,"coin",268,5,212)
			label(b,("S01   •   SKY RUSH" if season else "MODE SCOUT"),0,209,748,68,43,"ffdf35",true)
			var description=("Tier 1   •   Select a game mode" if season else "Select 3 different modes   •   "+str(min(3,data.used.size()))+" / 3")
			label(b,description,0,274,748,42,25)
			if data[key]:label(b,"CLAIMED",0,320,748,83,35,"61ffcf",true)
			elif (season and data.used.is_empty()) or (n=="Quests" and data.used.size()<3):button("BROWSE MODES",442,478,396,72,cyan,go.bind("Modes"))
			else:button(("CLAIM   •   150 COINS" if season else "CLAIM   •   100 COINS"),442,478,396,72,mint,claim.bind(key))
			label(page,"NOVA ID  •  Connect to record mode selections and claim rewards",0,604,1280,56,24)
		_:
			var i=["Friends","Club","Team","Ranks","Inbox"].find(n)
			var b=tile(245,163,790,397,navy)
			pic(b,["pals","club","team","ranks","bell"][i],300,10,190)
			label(b,["FRIEND LIST","CLUBHOUSE","CREATE TEAM","LEADERBOARD","NOTIFICATIONS"][i],0,205,790,68,46,"ffdb33",true)
			label(b,"Preview only   •   Online services are unavailable.",0,289,790,66,27)
func preview(special):
	hero.trigger(special)
	sound("skill%d_%d"%[library.index,int(special)])

func shot(n):
	await get_tree().create_timer(.42).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/"+n+".png")
func run_tests():
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	await get_tree().process_frame
	await shot("lobby16")
	go("Modes")
	await shot("cards")
	back()
	go("Settings")
	await shot("settings")
	back()
	get_window().size=Vector2i(1600,720)
	await shot("wide")
	get_window().size=Vector2i(1024,768)
	await shot("tablet")
	get_tree().quit()
func _exit_tree():
	if battle:battle.stop()
	if arena:arena.stop()
	fx.stop()
