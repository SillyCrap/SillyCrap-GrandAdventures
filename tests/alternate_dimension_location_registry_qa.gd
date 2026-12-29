extends SceneTree
const LOC=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const TAROT=preload("res://scripts/tarot_boss_catalog.gd")
const CHAIN=preload("res://scripts/tarot_chain.gd")
var DEV:Script
var CHECKPOINTS:Script
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("DIMENSION LOCATIONS ","PASS " if ok else "FAIL ",label)
func run():
 DEV=load("res://scripts/dev_dimension_beast_actor.gd")
 CHECKPOINTS=load("res://scripts/upper_route_checkpoints.gd")
 # Exact owner workbook columns, independent from generated registry order.
 var expected:Array=[
 [1,"Panda","Mansion"],[2,"Medusa","Medusa's Hut"],[3,"Queen Bee","Cave"],
 [4,"Cheeks","Boot Camp"],[5,"Larry","Monk"],[6,"Carl","Windmill"],[7,"Casey","Boots And Pants"],
 [8,"Bear","Bear Summit"],[9,"Old Turtle","Bee-Lantis"],[10,"The Cop's Mule","Spawn Location by Latern Town"],
 [11,"Walter","Penguin Flying Zone"],[12,"Alf","Alf's Farm"],[13,"Belton","BeltonsIron"],[14,"Old Ram","The Old River"],
 [15,"Stinky Bees","Mines"],[16,"MISSING? / Mayor?","Lantern Town"],[17,"Hobo Wolf","The Lake By The Bridge (Bridge)"],
 [18,"Thief Cat","PirateDocks"],[19,"Adult/Baby Rats","LanternCity"],[20,"Ralph","Bog"],[21,"Cop","RefuelStation"],
 [22,"Ja-Wu","Any Location Next To Bush"],[23,"Dolphin","Bridge"],[24,"Slug","Coliseum"],[-1,"Feral Stiffles","StifflesHome"],[0,"Stiffles","End"]]
 var json=JSON.parse_string(FileAccess.get_file_as_string("res://docs/alternate-dimension-locations.json"))
 var canonical=JSON.parse_string(JSON.stringify({"tarot":LOC.TAROT,"capture":LOC.CAPTURE,"sites":LOC.SITES,"device":LOC.DEVICE,"source":LOC.SOURCE}))
 check(json is Dictionary and json==canonical,"generated docs and executable registry exact value parity")
 check(LOC.TAROT.size()==26,"26 owner workbook rows: 25 bosses, 1 nonboss reward")
 var paths:Dictionary={}
 var live:=0
 for row in expected:
  var entry:=LOC.tarot_for(row[0])
  check(entry.get("owner_character")==row[1] and entry.get("owner_location")==row[2],"exact owner card "+str(row[0])+" "+row[2])
  if entry.get("status")=="existing_live":live+=1
  if row[0] in [1,2,3]:
   check(entry.native_model==TAROT.source_for(row[0]).path and not paths.has(entry.native_model),"authentic distinct deployed Tarot source "+str(row[0]))
   paths[entry.native_model]="boss"
  else:check(entry.native_model.is_empty(),"no unverified live binary for card "+str(row[0]))
 check(live==1 and CHAIN.AVAILABLE_ENCOUNTERS=={1:"rider_waite"} and CHAIN.AVAILABLE_NEXT=={1:2},"existing #1-only authority unchanged, #2 explicitly held")
 check(LOC.tarot_for(2).status=="owner_hold" and LOC.tarot_for(0).status=="nonboss" and "never_boss" in LOC.tarot_for(0).constraints,"held second encounter and nonboss final reward")
 check("ordinary_bear_defeated_first" in LOC.tarot_for(8).constraints and "owner_character_identity_ambiguous" in LOC.tarot_for(16).constraints,"ordinary Bear gate and owner #16 ambiguity retained")
 check(LOC.tarot_for(10).site!="stump_home" and LOC.tarot_for(16).site!=LOC.tarot_for(19).site,"old Lantern spawn is not new hut, Lantern Town is not Three Lantern City")
 var capture_expected:={ "phantom_blizzard_fox":["Huli Jing","Monk",5],"niu_hu_crushing_chasm":["Niu Hu","Spawn Location by Latern Town",10],"thunderhorn_bellwraith":["Yang Yanguai","BeltonsIron",13],"tusker_boar_demon_fengxi":["Fengxi","LanternCity",19],"shadow_wing_crane_xianhe":["Xianhe","Bridge",23]}
 check(LOC.CAPTURE.size()==5,"five distinct owner capture-beast location rows")
 for id in capture_expected:
  var entry:=LOC.capture_for(id)
  var original:Dictionary=DEV.source_for(id)
  var ref:Array=capture_expected[id]
  check(entry.owner_name==ref[0] and entry.owner_location==ref[1] and entry.site==LOC.tarot_for(ref[2]).site and entry.status=="location_preparation_only","exact separate capture source "+ref[0]+" at "+ref[1])
  check(entry.native_model==original.path and not paths.has(entry.native_model),"native capture model separate from Tarot "+id)
  paths[entry.native_model]="capture"
 check(LOC.DEVICE.id=="jade_chrono_talisman" and LOC.DEVICE.role=="capture_device" and not paths.has(LOC.DEVICE.path),"Jade Chrono Talisman separate device, not boss or creature")
 paths[LOC.DEVICE.path]="device"
 var sites:Dictionary={}
 for row in CHECKPOINTS.SITES:sites[row[3]]=row[0]
 for row in CHECKPOINTS.LEGACY:sites[row[0]]=""
 for key in LOC.SITES:
  var row:Dictionary=LOC.SITES[key]
  check(row.owner_script.is_empty() or (FileAccess.file_exists(row.owner_script) and FileAccess.file_exists(row.owner_name_source) and FileAccess.get_file_as_string(row.owner_name_source).contains(row.owner_node)),"authored existing owner source or explicit unresolved "+key)
  check(row.subowner_node.is_empty() or (FileAccess.file_exists(row.subowner_name_source) and FileAccess.get_file_as_string(row.subowner_name_source).contains(row.subowner_node)),"authored existing specific site subowner or no subowner needed "+key)
  check(row.checkpoint_site.is_empty() or (sites.has(row.checkpoint_site) and row.return_fire==sites[row.checkpoint_site]),"existing source return reference, no guessed coordinates "+key)
 # Exercise actual imported native scenes in isolation, never spawn actor or
 # run encounter logic; these are model-readiness checks, not campaign.
 for path in paths:
  var pack:=load(path) as PackedScene
  check(pack!=null,"actual import "+path)
  if pack==null:continue
  var model:=pack.instantiate() as Node3D
  var meshes:Array[Node]=model.find_children("*","MeshInstance3D",true,false) if is_instance_valid(model) else []
  check(is_instance_valid(model) and (not meshes.is_empty() or model is MeshInstance3D),"actual visible native model "+paths[path])
  if paths[path]!="device":check(not model.find_children("*","Skeleton3D",true,false).is_empty() and not model.find_children("*","AnimationPlayer",true,false).is_empty(),"real imported skeleton/animation "+paths[path])
  if is_instance_valid(model):model.free()
  pack=null
  await process_frame
 var fake:=Node3D.new();fake.name="ScaryMansion";root.add_child(fake)
 var refusal:=LOC.inspect_existing_return(fake,"rider_waite",1,null,null)
 check(LOC.resolve_owner(fake,"rider_waite")==null and not refusal.return_ready and not refusal.portal_ready,"unregistered scene cannot claim a valid portal/return")
 fake.queue_free();await process_frame
 var copy:=LOC.tarot_for(1);copy.status="spoof"
 check(LOC.tarot_for(1).status=="existing_live" and LOC.tarot_for(999).is_empty() and LOC.capture_for("bad").is_empty(),"value copies cannot mutate registry or invent identities")
 for type in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
  for player in root.find_children("*",type,true,false):player.stop();player.stream=null
 await create_timer(.2).timeout
 print("DIMENSION LOCATIONS ",good,"/",good+bad)
 quit(int(bad>0))
