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
var prototype
func _ready():
	if prototype:
		add_child(turn)
		rig.free()
		rig=prototype[0].duplicate()
		ids=prototype[1]
		rests=prototype[2]
		turn.add_child(rig)
		rig.visible=true
		return
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.69
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_child(turn)
	display(0)
	make_stage()
func display(i,skin=false):
	if index==i and premium==skin:return
	premium=skin
	var key=i+5*int(skin)
	if index>=0:rig.visible=false
	index=i
	action=0.0
	if not cache.has(key):
		if cache.size():rig=Skeleton3D.new()
		turn.add_child(rig)
		ids={}
		rests={}
		match i:
			0:pip()
			1:titan()
			2:volt()
			3:shadow()
			4:medix()
		if skin:ornament(i)
		cache[key]=[rig,ids,rests]
	rig=cache[key][0]
	turn.scale=Vector3.ONE*(.93 if i==4 else 1.0)
	ids=cache[key][1]
	rests=cache[key][2]
	rig.visible=true
	spin=0.0
func pip():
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
func pose(n,r):
	rig.set_bone_pose_rotation(ids[n],Quaternion.from_euler(r))
func _process(delta):
	time+=delta
	var t=time
	action=maxf(0,action-delta)
	var strike=sin(PI*action/(.7 if ultimate else .38))
	for tower in towers:
		if tower.visible:tower.position.y=sin(t*1.4+tower.position.x)*.113
	if index!=0:
		animate(t,strike)
		return
	var bob=sin(3*t)
	var wink=pow(max(0.0,cos(t*1.73)),100)
	var look=pow(max(0.0,cos(t*.91)),8)
	rig.set_bone_pose_position(ids.jacket,Vector3(0,1+.036*bob,0))
	rig.set_bone_pose_scale(ids.eyes,Vector3(1,1-.95*wink,1))
	pose("head",Vector3(.046*bob,.095*sin(t*1.6)+look*.39,.046*sin(t*2)+.18*look))
	pose("arm-1",Vector3(.05*bob+strike*(-1.1 if ultimate else .67),0,-.29*look+.47*strike))
	pose("arm1",Vector3(-.044*bob,0,.061*bob+strike*(1.7 if ultimate else .1)))
	pose("tail",Vector3(.15*sin(t*2),-.23,.13*cos(t*2)))
func trigger(special):
	ultimate=special
	action=.7 if special else .38

func titan():
	var jade="07988a"
	var brass="ff8d22"
	start("body",0,0,0)
	for i in [-1,1]:
		var x=.55*i
		soft(dark,x,.78,0,.4,.6,.41,i*.12,.6)
		band(jade,x,.37,.12,.49,.33,.59)
		band(dark,x,.13,.12,.51,.108,.61)
		band(brass,x,.55,.605,.29,.13,.14)
		for j in 3:band(white,x+.17*(j-1),.32,.71,.04,.08,.03)
	soft(dark,0,1.66,0,1.04,.83,.63,0,.58)
	band(brass,0,1.2,0,.93,.125,.68)
	soft(jade,0,2.05,0,1.21,.8,.72,0,.67)
	for i in [-1,1]:
		band(boot,.82*i,2.17,.58,.166,.56,.12,-.25*i)
		band(brass,.82*i,2.07,.69,.134,.106,.05)
	for pair in [[dark,.49],[brass,.39],[dark,.3],[aqua,.22]]:
		band(pair[0],0,2.06,.73,pair[1],.093+(.5-pair[1])*.23,pair[1],0,PI/2,1)
	finish()
	start("face",0,2.64,0,"body")
	soft(brass,0,3.04,0,.86,.7,.68,0,.61)
	band(dark,0,3.06,.511,.81,.32,.22)
	for i in [-1,1]:
		soft(aqua,.33*i,3.06,.737,.204,.081,.04,i*.23,.6)
		band(jade,.81*i,3.07,0,.3,.143,.33,PI/2)
		loft(white,i*.85,3.26,0,[[0,.18,.18],[.22,.155,.149,.19*i],[.6,0,0,.29*i]])
	band(boot,0,2.715,.58,.58,.207,.245)
	for j in 5:band(dark,(j-2)*.17,2.71,.83,.042,.114,.02)
	band(white,0,3.57,.44,.16,.18,.17,.785)
	finish()
	for i in [-1,1]:
		start("hand"+str(i),1.12*i,2.37,0,"body")
		soft(boot,i*1.28,1.99,0,.44,.67,.43)
		soft(brass,i*1.28,2.43,0,.62,.49,.57,i*.12,.62)
		band(jade,i*1.46,1.55,.26,.59,.46,.63)
		band(aqua,i*1.46,1.78,.26,.61,.057,.64)
		soft(dark,i*1.45,1.11,.56,.56,.48,.55,0,.65)
		for j in 3:soft(brass,i*1.45+(j-1)*.296,1.22,1.012,.14,.227,.121,0,.5)
		soft(brass,i*1.044,1.02,.78,.21,.265,.26)
		finish()

func volt():
	var lemon="ffe222"
	var cobalt="244ad8"
	start("body",0,0,0)
	for i in [-1,1]:
		soft(dark,.32*i,.9,0,.248,.81,.25,.21*i)
		soft(cobalt,.47*i,.31,.09,.279,.295,.435,0,.63)
		band(lemon,.47*i,.123,.081,.304,.087,.485)
		band(aqua,.425*i,.55,0,.262,.06,.255)
	soft(cobalt,0,1.81,0,.569,.728,.376)
	band(dark,0,1.42,0,.596,.137,.456)
	soft(lemon,0,2.184,0,.735,.384,.445,0,.75)
	for i in [-1,1]:
		band(white,i*.265,1.994,.45,.087,.359,.058,-i*.46)
		soft(lemon,i*.53,1.38,.14,.214,.2,.22)
	finish()
	start("face",0,2.48,0,"body")
	for i in [-1,1]:
		soft(cobalt,i*.81,3.12,-.35,.45,.57,.5)
		for j in 3:
			loft([aqua,cobalt,lemon][j],i*(.75+j*.15),3.27-j*.24,-.3,[[0,.224,.26],[.34,.22,.158,.32*i],[.68,0,0,.75*i]])
	soft("a44e37",0,2.99,0,.864,.727,.702)
	soft(lemon,0,3.47,-.13,.967,.45,.741)
	for j in 4:
		soft(lemon,(j-1.5)*.33,3.555,.47,.288,.379,.248,-.63)
	for i in [-1,1]:
		soft(dark,i*.38,3.095,.594,.455,.326,.19,i*.13,.65)
		soft(aqua,i*.38,3.105,.635,.393,.264,.18,i*.13,.62)
		soft(white,i*.38,3.16,.814,.044,.161,.017,-.49)
		band(cobalt,.877*i,3.075,0,.339,.112,.333,PI/2)
		band(lemon,.985*i,3.075,0,.208,.05,.202,PI/2)
	soft(dark,0,2.681,.619,.235,.112,.051,.13)
	soft(white,0,2.714,.666,.186,.061,.021,.13)
	finish()
	for i in [-1,1]:
		start("hand"+str(i),i*.62,2.2,0,"body")
		soft(cobalt,i*.714,1.896,.174,.208,.44,.247,i*.32)
		soft(dark,i*.759,1.61,.448,.232,.249,.272)
		band(lemon,i*.77,1.754,.36,.248,.085,.241)
		if i==-1:
			band(boot,-1.084,2.035,.674,.257,.92,.24,.32)
			for j in [-1,1]:
				band(lemon,-1.269+j*.2,2.615,.67,.091,.9,.155,.32)
				band(aqua,-1.269+j*.2,2.615,.835,.052,.834,.039,.32)
			for j in 4:band(white,-.91-j*.063,1.553+.187*j,.93,.203,.045,.055,.32)
			soft(aqua,-1.558,3.458,.68,.138,.238,.138,.32)
		finish()

func shadow():
	var violet="7831c6"
	var rose="ff2985"
	start("body",0,0,0)
	for i in [-1,1]:
		soft(dark,.408*i,.73,0,.309,.675,.31,.33*i)
		soft(boot,.589*i,.26,.127,.34,.24,.49,0,.64)
		band(violet,.59*i,.12,.13,.36,.067,.49)
		for j in 3:band(rose,.48*i,.4+j*.104,0,.295,.033,.291,.15*i)
		loft(violet,.45*i,1.1,-.33,[[-.68,.01,.01,i*.85,-.32],[-.15,.347,.148,i*.395],[.83,.234,.231]])
	soft(boot,0,1.52,0,.681,.695,.414)
	for i in [-1,1]:band(violet,.245*i,1.693,.307,.14,.594,.13,-i*.544)
	band(dark,0,1.24,0,.676,.159,.48)
	band(rose,0,1.235,.5,.171,.171,.045,.785)
	soft(rose,0,2.12,0,.861,.251,.575,.125)
	loft(rose,.624,2.01,-.317,[[-.6,0,0,1.43],[-.22,.31,.082,.83],[.018,.283,.21,.41],[.222,.1,.107]])
	finish()
	start("face",0,2.18,0,"body")
	loft(violet,0,2.1,0,[[0,.64,.48],[.33,1,.77],[.87,1.053,.824],[1.37,.862,.66],[1.68,.49,.4,-.15],[1.91,0,0,-.57]],0,0,24,.85)
	soft(dark,0,2.925,.571,.939,.64,.376,0,.72)
	for i in [-1,1]:
		loft(boot,i*.61,3.231,0,[[0,.36,.29],[.234,.3,.246,i*.139],[.744,0,0,i*.502]])
		soft(rose,i*.382,3.013,.901,.293,.132,.064,i*.367)
		soft(white,i*.382,3.019,.945,.192,.059,.03,i*.367)
		for j in 2:band(violet,i*(.536+j*.113),2.723,.892,.033,.109,.02,-.34*i)
	band(rose,0,3.536,.65,.17,.17,.098,.785)
	soft(boot,0,2.47,.718,.665,.275,.21,0,.72)
	finish()
	for i in [-1,1]:
		start("hand"+str(i),i*.65,1.96,0,"body")
		soft(dark,i*.812,1.673,.174,.257,.502,.281,i*.47)
		soft(boot,i*1.005,1.402,.431,.277,.263,.304)
		band(gold,i*1.183,1.403,.519,.25,.052,.163,-i*1.36)
		for edge in [[white,.257,.51],[rose,.135,.605]]:
			var c=edge[0];var w=edge[1];var z=edge[2]
			loft(c,i*1.132,1.354,z,[[0,w*.6,.096],[.33,w,.127,.265*i],[.841,w*.508,.089,.476*i],[1.264,.002,.004,.432*i]],-i*.21)
		finish()

func medix():
	var pink="ff4988"
	var mint="00eabb"
	start("body",0,0,0)
	soft("158793",0,1.57,-.361,.65,.85,.466)
	loft(white,0,1.12,0,[[-.38,.24,.22],[-.14,.739,.55],[.057,.845,.631],[.719,.539,.43],[1.185,.65,.5]])
	band(mint,0,1.093,0,.863,.077,.641,0,0,1)
	soft(dark,0,1.648,.503,.38,.38,.1)
	for r in [0,PI/2]:band(mint,0,1.653,.609,.085,.27,.045,r)
	for j in 3:band(mint,0,.365+.146*j,0,.19+.105*j,.039,.19+.105*j,0,0,1)
	for i in [-1,1]:
		for j in 3:soft([mint,white,white][j],i*(.84+j*.235),1.67+j*.25,-.33,.228,.651,.203,-i*.81)
	finish()
	start("face",0,2.26,0,"body")
	soft(white,0,2.985,0,1.122,.831,.759,0,.73)
	soft("163450",0,2.94,.518,1.029,.606,.376,0,.69)
	for i in [-1,1]:
		soft(mint,i*.385,3,.893,.104,.217,.047)
		soft(pink,i*.656,2.795,.824,.125,.056,.043)
		band(pink,i*1.094,2.865,0,.32,.132,.348,PI/2)
	soft(mint,0,2.767,.902,.101,.063,.025)
	soft(pink,0,3.592,.191,.733,.367,.579,0,.665)
	for r in [0,PI/2]:band(white,0,3.66,.753,.075,.209,.053,r)
	band(white,0,3.946,0,.08,.226,.08)
	soft(mint,0,4.187,0,.171,.171,.171)
	finish()
	for i in [-1,1]:
		start("hand"+str(i),i*.823,1.935,.157,"body")
		soft(white,i*.932,1.778,.27,.282,.467,.3,i*.424)
		soft(pink,i*1.058,1.45,.42,.251,.272,.275)
		if i<0:
			band("176781",-1.392,1.757,.543,.104,.908,.106,.28)
			for part in [[pink,.419,.124],[white,.329,.163],[mint,.255,.195]]:
				band(part[0],-1.649,2.61,.531,part[1],part[2],part[1],0,PI/2,1)
			for r in [0,PI/2]:band(white,-1.65,2.61,.752,.049,.199,.052,r)
		finish()

func animate(t,s):
	var pulse=sin(t*[0,2.1,3.7,2.8,2.5][index])
	var lift=[0,.028,.05,.041,.143][index]*pulse
	var u=s if ultimate else 0.
	var a=s if not ultimate else 0.
	rig.position.y=lift+u*[0,.16,.1,.04,.26][index]
	pose("face",Vector3(.04*pulse,.16*sin(t+index),[0,.035,.11,.045,.154][index]*pulse))
	for i in [-1,1]:
		var r=Vector3.ZERO
		match index:
			1:r=Vector3(.098*pulse+u*2.32+(1.46*a if i==1 else -.32*a),0,i*.08)
			2:r=Vector3(.12*pulse,0,i*(u*1.43-.91*a+.044))
			3:r=Vector3(.12*pulse+.96*a,-i*a*1.51,i*(u*1.67+.17*pulse))
			4:r=Vector3(.16*pulse+.7*a,0,i*(.31+.18*pulse+1.63*u))
		pose("hand"+str(i),r)
var premium=false
func ornament(i):
	var m=ShaderMaterial.new()
	m.shader=preload("res://couture.gdshader")
	m.set_shader_parameter("base",Color(["aa4310","500d25","151568","260b6d","5886cf"][i]))
	m.set_shader_parameter("trim",Color(["ffcf27","ff550c","05fff1","fa54ff","fffcdf"][i]))
	m.set_shader_parameter("theme",i)
	for mesh in rig.find_children("*","MeshInstance3D",true,false):mesh.material_override=m
	holder=rig.get_node(NodePath("Crest")) if rig.has_node("Crest") else BoneAttachment3D.new()
	rig.add_child(holder)
	holder.bone_name="head" if i==0 else "face"
	pivot=rests[holder.bone_name]
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match i:
		0:
			band(gold,0,3.78,.09,.69,.115,.62)
			for j in range(-2,3):
				loft("ffe03c",.26*j,3.78,.54,[[0,.2,.11],[.26,.12,.09],[.55-abs(j)*.087,0,0]],-.14*j)
			soft("f32b42",0,3.89,.69,.105,.16,.07)
		1:
			for j in range(-3,4):
				loft("ff5922",j*.26,3.48,-.16,[[0,.34,.34],[.36,.22,.22],[.81-abs(j)*.11,.11,.125,.12],[1.-abs(j)*.12,0,0,-.08]],-j*.22)
				soft("ffe254",j*.22,3.62,.28,.13,.25,.08,-j*.25)
		2:
			band("132249",0,3.09,.833,.9,.195,.12)
			for j in [-1,1]:
				band(aqua,.38*j,3.075,.96,.36,.036,.025,j*.17)
				band("ff38c4",1.07*j,3.41,.22,.06,.55,.09,-j*.32)
				soft(aqua,1.25*j,3.96,.2,.102,.102,.102)
		3:
			for j in 28:
				var t=j*TAU/28
				soft("da72ff",1.39*cos(t),3.55+.37*cos(t),1.04*sin(t),.19,.044,.145)
			soft("ffded5",1.33,3.9,.32,.24,.24,.24)
			soft("50fcff",-.88,3.29,.88,.145,.145,.145)
		4:
			for j in 26:
				var t=j*TAU/26
				soft(gold,.76*cos(t),4.127,.65*sin(t),.154,.061,.112)
			for j in [-1,1]:
				for k in 4:soft("fff4bb",j*(1.12+.15*k),2.83+.19*k,-.19,.145,.59,.095,-.62*j)
	finish()
