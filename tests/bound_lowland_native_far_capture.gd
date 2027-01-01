extends RefCounted
## Source-only capture of the original actual native owner already mounted
## in the live Main. No collision/dynamic quest authority in this scene.
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
var observed:Array=[]
var skipped:=0
func clone_visual(n:Node3D,at:Transform3D,parent:Node3D,force_begin:bool):
 var out:Node3D=ClassDB.instantiate(n.get_class())
 for p in n.get_property_list():
  if p.usage & PROPERTY_USAGE_STORAGE and p.name not in ["script","owner","name","transform","position","rotation","scale","quaternion","rotation_degrees","global_transform","global_position","global_rotation","global_rotation_degrees","global_basis","basis"] and not p.name.begins_with("metadata/"):
   out.set(p.name,n.get(p.name))
 out.name=n.name if not String(n.name).begins_with("@") else "OriginalVisual%d"%observed.size()
 out.transform=at
 # Do not serialize the mutable live snow/honey tread atlas from this
 # disposable adventure. Native cold terrain binds the shared original
 # live tread provider when its visual shell is actually mounted.
 if out is GeometryInstance3D and out.material_override is ShaderMaterial:
  var mat:ShaderMaterial=out.material_override
  if mat.shader!=null and "tread_pages" in mat.shader.code and "tread_where" in mat.shader.code:
   var copy:ShaderMaterial=mat.duplicate(false);copy.set_shader_parameter("tread_pages",null);copy.set_shader_parameter("tread_where",null);copy.set_shader_parameter("trodden",false);out.material_override=copy;out.set_meta("source_qa_rebind_native_tread",true)
 for k in n.get_meta_list():
  if BAKE.pure(n.get_meta(k)):out.set_meta(k,n.get_meta(k))
 if force_begin and out is GeometryInstance3D:out.visibility_range_begin=0.
 parent.add_child(out,true);out.owner=parent;observed.append(out)
func visit(parent:Node3D,at:Transform3D,out:Node3D):
 var skip:Dictionary={};var lower:Dictionary={};var children=parent.get_children()
 for i in children.size()-1:
  var a=children[i];var b=children[i+1]
  if a is MeshInstance3D and b is MeshInstance3D and a.mesh!=null and b.mesh!=null and a.transform==b.transform and a.visibility_range_begin==0. and a.visibility_range_end>0. and a.visibility_range_end==b.visibility_range_begin and a.custom_aabb==b.custom_aabb and ((a.name=="Near" and b.name=="Far") or (a.material_override!=null and a.material_override==b.material_override and b.visibility_range_end==0.)):
   skip[a]=true;lower[b]=true;skipped+=1
  if a is MultiMeshInstance3D and b is MultiMeshInstance3D and a.get_meta("kind","")!="" and a.get_meta("kind")==b.get_meta("kind","") and a.visibility_range_begin==0. and b.visibility_range_begin>0. and a.multimesh.buffer==b.multimesh.buffer:
   skip[a]=true;lower[b]=true;skipped+=1
 for n in children:
  if not n is Node3D:continue
  var tr:Transform3D=at*n.transform
  if n is GeometryInstance3D or n is Light3D or n is OccluderInstance3D:
   if not skip.has(n):clone_visual(n,tr,out,lower.has(n))
  visit(n,tr,out)
func mesh_eq(a:Mesh,b:Mesh)->bool:
 if a==null or b==null:return a==b
 if a.get_class()!=b.get_class() or a.get_aabb()!=b.get_aabb() or a.get_surface_count()!=b.get_surface_count():return false
 for i in a.get_surface_count():
  if a.surface_get_arrays(i)!=b.surface_get_arrays(i):return false
 return true
# Headless Dummy renderer supplies no uniform default API. Read only the
# exact original shader literal when Godot omits its serialized default.
func literal_default(shader:Shader,key:String):
 for line in shader.code.split("\n"):
  var s=line.strip_edges().get_slice("//",0).strip_edges()
  if not s.begins_with("uniform ") or "=" not in s:continue
  var left=s.get_slice("=",0).strip_edges().get_slice(":",0).strip_edges()
  var parts=left.split(" ",false)
  if parts.size()!=3 or parts[2]!=key:continue
  var value=s.get_slice("=",1).trim_suffix(";").strip_edges()
  if parts[1]=="float" and value.is_valid_float():return value.to_float()
  if parts[1]=="int" and value.is_valid_int():return value.to_int()
  if parts[1]=="bool" and value in ["true","false"]:return value=="true"
  if parts[1] in ["vec2","vec3","vec4"] and value.begins_with(parts[1]+"(") and value.ends_with(")"):
   var vals=value.trim_prefix(parts[1]+"(").trim_suffix(")").split(",",false)
   var nums:Array[float]=[]
   for v in vals:
    if not v.strip_edges().is_valid_float():return null
    nums.append(v.strip_edges().to_float())
   var size=parts[1].right(1).to_int()
   if nums.size()==1:while nums.size()<size:nums.append(nums[0])
   if nums.size()!=size:return null
   if size==2:return Vector2(nums[0],nums[1])
   if size==3:return Vector3(nums[0],nums[1],nums[2])
   if size==4:return Vector4(nums[0],nums[1],nums[2],nums[3])
 return null
func equal_mat(a:Material,b:Material)->bool:
 if a==null or b==null:return a==b
 if a.get_class()!=b.get_class():return false
 if a.resource_path.begins_with("res://") and not "::" in a.resource_path and a.resource_path==b.resource_path:return true
 if a is ShaderMaterial:
  if a.shader==null or b.shader==null:return a.shader==b.shader
  if a.shader.code!=b.shader.code:return false
  for u in a.shader.get_shader_uniform_list():
   var x=a.get_shader_parameter(u.name);var y=b.get_shader_parameter(u.name)
   if x==null or y==null:
    var default=RenderingServer.shader_get_parameter_default(a.shader.get_rid(),u.name)
    if default==null:default=literal_default(a.shader,u.name)
    if x==null:x=default
    if y==null:y=default
   if x is Color and y is Vector4:y=Color(y.x,y.y,y.z,y.w)
   if y is Color and x is Vector4:x=Color(x.x,x.y,x.z,x.w)
   if x is Resource and y is Resource:
    if x.resource_path!=y.resource_path:
     if x is Texture2D and y is Texture2D:
      var xi:Image=x.get_image();var yi:Image=y.get_image()
      if xi!=null and yi!=null and xi.get_size()==yi.get_size() and xi.get_format()==yi.get_format() and xi.has_mipmaps()==yi.has_mipmaps() and xi.get_data()==yi.get_data():continue
     print("MATERIAL RESOURCE DIFF ",u.name," ",x.get_class()," ",x.resource_path," vs ",y.resource_path);return false
   elif x!=y:
    print("MATERIAL VALUE DIFF ",u.name," ",x," / ",y);return false
 if a is BaseMaterial3D:
  for key in ["albedo_color","albedo_texture","normal_enabled","normal_texture","normal_scale","metallic","metallic_texture","roughness","roughness_texture","emission_enabled","emission","emission_texture","emission_energy_multiplier","alpha_scissor_threshold","transparency","cull_mode","shading_mode"]:
   var u=a.get(key);var v=b.get(key)
   if u is Texture2D and v is Texture2D:
    if u.resource_path==v.resource_path and u.resource_path.begins_with("res://") and not "::" in u.resource_path:continue
    var ui:Image=u.get_image();var vi:Image=v.get_image()
    if ui!=null and vi!=null and ui.get_size()==vi.get_size() and ui.get_format()==vi.get_format() and ui.get_data()==vi.get_data():continue
    return false
   if u!=v:return false
 return true
func shallow_exact(a:Node3D,b:Node3D)->bool:
 if a.get_class()!=b.get_class() or a.transform!=b.transform or b.get_child_count()!=0 or b.get_script()!=null:return false
 if a is GeometryInstance3D and (a.visibility_range_begin!=b.visibility_range_begin or a.visibility_range_end!=b.visibility_range_end or a.custom_aabb!=b.custom_aabb or a.cast_shadow!=b.cast_shadow):return false
 if a is GeometryInstance3D and not equal_mat(a.material_override,b.material_override):return false
 if a is MeshInstance3D:
  if not mesh_eq(a.mesh,b.mesh):return false
  if a.mesh!=null:
   for i in a.mesh.get_surface_count():
    if not equal_mat(a.get_active_material(i),b.get_active_material(i)):return false
 if a is MultiMeshInstance3D:
  if a.multimesh.buffer!=b.multimesh.buffer or not mesh_eq(a.multimesh.mesh,b.multimesh.mesh):return false
  for i in a.multimesh.mesh.get_surface_count():
   if not equal_mat(a.multimesh.mesh.surface_get_material(i),b.multimesh.mesh.surface_get_material(i)):return false
 if a is OccluderInstance3D and a.occluder is ArrayOccluder3D and (not b.occluder is ArrayOccluder3D or a.occluder.vertices!=b.occluder.vertices or a.occluder.indices!=b.occluder.indices):return false
 if a is Label3D and (a.text!=b.text or a.font_size!=b.font_size or a.pixel_size!=b.pixel_size or a.modulate!=b.modulate):return false
 if a is Light3D and (a.light_color!=b.light_color or a.light_energy!=b.light_energy or a.shadow_enabled!=b.shadow_enabled):return false
 return true
func _owner_context(region:String)->Dictionary:
 var paths=["res://scripts/mats.gd","res://scripts/world/jade_valley.gd","res://scripts/honey_bog.gd","res://scripts/world/jade_town.gd","res://scripts/world/jade_yard.gd","res://scripts/world/bog_town.gd","res://scripts/world/bog_banks.gd","res://scripts/world/bog_cave.gd","res://scripts/world/honey_haze.gd","res://scripts/world/bog_sneeze.gd","res://scripts/bee_route_signs.gd","res://scripts/two_spoons_station.gd","res://scripts/liquid/lily_pads.gd","res://scripts/land/skin.gd","res://scripts/land/dress.gd","res://scripts/land/works.gd"]
 var out:Dictionary={}
 for path in paths:
  var sha:=FileAccess.get_sha256(path)
  if sha.is_empty():return {}
  out[path]=sha
 return out
func capture(region:String,main,actual:Node3D,extras:Array=[])->Dictionary:
 if not QUERY.allowed() or not is_instance_valid(main) or not main.is_playing() or not is_instance_valid(actual) or not actual.is_inside_tree():return {}
 observed.clear();skipped=0
 var root:=Node3D.new();root.name="OriginalLowlandFarVisuals"
 visit(actual,actual.global_transform,root)
 for extra in extras:
  if not is_instance_valid(extra) or not extra.is_inside_tree():root.free();return {}
  visit(extra,extra.global_transform,root)
 var identity:=QUERY.current_identity(region)
 if identity.is_empty() or _owner_context(region).is_empty() or BAKE.source_context().is_empty():root.free();return {}
 root.set_meta("native_visual_schema",1);root.set_meta("native_region",region);root.set_meta("source_context",identity);root.set_meta("building_context",BAKE.source_context());root.set_meta("owner_source_files",_owner_context(region));root.set_meta("physical_authority",false);root.set_meta("visual_rows",observed.size());root.set_meta("original_near_omitted",skipped)
 var directory="user://region_owner_native_draft/"+region
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
 var path=directory+"/far.scn"
 if FileAccess.file_exists(path):root.free();return {}
 var scene:=PackedScene.new();var err:=scene.pack(root)
 if err==OK:err=ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)
 if err!=OK:root.free();return {}
 var loaded:PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if loaded==null:root.free();return {}
 var view:Node3D=loaded.instantiate();var good:=0
 if view.get_child_count()!=root.get_child_count() or not view.find_children("*","CollisionObject3D",true,false).is_empty():view.free();root.free();return {}
 for i in root.get_child_count():
  if not shallow_exact(root.get_child(i),view.get_child(i)):
   print("LOWLAND FAR native original serialization variance ",i," ",root.get_child(i).name," class=",root.get_child(i).get_class());view.free();root.free();return {}
  good+=1
 var out={"native_geometry_rows":good,"near_rows_omitted":skipped,"bytes":FileAccess.open(path,FileAccess.READ).get_length(),"sha":FileAccess.get_sha256(path),"source":identity}
 print("LOWLAND FAR actual native author ",region," ",out)
 view.free();root.free();return out
