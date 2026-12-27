extends Node3D
const dark="201930"
const boot="393351"
const orange="ff6522"
const white="fff1cf"
const aqua="14ebed"
const blue="1666ac"
const gold="ffb414"
var rig:Skeleton3D
var surface:SurfaceTool
var holder
var pivot:Vector3
var mat=StandardMaterial3D.new()
var ids={}
var rests={}
var time=0.0
var turn=Node3D.new()
var spin=0.0:
	set(value):
		spin=value
		turn.rotation.y=fposmod(value,TAU)
var index=-1
var cache={}
var action=0.0
var ultimate=false
var towers=[]
var stage
func finish():
	surface.index()
	surface.generate_normals()
	var m=MeshInstance3D.new()
	m.mesh=surface.commit()
	m.material_override=mat
	holder.add_child(m)
# Cross sections describe height, width, depth and optional lateral offsets.
func loft(c,x,y,z,rows,roll=0.0,pitch=0.0,sides=16,ex=1.0):
	var rot=Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	var prev=[]
	for row in rows:
		var ring=[]
		for k in sides:
			var t=TAU*k/sides
			var u=cos(t)
			var v=sin(t)
			var pt=Vector3(sign(u)*pow(abs(u),ex)*row[1],row[0],sign(v)*pow(abs(v),ex)*row[2])
			if row.size()>3: pt.x+=row[3]
			if row.size()>4: pt.z+=row[4]
			ring.append(Vector3(x,y,z)-pivot+rot*pt)
		if prev:
			for k in sides:
				for pt in [prev[k-1],prev[k],ring[k],prev[k-1],ring[k],ring[k-1]]:
					surface.set_color(Color(c))
					surface.add_vertex(pt)
		prev=ring
func soft(c,x,y,z,a,b,h,r=0.0,f=1.0):
	var rows=[]
	for k in 11:
		var t=PI*(k/10.0-.5)
		var s=pow(max(0,cos(t)),f)
		rows.append([sign(t)*pow(abs(sin(t)),f)*b,s*a,s*h])
	loft(c,x,y,z,rows,r,0,20,f)
func band(c,x,y,z,a,b,h,r=0.0,p=0.0,f=.6):
	loft(c,x,y,z,[[-b,0,0],[-b,.87*a,.87*h],[-b*.76,a,h],[b*.76,a,h],[b,.87*a,.87*h],[b,0,0]],r,p,16,f)
var prototype
func make_stage():
	stage=Node3D.new()
	add_child(stage)
	holder=stage
	pivot=Vector3.ZERO
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[dark,-.29,2.38,.21],[aqua,-.16,2.39,.045],["5149a1",-.075,2.32,.076],[aqua,0,2.047,.013],["727ada",.014,1.965,.01]]:
		band(part[0],0,part[1],0,part[2],part[3],part[2],0,0,1)
	finish()
	for i in [-1,1]:
		holder=Node3D.new()
		stage.add_child(holder)
		towers.append(holder)
		holder.position=Vector3(i*3.58,0,-4)
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		band("4143a2",0,-.66,0,1.38,.7,.85)
		band("202055",0,.87,0,.44,1.44,.44,-.18*i)
		band("704be4",.21*i,2.24,0,.61,.51,.54,-.18*i)
		for j in 3:band(aqua,i*(.12+.044*j),1.99+j*.234,.55,.45,.063,.05,-.18*i)
		for k in 4: band("343174",i*(1.5+k),.36,0,.46,.54,.35)
		finish()
const R=preload("res://roster.gd")
const PALETTE=["ffb520","ff4d14","25f5ff","c045ff","fff3b8"]
var premium=false
var gait=0.
var speed=0.
var stride=0.
var hurt=0.
var outcome=0
var flare=[]
var body
func _ready():
	add_child(turn)
	if prototype:
		body=prototype.duplicate()
		turn.add_child(body)
		body.visible=true
		bind_actor()
		return
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.69
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	display(0)
	make_stage()

func bind_actor():
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	ids={}
	rests={}
	for k in rig.get_bone_count():
		var id=rig.get_bone_name(k)
		ids[id]=k
		rests[id]=rig.get_bone_rest(k).origin
	flare=body.find_children("Flare*","Node3D",true,false)
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		mesh.lod_bias=.34 if prototype else 1.5

func display(i,skin=false):
	if index==i and int(premium)==int(skin):return
	if body:body.visible=false
	premium=skin
	index=i
	action=0.
	spin=0.
	var key=i+5*int(skin)
	if not cache.has(key):
		body=load("res://crew/"+R.NAMES[i]+".glb").instantiate()
		cache[key]=body
		turn.add_child(body)
		bind_actor()
		var suit=rig.find_children("*","MeshInstance3D",true,false)[0]
		for j in suit.mesh.get_surface_count():
			var base=suit.mesh.surface_get_material(j)
			var m=ShaderMaterial.new()
			m.shader=preload("res://crew/suit.gdshader")
			m.set_shader_parameter("paint",base.albedo_texture)
			m.set_shader_parameter("tint",base.albedo_color)
			m.set_shader_parameter("accent",Color(PALETTE[i] if skin else R.COLORS[i]))
			m.set_shader_parameter("shine",[.012,.10,.16,.022,.035][i])
			if int(skin)>1:
				var hue=["ff6822","30ceff","e85aff"][int(skin)-2]
				m.set_shader_parameter("accent",Color(hue))
				m.set_shader_parameter("shine",.43)
				m.set_shader_parameter("solar",1.0)
			m.set_shader_parameter("protect_face",i==0)
			m.set_shader_parameter("skin",1. if skin and not ((i==0 and j==1) or (i==4 and j==1)) else 0.)
			suit.set_surface_override_material(j,m)
		gear(i)
	body=cache[key]
	body.visible=true
	bind_actor()
	turn.scale=Vector3.ONE*(.93 if i==4 else 1.)
	_process(0.)

func attach(b):
	holder=BoneAttachment3D.new()
	rig.add_child(holder)
	holder.bone_name=b
	pivot=Vector3.ZERO
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func glow(p,size,col):
	var f=MeshInstance3D.new()
	f.name="Flare"+str(holder.get_index())
	f.mesh=SphereMesh.new()
	f.mesh.radial_segments=10
	f.mesh.rings=5
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(col)
	f.material_override=m
	f.position=p
	f.set_meta("diameter",size)
	holder.add_child(f)
func gear(i):
	var neon=PALETTE[i] if premium else ["42fffc","ff8239","48eaff","c293ff","42ffba"][i]
	for side in [-1,1]:
		if side==1 and i==4:
			attach("HandL")
			for k in 2:band("12b394",-.21,-.24,.69,.056,.17,.024,PI*.5*k)
			finish()
		if side==1 and i in [0,2,4]:continue
		attach("HandR" if side<0 else "HandL")
		match i:
			0,2:
				var length=.97 if i==0 else 1.42
				var shell=gold if premium else ("f76628" if i==0 else "204fcc")
				band(dark,0,.03,.13,.08,.23,.09,-.1)
				band(shell,0,.21,.29,.195,.172,.38)
				band(white,0,.23,.16,.204,.091,.22)
				band("21335a",0,.22,.62,.15,length-.54,.15,0,PI*.5)
				for j in 3:
					band(neon,0,.22,.52+j*.115,.163,.032,.163,0,PI*.5)
				band(dark,0,.22,length-.11,.19,.13,.19,0,PI*.5)
				band(neon,0,.22,length+.03,.126,.04,.126,0,PI*.5)
				band(dark,0,.417,.22,.076,.045,.144)
				if i==2:
					for s in [-1,1]:
						band(white,s*.158,.22,.93,.045,.067,.58)
						band(neon,s*.158,.22,1.4,.056,.08,.13)
				glow(Vector3(0,.22,length+.09),.16,neon)
			1:
				for j in 3:
					band([dark,neon,"63557e"][j],0,-.10+.095*j,.09,.39,.065,.35,0,0,.72)
				for j in 4:
					band("473457",(j-1.5)*.157,-.22,.34,.092,.17,.12)
					band(neon,(j-1.5)*.157,-.19,.469,.061,.078,.023)
				glow(Vector3(0,-.06,.44),.14,neon)
			3:
				band("472060",0,0,0,.08,.24,.08)
				band(gold,0,.205,0,.21,.048,.12)
				loft(neon,0,.22,0,[[0,.11,.04],[.43,.16,.045,.04*side],[.83,.095,.03,.17*side],[1.13,0,0,.34*side]],0,0,6)
				loft("ffffff",0,.22,.038,[[0,.023,.012],[.48,.027,.012,.04*side],[1.,0,0,.27*side]],0,0,5)
				glow(Vector3(.33*side,1.33,0),.09,neon)
			4:
				band(white,0,.05,.07,.21,.23,.22)
				band("258c80",0,.05,.32,.225,.075,.225,0,PI*.5)
				for j in 2:band(neon,0,.05,.412,.05,.17,.025,PI*.5*j)
				glow(Vector3(0,.05,.456),.12,neon)
		finish()
	if premium:
		attach("Head")
		match i:
			0:
				band(gold,0,.76,0,.35,.071,.35)
				for k in range(-2,3):loft("ffcf3a",k*.136,.78,.215,[[0,.126,.09],[.32-abs(k)*.056,.01,.01]],-.16*k)
			1:
				for k in range(-2,3):loft(neon,k*.24,.53,-.09,[[0,.22,.17],[.27,.14,.10,.086],[.81-abs(k)*.16,0,0,-.08]],-.29*k)
			2:
				for k in [-1,1]:
					band(neon,k*.32,.44,0,.048,.44,.06,-.22*k)
			3,4:
				for j in 22:
					var t=j*TAU/22
					band(neon,.74*cos(t),[0,0,0,1.68,1.35][i]+.12*sin(t),.64*sin(t),.115,.046,.115)
		finish()
		if i==4:
			attach("Chest")
			for k in [-1,1]:
				for j in 4:soft("ffefbd",k*(.65+.15*j),.2+.12*j,-.38,.15,.54,.09,-.64*k)
			finish()
func trigger(special):
	ultimate=special
	action=.7 if special else .38

func pose(n,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(ids[n],Quaternion.from_euler(Vector3(x,y,z)))

func _process(delta):
	time+=delta
	action=maxf(0.,action-delta)
	hurt=maxf(0.,hurt-delta*4.)
	gait=move_toward(gait,clampf(speed,0.,1.),delta*7.)
	stride+=delta*(6.+gait*7.)
	var pulse=sin(time*[3.1,2.3,3.9,2.7,2.5][index])
	var strike=sin(PI*action/(.7 if ultimate else .38))
	var burst=strike if ultimate else 0.
	var shot=strike-burst
	var step=sin(stride)*gait
	var win=float(outcome==1)
	var loss=float(outcome==-1)
	var jump=maxf(0.,pulse)*win
	var lift=.046*pulse+.11*absf(step)+.24*jump+.025
	var tilt=0.
	var twist=0.
	match index:
		0:twist=-.21*shot+.44*burst
		1:
			tilt=-.38*shot+.41*burst
			lift+=.26*burst
		2:tilt=.19*shot-.19*burst
		3:
			twist=.84*shot
			tilt=-.31*burst
		4:lift+=.27*burst
	body.rotation.y=TAU*(1.-action/.7) if index==3 and ultimate and action>0. else 0.
	rig.set_bone_pose_position(ids.Core,rests.Core+Vector3(0,lift,0))
	pose("Chest",tilt+.035*pulse+.13*gait-.24*hurt+.34*loss,twist+.13*step,.04*pulse)
	pose("Head",-.035*pulse+.29*loss-.15*win,.16*sin(time*1.23+index)-twist*.46,.046*pulse)
	if index==0:rig.set_bone_pose_scale(ids.Head,Vector3.ONE*1.15)
	for signum in [-1,1]:
		var side="L" if signum>0 else "R"
		var swing=step*signum
		pose("Hip"+side,swing*.55)
		pose("Knee"+side,.68*maxf(0.,-cos(stride)*signum)*gait)
		pose("Foot"+side,-.24*swing)
		var arm=.29*swing*(1.-strike)+.04*pulse
		var elbow=0.
		var yaw=0.
		var spread=signum*(.035*pulse+.18*hurt+.11*gait)
		match index:
			0:
				if signum<0:
					arm+=.45-.19*shot-.83*burst
					elbow=.23*shot
					yaw=-.31
				else:arm-=burst
			1:
				arm-=1.48*burst+(.97 if signum<0 else -.27)*shot
				yaw=-signum*.47*shot
				elbow=-.29*strike
			2:
				arm-=.21*shot+(.55 if signum<0 else 1.26)*burst
				yaw+=.34*shot
			3:
				spread-=signum*(.81+.17*pulse-1.04*strike)
				yaw=-signum*(.31+1.42*shot+.76*burst)
				arm-=.91*strike
			4:
				if signum<0:arm-=1.12*shot+1.62*burst
				else:spread+=.44*burst
		pose("Arm"+side,arm-win*1.67, yaw,spread+signum*.81*win)
		pose("Elbow"+side,elbow)
		pose("Hand"+side,(-arm-elbow) if index in [0,2,4] and signum<0 else 0.,-yaw if index in [0,2] else 0.)
	for f in flare:f.scale=Vector3.ONE*f.get_meta("diameter")*(.86+.14*pulse+strike*(3.7 if ultimate else 1.8))
	for tower in towers:tower.position.y=sin(time*1.4+tower.position.x)*.113
