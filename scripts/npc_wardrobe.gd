extends RefCounted
## NPC-only catalogue showcase. No palette/shadow tint or player ownership.
## Only exact, reviewed source rigs and small existing purchased items may
## appear. No permanent mesh cache, body changes, gameplay effects or stock.
const CATALOGUE=preload("res://scripts/cosmetic_wardrobe.gd")
const SHOWCASE={
 "stiffles":["bog_moss_mantle","bog_honey_medallion","bog_cattail_hatpin","jade_stiffles_trail_puttees"],
 "larry":["bog_teaspoon_badge","jade_cloud_tag","lantern_pass_larry_ear_socks","cloud_dock_larry_shearling_flight_gaiters"],
 "ram":["bog_crochet_shawl","lantern_pass_ram_flower_scarflet","lantern_pass_ram_teapot_hat","jade_ram_garden_clogs"],
 # Walter's exact same 24-joint bind hierarchy and upper body positions
 # as the playable source. The playable feet were revised: no foot gear.
 "walter":["bog_snail_hitchhiker","lantern_pass_walter_skyfish_bow_tie","spires_fish_pack"],
 "gomez":["spires_gomez_drifter_mantle","jade_gomez_paw_gaiters","bog_tackle_pouch","bog_firefly_hatlamp"],
 "ralph":["cloud_dock_floppy_hat","bog_pond_watch","cloud_dock_ralph_fishing_float_cuff","bog_shower_cap"],
 "belton":["bog_champion_buckle","bog_horn_bells","jade_belton_corner_towel","jade_belton_ringwalk_boots"],
 "alf":["bog_lotus_earring","spires_alf_festival_quilt","spires_alf_peace_pick_wrap","spires_pick_case"],
 "carl":["bog_ladybug_horn_clip","lantern_pass_carl_romantic_bow","jade_carl_ballet_wraps"],
 "cat_frantic":["bog_honey_apron","lantern_chef_dinner_bell","jade_chef_kitchen_crash_clogs"],
}
const ORDINARY_ROLES=["local","pass","penguin","walker","camper","frog"]
const PROTECTED_NAMES=["stiffles","larry","chef whiskers","chef purrcy","old croaker","tenzo","ja-wu","marty","doc brown","goddard","bella","forest monk jin","brother hush"]
const PROTECTED_WORDS=["monk","brother","sister","novice","abbot","mayor","queen","bear","slug","sergeant","officer","captain","guard","judge","keeper","doctor","police"]
const DRESS_CHANCE=44 # among eligible rigs only; all other ordinary actors stay basic.
const META=&"town_showcase_item"

static func character_for(def:Dictionary,path:String)->String:
 var model:String=def.get("model","")
 var who:String={"goat":"stiffles","llama":"larry"}.get(model,model)
 if not SHOWCASE.has(who):return ""
 # No adapting alien rigs via vaguely similar skeleton names. Casey,
 # Cheeks, Walter-mini, rats, children and all boss/bee/slug art are not
 # exact fitted sources; do not force player clothes onto them.
 var expected:String="res://assets/models/%s.glb"%who if who in ["stiffles","larry"] else "res://assets/models/folk/%s.glb"%who
 return who if path==expected else ""

static func suitable(def:Dictionary,path:String,protected_cast:bool)->bool:
 if protected_cast or def.get("quest_giver",false) or def.get("wardrobe_showcase",true)==false:return false
 var role:String=def.get("role","")
 var name_:String=String(def.get("name","")).to_lower()
 if name_.is_empty() or name_ in PROTECTED_NAMES:return false
 for word in PROTECTED_WORDS:
  if name_.contains(word):return false
 # Opt-in only for explicitly tagged public civilians whose authored
 # vary=false sets their size (Three Lantern City walkabouts).
 var explicit:=bool(def.get("wardrobe_showcase",false))
 if not role in ORDINARY_ROLES and not explicit:return false
 if not def.get("vary",true) and not explicit:return false
 if role in ["monk","goat","bear","queenbee","bee","slug","super_slug","medusa","cop","herder","cat","farm_cat","cowfolk"]:return false
 return not character_for(def,path).is_empty()

static func selected(def:Dictionary,path:String,identity:String,protected_cast:bool=false)->String:
 if identity.is_empty() or not suitable(def,path,protected_cast):return ""
 var who:=character_for(def,path)
 # String hashes are deterministic and independent of simulation RNG,
 # construction order, camera distance, guest role or locale.
 var key:=identity+":purchase-showcase-v1"
 if posmod((key+":dress").hash(),100)>=DRESS_CHANCE:return ""
 var rows:Array=[]
 for id in SHOWCASE[who]:
  var entry:Dictionary=CATALOGUE.CATALOG.get(id,{})
  if entry.get("character","")==who and not entry.get("fit",[]).is_empty():rows.append(id)
 return "" if rows.is_empty() else String(rows[posmod((key+":pick").hash(),rows.size())])

static func _skeleton(node:Node)->Skeleton3D:
 if node is Skeleton3D:return node
 for child in node.get_children():
  var got:=_skeleton(child)
  if got:return got
 return null

# Actual model-relative bind transform, works even for eager NPC.setup()
# before the actor is parented. Same convention as player cosmetic mount.
static func _skeleton_local(sk:Skeleton3D,model:Node3D)->Transform3D:
 var xf:=Transform3D.IDENTITY
 var n:Node3D=sk
 while n!=model:
  xf=n.transform*xf
  n=n.get_parent_node_3d()
  if n==null:return Transform3D.IDENTITY
 return xf

static func _decorative(n:Node3D)->bool:
 if n is CollisionObject3D or n is CollisionShape3D or n is AudioStreamPlayer3D:return false
 for k in ["CollisionObject3D","CollisionShape3D","AudioStreamPlayer3D","AudioStreamPlayer","Skeleton3D","AnimationPlayer"]:
  if not n.find_children("*",k,true,false).is_empty():return false
 return not n.find_children("*","MeshInstance3D",true,false).is_empty() or n is MeshInstance3D

static func apply(model:Node3D,def:Dictionary,path:String,identity:String,protected_cast:bool=false)->String:
 if not is_instance_valid(model):return ""
 # Idempotent visual lease: one authored item, no per-frame mounting.
 if model.has_meta(META):return String(model.get_meta(META))
 var id:=selected(def,path,identity,protected_cast)
 if id.is_empty():return ""
 var sk:=_skeleton(model)
 if not is_instance_valid(sk):return ""
 var pieces:Array=CATALOGUE.CATALOG[id].fit
 var wearable=load("res://scripts/cosmetic_wearable.gd")
 var parsed:Array[Node3D]=[]
 for p in pieces:
  if sk.find_bone(p[1])<0:
   for part in parsed:part.free()
   return ""
  var art:Node3D=wearable._scene(CATALOGUE.DIR+p[0])
  if not is_instance_valid(art) or not _decorative(art):
   if is_instance_valid(art):art.free()
   for part in parsed:part.free()
   return ""
  parsed.append(art)
 var to_skeleton:=_skeleton_local(sk,model).affine_inverse()
 for i in pieces.size():
  var p:Array=pieces[i]
  var index:=sk.find_bone(p[1])
  var mount:=BoneAttachment3D.new()
  mount.name="TownShowcase_"+String(p[1]).replace(".","_")
  mount.bone_idx=index
  mount.set_meta(META,id)
  mount.set_meta("catalogue_slot",CATALOGUE.CATALOG[id].slot)
  sk.add_child(mount)
  var anchor:=Node3D.new()
  anchor.transform=sk.get_bone_global_rest(index).affine_inverse()*to_skeleton*Transform3D(Basis.IDENTITY,p[2])
  mount.add_child(anchor)
  anchor.add_child(parsed[i])
  # Scope the wearable to the resident's existing near visual lease. No
  # extra physics, power, sound, or per-frame update/persistent handle.
  var meshes:=parsed[i].find_children("*","GeometryInstance3D",true,false)
  if parsed[i] is GeometryInstance3D:meshes.push_front(parsed[i])
  for mesh in meshes:
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   mesh.visibility_range_end=70.
   mesh.visibility_range_end_margin=5.
 model.set_meta(META,id)
 return id
