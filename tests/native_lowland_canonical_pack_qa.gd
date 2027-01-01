extends SceneTree
## Validate canonical new near-scene artifacts against original typed owner
## height grids, both actual author profiles, and rejection of mismatches.
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1;failures+=int(not ok);print("CANONICAL NEAR ","PASS " if ok else "FAIL ",label)
func run():
 var full_root:="";var mobile_root:=""
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--full-owner-root="):full_root=a.get_slice("=",1)
  if a.begins_with("--mobile-owner-root="):mobile_root=a.get_slice("=",1)
 if full_root.is_empty() or mobile_root.is_empty():quit(2);return
 var bind=load("res://scripts/world/native_lowland_near_binding.gd")
 var fine=load("res://scripts/visual/how_fine.gd")
 var review=load("res://scripts/world/native_bound_owner_review.gd")
 for mobile in [false,true]:
  fine.lite=mobile;fine.handheld=1 if mobile else 0
  load("res://scripts/mats.gd").set_handheld_materials(mobile)
  var profile:Dictionary=review.profile();var suffix:="-mobile" if mobile else ""
  var root_path:=mobile_root if mobile else full_root
  for row in [["jade","near_wall.scn","jade_wall_native_pilot"+suffix+".scn"],["jade","near_houses.res","jade_houses_native_pilot"+suffix+".res"],["bog","near_town.res","bog_native_town_pilot"+suffix+".res"]]:
   var r:Resource=ResourceLoader.load(root_path+"/"+row[0]+"/owner.res","Resource",ResourceLoader.CACHE_MODE_IGNORE)
   if r==null:check(false,"original typed grid unavailable "+row[0]);continue
   var record:Dictionary=r.get_meta("native_owner_record",{})
   var payload:Resource=ResourceLoader.load("user://"+row[2],"",ResourceLoader.CACHE_MODE_IGNORE)
   var tag:String=row[2]
   check(bind.author_shape_ok(row[0],row[1],payload,record,profile),tag+" exact original grid, profile, identifiers and PackedScene roots")
   var changed:Dictionary=profile.duplicate();changed.lite=not mobile
   check(not bind.author_shape_ok(row[0],row[1],payload,record,changed),tag+" wrong profile refused")
   var altered:Dictionary=record.duplicate(true);altered.height_grid.h[0]+=1.
   check(not bind.author_shape_ok(row[0],row[1],payload,altered,profile),tag+" altered height grid refused")
   check(not bind.author_shape_ok("bog" if row[0]=="jade" else "jade",row[1],payload,record,profile),tag+" wrong owner refused")
 print("CANONICAL NEAR RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
