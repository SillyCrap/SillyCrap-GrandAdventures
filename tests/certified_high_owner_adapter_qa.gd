extends SceneTree
var checked:=0
var failed:=0
func _initialize():call_deferred("_run")
func check(value:bool,label:String):
 checked+=1
 if not value:failed+=1;printerr("FAIL ",label)
 else:print("PASS ",label)
func _run():
 var fixed=load("res://scripts/world/bound_fixed_land_qa.gd")
 var owners=load("res://scripts/world/bound_fixed_high_owner_qa.gd")
 var lake=load("res://scripts/world/bound_highlake_owner_qa.gd")
 var high=load("res://scripts/high_mountain.gd")
 check(high!=null and high.can_instantiate(),"actual high mountain caller compiles")
 check(is_instance_valid(fixed) and is_instance_valid(owners) and is_instance_valid(lake),"actual production scripts load")
 if not fixed.can_instantiate() or not owners.can_instantiate() or not lake.can_instantiate():quit(2);return
 check(fixed.certified_artifacts()==PackedStringArray(["owner.res","saddle/header.res","saddle/far.scn","monk/header.res","monk/far.scn","city/header.res","city/far.scn"]),"fixed exact owner-local artifact schema")
 check(lake.certified_artifacts()==PackedStringArray(["owner.res","far.scn"]),"Lake exact owner-local artifact schema")
 check(fixed.choose_certified(null).is_empty() and lake.choose_certified(null,{}).is_empty(),"null permit never admits")
 check(fixed.choose_certified(RefCounted.new()).is_empty() and lake.choose_certified(RefCounted.new(),{}).is_empty(),"fake permit never admits")
 check(fixed.choose_review(RefCounted.new()).is_empty() and lake.choose_review(RefCounted.new(),{}).is_empty(),"fake native source review context never admits")
 var review_script=load("res://scripts/world/native_bound_owner_review.gd") if ResourceLoader.exists("res://scripts/world/native_bound_owner_review.gd") else null
 if review_script!=null:
  var unopened=review_script.new()
  check(not fixed.review_ok(unopened) and fixed.choose_review(unopened).is_empty() and lake.choose_review(unopened,{}).is_empty(),"actual unopened native review object cannot authorize even under explicit flags")
 check(not fixed.certified_record_ok({}) and not lake.certified_record_ok({}),"empty owner records refuse")
 var draft=ResourceLoader.load("user://current-bound-native-named-pads.draft.res","Resource",ResourceLoader.CACHE_MODE_IGNORE)
 if draft==null:check(false,"actual native author checkpoint draft found");quit(2);return
 var named:Dictionary=draft.get_meta("named_sites")
 var registry:Dictionary=draft.get_meta("registry")
 var record={"schema":1,"regions":{}}
 var shape={"count":1,"sha":"a".repeat(64)}
 for id in fixed.RECORDS:
  var original:Array=fixed.RECORDS[id];var sites:Dictionary={}
  for site in original[8]:sites[site]=named[site]
  record.regions[id]={"raw_sha":original[3],"far_rows":original[7],"material_rows":range(original[10]),"sites":sites,"land_shape":shape,"owner_shape":shape}
  check(fixed._registry_matches(sites,registry),"actual native registry "+id)
 check(fixed.certified_record_ok(record),"typed fixed record structurally valid (not authority)")
 # Exercise actual compact artifact data; the existing QA draft remains
 # deliberately incapable of granting an exported physical permit.
 for id in fixed.RECORDS:
  var header=fixed._certificate_header("user://land_cell_packs/"+id+"-fixed-split/header.res")
  check(is_instance_valid(header) and header.cells.is_empty() and header.strewn.is_empty(),"actual detached typed native header "+id)
  if is_instance_valid(header):
   var native=fixed._header(id)
   check(is_instance_valid(native) and header.h==native.h and header.order==native.order and header.maps==native.maps and header.lies==native.lies,"typed decoder equals original independent QA reader "+id)
 var fine=load("res://scripts/visual/how_fine.gd")
 fine.lite=true;fine.handheld=1
 var identity:Dictionary=draft.get_meta("identity")
 var inventory={"lower":{"record":identity.lower},"high":{"record":identity.high}}
 var cfg={"bound_actual_mode":"offline_fresh","bound_actual_arrival":"offline_fresh","lower_active":{"seats":[{"at":Vector3(0,0,1000)}],"cameras":[],"pins":[]}}
 var choices=fixed.choose(cfg,inventory)
 check(choices.size()==3,"existing actual source QA choice admits all distant high owners")
 for id in choices:
  var shell=fixed.shell(choices[id])
  check(is_instance_valid(shell) and shell.get_child_count()==fixed.RECORDS[id][7] and shell.find_children("*","CollisionObject3D",true,false).is_empty(),"actual existing native far shell "+id+" remains visual-only")
  if is_instance_valid(shell):
   check(shell.get_children().all(func(child):return fixed.visual_leaf_ok(child)),"all exact live original visual leaf classes admitted "+id)
   shell.free()
 fixed.reset()
 var bad=record.duplicate(true);bad.regions.saddle.sites.lantern_pass.owners[0]="fake"
 check(not fixed.certified_record_ok(bad),"wrong physical checkpoint owner rejected")
 bad=record.duplicate(true);bad.regions.city.material_rows.append(bad.regions.city.far_rows)
 check(not fixed.certified_record_ok(bad),"out of bounds material row rejected")
 bad=record.duplicate(true);bad.regions.monk.land_shape.sha="bogus"
 check(not fixed.certified_record_ok(bad),"malformed shape rejected")
 var lake_record={"schema":1,"far_rows":lake.ROWS,"source_context":lake.CONTEXT,"shape":lake.SHAPE,"settled_shape":lake.SETTLED_SHAPE,"sites":{}}
 for id in lake.IDS:lake_record.sites[id]=named[id]
 check(lake.certified_record_ok(lake_record),"typed High Lake original draft structurally valid (not authority)")
 check(fixed._registry_matches(lake_record.sites,registry),"actual native High Lake registry")
 var far_scene:PackedScene=ResourceLoader.load(lake.PATH,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var far=far_scene.instantiate() if far_scene!=null else null
 check(is_instance_valid(far) and far.get_child_count()==lake.ROWS and far.get_children().all(func(child):return fixed.visual_leaf_ok(child,true)) and far.find_children("*","CollisionObject3D",true,false).is_empty(),"all exact actual High Lake archive leaf classes accepted, no collision")
 if is_instance_valid(far):far.free()
 bad=lake_record.duplicate(true);bad.sites.erase(lake.IDS[0])
 check(not lake.certified_record_ok(bad),"missing shoreline registration rejected")
 bad=lake_record.duplicate(true);bad.source_context.owner_source["res://scripts/../untrusted.gd"]="a".repeat(64)
 check(not lake.certified_record_ok(bad),"path escape rejected")
 var pos=Vector3(1,2,3)
 var selection={"mode":"offline_continue","arrival_mode":"offline_continue","positions":[{"at":pos}],"companion":{"at":Vector3.ONE},"durable_points":[Vector3.UP],"durable_keys":[Vector3i.ZERO],"durable_complete":true,"pending_bear":{},"active":{"high":{"seats":[{"at":pos}],"cameras":[Vector3.LEFT],"pins":[{"at":Vector3.RIGHT},{"registration_only":true,"at":Vector3.DOWN}]}}}
 check(fixed._selection_points(selection,"high")==[pos,Vector3.ONE,Vector3.UP,pos,Vector3.LEFT,Vector3.RIGHT],"actual selected all seats, companion, durable, nonregistration pins")
 selection.durable_complete=false
 check(fixed._selection_points(selection,"high").is_empty(),"unknown durable saved locations keep full owner")
 selection.durable_complete=true;selection.pending_bear={"unknown":true}
 check(fixed._selection_points(selection,"high").is_empty(),"unresolved Bear keeps full owner")
 selection.pending_bear={};selection.mode="lan_guest"
 check(fixed._selection_points(selection,"high").is_empty(),"uncertified network mode keeps original owner")
 var root=Node3D.new();var body=StaticBody3D.new();var shape_node=CollisionShape3D.new();shape_node.shape=BoxShape3D.new();body.add_child(shape_node);root.add_child(body)
 var original=owners.capture_certified_shapes(root)
 var visual=MeshInstance3D.new();root.add_child(visual);root.move_child(visual,0)
 check(original==owners.capture_certified_shapes(root),"visual-only assembly ordering does not disturb physical certificate")
 shape_node.shape.size=Vector3(2,1,1)
 check(original!=owners.capture_certified_shapes(root),"changed physical shape rejects certificate")
 root.free()
 check(not fixed.certified_choice_ok({"id":"saddle","permit":null},null),"forged choice no template permission")
 print("CERTIFIED_HIGH_OWNER_ADAPTER_QA ",checked-failed,"/",checked)
 quit(1 if failed else 0)
