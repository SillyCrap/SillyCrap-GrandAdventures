extends SceneTree
## Source-only Linux Android-like lite/plain geometry proof. The coordinate
## seeds come from existing authored route draft metadata; never approve them.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SURVEY=preload("res://scripts/land/baked_stream_survey.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const LOWER="res://assets/land/lower_slopes.res"
func _initialize():run.call_deferred()
func run():
 if OS.get_name()!="Linux" or not FINE.lite:quit(1);return
 load("res://scripts/mats.gd").set_handheld_materials(true)
 load("res://scripts/terrain.gd").set_handheld_materials(true)
 print("MOBILE REFERENCE LINUX lite=",FINE.lite," plain=",FINE.plain_materials()," handheld=",FINE.handheld)
 var target:="lower" if "lower" in OS.get_cmdline_user_args() else "high"
 var baseline=ResourceLoader.load("user://"+target+"-desktop-reference.draft.res")
 if not is_instance_valid(baseline):quit(1);return
 var plan:Dictionary=baseline.get_meta("plan")
 var report:Dictionary=baseline.get_meta("survey")
 var seeds:={}
 for bucket in ["spawn","continue","transport","route","camera"]:
  seeds[bucket]=plan.required.get(bucket,[])+report.unassigned.get(bucket,[])
 var source:String=LOWER if target=="lower" else PREP.SOURCE
 var it=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not is_instance_valid(it):quit(1);return
 if target=="high":
  it.ours();it.press(load("res://scripts/world/mountain_rock.gd").bee_lantis())
  var prepared:=PREP.prepare()
  if not prepared.ok or prepared.prepared!=PREP.components(it) or PREP.save_draft(prepared,"user://high-mobile-reference.prepared-draft.res")!=OK:quit(1);return
  prepared.clear()
  load("res://scripts/world/bee_bowl.gd").trees(it)
 var ground:Node3D=it.build();root.add_child(ground)
 for i in 4:await physics_frame
 var result:=SURVEY.survey(it,ground,source,seeds)
 var drafted:bool=result.ok and result.missing_probes.is_empty() and SURVEY.save_draft(result,"user://"+target+"-mobile-reference.draft.res")==OK
 var faces:=0
 var rays:=0
 for r in result.get("rows",[]):faces+=int(r.triangles)
 for key in result.get("plan",{}).get("probes",{}):rays+=result.plan.probes[key].size()
 var same:bool=result.get("plan",{}).get("grid_keys",[])==plan.grid_keys
 print("MOBILE REFERENCE TERRAIN ",target," drafted=",drafted," exact_grid=",same," cells=",result.get("rows",[]).size()," triangles=",faces," rays=",rays," missing=",result.get("missing_probes",[]).size()," geom_mutated=",result.get("runtime_geometry_mutated",false)," route_seeds_uncertified=true")
 ground.queue_free();await process_frame
 it=null;baseline=null;quit(0 if drafted and same else 1)
