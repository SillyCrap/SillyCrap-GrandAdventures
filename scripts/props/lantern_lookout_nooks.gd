extends RefCounted
## Two off-lane places to stop and look at the valley. Existing lookout
## boundary, shop routines and camera sightline remain untouched.
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const FINISH:=preload("res://shaders/lookout_wool_flag.gdshader")
const CRATE:=preload("res://assets/shared/world_detail/wooden_crate_02.glb")
const NOOKS:=[Vector3(-9.08,0.,59.74),Vector3(9.32,0.,58.93)]
const HICKORY:=Color("#6b4230")
const DARK:=Color("#322b25")
const FOOT:=Color("#7e8079")
const FROST:=Color("#dde8ea")

static func install(parent:Node3D)->Node3D:
	var n:=Node3D.new()
	n.name="LookoutRestNooks"
	parent.add_child(n)
	var batch:=PAINT.new()
	var fabric:=PAINT.new()
	for i in NOOKS.size():
		var at:Vector3=NOOKS[i]
		_bench(n,batch,at,i)
		_flag(n,batch,at+Vector3((1. if i==0 else -1.)*1.22,0.,.25),i)
		var crate:=CRATE.instantiate() as Node3D
		crate.position=at+Vector3(-1.55 if i==0 else 1.55,0,.04)
		crate.rotation.y=.22 if i==0 else -.38
		crate.scale=Vector3.ONE*.57
		batch.box(crate.position+Vector3.UP*.08,Vector3(.42,.17,.77),FOOT, Basis(Vector3.UP,crate.rotation.y))
		crate.position.y=-_crate_bottom(crate)+.178
		n.add_child(crate)
		fabric.box(at+Vector3(.02,.54,.017),Vector3(.55,.038,.31),Color("#763e2c"))
	batch.install(n,"Joinery and weathered feet")
	fabric.install(n,"Folded lookout blanket")
	return n

static func _crate_bottom(crate:Node3D)->float:
	var low:=INF
	for mesh in crate.find_children("*","MeshInstance3D",true,false):
		var transform_:=Transform3D.IDENTITY
		var part:=mesh as Node3D
		while part!=crate:
			transform_=part.transform*transform_
			part=part.get_parent() as Node3D
		var extent: AABB=(Transform3D(crate.basis,Vector3.ZERO)*transform_)*mesh.get_aabb()
		low=minf(low,extent.position.y)
	return low if is_finite(low) else 0.

static func _bench(parent:Node3D,art:RefCounted,at:Vector3,i:int)->void:
	var w:=2.06 if i==0 else 1.87
	for side in [-1.,1.]:
		var foot:=at+Vector3(side*w*.38,0.,0.)
		art.box(foot+Vector3.UP*.09,Vector3(.22,.20,.43),FOOT)
		art.box(foot+Vector3.UP*.29,Vector3(.13,.34,.30),DARK)
		art.beam(foot+Vector3(-.10,.09,.092),foot+Vector3(.10,.40,.092),.055,.072,HICKORY)
	for j in 4:
		art.box(at+Vector3(0.,.502,(j-1.5)*.126),Vector3(w-(j%2)*.047,.075,.115),HICKORY.lightened(.06*sin(j+i*1.5)))
	if i==0:
		art.box(at+Vector3(-.57,.551,-.17),Vector3(.64,.025,.13),FROST)
	else:
		art.box(at+Vector3(.31,.551,.15),Vector3(.54,.02,.11),FROST)
	# Small bench body rather than colliding with the skyline or street.
	var body:=StaticBody3D.new()
	body.name="LookoutBench"+str(i+1)
	body.position=at+Vector3.UP*.26
	parent.add_child(body)
	var seat:=CollisionShape3D.new()
	var bounds:=BoxShape3D.new()
	bounds.size=Vector3(w,.55,.50)
	seat.shape=bounds
	body.add_child(seat)

static func _flag(parent:Node3D,art:RefCounted,at:Vector3,i:int)->void:
	var hand:=1. if i==0 else -1.
	art.box(at+Vector3.UP*.17,Vector3(.29,.34,.30),FOOT)
	art.beam(at+Vector3.UP*.20,at+Vector3.UP*2.36,.112,.112,DARK)
	var rail:=at+Vector3.UP*2.28
	art.beam(rail,rail+Vector3(hand*.68,0.,0.),.081,.07,HICKORY)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 10:
		for col in 4:
			var a:=Vector2(col,row)/Vector2(4,10)
			var b:=Vector2(col+1,row+1)/Vector2(4,10)
			for uv in [a,Vector2(a.x,b.y),b,a,b,Vector2(b.x,a.y)]:
				st.set_uv(uv)
				st.set_normal(Vector3.BACK)
				st.add_vertex(rail+Vector3(hand*(.046+uv.x*.56),-.043-uv.y*.79,.017))
	var mesh:=MeshInstance3D.new()
	mesh.name="PinnedWoolFlag"+str(i+1)
	mesh.mesh=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=FINISH
	mat.set_shader_parameter("cloth_tint",Color("#a83e30") if i==0 else Color("#457f81"))
	mat.set_shader_parameter("weave",preload("res://assets/shared/world_detail/wool_016_color.webp"))
	mesh.material_override=mat
	parent.add_child(mesh)
