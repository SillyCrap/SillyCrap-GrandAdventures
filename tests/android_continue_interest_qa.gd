extends SceneTree
## Run in a disposable profile only. Actual named/legacy SaveGame parser,
## checkpoint migration and Game pad registration; no runtime save changes.
var n:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
 n+=1;bad+=int(not ok)
 print(("PASS " if ok else "FAIL ")+label)
func save_slot(save,title:String,progress:Dictionary)->String:
 var slot:Dictionary=save.create_slot(title)
 if not slot.has("id"):return ""
 if not save._write_json(save._slot_path(slot.id),{"schema":1,"name":title,"progress":progress}):return ""
 return slot.id
func request(id:String,fresh:=false,host:=false,devices:Variant=[-1])->Dictionary:
 return {"kind":"adventure","data":{"slot_id":id,"fresh":fresh,"host":host,"devices":devices}}
func v(at:Vector3)->Array:return [at.x,at.y,at.z]
func pads(g,at:Vector3)->PackedVector3Array:
 var p:=PackedVector3Array()
 for offset:Vector3 in g.CHECKPOINT_PADS:p.append(at+offset)
 return p
func run()->void:
 var temp:=OS.get_environment("XDG_DATA_HOME")
 if not temp.begins_with("/tmp/") or not ProjectSettings.globalize_path("user://").begins_with(temp+"/") or FileAccess.file_exists("user://save.json"):
  printerr("Dedicated disposable test profile required");quit(2);return
 var save=load("res://scripts/save_game.gd")
 var interest=load("res://scripts/world/spawn_region_interest.gd")
 var migration=load("res://scripts/chick_camp_landform.gd")
 var g=root.get_node("Game")
 g.reset()
 var sentinel:=Vector3(3,.5,10)
 g.set_checkpoint(sentinel);g.set_checkpoint(Vector3(7,.5,12),2)
 var emitted:=[0]
 g.seat_checkpoint_changed.connect(func(_slot,_pos):emitted[0]+=1)
 var home:=Vector3(-275.5,-27.,-11.5)
 var east:=Vector3(55.,32.,-58.)
 var west:=Vector3(-188.,84.,-502.5)
 var bear:=Vector3(-47.475,192.67,-945.237)
 var progress:={"checkpoint":v(home),"seat_checkpoints":{"2":v(east),"3":v(west),"5":v(bear)},"gold":18}
 var id:=save_slot(save,"Android ordinary continue QA",progress)
 if id.is_empty():printerr("actual slot creation failed");quit(2);return
 var other:=save_slot(save,"Another adventure QA",{"checkpoint":v(home)})
 check(save.activate_slot(id),"actual named slot selected")
 var path:String=save._slot_path(id)
 var sha:=FileAccess.get_sha256(path)
 check(interest.select({},request(id),true).is_empty(),"unchanged desktop ordinary fallback")
 check(interest.select({},request(id),false,g,true).is_empty(),"explicit authoring/profiling reference fallback")
 var chosen:Dictionary=interest.select({},request(id),true,g,true)
 check(chosen.get("ordinary_continue")==true and chosen.slot_id==id and chosen.save_sha256==sha,"ordinary Android title Continue identifies exact named save read-only")
 check(chosen.get("centers")==PackedVector3Array([home,east,west,bear]),"all five recovery seats included including currently absent later reconnects")
 check(chosen.get("points").has(home+Vector3(-1.5,.5,1.98)),"existing solo companion return also interested")
 check(interest.required(chosen.points)==[0,1,3],"near saved ports build; unrelated Mount Gloom stays cold")
 check(g.checkpoint_for(1)==sentinel and g.checkpoint_for(2)==Vector3(7,.5,12) and emitted[0]==0 and FileAccess.get_sha256(path)==sha,"selected preview neither moves seats nor writes/emits progress")
 check(interest.ordinary_still_selected(chosen),"same exact active source bytes")
 check(not interest.ordinary_pads_ready(chosen,g),"not enough to have coordinates: reject until actual pads registered")
 for at in [home,east,west]:g.register_checkpoint_pads(at,pads(g,at))
 check(not interest.ordinary_pads_ready(chosen,g),"one omitted reconnect checkpoint refuses deferred dispatch")
 g.register_checkpoint_pads(bear,pads(g,bear))
 check(interest.ordinary_pads_ready(chosen,g),"all actual native registered pad arrays permit deferred construction dispatch")
 check(save.activate_slot(other) and not interest.ordinary_still_selected(chosen),"changed active slot refuses stale construction")
 check(interest.select({},request(id),true,g,true).is_empty(),"cannot read selected ID by implication")
 check(save.activate_slot(id),"reactivate same exact slot")
 for invalid in [request(id,false,true),request(id,false,false,[-2,2]),request(id,false,false,[1,1]),request(id,false,false,["1"]),request("../save.json")]:
  check(interest.select({},invalid,true,g,true).is_empty(),"unsupported host/roster/path not opted into ordinary deferral")
 check(interest.select({},{"kind":"join"},true,g,true).is_empty(),"remote join retains separate path")
 var certified={"stream":true,"positions":[{"at":east}],"companion":{"at":west}}
 var stream_view:Dictionary=interest.select(certified,request(id),true,g,true)
 check(not stream_view.has("ordinary_continue") and stream_view.points==PackedVector3Array([east,west]),"certified stream decision owns its existing exact authority")
 g.restore_checkpoints(progress.checkpoint,progress.seat_checkpoints)
 check(g.checkpoint_spawn_for(1)==pads(g,home)[0] and g.checkpoint_spawn_for(2)==pads(g,east)[1] and g.checkpoint_spawn_for(3)==pads(g,west)[2] and g.checkpoint_spawn_for(5)==pads(g,bear)[4],"actual Game checkpoint restore preserves original individual seat pads")
 interest.retry_on_complete_world(chosen)
 check(not interest.retry_notice.is_empty() and interest.select({},request(id),true,g,true).is_empty(),"exact failing bytes can be explicitly retried via existing complete world path")
 check(save.activate_slot(other) and interest.select({},request(other),true,g,true).get("ordinary_continue",false),"retry suppression is not global")
 check(save.activate_slot(id) and save._write_json(path,{"schema":1,"name":"Android ordinary continue QA","progress":{"checkpoint":v(migration.OLD_CHECKPOINT)}}),"replace test fixture source only")
 check(not interest.ordinary_still_selected(chosen),"changed source digest refuses stale build without altering selected file")
 var migrated:Dictionary=interest.select({},request(id),true,g,true)
 check(migrated.get("ordinary_continue",false) and migrated.centers==PackedVector3Array([migration.NEW_CHECKPOINT]),"changed bytes admitted anew and authentic Cheeks migration preserved")
 check(save._write_json(path,{"schema":1,"name":"Android ordinary continue QA","progress":{"checkpoint":[1e30,0,0]}}),"write invalid fixture")
 check(interest.select({},request(id),true,g,true).is_empty(),"out-of-range checkpoint metadata fails closed")
 check(save._write_json(save.SAVE,progress) and save.activate_slot(save.LEGACY_SLOT),"actual legacy save selected")
 var legacy:Dictionary=interest.select({},request(save.LEGACY_SLOT),true,g,true)
 check(legacy.get("ordinary_continue",false) and legacy.centers==chosen.centers,"legacy slot uses same exact read-only selected checkpoint path")
 print("ANDROID ORDINARY CONTINUE INTEREST ",n-bad,"/",n)
 quit(int(bad>0))
