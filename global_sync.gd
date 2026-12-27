extends Node
# One instance per authenticated lobby. No tokens or account data in static state.
signal changed(feature:String)
const URL="https://nova-sync-064-stage.parshuram843121.workers.dev/"
var a
var uid
var http:HTTPRequest
var handlers={}
var queue=[]
var current={}
var cursor=""
var due=0
var last=-10000
var failures=0
var blocked=false
var paused=false
var retry_at=0
func register(key,callback):
	handlers[key]=callback
func _ready():
	a=get_parent()
	if not a.session:
		set_process(false)
		return
	uid=a.session.uid
	http=HTTPRequest.new()
	http.timeout=14
	add_child(http)
	http.request_completed.connect(done)
	register("purchase",a.shop.received)
	register("profile",a.passport.response)
	register("layout",layout_done)
	register("season",a.season_ui.receive)
	register("sync",apply_delta)
	a.shop.busy=true
	schedule("sync",{})
func valid():
	return is_inside_tree() and a.session and a.session.uid==uid and not a.is_queued_for_deletion()
func schedule(feature,payload):
	if not valid() or blocked or not handlers.has(feature):return
	if current.get("key")==feature and current.body==payload:return
	for job in queue:
		if job.key==feature and job.body==payload:return
	queue.append({key=feature,body=payload.duplicate(true)})
func invalidate(force=false):
	if force:cursor=""
	due=mini(due,Time.get_ticks_msec()+120)
func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED:paused=true
	if what==NOTIFICATION_APPLICATION_RESUMED:
		paused=false
		retry_at=0
		invalidate()
func endpoint():return URL
func _process(_dt):
	if paused or blocked or not valid() or current or Time.get_ticks_msec()<retry_at:return
	var now=Time.get_ticks_msec()
	if queue.is_empty() and now>=due and now-last>=1200 and (not is_instance_valid(a.battle) or a.season_ui.state.get("verifying",false)):
		schedule("sync",{})
	if queue.is_empty():return
	current=queue.pop_front()
	if current.key=="sync":
		current.body={cursor=cursor}
		last=now
	var err=http.request(endpoint()+current.key,["Authorization: Bearer "+a.session.access,"Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(current.body))
	if err!=OK:retry(0)
func retry(code):
	if current.key=="season" and current.body.action=="begin":
		a.season_ui.busy=false
		invalidate()
	else:
		queue.push_front(current)
	current={}
	failures+=1
	retry_at=Time.get_ticks_msec()+int(minf(60000,800*pow(2,mini(7,failures-1))))+randi_range(0,450)
	if code==429:retry_at+=15000
	if code==401 and a.session.has_method("restore"):a.session.restore(true)
	if failures==3 and not is_instance_valid(a.battle):a.toast("Connection interrupted • retrying automatically")
func done(result,code,headers,body):
	if not valid():return
	if result!=OK or code in [401,408,429] or code>=500 or not JSON.parse_string(body.get_string_from_utf8()) is Dictionary:
		retry(code)
		return
	if code==403:
		blocked=true
		a.shop.busy=false
		a.toast("QA access required • Switch NOVA ID")
		return
	var job=current
	current={}
	failures=0
	handlers[job.key].call(result,code,headers,body)
	if job.key!="sync":
		if job.key=="season" and (job.body.action=="finish" or code!=200):invalidate()

		if job.key=="purchase" and code!=200:invalidate(true)
		changed.emit(job.key)
func apply_delta(_result,code,_headers,body):
	var d=JSON.parse_string(body.get_string_from_utf8())
	var s=a.season_ui
	var p=a.passport
	var w=a.shop
	if code!=200 or not d.has("cursor"):
		due=Time.get_ticks_msec()+10000
		return
	cursor=d.cursor
	due=Time.get_ticks_msec()+(1600 if d.verifying else 45000)
	if not d.has("wallet"):return
	w.apply(d)
	if a.data.get("layout_dirty",false) or (d.lr==0 and a.data.has("controls")):push_layout()
	elif d.lr>a.data.get("layout_rev",0):
		var c=d.layout
		c.pos=c.pos.map(func(p):return Vector2(p[0],p[1]))
		a.data.controls=c
		a.data.layout_rev=int(d.lr)
	w.busy=false
	if not s.busy:
		s.state=d.season
		s.state.verifying=d.verifying
		s.state.taken=s.state.taken.map(func(x):return int(x))
		s.stamp=Time.get_ticks_msec()
	else:cursor=""
	if not p.pending and p.conflict==null:
		if a.data.get("profile_dirty",false):p.sync()
		elif d.profile.revision>a.data.get("profile_rev",0):
			p.sent=null
			p.response(OK,200,[],JSON.stringify(d.profile).to_utf8_buffer())
	a.save()
	if not w.pending.is_empty() and not w.busy:w.sync()
	if a.data.has("pass_pending") and not s.busy:s.refresh()
	if not a.hub.opened and not is_instance_valid(a.battle) and a.history.back() in ["Home","Season","Passes","Season Quests","Shop","Brawlers","Profile"]:
		a.show_page()
	changed.emit("sync")

func _exit_tree():
	if http:http.cancel_request()
	queue.clear()
	current={}
	handlers.clear()

var sending_layout
func push_layout():
	if sending_layout!=null or not valid():return
	sending_layout=a.data.controls.duplicate(true)
	var body=sending_layout.duplicate(true)
	body.merge(preload("res://battle/controls.gd").DEFAULT.duplicate(true))
	body.pos=body.pos.map(func(p):return [p.x,p.y])
	schedule("layout",{rev=a.data.get("layout_rev",0),layout=body})
func layout_done(_result,code,_headers,body):
	var reply=JSON.parse_string(body.get_string_from_utf8())
	var different=sending_layout!=a.data.controls
	sending_layout=null
	if code==409:
		a.data.layout_backup=a.data.controls.duplicate(true)
		a.data.layout_rev=0
		a.data.layout_dirty=false
		invalidate(true)
		a.toast("Layout changed on another device • local copy backed up")
	elif code==200:
		a.data.layout_rev=int(reply.rev)
		a.data.layout_dirty=different
		if different:push_layout()
	a.save()
