extends CanvasLayer
const Title=preload("res://title.ttf")
const ART="res://startup/art.webp"
const FILES=[
	"city.png","icon.png","neon.wav","tap.wav","whoosh.wav","pick.wav",
	"crew/PIP.glb","crew/TITAN.glb","crew/VOLT.glb","crew/SHADOW.glb","crew/MEDIX.glb",
	"crew/suit.gdshader","model.gd","main.tscn"]
var black=ColorRect.new()
var logo=TextureRect.new()
var art=TextureRect.new()
var meter=Control.new()
var resources={}
var target=0.
var shown=0.
var stage="company"
var failed=false
var elapsed=0.
var departing=false
var veil=ColorRect.new()
func _ready():
	layer=90
	add_child(black)
	black.color=Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.add_child(veil)
	veil.color=Color.BLACK
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.add_child(logo)
	logo.texture=preload("res://startup/company.webp")
	logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	logo.material=ShaderMaterial.new()
	logo.material.shader=preload("res://startup/company.gdshader")
	logo.modulate.a=0.
	black.add_child(art)
	black.move_child(art,0)
	art.visible=false
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.material=ShaderMaterial.new()
	art.material.shader=preload("res://startup/edges.gdshader")
	art.add_child(meter)
	meter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meter.draw.connect(draw_meter)
	black.resized.connect(layout)
	layout()
func layout():
	var s=black.size
	if s.x<=0 or s.y<=0:return
	var side=minf(s.y*.59,s.x*.42)
	logo.size=Vector2.ONE*side
	logo.position=s*.5-logo.size*Vector2(.5,.468)
	var ratio=(s.x/s.y)/(16./9.)
	art.material.set_shader_parameter("extent",Vector2(maxf(1.,ratio),maxf(1.,1./ratio)))
	meter.queue_redraw()
func _process(dt):
	if stage=="company":
		elapsed+=minf(dt,.1)
		var t=elapsed
		if not departing:logo.modulate.a=smoothstep(0.,.39,t)
	elif shown<target:
		shown=move_toward(shown,target,minf(dt,.08)*155.)
		meter.queue_redraw()
func text(value,x,y,w,sz):
	var pos=Vector2(x,y)
	meter.draw_string_outline(Title,pos,value,HORIZONTAL_ALIGNMENT_CENTER,w,sz,8,Color("110d22"))
	meter.draw_string(Title,pos,value,HORIZONTAL_ALIGNMENT_CENTER,w,sz,Color.WHITE)
func box(x,y,w,h,color):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(color)
	style.set_corner_radius_all(mini(8,int(w/2)))
	meter.draw_style_box(style,Rect2(x,y,w,h))
func draw_meter():
	var s=meter.size
	var safe=Rect2(Vector2.ZERO,s)
	if OS.has_feature("android"):
		var area=DisplayServer.get_display_safe_area()
		var scale=s/Vector2(DisplayServer.window_get_size())
		if area.has_area():safe=Rect2(Vector2(area.position)*scale,Vector2(area.size)*scale)
	var w=minf(safe.size.x*.56,safe.size.y*.91)
	var x=safe.get_center().x-w*.5
	var y=safe.end.y-63
	text("LOADING..." if not failed else "RESOURCE ERROR • RESTART",x,y-11,w,29)
	box(x-5,y-5,w+10,43,"0e091c")
	box(x,y,w,33,"312644")
	box(x+2,y+2,w-4,28,"171324")
	var fill=(w-4)*shown/100.
	if fill>1:
		box(x+2,y+2,fill,29,"df7105")
		box(x+2,y+2,fill,24,"ffbe0a")
		box(x+3,y+3,fill-1,8,"ffea65")
	text(str(floori(shown))+"%",x,y+26,w,25)
func begin():
	if ResourceLoader.load_threaded_request(ART)!=OK:return false
	while ResourceLoader.load_threaded_get_status(ART)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(ART)!=ResourceLoader.THREAD_LOAD_LOADED:return false
	art.texture=ResourceLoader.load_threaded_get(ART)
	# Warm the texture and shader behind the opaque company layer.
	art.show()
	await get_tree().process_frame
	await get_tree().process_frame
	while elapsed<1.59:await get_tree().process_frame
	departing=true
	var fade=create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(logo,"modulate:a",0.,.39)
	fade.parallel().tween_property(veil,"modulate:a",0.,.21).set_delay(.18)
	await fade.finished
	veil.hide()
	logo.hide()
	stage="resources"
	await get_tree().process_frame
	await get_tree().process_frame
	var active=[]
	var next=0
	while resources.size()<FILES.size():
		while active.size()<3 and next<FILES.size():
			var path="res://"+FILES[next]
			if ResourceLoader.load_threaded_request(path)!=OK:return false
			active.append(path)
			next+=1
		for path in active.duplicate():
			var status=ResourceLoader.load_threaded_get_status(path)
			if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
			if status!=ResourceLoader.THREAD_LOAD_LOADED:return false
			resources[path]=ResourceLoader.load_threaded_get(path)
			active.erase(path)
			target=70.*resources.size()/FILES.size()
		await get_tree().process_frame
	return true
func finish():
	stage="ready"
	target=100.
	while shown<100.:await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var fade=create_tween()
	fade.tween_property(black,"modulate:a",0.,.16)
	await fade.finished

var retry_button
func ask_retry():
	stage="retry"
	var strip=ColorRect.new()
	strip.color=Color("100b30ec")
	art.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	strip.position-=Vector2(330,66)
	strip.size=Vector2(660,132)
	var copy=Label.new()
	strip.add_child(copy)
	copy.text="NOVA ID is unreachable.\nCheck your connection."
	copy.add_theme_font_override("font",preload("res://bold.ttf"))
	copy.add_theme_font_size_override("font_size",27)
	copy.position=Vector2(26,25)
	retry_button=preload("res://tile.gd").new()
	retry_button.paint="058eda"
	retry_button.text="RETRY"
	retry_button.add_theme_font_override("font",Title)
	retry_button.add_theme_font_size_override("font_size",29)
	strip.add_child(retry_button)
	retry_button.position=Vector2(421,30)
	retry_button.size=Vector2(206,74)
	await retry_button.pressed
	strip.queue_free()
	retry_button=null
	stage="session"
