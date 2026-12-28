extends Node
# One instance per authenticated lobby. No tokens or account data in static state.
signal changed(feature:String)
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
	register("wallet",apply_wallet)
	a.shop.busy=true
	schedule("wallet",{})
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
func endpoint():return a.session.URL
func _process(_dt):
	if paused or blocked or not valid() or current or Time.get_ticks_msec()<retry_at:return
	var now=Time.get_ticks_msec()
	if queue.is_empty() and now>=due and now-last>=1200 and (not is_instance_valid(a.battle) or a.season_ui.state.get("verifying",false)):
		schedule("wallet",{})
	if queue.is_empty():return
	current=queue.pop_front()
	if current.key=="wallet":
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
		a.toast("Account access denied • Check NOVA ID")
		return
	var job=current
	current={}
	failures=0
	handlers[job.key].call(result,code,headers,body)
	if job.key!="wallet":
		if job.key=="purchase" and code!=200:invalidate(true)
		changed.emit(job.key)
func apply_wallet(_result,code,_headers,body):
	var d=JSON.parse_string(body.get_string_from_utf8())
	var w=a.shop
	var p=a.passport
	if code!=200 or not d.get("wallet") is Dictionary or not d.has_all(["revision","items","expires","now","history"]):
		due=Time.get_ticks_msec()+10000
		return
	var new_cursor=str(d.revision)+"/"+str(d.expires)
	due=Time.get_ticks_msec()+45000
	if cursor==new_cursor and w.connected and w.pending.is_empty():return
	cursor=new_cursor
	w.apply(d)
	w.busy=false
	a.save()
	if not w.pending.is_empty():w.sync()
	elif not w.mode_queue.is_empty():w.record(w.mode_queue.pop_front())
	if p.enabled and not p.pending and p.conflict==null:p.sync()
	if not a.hub.opened and not is_instance_valid(a.battle) and a.history.back() in ["Home","Season","Passes","Season Quests","Shop","Brawlers","Profile"]:
		a.show_page()
	changed.emit("wallet")

func _exit_tree():
	if http:http.cancel_request()
	queue.clear()
	current={}
	handlers.clear()
