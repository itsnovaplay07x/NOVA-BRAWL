extends AudioStreamPlayer

var enabled=false
var suspended=false
var bridge
var requested=false
var last_check=0

func _ready():
	stream=preload("res://neon.wav")
	if OS.has_feature("android"):
		bridge=JavaClassWrapper.wrap("games.novabrawl.lobby.MusicFocus")
	set_process(false)

func configure(level):
	volume_db=linear_to_db(level*.006)
	enabled=level>0
	sync_playback()

func sync_playback():
	var active=enabled and not suspended
	if bridge and requested!=active:
		if active:
			bridge.acquire(Engine.get_singleton("AndroidRuntime").getApplicationContext())
		else:
			bridge.release()
		requested=active
	set_process(requested)
	apply_focus(active and (not bridge or bridge.granted()))

func apply_focus(allowed):
	if not allowed:
		if has_stream_playback():stream_paused=true
	elif stream_paused:
		stream_paused=false
	elif not playing:
		play()

func _process(_delta):
	var now=Time.get_ticks_msec()
	if now-last_check>=60:
		last_check=now
		apply_focus(bridge.granted())

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:
		suspended=what==NOTIFICATION_APPLICATION_PAUSED
		sync_playback()

func _exit_tree():
	if requested:bridge.release()
	requested=false
	stop()

var lobby_time=0.
func track(key):
	var next=load("res://battle/"+key+".wav") if key else preload("res://neon.wav")
	if stream==next:return
	if stream==preload("res://neon.wav"):lobby_time=get_playback_position()
	stop()
	stream=next
	sync_playback()
	if not key and playing:seek(lobby_time)
