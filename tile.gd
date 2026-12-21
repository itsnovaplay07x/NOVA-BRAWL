extends Button
var paint=""
var down=false
func _ready():
	flat=true
	focus_mode=FOCUS_NONE
	for state in ["normal","hover","pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button_down.connect(func():down=true;scale=Vector2(.94,.94);queue_redraw())
	button_up.connect(func():down=false;scale=Vector2.ONE;queue_redraw())
func shape(c,h,y=0.0):
	var w=size.x
	var s=min(9.,w*.08)
	draw_colored_polygon(PackedVector2Array([Vector2(s+6,y),Vector2(w-6,y),Vector2(w,y+6),Vector2(w-s,y+h-6),Vector2(w-s-6,y+h),Vector2(6,y+h),Vector2(0,y+h-6),Vector2(s,y+6)]),c)
func _draw():
	if paint=="":return
	var c=Color(paint)
	var h=size.y
	var w=size.x
	draw_set_transform(Vector2(-4,-4),0,Vector2((w+8)/w,(h+10)/h))
	shape(Color("110e32"),h)
	draw_set_transform(Vector2.ZERO)
	shape(c.darkened(.46),h)
	shape(c.lightened(.33),h-7)
	shape(c,h-11,4)
	draw_colored_polygon(PackedVector2Array([Vector2(10,5),Vector2(w-2,5),Vector2(w-4,h*.34),Vector2(6,h*.59)]),Color(1,1,1,.095))
	for i in range(4):
		draw_line(Vector2(w-14-i*9,h-8),Vector2(w-5-i*9,h-22),Color(1,1,1,.13),4)
