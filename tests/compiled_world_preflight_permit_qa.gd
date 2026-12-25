extends Node
## Actual official release-template diagnostic only. A disposable, guarded
## QA scene with the original immutable pack and real package permit. Never
## enters Main, starts gameplay, or certifies a distribution by itself.
const A=preload("res://scripts/world/verified_world_stream_package.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
const PIN=preload("res://scripts/world/snow_stream_support_pins.gd")
const HOST=preload("res://scripts/world/world_stream_host_candidate.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const SMOKE=preload("res://scripts/qa/packaged_release_smoke_selection.gd")
const SAVE=preload("res://scripts/save_game.gd")
var good:=0
var bad:=0
func _ready()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok)
 printerr("COMPILED PREFLIGHT ", "PASS " if ok else "FAIL ",label)
 return ok
func finish()->void:
 printerr("COMPILED PREFLIGHT exact ",good,"/",good+bad)
 get_tree().quit(int(bad!=0))
func run()->void:
 if not check("--physical-preflight-only" in OS.get_cmdline_user_args() and SMOKE.disposable_profile(),"official compiled template and exclusive new disposable profile"):
  finish();return
 var before:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 var permit=A.new()
 if not check(permit.open(FINE.lite,FINE.plain_materials(),FINE.handheld),"actual immutable signed adapter opens: "+permit.error):
  finish();return
 var base:=permit.base_config()
 if not check(permit.is_verified_for_stream() and CELL.stream_allowed(permit) and not base.is_empty(),"actual signed permit accepted under template, logical script path "+str(permit.get_script().resource_path)):
  finish();return
 if not check(not CELL.stream_allowed() and not CELL.stream_allowed(RefCounted.new()),"null/foreign permit rejected under template"):
  finish();return
 var prepared=ResourceLoader.load(base.prepared_path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not check(is_instance_valid(prepared) and permit.verify_prepared(prepared),"exact compiled prepared generation/path "+str(prepared.resource_path if prepared else "")):
  finish();return
 var rects:=PIN.rectangles(load("res://scripts/snow_enemy_encounters.gd").STRETCHES)
 if not check(rects.size()==9,"actual original nine snow windows"):
  finish();return
 var denied:=PIN.apply(prepared,base.high_plan,base.high_active,rects)
 if not check(not denied.ok,"actual nonempty snow support null permit refused"):
  finish();return
 var allowed:=PIN.apply(prepared,base.high_plan,base.high_active,rects,permit)
 if not check(allowed.ok and allowed.keys.size()==51 and allowed.batches.size()==136,"actual nonempty snow support signed permit: 51 original cell keys, 136 exact scatter batches"):
  finish();return
 # Only actual signed registry and ordinary selected empty slot; no manual
 # trust flags, plans, actor teleport or new live world build.
 var slot:=SAVE.create_slot("Native Detached Preflight")
 if not check(slot.has("id") and SAVE.activate_slot(slot.id),"ordinary selected fresh disposable slot"):
  finish();return
 var request={"kind":"adventure","data":{"host":false,"fresh":true,"devices":[1,2],"slot_id":slot.id}}
 var choice:=permit.selection(request,get_tree().root.get_node("Game"))
 if not check(choice.stream and choice.seats==[1,2] and choice.config.get("verified_package")==permit,"actual signed two-seat fresh selection"):
  finish();return
 prepared=null
 var pair:=HOST.prepare(choice.config)
 if not check(not pair.is_empty(),"actual detached HOST.prepare both original owners without Main"):
  finish();return
 var low:Node3D=pair.low
 var high:Node3D=pair.high.root
 var lrt:Node3D=low.get_meta("cell_stream")
 var hrt:Node3D=high.get_meta("cell_stream")
 check(not low.is_inside_tree() and not high.is_inside_tree() and lrt.initial_keys().size()==5 and hrt.initial_keys().size()==160,"actual detached initial physical cells lower5/129 high160/343")
 check(hrt.get_meta("eager_snow_support_keys").size()==51 and hrt.get_meta("eager_snow_support_batches").size()==136 and high.get_meta("full_resident_bowl_appended")==818,"original eager snow support and all original bowl instances retained")
 low.free();high.free()
 pair.clear()
 check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==before,"actual detached cleanup restores orphan count")
 finish()
