extends Node
const R=preload("res://roster.gd")
var a
var query=""
var order=0
var favorites=false
var scroll
var content
var offset=0
var index=0
var expected=-1
const SORT=["RARITY","TROPHIES","POWER","NAME"]

func item(i):
	return a.data.roster[R.NAMES[i]]
func reset():
	query=""
	offset=0
	favorites=false
func open(i):
	if is_instance_valid(scroll):offset=scroll.scroll_vertical
	index=i
	a.go(R.NAMES[i])
func home():
	a.history=["Home"]
	a.show_page()
func draw_list():
	finger=-1
	slide=0.0
	a.label(a.page,"BRAWLERS",246,24,530,73,48,"ffffff",true)
	var have=0
	for n in R.NAMES:
		if a.data.roster[n].power:have+=1
	a.label(a.page,"%d / %d OWNED"%[have,R.NAMES.size()],715,30,290,58,29,"ffdb46",true)
	var search=a.place(LineEdit.new(),a.page,62,121,455,61)
	search.mouse_filter=Control.MOUSE_FILTER_STOP
	search.add_theme_font_override("font",a.font)
	search.add_theme_font_size_override("font_size",26)
	search.placeholder_text="Search by name"
	search.clear_button_enabled=true
	search.max_length=20
	search.text=query
	search.text_changed.connect(filter_text)
	a.button("SORT  •  "+SORT[order],546,121,338,63,a.cyan,cycle,24)
	a.button("FAVORITES"+("  ON" if favorites else ""),911,121,301,63,a.yellow if favorites else a.violet,toggle_filter,23)
	scroll=a.place(ScrollContainer.new(),a.page,32,201,1220,510)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=12
	content=Control.new()
	scroll.add_child(content)
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rebuild()
	scroll.set_deferred("scroll_vertical",offset)
func filter_text(s):
	query=s
	scroll.scroll_vertical=0
	rebuild()
func cycle():
	order=(order+1)%SORT.size()
	offset=0
	a.show_page()
func toggle_filter():
	favorites=not favorites
	offset=0
	a.show_page()
func earlier(i,j):
	if order==1 and item(i).cups!=item(j).cups:return item(i).cups>item(j).cups
	if order==2 and item(i).power!=item(j).power:return item(i).power>item(j).power
	if order==3:return R.NAMES[i]<R.NAMES[j]
	return i<j
func rebuild():
	for child in content.get_children():child.free()
	var y=2
	for owned in [true,false]:
		var hits=[]
		for i in R.NAMES.size():
			if (item(i).power>0)!=owned:continue
			if favorites and not item(i).favorite:continue
			if not query.strip_edges().is_empty() and not R.NAMES[i].contains(query.strip_edges().to_upper()):continue
			hits.append(i)
		hits.sort_custom(earlier)
		var heading="OWNED BRAWLERS" if owned else "BRAWLERS TO UNLOCK"
		var h=a.label(content,heading+"   •   "+str(hits.size()),33,y,970,50,27,"6dffff" if owned else "ffcc4e",true)
		h.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		y+=58
		if owned and hits.size()==1:
			var chosen=hits[0]
			var stats=item(chosen)
			var panel=a.tile(418,y+4,748,213,a.navy)
			panel.reparent(content,false)
			panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
			a.label(panel,R.CLASS[chosen].to_upper(),12,15,358,52,29,"67ffff",true)
			a.label(panel,"HEALTH    "+str(R.stat(R.HP[chosen],stats.power)),13,76,353,49,25)
			a.label(panel,"DAMAGE    "+str(R.stat(R.DMG[chosen],stats.power)),13,129,353,49,25)
			a.label(panel,R.ATTACK[chosen],354,18,360,44,25,"ffffff")
			a.label(panel,"SUPER",354,77,360,33,20,"ffdf31",true)
			a.label(panel,R.ULT[chosen],345,115,378,59,28,"ffdf31")
		for k in hits.size():
			var i=hits[k]
			var d=item(i)
			var b=a.tile(30+390*(k%3),y+246*floor(k/3.),362,222,R.COLORS[i],open.bind(i),"Details "+R.NAMES[i])
			b.reparent(content,false)
			b.mouse_filter=Control.MOUSE_FILTER_PASS
			a.pic(b,"portrait"+str(i),5,13,191)
			a.label(b,R.NAMES[i],159,28,199,57,34,"ffffff",true)
			a.label(b,R.RARITY[i],169,78,178,32,22,"fff2ab")
			if owned:
				a.pic(b,"cup",192,115,39)
				a.label(b,d.cups,226,115,84,39,24)
				a.label(b,"POWER  "+str(d.power),166,159,183,44,25,"ffffff",true)
			else:
				a.label(b,"LOCKED",179,111,160,39,22,"ffffff",true)
				a.pic(b,"gem",194,154,49)
				a.label(b,R.COST[i],236,152,80,52,30,"72ffb6")
			if d.favorite:a.pic(b,"crown",3,-5,52)
			if R.NAMES[i]==a.data.hero:a.label(b,"SELECTED",8,172,167,40,20,"ffe541",true)
		if hits.is_empty():
			a.label(content,"No matches" if query!="" or favorites else "None remaining",10,y,460,46,23)
		y+=maxi(60,ceili(hits.size()/3.)*246)
	content.custom_minimum_size=Vector2(1200,y+12)

func wrapped_label(b,txt,x,y,w,h,sz):
	var l=a.label(b,txt,x,y,w,h,sz)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
func details(i):
	index=i
	var d=item(i)
	var level=maxi(d.power,1)
	var left=a.tile(33,131,343,395,R.COLORS[i])
	a.label(left,R.NAMES[i],0,16,343,72,53,"ffffff",true)
	a.label(left,R.CLASS[i]+"  •  "+R.RARITY[i],0,85,343,39,22,"ffeb79")
	a.pic(left,"cup",100,130,50)
	a.label(left,d.cups,153,131,86,48,30)
	wrapped_label(left,R.BIO[i],26,182,291,157,22)
	a.label(left,R.ATTACK[i].to_upper(),8,333,327,49,23,"72ffff",true)
	var right=a.tile(897,115,350,400,a.navy)
	a.label(right,"POWER   %d / 11"%level if d.power else "LOCKED   •   LV 1",0,9,350,57,30,"ffdc33",true)
	var stats=[["HEALTH",R.stat(R.HP[i],level)],["DAMAGE",R.stat(R.DMG[i],level)],["RANGE",str(R.RANGE[i])+" m"],["RELOAD",str(R.RELOAD[i])+" s"],["MOVE",str(R.SPEED[i])+" m/s"]]
	for k in stats.size():
		var l=a.label(right,stats[k][0],31,68+k*37,164,38,22)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		a.label(right,stats[k][1],167,68+k*37,161,38,23,"67ffcb")
	a.label(right,R.ULT[i].to_upper(),5,260,340,42,24,"ffd944",true)
	wrapped_label(right,R.ABILITY[i],21,300,307,81,20)
	var balance=a.tile(421,26,431,60,a.ink)
	for k in 2:
		a.pic(balance,["coin","gem"][k],10+210*k,0,55)
		a.label(balance,[a.data.coins,a.data.gems][k],65+210*k,0,140,56,25)
	if d.power<11:
		var txt="UPGRADE   "+str(R.PRICES[level-1])+"    " if d.power else "UNLOCK   "+str(R.COST[i])+" GEMS"
		var purchase=a.button(txt,900,531,346,68,a.yellow if d.power else a.mint,offer,25)
		if d.power:a.pic(purchase,"coin",281,9,43)
	else:a.label(a.page,"MAX POWER",900,531,346,68,30,"ffdd42",true)
	a.button("PREVIEW",82,546,242,56,a.cyan,a.go.bind("Preview"),23)
	if d.power:a.button("SELECT",37,620,287,76,a.mint,select,29)
	else:a.label(a.page,"LOCKED",37,620,287,76,28,"ffdf7e",true)
	a.button("TRY",343,620,228,76,a.yellow,a.go.bind("Practice"),32)
	a.button("FAVORITED" if d.favorite else "FAVORITE",590,620,288,76,R.COLORS[i] if d.favorite else a.violet,favorite,26)
	a.button("CUSTOMIZE",898,620,348,76,a.navy,a.toast.bind("Customization is not available yet."),26)
func favorite():
	var d=item(index)
	d.favorite=not d.favorite
	a.save()
	a.show_page()
func select():
	if item(index).power<1:return
	a.data.hero=R.NAMES[index]
	a.save()
	home()
	a.sound("pick")
func offer():
	expected=item(index).power
	a.go("Confirm")
func confirmation():
	var i=index
	var currency="Coins" if expected else "Gems"
	var price=R.PRICES[expected-1] if expected else R.COST[i]
	var b=a.tile(246,133,788,448,R.COLORS[i])
	a.pic(b,"portrait"+str(i),26,66,266)
	a.label(b,R.NAMES[i],26,318,267,64,42,"ffffff",true)
	a.label(b,("POWER %d   >   %d"%[expected,expected+1]) if expected else "UNLOCK AT LV 1",285,35,480,64,33,"ffe565",true)
	for k in 2:
		var base=[R.HP,R.DMG][k][i]
		var before=str(R.stat(base,expected))+"   >   " if expected else ""
		a.label(b,["Health   ","Damage   "][k]+before+str(R.stat(base,expected+1)),284,112+57*k,477,54,29)
	a.label(b,"Cost   %d %s"%[price,currency],275,234,492,48,28,"ffe370")
	a.label(b,"Available   "+str(a.data[currency.to_lower()]),275,280,492,46,24)
	a.button("CANCEL",538,490,204,67,a.navy,a.back,23)
	a.button("CONFIRM",758,490,224,67,a.mint,confirm,23)
func confirm():
	if a.history.back()!="Confirm" or expected<0:return
	var before=a.data.duplicate(true)
	if not R.buy(a.data,index,expected):
		a.toast("Not enough "+("Coins" if expected else "Gems")+" for this purchase.")
		return
	if not a.save():
		a.data=before
		a.toast("Save failed. No purchase was made.")
		return
	expected=-1
	a.back()
	a.sound("pick")

# Capture swipes before child buttons receive an emulated mouse press.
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
		for b in content.get_children():
			if b is Button and b.has_meta("action") and b.get_global_rect().has_point(e.position):
				b.pressed.emit()
				break
	return true
func _process(dt):
	if finger!=-1 or not is_instance_valid(scroll) or abs(slide)<5:return
	subpixel+=slide*dt
	scroll.scroll_vertical+=int(subpixel)
	subpixel-=int(subpixel)
	slide*=exp(-7*dt)
