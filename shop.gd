extends Node
const R=preload("res://roster.gd")
const TABS=["SPECIAL OFFERS","DAILY DEALS","SKINS","BOXES","RESOURCES"]
const PAINT=["ec6a1d","09b297","8834eb","087ce0","6642dc"]
const SKINS=["Golden PIP","Inferno TITAN","Cyber VOLT","Galaxy SHADOW","Angel MEDIX"]
const TIERS=["RARE","SUPER RARE","SUPER RARE","LEGENDARY","MYTHIC"]
const PAGES=["Shop","Wardrobe","Order","Reveal","Ledger"]
var a
var request=HTTPRequest.new()
var stock=[]
var wallet={}
var logs=[]
var tab=0
var chosen={}
var fancy=true
var busy=false
var connected=false
var revision=-1
var end_ms=0
var timer
var crate
var line
var pending={}
var mode_queue=[]
var scroll
var content
var offset=0
var finger=-1
var origin=Vector2.ZERO
var moving=false
var slide=0.0
var last_ms=0
var subpixel=0.
var orders=[]
var payment_busy=false
var method=""
var checkout_open=false
var recovery_done=false
func _notification(what):
	if what==NOTIFICATION_APPLICATION_RESUMED and checkout_open:
		checkout_open=false
		check_order.call_deferred()
func check_order():
	if a.data.has("razor_order"):pay("check",a.data.razor_order.id)
func confirm_order():
	if not chosen.get("checkout",false):
		buy(chosen.sku)
		return
	if payment_busy or busy:return
	if not connected or not a.data.get("test_wallet",false):
		a.toast("Sync the test wallet first")
		return
	if a.data.has("razor_order"):
		var previous=a.data.razor_order
		if previous.sku!=chosen.sku:
			a.toast("Check your previous test order in History")
			return
		pay("create" if previous.get("creating",false) else "resume",previous.id)
		return
	var id=Crypto.new().generate_random_bytes(16).hex_encode()
	a.data.razor_order={id=id,sku=chosen.sku,creating=true}
	if not a.save():
		a.data.erase("razor_order")
		a.toast("Cannot save test order")
		return
	pay("create",id)
func pay(action,id):
	if a.session:return
	if payment_busy or busy or not a.session or not a.data.get("test_wallet",false):return
	var body={action=action,id=id}
	if action=="create":body.sku=a.data.razor_order.sku
	method=action
	payment_busy=true
	busy=true
	var err=request.request("https://nova-pass-061-stage.parshuram843121.workers.dev/"+"payment",["Content-Type: application/json","Authorization: Bearer "+a.session.access],HTTPClient.METHOD_POST,JSON.stringify(body))
	if err!=OK:
		payment_busy=false
		offline()
func payment_response(result,code,body):
	payment_busy=false
	var d=JSON.parse_string(body.get_string_from_utf8()) if result==HTTPRequest.RESULT_SUCCESS else null
	if code!=200 or not d is Dictionary or not d.has("status"):
		if code==404 and method=="check" and a.data.get("razor_order",{}).get("creating",false):
			a.data.erase("razor_order")
			a.save()
		a.toast("Test order unverified • Sync to retry")
		return
	var status=str(d.status)
	if status in ["creating","pending"]:
		if a.data.has("razor_order"):a.data.razor_order.creating=status=="creating"
	else:a.data.erase("razor_order")
	a.save()
	if a.history.back()=="Order" and chosen.get("checkout",false) and status!="creating":
		a.history.pop_back()
		a.show_page()
	if method in ["create","resume"] and d.has("ticket") and status=="pending":
		checkout_open=OS.shell_open("https://nova-pass-061-stage.parshuram843121.workers.dev/"+"checkout#"+d.ticket)==OK
		if not checkout_open:a.toast("Browser unavailable • use History")
	else:a.toast("TEST MODE • "+status.replace("_"," ").to_upper())
	sync()
func refresh():
	if a.data.has("razor_order") and a.data.get("test_wallet",false) and connected:check_order()
	else:sync()
func resume_order(o):
	a.data.razor_order={id=o.id,sku=o.sku,creating=o.status=="creating"}
	a.save()
	pay("resume",o.id)
func _ready():
	a=get_parent()
	stock=JSON.parse_string(FileAccess.get_file_as_string("res://stock.json"))
	request.timeout=12
	add_child(request)
	request.request_completed.connect(received)
	pending=a.data.get("pending",{})
	if a.session:sync.call_deferred()
func equipped(i):
	return a.data.get("equipped",[]).has(i)
func sync():
	if busy:return
	if not a.session:
		a.toast("Connect to NOVA ID to use your wallet.")
		return
	busy=true
	var op="wallet" if pending.is_empty() else "purchase"
	var err=request.request("https://nova-pass-061-stage.parshuram843121.workers.dev/"+op,["Content-Type: application/json","Authorization: Bearer "+a.session.access],HTTPClient.METHOD_POST,JSON.stringify(pending))
	if err!=OK:offline()
func offline():
	connected=false
	busy=false
	a.toast("Wallet offline • Sync to retry safely")
func apply(d):
	stock=d.items
	revision=int(d.revision)
	wallet=d.wallet
	a.data.test_wallet=d.get("test_wallet",false)
	wallet.skins=wallet.skins.map(func(x):return int(x))
	logs=d.history
	orders=d.get("orders",[])
	end_ms=Time.get_ticks_msec()+int((d.expires-d.now)*1000)
	connected=true
	a.data.coins=int(wallet.coins)
	a.data.gems=int(wallet.gems)
	a.data.equipped=wallet.equipped.map(func(x):return int(x))
	a.data.suits=wallet.skins.duplicate()
	a.data.cloud_power=wallet.power.map(func(x):return int(x))
	for k in 5:
		var item=a.data.roster[R.NAMES[k]]
		item.power=maxi(a.data.cloud_power[k],int(a.data.get("legacy_levels",[1,0,0,0,0])[k]))
	for flag in ["claimed","season"]:
		a.data[flag]=wallet.claims.has(flag)
	a.data.skin=a.data.skin or wallet.claims.has("avatar")
	a.data.used=wallet.used.map(func(x):return int(x.substr(4)))
	a.season_ui.wallet(d)
	a.passport.enabled=d.get("profile_sync",false)
	if a.passport.enabled:a.passport.sync()
func received(result,code,_headers,body):
	if code==403:
		busy=false
		connected=false
		a.toast("QA account required • Switch in NOVA ID")
		return
	busy=false
	if payment_busy:
		payment_response(result,code,body)
		return
	if result!=HTTPRequest.RESULT_SUCCESS or code in [401,429] or code>=500:
		offline()
		return
	var d=JSON.parse_string(body.get_string_from_utf8())
	if not d is Dictionary:
		offline()
		return
	var sku=pending.get("sku","")
	pending={}
	a.data.erase("pending")
	if code!=200 or not d.has("wallet"):
		a.save()
		a.toast({"insufficient":"Not enough currency","owned":"Already owned","locked":"Unlock the brawler first","claimed":"Already claimed","expired":"Offer expired"}.get(d.get("error",""),"Wallet changed • review and retry"))
		if code==409 and sku!="":sync()
		return
	apply(d)
	a.save()
	var n=a.history.back()
	if n=="Order" and sku==chosen.sku:
		a.history.pop_back()
		if chosen.has("box") and d.has("tx"):
			a.go("Reveal")
			return
		a.sound("pick")
	elif n=="Confirm" and sku.begins_with("level"):a.history.pop_back()
	if a.hub.opened:a.hub.redraw_balance=true
	if not a.hub.opened and n in PAGES+["Home","Confirm","Season","Quests"]+R.NAMES and n!="Reveal":a.show_page()
	if not recovery_done and a.data.get("test_wallet",false) and d.has("orders"):
		recovery_done=true
		if not a.data.has("razor_order"):
			for o in orders:
				if o.status in ["creating","pending"]:
					a.data.razor_order={id=o.id,sku=o.sku,creating=o.status=="creating"}
					a.save()
					break
		if a.data.has("razor_order"):
			check_order.call_deferred()
			return
	if mode_queue.size():record(mode_queue.pop_front())
func record(i):
	if a.session:return
	if not a.session or a.data.used.has(i):return
	if busy:
		if not mode_queue.has(i):mode_queue.append(i)
	elif connected:buy("mode"+str(i))
func buy(sku):
	if a.session:
		a.toast("Store disabled in Pass QA")
		return
	if busy:
		a.toast("Sync in progress")
		return
	if not connected or not pending.is_empty():
		sync()
		return
	pending={sku=sku,revision=revision,nonce=Crypto.new().generate_random_bytes(16).hex_encode()}
	a.data.pending=pending
	if not a.save():
		a.toast("Storage unavailable")
		pending={}
		a.data.erase("pending")
		return
	sync()
func clear():
	if is_instance_valid(crate):crate.queue_free()
	crate=null
	timer=null
	scroll=null
	finger=-1
	slide=0
func set_tab(i):
	tab=i
	offset=0
	a.show_page()
func price(x):
	if x.get("disabled",false):return "UNAVAILABLE"
	if x.get("checkout",false):return "TEST • INR %.2f"%(x.paise/100.)
	if x.cost==0:return "FREE"
	return "%d %s"%[x.cost,x.get("currency","gems").to_upper()]
func detail(x):
	if x.sku.begins_with("pair."):return "2 × 300 Coins • 100%"
	if x.has("hero"):return R.NAMES[int(x.hero)]+" + premium skin"
	if x.has("skin"):return TIERS[int(x.skin)]+"  •  Cosmetic"
	if x.art=="gift":return "25 Coins only"
	if x.has("box"):return "%d Coins  •  100%%"%x.coins
	if x.sku=="avatar":return "Profile cosmetic"
	if x.has("coins"):return "Instant coin exchange"
	return "TEST MODE • Razorpay" if x.get("checkout",false) and not x.get("disabled",false) else "Payments disabled"
func status(x):
	if x.get("disabled",false):return "UNAVAILABLE"
	if x.has("hero") and wallet.get("power",[0,0,0,0,0])[int(x.hero)]>0:return "BRAWLER OWNED"
	if x.has("skin") and wallet.get("skins",[]).has(int(x.skin)):return "OWNED"
	if x.sku=="avatar" and a.data.skin:return "OWNED"
	if wallet.get("daily",[]).has(x.sku):return "CLAIMED"
	return ""
func header():
	a.button("HOME",1104,28,144,61,a.violet,a.library.home,22)
	for j in 2:
		var b=a.tile(676+j*207,29,180,53,a.ink)
		a.pic(b,["coin","gem"][j],-5,-6,61)
		a.label(b,[a.data.coins,a.data.gems][j],51,0,121,49,24)
func draw(n):
	header()
	match n:
		"Shop":list()
		"Wardrobe":wardrobe()
		"Order":order()
		"Reveal":reveal()
		"Ledger":ledger()
func list():
	a.label(a.page,"TEST SHOP" if a.data.get("test_wallet",false) else "NOVA SHOP",201,15,310,79,44,a.yellow,true)
	a.button("HISTORY",509,30,138,52,a.cyan,a.go.bind("Ledger"),19)
	for i in 5:
		a.button(TABS[i],35+243*i,115,232,62,a.yellow if i==tab else a.violet,set_tab.bind(i),23)
	scroll=a.place(ScrollContainer.new(),a.page,23,188,1234,440)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	content=a.place(Control.new(),scroll,0,0,1234,425)
	var items=stock.filter(func(x):return x.tab==tab)
	var w=367 if items.size()<=3 else 295
	content.custom_minimum_size=Vector2(maxi(1234,items.size()*(w+15)+20),424)
	for i in items.size():
		var x=items[i]
		var start=maxf(10.,(1234-items.size()*(w+15))*.5)
		var b=a.tile(start+i*(w+15),14,w,397,PAINT[(i+tab)%5],inspect.bind(x) if not x.get("disabled",false) else null,x.sku)
		b.reparent(content,false)
		var art="box3" if x.art=="gift" else x.art
		var image=a.pic(b,art,w/2-108,26,216)
		image.pivot_offset=Vector2(108,108)
		image.create_tween().tween_property(image,"rotation",.055,.54).from(-.13).set_trans(Tween.TRANS_BACK)
		var badge="SAVE %d  •  WAS %d GEMS"%[x.original-x.cost,x.original] if x.has("original") else ("ONCE DAILY" if x.has("daily") else TABS[tab])
		a.label(b,badge,0,4,w,31,17,"fff1ab")
		a.label(b,x.title.to_upper(),3,223,w-6,53,29,"ffffff",true)
		a.label(b,detail(x),2,270,w-4,36,19)
		var strip=a.place(ColorRect.new(),b,13,320,w-26,56)
		strip.color=Color("161339c1")
		var tag=status(x)
		a.label(b,tag if tag else price(x),7,319,w-14,58,25,"92fff2" if tag else "ffe064",true)
		b.modulate.a=0
		b.create_tween().tween_property(b,"modulate:a",1.,.22+i*.03)
	scroll.set_deferred("scroll_horizontal",offset)
	if items.is_empty():a.label(a.page,"Sync with NOVA ID for today’s offers",80,302,1120,80,33)
	timer=a.label(a.page,"",28,637,922,57,21,"ffeaab")
	a.button("SYNC",1026,636,211,57,a.mint,refresh,22)
func inspect(x):
	if is_instance_valid(scroll):offset=scroll.scroll_horizontal
	chosen=x
	if x.has("skin"):
		a.library.index=int(x.skin)
		fancy=true
		a.go("Wardrobe")
	elif status(x):a.toast(status(x))
	else:a.go("Order")
func customize():
	fancy=equipped(a.library.index)
	choose_skin(fancy,false)
	a.go("Wardrobe")
func choose_skin(value,redraw=true):
	fancy=value
	chosen=stock.filter(func(x):return x.sku=="skin"+str(a.library.index))[0]
	if redraw:a.show_page()
func wardrobe():
	var i=a.library.index
	var x=chosen
	a.label(a.page,"STYLE STUDIO",207,22,416,66,39,a.yellow,true)
	for j in 2:
		var b=a.tile(49,144+222*j,241,202,a.yellow if fancy==bool(j) else a.violet,choose_skin.bind(bool(j)),"style"+str(j))
		a.pic(b,("skin" if j else "portrait")+str(i),44,0,151)
		a.label(b,SKINS[i] if j else "Default",0,145,241,44,23,"ffffff",true)
	var owned=not fancy or wallet.get("skins",[]).has(i)
	var panel=a.tile(906,158,333,322,PAINT[i])
	a.label(panel,SKINS[i] if fancy else R.NAMES[i],0,25,333,53,30,"ffffff",true)
	a.label(panel,TIERS[i] if fancy else "DEFAULT",0,94,333,42,22,"fff284")
	a.label(panel,"Cosmetic only",0,146,333,40,21)
	a.label(panel,("OWNED" if owned else price(x)),0,214,333,68,32,"ffef80",true)
	if not owned and status(x)=="":a.button("REVIEW",906,515,333,80,a.yellow,a.go.bind("Order"))
	elif owned and equipped(i)!=fancy and a.data.roster[R.NAMES[i]].power:
		a.button("EQUIP",906,515,333,80,a.mint,buy.bind(("equip" if fancy else "default")+str(i)))
	else:a.label(a.page,"EQUIPPED" if equipped(i)==fancy else "Unlock brawler first",890,515,370,77,24)
	a.label(a.page,"DRAG TO ROTATE",380,634,520,53,23)
func order():
	var x=chosen
	var b=a.tile(211,136,858,445,a.navy)
	a.pic(b,"box3" if x.art=="gift" else x.art,18,55,294)
	a.label(b,x.title,316,53,526,63,40,"ffffff",true)
	a.label(b,detail(x),310,136,538,50,25)
	a.label(b,"Cost  •  "+price(x),311,202,535,59,29,"ffe166")
	a.label(b,"TEST MODE • Opens Razorpay in browser" if x.get("checkout",false) else "Fixed contents • No random drops" if x.has("box") else ("Once per UTC day" if x.has("daily") else "NOVA ID purchase"),304,270,546,44,22)
	a.button("CANCEL",531,484,216,68,a.violet,a.back,22)
	a.button("CONFIRM",774,484,244,68,a.mint,confirm_order,24)
func reveal():
	crate=preload("res://crate.gd").new()
	a.add_child(crate)
	crate.build(int(chosen.box))
	crate.scale=Vector3.ONE*.84
	crate.position.y=.22
	crate.open()
	a.label(a.page,chosen.title.to_upper(),202,23,465,64,37,a.yellow,true)
	var reward=a.label(a.page,"+%d COINS"%chosen.coins,264,476,754,104,69,a.yellow,true)
	reward.pivot_offset=reward.size/2
	reward.scale=Vector2.ZERO
	reward.create_tween().tween_property(reward,"scale",Vector2.ONE,.48).set_delay(.74).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.button("CONTINUE",443,600,394,77,a.mint,a.back)
func ledger():
	a.label(a.page,"HISTORY",209,20,389,73,41,a.yellow,true)
	var s=a.place(ScrollContainer.new(),a.page,115,152,1050,490)
	s.mouse_filter=Control.MOUSE_FILTER_STOP
	var rows=a.place(Control.new(),s,0,0,1020,500)
	rows.custom_minimum_size=Vector2(1010,(logs.size()+orders.size())*65+20)
	for j in orders.size():
		var o=orders[j]
		a.label(rows,"TEST MODE  /  %s  /  %s  /  %s"%[o.sku,o.id.left(8),o.status],0,j*65,730,58,22)
		if o.status in ["pending","creating"]:
			var action=a.button("RESUME",755,6+j*65,215,47,a.cyan,resume_order.bind(o),19)
			action.reparent(rows,false)
	for i in logs.size():
		var e=logs[i]
		var date=Time.get_datetime_string_from_unix_time(int(e.at),true)
		a.label(rows,"%s UTC   /   %s   /   %+d Coins   %+d Gems"%[date,e.sku,e.coins,e.gems],0,(i+orders.size())*65,1000,61,22)
	if logs.is_empty() and orders.is_empty():a.label(a.page,"No transactions yet",0,274,1280,82,32)
	a.label(a.page,("TEST WALLET • " if a.data.get("test_wallet",false) else "Last 50 transactions • ")+(("Legacy pending review • %d Coins, %d Gems"%[a.data.legacy_coins,a.data.legacy_gems]) if a.data.get("review",false) else "NOVA ID"),100,650,1080,45,20)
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
		for b in content.get_children():
			if b is Button and b.has_meta("action") and b.get_global_rect().has_point(e.position):
				b.pressed.emit()
				break
	return true
func _process(dt):
	if is_instance_valid(timer):
		var t=maxi(0,int((end_ms-Time.get_ticks_msec())/1000.))
		timer.text="Syncing…" if busy else ("Offline • Sync required" if not connected else ("Offers reset in %02d:%02d:%02d UTC"%[t/3600,t/60%60,t%60] if tab<2 else "Swipe to browse  •  "+(("TEST MODE • No real funds" if stock.any(func(x):return x.has("paise")) else "Payments disabled") if tab==4 else "Cosmetic and fixed rewards only")))
		if t==0 and connected and not busy:sync()
	if finger!=-1 or not is_instance_valid(scroll) or abs(slide)<5:return
	subpixel+=slide*dt
	scroll.scroll_horizontal+=int(subpixel)
	subpixel-=int(subpixel)
	slide*=exp(-7*dt)
