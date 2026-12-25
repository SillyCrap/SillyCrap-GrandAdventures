extends "res://tests/building_assembly_bake_qa.gd"
func run():
 var args=OS.get_cmdline_user_args()
 if not check(ProjectSettings.load_resource_pack(args[0],false),"actual compiled-signature package mounted"):quit(1);return
 var f=FileAccess.open("user://building_assembly_reference.json",FileAccess.READ)
 if not check(f!=null,"actual independent procedural reference"):quit(1);return
 var reference=JSON.parse_string(f.get_as_text());f.close()
 var plans=real_plans()
 for r in plans:
  var n=MAKER.make(r[1]);n.transform=r[2]
  var actual=stamp(n)
  check(reference.has(r[0]) and same_stamp(actual,reference[r[0]]),"actual packaged live building "+str(r[0])+" exact meshes/materials/doors/physics/placement")
  n.free()
 print("PACKAGED_ACTUAL_BUILDING_STATS ",BAKE.stats())
 check(BAKE.stats().hits==plans.size() and BAKE.stats().misses==0 and BAKE.stats().writes==0 and BAKE.stats().source_ms==0.0,"all seven native building package hits, no raw-source scan/user write")
 print("PACKAGED_ACTUAL_BUILDING_QA ",good,"/",good+bad)
 quit(int(bad>0))

