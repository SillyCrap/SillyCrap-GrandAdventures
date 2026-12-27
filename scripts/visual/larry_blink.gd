extends Node3D
## Larry's sclera is part of his skinned face, including unequal head/neck
## weights on the two sides. Use the same surface and weights for the new lid
## sweep so it cannot grow off his eye when the head tilts.
const LID_SHADER := preload("res://shaders/larry_blink.gdshader")
const EYES := [
	[Vector3(.008,.590,.700), Vector3(.866,0,-.5), Vector3(.5,0,.866), -.15],
	[Vector3(-.218,.571,.637), Vector3(.66,0,.75), Vector3(-.75,0,.66), .22],
]
static var _meshes: Dictionary = {}
var _actor: Node3D
var _cover: MeshInstance3D
var _material: ShaderMaterial
var _countdown := 0.0
var _blink_time := -1.0
var _closure := -1.0
var _rng := RandomNumberGenerator.new()


static func attach(model: Node3D, actor: Node3D, phase: float) -> void:
	var body: MeshInstance3D
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if part.skin and part.mesh and part.name.begins_with("Meshy_AI_Llama"):
			body = part
			break
	if body == null: return
	var original := body.get_active_material(0) as BaseMaterial3D
	if original == null or original.albedo_texture == null: return
	var shared := body.mesh
	if not _meshes.has(shared): _meshes[shared] = _make_eye_surface(shared)
	var eye_mesh := _meshes[shared] as ArrayMesh
	if eye_mesh == null: return
	var controller := (load("res://scripts/visual/larry_blink.gd") as Script).new() as Node3D
	controller.name = "LarryBlink"
	controller._actor = actor
	controller._rng.seed = actor.get_instance_id()
	controller._countdown = .86 + fposmod(phase,2.12)
	var cover := MeshInstance3D.new()
	cover.name = "FittedEyelids"
	cover.mesh = eye_mesh
	cover.skin = body.skin
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cover.layers = body.layers
	cover.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = LID_SHADER
	mat.set_shader_parameter("coat",original.albedo_texture)
	mat.set_shader_parameter("coat_tint",original.albedo_color)
	cover.material_override = mat
	controller._cover = cover
	controller._material = mat
	body.add_child(controller)
	controller.add_child(cover)
	var sk := body.get_node_or_null(body.skeleton)
	if sk: cover.skeleton = cover.get_path_to(sk)
	for side in ["L","R"]:
		var old := model.find_child("lidmesh_"+side,true,false) as MeshInstance3D
		if old: old.hide()


static func _make_eye_surface(source: Mesh) -> ArrayMesh:
	var a := source.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if pos.is_empty() or bones.is_empty(): return null
	@warning_ignore("integer_division")
	var stride:=bones.size()/pos.size()
	# Godot may bake the tracked root-scale import into the vertex data.
	var local_scale:=source.get_aabb().size.y / 1.9019874
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var t:=PackedVector2Array()
	var u:=PackedVector2Array()
	var b:=PackedInt32Array()
	var w:=PackedFloat32Array()
	var idx:=PackedInt32Array()
	for eye: Array in EYES:
		var center:Vector3=eye[0]
		var across:Vector3=eye[1]
		var forward:Vector3=eye[2]
		var slope:float=eye[3]
		var remap:Dictionary={}
		for i in range(0,tris.size(),3):
			var mid:Vector3=(pos[tris[i]]+pos[tris[i+1]]+pos[tris[i+2]])/(3.0*local_scale)-center
			var normal:Vector3=(normals[tris[i]]+normals[tris[i+1]]+normals[tris[i+2]])/3.0
			if absf(mid.dot(across))>.102 or absf(mid.y)>.080 or mid.dot(forward)<-.081 or mid.dot(forward)>.033:
				continue
			if normal.dot(forward)<.035: continue
			for j in range(i,i+3):
				var p:=tris[j]
				if not remap.has(p):
					remap[p]=v.size()
					var offset:=pos[p]/local_scale-center
					var x:=offset.dot(across)
					v.append(pos[p] + normals[p]*.00155*local_scale)
					n.append(normals[p])
					t.append(uv[p])
					u.append(Vector2((x+.009)/.078,(offset.y-slope*x-.001)/.040))
					for k in stride:
						b.append(bones[p*stride+k])
						w.append(weights[p*stride+k])
				idx.append(remap[p])
	if idx.is_empty(): return null
	var out:=ArrayMesh.new()
	var content: Array=[]
	content.resize(Mesh.ARRAY_MAX)
	content[Mesh.ARRAY_VERTEX]=v
	content[Mesh.ARRAY_NORMAL]=n
	content[Mesh.ARRAY_TEX_UV]=t
	content[Mesh.ARRAY_TEX_UV2]=u
	content[Mesh.ARRAY_BONES]=b
	content[Mesh.ARRAY_WEIGHTS]=w
	content[Mesh.ARRAY_INDEX]=idx
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,content,[],{}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
	return out


func _process(delta: float) -> void:
	if not is_instance_valid(_actor) or not is_visible_in_tree(): return
	var a: AnimationPlayer = _actor.get("anim")
	if _actor.get("death_active") or (a and a.current_animation == "sleep"):
		_blink_time=-1.0
		_set_closure(1.0)
		return
	if _blink_time >= 0.0:
		_blink_time += delta
		_set_closure(blink_envelope(_blink_time))
		if _blink_time >= .231:
			_blink_time=-1.0
			_countdown=_rng.randf_range(2.7,4.6)
		return
	_countdown -= delta
	_set_closure(0.0)
	if _countdown <= 0.0: _blink_time = 0.0


static func blink_envelope(t:float) -> float:
	return smoothstep(0.0,.087,t) * (1.0-smoothstep(.110,.231,t))


func _set_closure(amount:float) -> void:
	if is_equal_approx(amount,_closure): return
	_closure=amount
	_cover.visible = amount>.001
	if _cover.visible: _material.set_shader_parameter("closure",amount)
