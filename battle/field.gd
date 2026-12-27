extends Node3D
var batches={}
var boxes={}
var models=[]
var map
var colors
var ground

var ball
var mat=StandardMaterial3D.new()
func xyz(p,h=0.):
	return Vector3(p.x,h,p.y)
func part(p,dim,col,kind=0,rot=Vector3.ZERO):
	if not batches.has(kind):batches[kind]=[]
	batches[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(dim),p),Color(col)])
func mesh(kind):
	if kind==0:return BoxMesh.new()
	if kind==3:
		var sphere=SphereMesh.new()
		sphere.radial_segments=10
		sphere.rings=5
		sphere.height=1
		return sphere
	var shape=CylinderMesh.new()
	shape.height=1
	shape.radial_segments=6 if kind==2 else 16
	shape.rings=1
	shape.bottom_radius=.5
	shape.top_radius=.06 if kind==2 else .5
	return shape
func flush(parent):
	for k in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh(k)
		mm.instance_count=batches[k].size()
		for i in mm.instance_count:
			var t=batches[k][i]
			mm.set_instance_transform(i,t[0])
			mm.set_instance_color(i,t[1])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=mat
		parent.add_child(node)
	batches.clear()
func anchor(p):
	var n=Node3D.new()
	add_child(n)
	n.position=xyz(p)
	return n
func landmark(p):
	match map.mode:
		0,5:
			for i in [-1,0,1]:
				part(p+Vector3(i*.47,.86,0),Vector3(.78,2.7-abs(i),.86),colors[4] if i==0 else colors[2],2,Vector3(0,0,-i*.36))
		1,2:
			part(p+Vector3.UP,Vector3(.5,2.3,.5),"327358" if map.mode==1 else "815031",1)
			for i in [-1,1]:
				part(p+Vector3(i*.46,1.68,0),Vector3(.43,1.5,.4),"54ac54",1,Vector3(0,0,-i*.8))
			if map.mode==2:part(p+Vector3.UP*2,Vector3(2.7,1.8,2.7),"27985a",3)
		3,6:
			for i in 3:part(p+Vector3(0,.4+i*.5,0),Vector3(1.86,.4,1.25),colors[1 if i%2 else 4])
		4,7:
			part(p+Vector3.UP,Vector3(1.6,2,1.6),colors[1])
			part(p+Vector3.UP*1.6,Vector3(1.64,.33,1.64),colors[4])
			part(p+Vector3.UP*2,Vector3(2,.4,2),colors[2])
			if map.mode==7:part(p+Vector3.UP*2.6,Vector3(2.8,1.1,2.8),"a72f28",2)
func build(a,s):
	map=s.map
	colors=map.palette
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.89
	var rng=RandomNumberGenerator.new()
	rng.seed=901+s.mode
	part(Vector3(0,-.65,0),Vector3(100,1,100),colors[1])
	part(Vector3(0,-.2,0),Vector3(25.65,.38,31.05),colors[0])
	for i in 23:
		var z=(i-11)*1.35
		if i%2==0:part(Vector3(0,-.01,z),Vector3(25.65,.015,1.35),Color(colors[0]).lightened(.07))
		for side in [-1,1]:
			part(Vector3(13.4*side,.24,z),Vector3(1.1,.68,1.32),colors[2])
			if i%2==0:landmark(Vector3(15*side,0,z))
	for side in [-1,1]:
		for i in range(-9,10):
			if s.mode==3 and abs(i)<3:continue
			part(Vector3(i*1.35,.3,side*16.1),Vector3(1.32,.8,1.2),colors[2])
			if i%3==0:landmark(Vector3(i*1.35,0,side*17.5))
	for i in 230:
		part(Vector3(rng.randf_range(-12,12),.003,rng.randf_range(-15,15)),Vector3(rng.randf_range(.06,.31),.012,.09),Color(colors[0]).darkened(.14),0,Vector3(0,rng.randf_range(-1,1),0))
	flush(self)
	ground=anchor(Vector2.ZERO)
	for c in map.tiles:
		var p=xyz(Vector2(c)*map.STEP)
		match map.tiles[c]:
			1:
				part(p+Vector3(.11,.012,.18),Vector3(1.42,.018,1.49),Color(colors[0]).darkened(.29))
				part(p+Vector3.UP*.55,Vector3(1.35,1.1,1.35),colors[1])
				part(p+Vector3.UP*1.11,Vector3(1.34,.27,1.34),colors[2])
				part(p+Vector3.UP*1.25,Vector3(1.17,.05,1.17),Color(colors[2]).lightened(.14))
				if (abs(c.x)+abs(c.y))%3==0:
					if map.mode in [3,4,6]:
						for j in [-1,0,1]:
							part(p+Vector3(j*.29,1.29,0),Vector3(.13,.04,.7),colors[1],0,Vector3(0,-.32,0))
					elif map.mode in [0,5]:
						part(p+Vector3.UP*1.3,Vector3(.5,.09,.5),colors[4],0,Vector3(0,.78,0))
					else:
						for j in [-1,1]:part(p+Vector3(.22*j,1.28,.17*j),Vector3(.29,.07,.23),colors[2],1)
			2:
				part(p,Vector3(1.36,.07,1.36),colors[5])
				part(p+Vector3.UP*.05,Vector3(.6,.03,.08),"9ef6ff")
			3:
				part(p,Vector3(1.35,.09,1.35),Color(colors[3]).darkened(.46))
				for x in [-1,1]:
					for z in [-1,1]:
						part(p+Vector3(.32*x,.43,.32*z),Vector3(.92,rng.randf_range(.8,1.32),.92),Color(colors[3]).darkened(rng.randf_range(0,.24)),2,Vector3(.22*z,0,-.22*x))
	flush(ground)
	for c in map.crates:
		boxes[c]=anchor(Vector2(c)*map.STEP)
		part(Vector3.UP*.54,Vector3(1.13,1.08,1.13),"a55423")
		for i in [-1,1]:
			part(Vector3.UP*1.09,Vector3(.19,.08,1.42),"ffd171",0,Vector3(0,i*.78,0))
			part(Vector3(0,.56,.58),Vector3(.18,1.36,.08),"fda641",0,Vector3(0,0,i*.78))
		flush(boxes[c])
	for i in 2:
		var color=["258fff","fc315d"][i]
		var side=1-i*2
		if s.mode==3:
			for j in [-1,1]:part(Vector3(j*3.51,.77,15*side),Vector3(.27,1.54,.3),color)
			part(Vector3(0,.035,15*side),Vector3(7,.05,.74),color)
			part(Vector3(0,.035,side*7),Vector3(14,.05,.1),"ffffff")
			part(Vector3(0,.03,0),Vector3(25,.05,.12),"ffffff")
		if s.mode==4:
			part(xyz(s.SAFE[i],.85),Vector3(2,1.7,1.8),color)
			part(xyz(s.SAFE[i],1.72),Vector3(1.64,.14,1.56),"303863")
			part(xyz(s.SAFE[i],1.8),Vector3(.93,.29,.93),"ffcf37",1)
	if s.mode==0:
		part(Vector3.ZERO,Vector3(3,.28,3),colors[1],1)
		part(Vector3.UP*.16,Vector3(2.5,.1,2.5),colors[4],1)
	flush(self)
	if s.mode==3:
		ball=anchor(s.ball)
		part(Vector3.UP*.52,Vector3.ONE,"fffdf6",3)
		for i in 5:part(Vector3.UP*.52+Vector3(0,.45,0).rotated(Vector3.RIGHT,TAU*i/5),Vector3(.36,.2,.36),"242456",1,Vector3(TAU*i/5,0,0))
		flush(ball)
	var original=a.hero.index
	var original_style=a.hero.premium
	for b in s.actors:
		var premium=a.season_ui.style(b.k) if b.id==0 else false
		a.hero.display(b.k,premium)
		var model=a.Hero.new()
		model.index=b.k
		model.prototype=a.hero.cache[b.k+5*int(premium)]
		add_child(model)
		model.scale=Vector3.ONE*.42
		models.append(model)
	a.hero.display(original,original_style)
