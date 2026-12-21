extends Node3D
const dark="201930"
const boot="393351"
const orange="ff6522"
const white="fff1cf"
const aqua="14ebed"
const blue="1666ac"
const gold="ffb414"
var rig=Skeleton3D.new()
var surface:SurfaceTool
var holder
var pivot:Vector3
var mat=StandardMaterial3D.new()
var ids={}
var rests={}
var time=0.0
var spin=0.0
var towers=[]
var stage
func start(n,x,y,z,parent=""):
	pivot=Vector3(x,y,z)
	var i=rig.get_bone_count()
	rig.add_bone(n)
	ids[n]=i
	rests[n]=pivot
	var off=pivot
	if parent!="":
		rig.set_bone_parent(i,ids[parent])
		off-=rests[parent]
	rig.set_bone_rest(i,Transform3D(Basis(),off))
	rig.set_bone_pose_position(i,off)
	holder=BoneAttachment3D.new()
	rig.add_child(holder)
	holder.bone_name=n
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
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
func _ready():
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.69
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_child(rig)
	start("stance",0,0,0)
	for i in [-1,1]:
		var x=i*.43
		soft(dark,x,.85,0,.31,.53,.32,i*.26)
		band(blue,x,.55,0,.32,.19,.32,i*.12)
		band(aqua,x,.59,0,.33,.048,.33,i*.12)
		x=i*.53
		soft(boot,x,.29,.09,.37,.29,.49,0,.62)
		band(dark,x,.12,.1,.39,.11,.51)
		band(white,x,.18,.1,.4,.07,.52)
		band(orange,x,.39,.49,.22,.056,.055,i*.2)
		band(gold,x,.51,.37,.18,.045,.09,i*.2)
	finish()
	start("tail",0,.94,-.22,"stance")
	for k in 7:
		soft([orange,dark][k%2],.25+k*.21,.82+.029*k*k,-.5-k*.05,.27+.019*k,.27+.019*k,.28)
	finish()
	start("jacket",0,1,0,"stance")
	soft(dark,0,1.13,0,.64,.45,.38)
	loft(blue,0,1,0,[[.15,.54,.4],[.23,.64,.42],[.65,.71,.43],[.93,.58,.34],[1,.32,.26]])
	band(dark,0,1.24,0,.65,.115,.46)
	band(gold,0,1.23,.46,.166,.116,.045)
	band(dark,0,1.23,.51,.087,.057,.022)
	band(aqua,0,1.6,.439,.04,.25,.03)
	for i in [-1,1]:
		band(boot,i*.46,1.36,.35,.14,.17,.1,i*.15)
		band(gold,i*.46,1.41,.45,.065,.035,.01)
		band(dark,i*.47,1.75,.32,.086,.29,.06,i*-.28)
	soft("db2056",0,2,0,.86,.32,.58,0,.74)
	soft("ff3756",0,1.94,.19,.74,.19,.48,.12)
	band(gold,.44,2,.57,.135,.135,.043,.78)
	finish()
	for i in [-1,1]:
		start("arm"+str(i),.66*i,1.84,0,"jacket")
		soft(blue,.79*i,1.64,0,.32,.43,.34,i*.49)
		band(aqua,.9*i,1.53,0,.317,.068,.35,i*.49)
		soft(dark,.97*i,1.29,.24,.32,.34,.34)
		for k in 3: soft(boot,.81*i+i*.145,1.17+k*.115,.49,.204,.086,.12)
		if i==-1:
			band(dark,-1.28,1.46,.35,.13,.55,.16,.33)
			for part in [[dark,0,.43,.63],[blue,.02,.46,.4],[aqua,.43,.36,.14],[dark,.69,.49,.19],[orange,.72,.505,.095],[aqua,.89,.36,.045],[dark,.94,.29,.032],[aqua,.98,.21,.02],[gold,-.56,.39,.12]]:
				var t=part[1]
				band(part[0],-1.47-.37*t,1.94+.64*t,.41+.67*t,part[2],part[3],part[2],.52,.74,1)
			for k in 3: band(gold,-1.19-.08*k,1.83+.1*k,.79,.1,.032,.05,.46)
		finish()
	start("head",0,2.16,0,"jacket")
	for i in [-1,1]:
		for layer in [[dark,.43,.32,0],[orange,.38,.3,.075],["672242",.26,.145,.23]]:
			var a=layer[1]
			var b=layer[2]
			loft(layer[0],.79*i,3.29,layer[3],[[0,a,b],[.3,a*.85,b,.09*i],[.65,a*.38,.45*b,.22*i],[.73,0,0,.24*i]],-.095*i)
	soft(orange,0,2.94,0,1.14,.906,.818,0,.84)
	for i in [-1,1]:
		soft("992736",.498*i,2.895,.657,.478,.5,.175,i*.26)
		soft(white,.735*i,2.64,.555,.445,.238,.204,i*.39)
		for k in 2:
			loft(white,.87*i,2.49+.175*k,.525,[[-.13,.12,.095],[.05,.23,.143],[.21,0,0,.42*i]],-.25*i)
		soft(white,.505*i,3.416,.712,.201,.084,.068,.29*i)
		soft(dark,.42*i,3.262,.845,.31,.079,.056,.36*i)
	soft(white,0,2.59,.675,.625,.312,.266)
	soft(dark,0,2.545,.941,.199,.103,.033,.05)
	soft("ff4861",0,2.51,.968,.119,.055,.015)
	soft(dark,0,2.764,.96,.146,.091,.069)
	soft(white,-.043,2.797,1.017,.046,.019,.013)
	for k in 3:
		loft(orange,-.24+.19*k,3.63,.27,[[0,.207,.19],[.21,.162,.116],[.39-.04*k,0,0,.268]],-.31)
	# Pilot headset
	for i in [-1,1]:
		for cs in [[dark,1.045,.42],[blue,1.16,.35],[aqua,1.238,.245]]:
			band(cs[0],i*cs[1],3.017,0,cs[2],.099,cs[2],PI/2,0,1)
	finish()
	start("eyes",0,2.984,.8,"head")
	for i in [-1,1]:
		soft(white,.436*i,2.994,.802,.246,.29,.085,i*.14)
		soft(dark,.39*i,2.979,.873,.169,.246,.053)
		soft(aqua,.39*i,2.898,.912,.121,.126,.02)
		soft(dark,.383*i,2.986,.923,.11,.167,.016)
		soft("ffffff",.38*i-.044,3.065,.947,.058,.063,.012)
	finish()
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
func pose(n,r):
	rig.set_bone_pose_rotation(ids[n],Quaternion.from_euler(r))
func _process(delta):
	time+=delta
	var t=time
	var bob=sin(3*t)
	var wink=pow(max(0.0,cos(t*1.73)),100)
	var look=pow(max(0.0,cos(t*.91)),8)
	rig.set_bone_pose_position(ids.jacket,Vector3(0,1+.036*bob,0))
	rig.set_bone_pose_scale(ids.eyes,Vector3(1,1-.95*wink,1))
	pose("head",Vector3(.046*bob,.095*sin(t*1.6)+look*.39,.046*sin(t*2)+.18*look))
	pose("arm-1",Vector3(.05*bob,0,-.29*look))
	pose("arm1",Vector3(-.044*bob,0,.061*bob))
	pose("tail",Vector3(.15*sin(t*2),-.23,.13*cos(t*2)))
	rig.rotation.y=spin+.049*sin(t*1.4)
	for tower in towers:
		if tower.visible:tower.position.y=sin(t*1.4+tower.position.x)*.113
