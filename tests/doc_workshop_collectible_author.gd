extends SceneTree
## Native source authoring derivative; no gameplay receipt or wallet.
## Copy only the exact visible original collectible MeshInstance subtree.
## Exclude label, lights, particles, collisions, callbacks and room scripts.
const ROOT="res://assets/models/dungeons/doc_workshop_tools/"
const ROWS=[
 ["hall_optical_tool","hall_of_mirrors","_tool"],
 ["knives_jade_fan","mountain_of_knives","_fan"],
 ["cauldron_trial_bell","cauldron_of_reincarnation","_tool"],
 ["dragon_vault_pearl","dragon_kings_vault","pearl"],
 ["weaver_jade_shuttle","weaver_maidens_loom","_shuttle"]]
var passed:=0
var failed:=0
var report=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 passed+=int(ok);failed+=int(not ok);print("DOC ORIGINAL COLLECTIBLE ","PASS " if ok else "FAIL ",label)
func material_witness(mat:Material)->Dictionary:
 if not is_instance_valid(mat):return {}
 var row={"class":mat.get_class(),"name":mat.resource_name}
 if mat is StandardMaterial3D:
  row["color"]=str(mat.albedo_color);row["roughness"]=mat.roughness;row["metallic"]=mat.metallic;row["emission"]=str(mat.emission);row["emission_enabled"]=mat.emission_enabled
  for prop in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","emission_texture","ao_texture"]:
   var tex=mat.get(prop)
   row[prop]=tex.resource_path if is_instance_valid(tex) else ""
 elif mat is ShaderMaterial:
  row["shader"]=mat.shader.code.sha256_text() if is_instance_valid(mat.shader) else ""
 return row
func witness(model:Node3D)->Dictionary:
 var count:=0;var faces:=0;var bounds:=AABB();var rows=[]
 var inv:Transform3D=model.global_transform.affine_inverse()
 for geo:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if gen_empty(geo):continue
  var tf:Transform3D=inv*geo.global_transform
  var a:PackedVector3Array=geo.mesh.get_faces()
  var m=[]
  for j in geo.mesh.get_surface_count():m.append(material_witness(geo.get_active_material(j)))
  rows.append([tf,a,m])
  var box:AABB=tf*geo.mesh.get_aabb()
  bounds=box if count==0 else bounds.merge(box)
  count+=1;faces+=a.size()/3
 return {"count":count,"triangles":faces,"bounds":str(bounds),"geometry_digest":var_to_bytes(rows).hex_encode().sha256_text()}
func gen_empty(g:MeshInstance3D)->bool:return not is_instance_valid(g.mesh) or g.mesh.get_surface_count()==0
func run():
 for row in ROWS:
  var tool:String=row[0];var scene_path:String="res://dungeons/%s.tscn"%row[1]
  var room=load(scene_path).instantiate() as Node3D
  root.add_child(room);await process_frame
  var collectible=room.get(row[2]) as Node3D
  if not check_tool(is_instance_valid(collectible) and collectible.visible,tool+" genuine original source identity"):
   room.queue_free();await process_frame;continue
  var result:=Node3D.new();result.name=tool
  root.add_child(result)
  var original:Transform3D=collectible.global_transform
  var rigid:Transform3D=Transform3D(collectible.basis,Vector3.ZERO)*original.affine_inverse()
  var source_geos:Array=collectible.find_children("*","MeshInstance3D",true,false)
  if collectible is MeshInstance3D:source_geos.push_front(collectible)
  var i:=0
  for geo:MeshInstance3D in source_geos:
   if gen_empty(geo) or not geo.is_visible_in_tree():continue
   var part:=MeshInstance3D.new();part.name="AuthenticSourceMesh%03d"%i;part.mesh=geo.mesh;part.material_override=geo.material_override;part.cast_shadow=geo.cast_shadow
   for j in geo.mesh.get_surface_count():part.set_surface_override_material(j,geo.get_surface_override_material(j))
   result.add_child(part);part.owner=result;part.transform=rigid*geo.global_transform;i+=1
  result.set_meta("source_room",scene_path);result.set_meta("source_collectible",row[2])
  var expected:=witness(result)
  var packed:=PackedScene.new()
  var path:=ROOT+tool+".scn"
  var authored:bool=i>0 and packed.pack(result)==OK and ResourceSaver.save(packed,path)==OK
  check(authored,tool+" exact source visual-only PackedScene authored")
  if authored:
   var loaded=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate() as Node3D
   root.add_child(loaded)
   var observed:=witness(loaded)
   var safe:bool=loaded.find_children("*","CollisionObject3D",true,false).is_empty() and loaded.find_children("*","Label3D",true,false).is_empty() and loaded.find_children("*","AudioStreamPlayer3D",true,false).is_empty() and loaded.get_script()==null
   check(expected==observed and safe,tool+" exact native geometry/material/transform roundtrip, no collision, labels or authority")
   report.append({"tool":tool,"source":scene_path,"source_property":row[2],"asset":path,"source_witness":expected,"loaded_witness":observed})
   loaded.queue_free()
  result.queue_free();room.queue_free();await process_frame;await process_frame
 var f:=FileAccess.open(ROOT+"source_manifest.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "))
 print("DOC ORIGINAL COLLECTIBLE SUMMARY ",passed,"/",passed+failed)
 quit(int(failed>0))
func check_tool(ok:bool,label:String)->bool:check(ok,label);return ok
