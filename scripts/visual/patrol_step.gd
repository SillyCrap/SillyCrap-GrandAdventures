extends RefCounted
## Kit places the carriage at PI/2, with the customer walking up on its
## local -Z side. Keep the wrapper and world anchors fixed.
const DECK := Vector3(.34,.855,-1.41)
const TIMBER := "res://assets/scenery/two_spoons/station_walnut_planks.png"

# Weight briefly compresses the sprung footboard. Solve the damped
# response from elapsed host time so a late guest sees the same settle.
static func settle(step: Node3D, left: float) -> void:
	if not is_instance_valid(step):return
	var age := 2.-left
	var sag := .018*(1.-exp(-12.*age))*smoothstep(0.,.15,left)
	var bounce := .077*exp(-6.8*age)*sin(18.*age) if left>0. else 0.
	step.position.y = DECK.y - sag - bounce

static func install(model: Node3D, draft: Node3D) -> void:
	if model.has_node("CustodyStep") or model.get_child_count()==0:
		return
	# The authored +X shafts must face the same way as the moving wagons.
	var art := model.get_child(0) as Node3D
	art.rotate_y(PI)
	var anchor := Marker3D.new()
	anchor.name = "CustodyStep"
	anchor.position = DECK
	model.add_child(anchor)
	# One surface per finish, shared across slats, hardware and traces.
	var planks := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var bands := SurfaceTool.new()
	var traces := SurfaceTool.new()
	for batch in [planks,trim,bands,traces]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		_piece(planks, Vector3(0,-.052,.53-.20*i),Vector3(1.57,.104,.194))
	for side in [-1.,1.]:
		var x: float = .695 * side
		_piece(bands,Vector3(x,-.14,.14),Vector3(.127,.12,1.55))
		_span(bands,Vector3(x,-.46,.92),Vector3(x,-.15,-.38),.081)
		_piece(trim,Vector3(x,-.14,-.63),Vector3(.14,.134,.046))
		_piece(trim,Vector3(x,-.038,-.565),Vector3(.146,.09,.038))
		# Short side rails leave the boarding edge and overhead arc open.
		for z in [.53,-.12]:
			_piece(bands,Vector3(x,.157,z),Vector3(.06,.32,.06))
			_piece(trim,Vector3(x,.33,z),Vector3(.091,.076,.091))
		_piece(trim,Vector3(x,.315,.204),Vector3(.072,.066,.713))
		if is_instance_valid(draft):
			# Fit to the actual shaft tips and shoulders, including terrain slope.
			var tip := Vector3(-1.97,.608,side*.245)
			var point := tip
			var ring := model.to_local(draft.to_global(Vector3(.32*side-.042,.454,.27)))
			var bend := model.to_local(draft.to_global(Vector3(.387*side-.042,.40,-.65)))
			for j in 10:
				var t := float(j+1)/10.
				var next := bend.lerp(ring,(t-.25)/.75) if t>.25 else tip.lerp(bend,t/.25)
				next.y -= .072*sin(t*PI)
				_span(traces,point,next,.046)
				if j==4 or j==9:_piece(traces,next,Vector3(.085,.097,.071))
				point = next
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load(TIMBER)
	wood.roughness = .77
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("d6a151")
	brass.metallic = .65
	brass.roughness = .33
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("502e24")
	leather.roughness = .68
	_finish(planks,anchor,wood,"WalnutFootboard")
	_finish(trim,anchor,brass,"BrassFittings")
	_finish(bands,anchor,leather,"StepStruts")
	if is_instance_valid(draft):_finish(traces,model,leather,"LeatherTraces")

static func _piece(batch: SurfaceTool, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var block := BoxMesh.new()
	block.size = size
	batch.append_from(block,0,Transform3D(basis,at))

static func _span(batch: SurfaceTool, a: Vector3, b: Vector3, width: float) -> void:
	_piece(batch,(a+b)*.5,Vector3(width,width,a.distance_to(b)+.012),Basis.looking_at(b-a))

static func _finish(batch: SurfaceTool, root: Node3D, material: Material, label: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = batch.commit()
	mesh.material_override = material
	mesh.visibility_range_end = 50.
	mesh.visibility_range_end_margin = 5.
	root.add_child(mesh)
