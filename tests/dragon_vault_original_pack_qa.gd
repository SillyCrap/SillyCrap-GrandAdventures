extends SceneTree
func _initialize():run.call_deferred()
func run()->void:
 var d=(load("res://dungeons/dragon_kings_vault.tscn") as PackedScene).instantiate()
 root.add_child(d)
 for i in 5:await physics_frame
 var checks:Array[bool]=[]
 checks.append(not d.source_halos.is_empty())
 for n:MeshInstance3D in d.source_halos:
  checks.append(n.mesh is QuadMesh and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
  checks.append(n.material_override is ShaderMaterial and n.material_override.get_shader_parameter("halo_strength")>0.)
 checks.append(d.pack_instances.size()==16)
 var raw_triangles:=0
 var native_families:Dictionary={}
 for n:Node3D in d.pack_instances:
  checks.append(n.find_children("*","CollisionObject3D",true,false).is_empty())
  var meshes:=n.find_children("*","MeshInstance3D",true,false)
  checks.append(meshes.size()==1)
  for mesh_:MeshInstance3D in meshes:
   var r:=mesh_.mesh
   checks.append(r.resource_path.begins_with("res://assets/models/dungeons/original_rock_packs/") and "_runtime.gltf" in r.resource_path)
   native_families[r.resource_path]=true
   for i in r.get_surface_count():
    var a:=r.surface_get_arrays(i)
    raw_triangles+=int(a[Mesh.ARRAY_INDEX].size()/3)
    checks.append(a[Mesh.ARRAY_NORMAL].size()==a[Mesh.ARRAY_VERTEX].size())
    checks.append(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
    var mat:Material=r.surface_get_material(i)
    checks.append(mat is StandardMaterial3D and mat.albedo_texture!=null and mat.albedo_texture.get_width()==4096 and mat.albedo_texture.get_height()==4096)
 checks.append(raw_triangles==419000)
 checks.append(native_families.size()==6)
 print("PACK ORIGINAL-DERIVED ",d.pack_instances.size()," instances, ",native_families.size()," unique runtime resources, ",raw_triangles," submitted source triangle maximum (pre-LOD)")
 var original:Vector3=d.water.position
 d.position=Vector3(120.,30.,-314.)
 await physics_frame
 checks.append(d.m.water.get_shader_parameter("chamber_origin").is_equal_approx(d.global_position))
 checks.append(d.water.position.is_equal_approx(original))
 checks.append(d.find_children("*","WorldEnvironment",true,false).is_empty())
 checks.append(d.find_children("*","DirectionalLight3D",true,false).is_empty())
 var good:=0
 for i in checks.size():
  good+=int(checks[i])
  if not checks[i]:print("FAIL PACK ",i+1)
 print("DRAGON PACK ",good,"/",checks.size()," source halos=",d.source_halos.size())
 quit(int(good!=checks.size()))
