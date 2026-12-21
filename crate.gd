extends Node3D
var lid=Node3D.new()
func block(parent,p,dim,color,angle=0.):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=dim
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(color)
	material.metallic=.23
	material.roughness=.37
	m.material_override=material
	parent.add_child(m)
	m.position=p
	m.rotation.z=angle
func build(k):
	var base=["157adf","9932ec","d24825","1fb392"][k]
	var accent=["3befff","ff7bd8","ffce2e","fff586"][k]
	add_child(lid)
	lid.position=Vector3(0,2.53,-.9)
	block(self,Vector3(0,1.76,0),Vector3(2.51,1.45,1.78),base)
	block(self,Vector3(0,1.11,0),Vector3(2.65,.26,1.9),"232047")
	block(lid,Vector3(0,.18,.9),Vector3(2.62,.57,1.88),accent)
	block(lid,Vector3(0,.45,.9),Vector3(2.29,.22,1.61),base)
	for signum in [-1,1]:
		block(self,Vector3(signum*1.02,1.86,0),Vector3(.24,1.4,1.9),accent)
		block(lid,Vector3(signum*1.04,.35,.9),Vector3(.21,.53,1.95),"fff1a9")
		for j in k+1:block(lid,Vector3(signum*(.29+.24*j),.71,.87),Vector3(.18,.6-.08*j,.21),accent,-.56*signum)
	for j in 3:block(self,Vector3(0,1.99,.95+.07*j),Vector3(1.,1.,.12)*(1.-j*.27),["231745",accent,"ffffff"][j],PI/4)
	rotation.y=-.31
func open():
	var tw=create_tween()
	tw.tween_property(self,"rotation:y",.29,.3)
	tw.tween_property(self,"rotation:y",-.14,.18)
	tw.tween_property(lid,"rotation:x",-1.84,.54).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
