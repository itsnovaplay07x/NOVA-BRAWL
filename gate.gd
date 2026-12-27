extends Node
const URL="https://nova-id.parshuram843121.workers.dev/v1/nova-brawl/"
const Profiles=preload("res://profiles.gd")
const Tile=preload("res://tile.gd")
const Body=preload("res://bold.ttf")
const Display=preload("res://title.ttf")
var layer=CanvasLayer.new()
var screen=Control.new()
var net=HTTPRequest.new()
var vault
var lobby
var music
var email=""
var challenge=""
var purpose="login"
var uid=""
var access=""
var saved={}
var view=""
var busy=false
var next_send=0
var renewal=0
var field
var message
var resend
var submitting
var start_time=0
var background_refresh=false
var idle_time=0.0
var boot
func _ready():
	get_tree().quit_on_go_back=false
	view="splash"
	boot=preload("res://startup/launch.gd").new()
	add_child(boot)
	if not await boot.begin():
		boot.logo.hide()
		boot.veil.hide()
		boot.failed=true
		boot.art.show()
		boot.meter.queue_redraw()
		return
	initialize()
	boot.stage="session"
	boot.target=76.
	while busy:await get_tree().process_frame
	boot.target=85.
	boot.stage="profile"
	await get_tree().process_frame
	if lobby:
		# The authenticated profile has been applied by main._ready.
		boot.stage="wallet"
		boot.target=91.
		var deadline=Time.get_ticks_msec()+4500
		while lobby and lobby.shop.busy and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
		# Existing requests continue in the lobby if the network is slow.
	boot.stage="interface"
	boot.target=97.
	await get_tree().process_frame
	await boot.finish()
	boot.queue_free()
	boot=null

func initialize():
	add_child(net)
	net.timeout=18
	net.max_redirects=0
	net.body_size_limit=4096
	layer.layer=10
	add_child(layer)
	var bg=TextureRect.new()
	bg.texture=load("res://city.png")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tint=ColorRect.new()
	tint.color=Color("1b095798")
	layer.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	get_viewport().size_changed.connect(layout)
	layout()
	read_session()
func read_session():
	if OS.has_feature("android"):
		vault=JavaClassWrapper.wrap("games.novabrawl.lobby.NovaVault")
		if not vault:
			render("storage")
			return
		var raw=vault.readVault(OS.get_user_data_dir())
		if raw=="!":
			render("storage")
			return
		if raw!="":
			var decoded=JSON.parse_string(raw)
			if decoded is Dictionary:saved=decoded
	if saved.has("refresh"):restore()
	else:render("email")
func layout():
	var s=get_viewport().get_visible_rect().size
	var bounds=Rect2(Vector2.ZERO,s)
	if OS.has_feature("android"):
		var a=DisplayServer.get_display_safe_area()
		var r=s/Vector2(DisplayServer.window_get_size())
		if a.has_area():bounds=Rect2(Vector2(a.position)*r,Vector2(a.size)*r)
	screen.scale=Vector2.ONE*min(bounds.size.x/1280,bounds.size.y/720)
	screen.position=bounds.get_center()-Vector2(640,360)*screen.scale
func put(n,x,y,w,h):
	screen.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	return n
func words(s,x,y,w,h,pt,c="ffffff",big=false):
	var l=put(Label.new(),x,y,w,h)
	l.add_theme_font_override("font",Display if big else Body)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",Color(c))
	l.add_theme_color_override("font_outline_color",Color("171036"))
	l.add_theme_constant_override("outline_size",max(4,int(pt*.14)))
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.text=s
	l.clip_text=true
	return l
func action(s,x,y,w,fn,c="663ccd",pt=26):
	var b=put(Tile.new(),x,y,w,65)
	b.paint=c
	b.pivot_offset=b.size/2
	b.pressed.connect(func():
		if not busy:fn.call())
	var l=words(s,x,y-2,w,65,pt,"ffffff",true)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func render(state):
	view=state
	layer.show()
	for n in screen.get_children():n.free()
	field=null
	resend=null
	message=null
	submitting=null
	layout()
	screen.modulate.a=0
	screen.create_tween().tween_property(screen,"modulate:a",1.,.18)
	var x=296
	var mascot=put(TextureRect.new(),x-124,88,248,248)
	mascot.texture=load("res://icon.png")
	mascot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mascot.pivot_offset=Vector2(124,124)
	mascot.rotation=-.11
	var sway=mascot.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(mascot,"rotation",.11,1.6)
	sway.tween_property(mascot,"rotation",-.11,1.6)
	words("NOVA",x-260,343,520,114,106,"ffffff",true)
	words("ID",x-260,441,520,112,94,"ffd532",true)
	var card=put(Tile.new(),571,50,648,614)
	card.paint="272058"
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var title={"email":"SIGN IN","code":"CHECK YOUR EMAIL","offline":"OFFLINE","account":"YOUR NOVA ID","migrate":"KEEP YOUR SAVE?","storage":"SECURE STORAGE","delete":"DELETE NOVA ID?"}
	words(title[state],580,83,626,75,46,"ffcd25",true)
	message=words("",606,523,578,98,22,"ffcf8b")
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	match state:
		"email","code":
			var code=state=="code"
			words(("Deletion code" if purpose=="delete" else "Enter the six-digit code") if code else "Enter your email to sign in or create an ID",590,163,606,51,25)
			if code:words(email,631,207,528,38,21,"58ffff")
			field=put(LineEdit.new(),635,259,520,84)
			field.add_theme_font_override("font",Body)
			field.add_theme_font_size_override("font_size",42 if code else 28)
			field.alignment=HORIZONTAL_ALIGNMENT_CENTER
			field.placeholder_text="0 0 0 0 0 0" if code else "you@example.com"
			field.max_length=6 if code else 254
			field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER if code else LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
			field.text="" if code else email
			field.text_submitted.connect(func(_s):submit())
			if code:
				field.secret=true
				field.context_menu_enabled=false
				field.grab_focus.call_deferred()
				field.call_deferred("edit")
			submitting=action(("DELETE ID" if purpose=="delete" else "VERIFY") if code else "CONTINUE",640,375,508,submit,"e53957" if purpose=="delete" else "06b682",31)
			if code:
				resend=action("RESEND",638,465,234,send_code,"077cc4",20)
				action("CANCEL" if purpose=="delete" else "CHANGE EMAIL",890,465,264,change, "7441d3",21)
			else:
				words("No password needed. Codes expire in 5 minutes.",593,454,600,57,22,"aee9ff")
		"offline":
			words("Connect to restore your saved session.",590,196,610,66,26)
			submitting=action("RETRY",662,317,460,restore,"048dbb")
		"storage":
			words("Unable to unlock the saved session.",590,210,610,70,26)
			action("RESET LOGIN",662,356,460,clear_local)
		"account":
			words(uid,600,168,590,54,22,"59ffff")
			action("BACK TO LOBBY",651,240,480,enter,"069f84")
			action("SIGN OUT / SWITCH",651,338,480,logout)
			action("DELETE NOVA ID",651,436,480,begin_delete,"bc365a")
		"delete":
			words("Permanently delete your ID and local profile?\nEnter your account email for a fresh code.",600,185,590,98,23)
			field=put(LineEdit.new(),635,287,520,78)
			field.add_theme_font_size_override("font_size",26)
			field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
			submitting=action("SEND DELETION CODE",643,388,500,submit,"cf3250")
			action("CANCEL",643,469,500,change)
		"migrate":
			words("Link this device’s original lobby progress to",591,182,610,52,24)
			words(email,630,236,530,44,23,"60ffff")
			words("This one-time choice cannot be undone.",591,279,610,51,23)
			action("LINK MY PROGRESS",646,351,500,migrate,"0ca378")
			action("START FRESH",644,447,237,enter,"2174c4",20)
			action("SWITCH ID",901,447,238,logout,"6733ce",20)
func _process(_dt):
	var ms=Time.get_ticks_msec()
	if busy and view!="offline" and is_instance_valid(submitting):submitting.text="CONNECTING"+".".repeat(int(ms/370)%4)
	if is_instance_valid(resend):
		resend.text="RESEND" if ms>=next_send else "RESEND IN %ds"%ceili((next_send-ms)/1000.)
	if not busy and renewal and ms>=renewal and (view=="lobby" or view=="account"):restore(view=="lobby")
func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and boot:
		if boot.failed or boot.stage=="retry":get_tree().quit()
		return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and not busy and not lobby:
		if view in ["code","delete"]:change()
		elif view=="account":enter()
		else:get_tree().quit()
	if what==NOTIFICATION_APPLICATION_PAUSED:idle_time=Time.get_unix_time_from_system()
	if what==NOTIFICATION_APPLICATION_RESUMED and lobby and Time.get_unix_time_from_system()-idle_time>600:renewal=1
func change():
	challenge=""
	var deleting=purpose=="delete"
	purpose="login"
	render("account" if deleting else "email")
func begin_delete():
	purpose="delete"
	render("delete")
func submit():
	if busy:return
	if view=="code":
		var code=field.text.strip_edges()
		if code.length()!=6 or not code.is_valid_int():
			message.text="Enter six digits."
			return
		call_api("verify",{"email":email,"challenge":challenge,"code":code,"purpose":purpose})
	else:
		email=field.text.strip_edges().to_lower()
		if not email.contains("@"):
			message.text="Enter a valid email address."
			return
		send_code()
func send_code():
	if Time.get_ticks_msec()<next_send:
		message.text="Please wait %ds before requesting a code."%ceili((next_send-Time.get_ticks_msec())/1000.)
		return
	call_api("send",{"email":email,"purpose":purpose})
func store_session(d):
	if OS.has_feature("android") and (not vault or not vault.writeVault(OS.get_user_data_dir(),"" if d.is_empty() else JSON.stringify(d))):
		close_lobby()
		renewal=0
		render("storage")
		return false
	saved=d
	return true
func close_lobby(keep_music=false):
	if music and not keep_music:
		music.free()
		music=null
	if lobby:
		lobby.save()
		remove_child(lobby)
		lobby.queue_free()
		lobby=null
func clear_local():
	close_lobby()
	renewal=0
	uid=""
	access=""
	email=""
	challenge=""
	purpose="login"
	if store_session({}):render("email")
func restore(silent=false):
	if busy or not saved.has("refresh"):return
	renewal=0
	background_refresh=silent
	if not silent:
		close_lobby()
		if boot:
			view="restoring"
			layer.hide()
	if not saved.has("nonce"):
		var copy=saved.duplicate()
		copy.nonce=Crypto.new().generate_random_bytes(32).hex_encode()
		if not store_session(copy):return
	call_api("refresh",{"refresh":saved.refresh,"nonce":saved.nonce})
func valid_rotation(d):
	for key in ["uid","access","refresh"]:
		if not d.get(key) is String or d[key].is_empty():return false
	if not uid.is_empty() and uid!=d.uid:return false
	return d.uid.is_valid_filename() and d.access.length()==64 and d.refresh.length()==64
func logout():
	call_api("logout",{})
func call_api(op,payload):
	if busy:return
	busy=true
	if is_instance_valid(message):message.text=""
	DisplayServer.virtual_keyboard_hide()
	var headers=PackedStringArray(["Content-Type: application/json"])
	if access!="":headers.append("Authorization: Bearer "+access)
	var status=0
	var d={}
	var attempt=0
	while true:
		net.timeout=7 if op=="refresh" else 18
		status=0
		d={}
		var err=net.request(URL+op,headers,HTTPClient.METHOD_POST,JSON.stringify(payload))
		if err==OK:
			var response=await net.request_completed
			if response[0]==HTTPRequest.RESULT_SUCCESS:
				status=response[1]
				var parsed=JSON.parse_string(response[3].get_string_from_utf8())
				if parsed is Dictionary:d=parsed
		if op!="refresh":break
		if status==200 and valid_rotation(d):break
		if status==401 and d.get("error")=="unauthorized":
			busy=false
			background_refresh=false
			clear_local()
			return
		# A lost reply can follow a committed server rotation. Reuse the
		# persisted nonce and refresh token until a complete reply arrives.
		if attempt<2 and status!=429:
			await get_tree().create_timer([.65,1.5][attempt]).timeout
			attempt+=1
			continue
		if not boot:
			busy=false
			background_refresh=false
			close_lobby()
			render("offline")
			return
		await boot.ask_retry()
		attempt=0
	busy=false
	if status!=200 or d.is_empty():
		if status==401:
			restore()
			return
		if d.get("wait",0)>0:next_send=Time.get_ticks_msec()+int(d.wait)*1000
		if submitting:submitting.text="TRY AGAIN"
		var errors={"email":"Check your email address.","invalid_code":"Invalid, expired or used code. Try again or request a new one.","limited":"Too many requests. Please try later.","cooldown":"Please wait before requesting another code.","sender_unavailable":"Email sign-in is awaiting sender authorization.","delivery_failed":"Email could not be sent. Please try again later.","daily_limit":"Daily email limit reached. Please try tomorrow.","account_mismatch":"Check your account address or sign in again."}
		message.text=errors.get(d.get("error",""),"Connection failed. Check your internet and retry.")
		return
	if op=="send":
		challenge=d.challenge
		next_send=Time.get_ticks_msec()+60000
		render("code")
	elif op=="logout":clear_local()
	elif d.get("deleted",false):
		DirAccess.remove_absolute(Profiles.path(uid))
		if FileAccess.file_exists(Profiles.path(uid)+".v020"):DirAccess.remove_absolute(Profiles.path(uid)+".v020")
		clear_local()
	else:
		uid=d.uid
		access=d.access
		purpose="login"
		if not store_session({"refresh":d.refresh,"email":email if op=="verify" else saved.get("email","")}):return
		email=saved.email
		renewal=Time.get_ticks_msec()+720000
		if background_refresh:
			background_refresh=false
			return
		if FileAccess.file_exists(Profiles.LEGACY) and not FileAccess.file_exists(Profiles.path(uid)):render("migrate")
		else:enter()
func migrate():
	if Profiles.claim(uid):enter()
	else:message.text="Could not move your save. The old file is preserved."
func enter():
	if uid.is_empty() or access.is_empty():return
	if Time.get_ticks_msec()>=renewal:
		restore()
		return
	view="lobby"
	layer.hide()
	lobby=load("res://main.tscn").instantiate()
	if not music:
		music=load("res://music.gd").new()
		add_child(music)
	lobby.session=self
	lobby.audio=music
	lobby.profile_path=Profiles.path(uid)
	lobby.account_requested.connect(open_account.call_deferred)
	add_child(lobby)
func open_account():
	if busy:return
	close_lobby(true)
	render("account")
