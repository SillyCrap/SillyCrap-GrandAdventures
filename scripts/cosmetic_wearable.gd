extends RefCounted
## Real accessory GLBs on the existing weighted model. All geometry is cosmetic:
## no bodies, colliders, gameplay stats, or animation/skin edits.
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")
const FIT:={
 "lantern_party_balloon":[["lantern_party_balloon.glb","hips",Vector3(0,.06,-.47)]],
 "walter_cloud_helmet":[["walter_cloud_helmet.glb","head",Vector3(0,.66,0)]],
 "ralph_squeak_boots":[["ralph_squeak_boot_left.glb","foot.L",Vector3(-.16,.04,.02)],["ralph_squeak_boot_right.glb","foot.R",Vector3(.16,.04,.02)]]
}
const META:=&"cosmetic_wearable_mounts"
var _requested:Array=[]
var _mounts:Array[Node3D]=[]
var _sway:Node3D
var _rotor:Node3D
var _casey_spinner:Node3D
var _distance:=0.
var _clock:=0.
var _squeak:AudioStreamPlayer3D

static func _scene(path:String)->Node3D:
 if ResourceLoader.exists(path,"PackedScene"):
  var scene:=load(path) as PackedScene
  if scene:return scene.instantiate() as Node3D
 # Source-only native diagnostic: packaged games use the imported resource.
 if not FileAccess.file_exists(path):return null
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 return doc.generate_scene(state) as Node3D

func clear()->void:
 for node in _mounts:
  if is_instance_valid(node):
   node.hide()
   node.queue_free()
 _mounts.clear();_sway=null;_rotor=null;_casey_spinner=null;_distance=0.
 if is_instance_valid(_squeak):_squeak.queue_free()
 _squeak=null

func auto_update(pet,dt:float)->void:
 var ids:Array=[]
 if pet.puppet:
  ids=WARDROBE.visual_ids(pet.get_meta(&"cosmetic_remote_id",""),pet.who)
 elif pet.controlled and not pet.roster_dormant:
  ids=Game.wardrobe.equipped_ids(Game.input_slot(pet.prefix),pet.who)
 if not pet.visible or not pet.model_root.visible or pet.roster_dormant:ids=[]
 if ids!=_requested:
  _requested=ids.duplicate();clear();pet._meshes.clear()
  for id in ids:
   if WARDROBE.CATALOG.has(id) and WARDROBE.CATALOG[id].character==pet.who:mount(pet,id)
 if _mounts.is_empty():return
 var show_:bool=pet.visible and not pet.death_active and not pet.roster_dormant
 for attachment in _mounts:
  # Combat glove power retains visual priority; owning and fitting the
  # purely cosmetic mitts changes no power or damage.
  attachment.visible=show_ and not (attachment.get_meta("cosmetic_item","")=="bog_mud_mitts" and pet.power=="gloves")
 if is_instance_valid(_rotor) and show_:
  _rotor.rotate_y(dt*(4.0 if pet.walter_flight>0. or pet.net_anim=="flap" else 1.8))
 if is_instance_valid(_casey_spinner) and show_:
  # Decorative finite visual motion only; no forces, speeds or new nodes per frame.
  var travel:=Vector2(pet.velocity.x,pet.velocity.z).length()
  if pet.puppet and pet.net_anim=="run":travel=maxf(travel,4.)
  _casey_spinner.rotate_y(dt*(.9+clampf(travel*.5,0.,5.5)))
 if is_instance_valid(_sway) and show_:
  _clock+=dt
  # The anchor remains fixed: small elastic sway on the tether plus a
  # gentle springing balloon. Full shape follows the original weighted hips.
  var flat:=Vector2(pet.velocity.x,pet.velocity.z).length()
  var lean:=clampf(flat*.012,0.,.13)
  # Maintain buoyant world-up even when a weighted hip banks or tumbles.
  # Inherit character size (including temporary visual giant scale) while
  # intentionally rejecting the bone's pitch/roll; the tether point stays.
  var size:Vector3=_sway.get_parent_node_3d().global_basis.get_scale()
  size.y*=1.+sin(_clock*2.1)*.027
  var swing:=Basis.from_euler(Vector3(sin(_clock*2.8)*.045+lean,0.,sin(_clock*1.9)*.055))
  _sway.global_basis=(Basis(Vector3.UP,pet.model_root.global_rotation.y)*swing).scaled_local(size)

func mount(pet,id:String)->bool:
 var sk:Skeleton3D=pet._find_skeleton(pet.model)
 if not is_instance_valid(sk):return false
 var pieces:Array=FIT.get(id,WARDROBE.CATALOG.get(id,{}).get("fit",[]))
 if pieces.is_empty():return false
 # Validate whole gear before any attachment, so a missing boot/bone
 # cannot clear unrelated equipped slots.
 var scenes:Array[Node3D]=[]
 for piece in pieces:
  if sk.find_bone(piece[1])<0:
   for mesh in scenes:mesh.free()
   return false
  var parsed:=_scene(WARDROBE.DIR+piece[0])
  if parsed==null:
   for mesh in scenes:mesh.free()
   return false
  scenes.append(parsed)
 # Asset is authored in original rest-model axes about an explicit point.
 # Convert through the actual nested skeleton/model transform and bind rest
 # before constructing BoneAttachment3D children. Bone orientation varies.
 for i in pieces.size():
  var piece:Array=pieces[i]
  var index:=sk.find_bone(piece[1])
  var mesh:=scenes[i]
  var mount_node:=BoneAttachment3D.new()
  mount_node.name="Cosmetic_"+str(piece[1]).replace(".","_")
  mount_node.bone_idx=index
  mount_node.set_meta("cosmetic_item",id)
  sk.add_child(mount_node)
  _mounts.append(mount_node)
  var authored:Transform3D=sk.global_transform.affine_inverse()*pet.model.global_transform*Transform3D(Basis.IDENTITY,piece[2])
  var anchor:=Node3D.new()
  anchor.transform=sk.get_bone_global_rest(index).affine_inverse()*authored
  mount_node.add_child(anchor)
  var motion:=Node3D.new();anchor.add_child(motion);motion.add_child(mesh)
  if id=="lantern_party_balloon":_sway=motion
  if id=="walter_cloud_helmet":_rotor=mesh.find_child("Rotor",true,false) as Node3D
  if id=="cloud_dock_casey_whirligig":_casey_spinner=mesh.find_child("Rotor",true,false) as Node3D
  for geometry in mesh.find_children("*","GeometryInstance3D",true,false):
   geometry.transparency=pet.see_through
 pet.set_meta(META,_mounts)
 return true

## Actual grounded travel, separate from footprints (land/water have their
## own footprint systems). Silence in the air, menu, ragdoll, teleport, idle.
func grounded_step(pet,before:Vector3,_dt:float,network:=false)->void:
 if not "ralph_squeak_boots" in _requested or _mounts.size()<2 or pet.menu_input_blocked or pet.fainted or pet.death_active or pet.rig and pet.rig.ragdolling:
  _distance=0.;return
 if network:
  if not pet.puppet or pet.net_anim not in ["walk","run"]:_distance=0.;return
 elif pet.puppet or not pet.controlled or not pet.is_on_floor():_distance=0.;return
 var dist:=Vector2(pet.global_position.x-before.x,pet.global_position.z-before.z).length()
 if dist>1. or dist<.002 or (not network and Vector2(pet.velocity.x,pet.velocity.z).length()<.45):
  _distance=0.;return
 _distance+=dist
 if _distance<maxf(.25,pet.body_h*.34):return
 _distance=0.
 if not is_instance_valid(_squeak):
  _squeak=AudioStreamPlayer3D.new()
  _squeak.name="CosmeticBootSqueak"
  _squeak.stream=_squeak_wave()
  _squeak.volume_db=-19.
  _squeak.unit_size=.9
  _squeak.max_distance=9.
  pet.add_child(_squeak)
 _squeak.pitch_scale=randf_range(.93,1.07)
 _squeak.play()

## Original short rubber wheeze, no external audio or music.
static func _squeak_wave()->AudioStreamWAV:
 var rate:=22050
 var samples:=PackedByteArray();samples.resize(int(rate*.125)*2)
 var phase:=0.
 for i in samples.size()/2:
  var t:=float(i)/rate
  var env:=sin(PI*clampf(t/.125,0.,1.))*exp(-t*12.)
  var f:=1050.+450.*sin(t*PI/.125)-560.*t/.125
  phase+=TAU*f/rate
  var level:=int(clampf((sin(phase)*.74+sin(phase*2.)*.19+sin(phase*3.)*.07)*env,-1.,1.)*16000.)
  samples.encode_s16(i*2,level)
 var clip:=AudioStreamWAV.new()
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate=rate;clip.data=samples
 return clip
