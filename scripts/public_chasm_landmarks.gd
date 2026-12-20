extends RefCounted
## Two survey houses mark the banks of the existing public walking bridge.
## No doors, mineshaft logic, discovery pin, or second crossing yet.
const ANCHORS := [Vector3(-9.85,8.36,-110.15),Vector3(-9.85,8.36,-128.35)]
static var _shape := BoxMesh.new()

static func install(level: Node3D) -> Node3D:
	var group := Node3D.new()
	group.name = "PublicChasmSurveyHouses"
	level.add_child(group)
	var colors := [Color("#6d5845"),Color("#3e2922"),Color("#485363"),Color("#d2be92"),Color("#b26336"),Color("#5e7788")]
	var size := Vector3(1.67,2.12,1.38)
	for i in ANCHORS.size():
		var house := StaticBody3D.new()
		house.name = "SouthBankLookout" if i == 0 else "NorthBankLookout"
		house.position = ANCHORS[i]
		house.collision_layer = 1
		house.collision_mask = 0
		group.add_child(house)
		var batch: Array[SurfaceTool] = []
		for col: Color in colors:
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col
			mat.roughness = .92
			s.set_material(mat)
			batch.append(s)
		var height := 2.48 if i == 0 else 2.15
		_block(batch[0],Vector3(0,.13,0),Vector3(1.94,.27,1.54))
		_block(batch[3],Vector3(0,height*.5,.01),Vector3(size.x,height,size.z))
		for x in [-.78,.78]:
			for z in [-.65,.65]:
				_block(batch[1],Vector3(x,height*.5,z),Vector3(.13,height+.15,.13))
		for y in [.32,height*.53,height-.09]:
			for z in [-.688,.688]:
				_block(batch[1],Vector3(0,y,z),Vector3(1.7,.105,.122))
			for x in [-.85,.85]:
				_block(batch[1],Vector3(x,y,0),Vector3(.106,.10,1.38))
		for side: float in [-1.0,1.0]:
			var pitch := -side*.38
			_block(batch[2],Vector3(side*.52,height+.25,0.),Vector3(1.20,.125,1.91),pitch)
			_block(batch[2],Vector3(side*1.06,height+.055,0.),Vector3(.21,.09,1.98),side*.10)
		_block(batch[2],Vector3(0,height+.45,0),Vector3(.13,.13,1.98))
		_block(batch[0],Vector3(0,.04,0),Vector3(2.06,.19,1.68))
		for z in [-.74,.74]:
			_block(batch[1],Vector3(-.22,.66,z),Vector3(.11,.73,.056),.57)
			_block(batch[1],Vector3(.22,.66,z),Vector3(.11,.73,.056),-.57)
			_block(batch[2],Vector3(0,height*.49,z*1.13),Vector3(1.87,.12,.36))
		_block(batch[2],Vector3(.87,height*.49,0),Vector3(.25,.13,1.64))
		_block(batch[2],Vector3(-.87,height*.49,0),Vector3(.25,.13,1.64))
		_block(batch[1],Vector3(.84,.44,.05),Vector3(.053,.64,.49))
		_block(batch[0],Vector3(.877,.43,.06),Vector3(.062,.53,.34))
		# Glass and lattice face the existing through-route to the east.
		_block(batch[1],Vector3(.842,height*.67,0),Vector3(.082,.58,.68))
		_block(batch[4],Vector3(.888,height*.67,0),Vector3(.035,.47,.56))
		for off in [-.18,0.,.18]:
			_block(batch[1],Vector3(.912,height*.67,off),Vector3(.035,.49,.021))
		_block(batch[1],Vector3(.91,height*.67,0),Vector3(.035,.023,.59))
		var banner := batch[5] if i==0 else batch[4]
		_block(batch[5],Vector3(.861,height*.89,0),Vector3(.039,.12,1.22))
		var front := 1.0 if i==0 else -1.0
		_block(batch[1],Vector3(.73,height+.25,front*.90),Vector3(.77,.067,.062))
		_block(banner,Vector3(1.01,height-.10,front*.90),Vector3(.34,.61,.056),-.07)
		_block(batch[3],Vector3(1.01,height-.27,front*.941),Vector3(.22,.055,.030),-.07)
		var m := ArrayMesh.new()
		for surface in batch:
			surface.index()
			surface.commit(m)
		var model := MeshInstance3D.new()
		model.name = "SurveySilhouette"
		model.mesh = m
		house.add_child(model)
		var collider := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		wall.size = Vector3(size.x,height,size.z)
		collider.shape = wall
		collider.position.y = .11+height*.5
		house.add_child(collider)
	return group

static func _block(out: SurfaceTool, at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var axes := Basis(Vector3.BACK,tilt).scaled_local(size)
	out.append_from(_shape,0,Transform3D(axes,at))
