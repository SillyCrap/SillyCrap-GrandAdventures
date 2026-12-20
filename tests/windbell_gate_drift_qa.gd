extends SceneTree
## Authored material is installed on the existing green roof batch only.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var arch: Script=load("res://scripts/architecture.gd")
	var mats: Script=load("res://scripts/mats.gd")
	var installer: Script=load("res://scripts/visual/wind_bell_gate_drift.gd")
	var base: ShaderMaterial=mats.roof("green")
	var gate:Node3D=arch.paifang(12.0,4.4)
	var other:Node3D=arch.paifang(12.0,4.4)
	root.add_child(gate)
	root.add_child(other)
	var meshes := gate.find_children("*","MeshInstance3D",true,false)
	var original := {}
	for mesh:MeshInstance3D in meshes:
		original[mesh.get_instance_id()]=[mesh.mesh,mesh.material_override,mesh.cast_shadow]
	var colliders := gate.find_children("*","CollisionShape3D",true,false)
	assert(colliders.size()==4)
	var old_code := base.shader.code
	var chosen:MeshInstance3D=installer.install(gate)
	assert(chosen!=null and chosen.material_override!=base)
	assert("float drift_scope" in chosen.material_override.shader.code)
	assert(chosen.material_override.get_shader_parameter("displace")==0.0)
	assert(chosen.material_override.get_shader_parameter("tex")==base.get_shader_parameter("tex"))
	assert(chosen.material_override.get_shader_parameter("snow_tex")==base.get_shader_parameter("snow_tex"))
	assert(chosen.material_override.get_shader_parameter("handheld_materials")==base.get_shader_parameter("handheld_materials"))
	assert(gate.find_children("*","CollisionShape3D",true,false)==colliders)
	assert(gate.find_children("*","MeshInstance3D",true,false)==meshes)
	for mesh:MeshInstance3D in meshes:
		var before: Array=original[mesh.get_instance_id()]
		assert(mesh.mesh==before[0] and mesh.cast_shadow==before[2])
		if mesh!=chosen:
			assert(mesh.material_override==before[1])
	assert(base.shader.code==old_code)
	var untouched:=0
	for mesh:MeshInstance3D in other.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override==base:
			untouched+=1
	assert(untouched==1)
	print("WIND BELL SNOW CAP PASS: 1 of ",meshes.size()," batches with the same mesh/tex/shadows and all 4 original colliders; other gates unchanged")
	gate.queue_free()
	other.queue_free()
	await process_frame
	quit()
