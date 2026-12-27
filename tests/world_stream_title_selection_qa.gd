extends SceneTree
## Actual save parser/slot APIs + pure decision BEFORE any physical world.
## Fixture registry only, no live collision or approved host certificate.
const S=preload("res://scripts/world/world_stream_title_selection.gd")
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("STREAM TITLE ","PASS " if ok else "FAIL ",label)
func write_progress(id:String,progress:Variant):
 var file:=FileAccess.open("user://adventures/"+id+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"schema":1,"name":"QA fixture","progress":progress}));file.close()
func req(id:String,fresh:bool,devices:Array=[1,2],host:=false)->Dictionary:
 return {"kind":"adventure","data":{"slot_id":id,"fresh":fresh,"devices":devices,"host":host}}
func run():
 var g=root.get_node("Game")
 var save=load("res://scripts/save_game.gd")
 g.reset()
 var marker:=Vector3(8,33,14);g.set_checkpoint(marker)
 var low:=Vector3(-12,-205,-110);var high:=Vector3(-12,154,-110)
 var kl:=Vector3i(low*10.);var kh:=Vector3i(high*10.)
 var lp:=PackedVector3Array();var hp:=PackedVector3Array()
 for i in 5:lp.append(low+Vector3(i,1,0));hp.append(high+Vector3(i,1,0))
 var registry={"schema":1,"pads":{kl:lp,kh:hp},"owners":{kl:["lower","lower","lower","lower","lower"],kh:["high","high","high","high","high"]},"home_points":PackedVector3Array([Vector3(-288,-27,-15),Vector3(-287,-27,-18),Vector3(-289,-27,-15),Vector3(-289,-27,-17),Vector3(-289,-27,-19)]),"home_owners":["independent:Home","independent:Home","independent:Home","independent:Home","independent:Home"]}
 var certificate={"schema":1,"host_contract":S.CONTRACT,"tested_seats":[2],"supported_modes":[S.FRESH,S.CONTINUE]}
 var base:={"lower_plan":{},"high_plan":{},"prepared_path":"fixture_only","lower_active":{"schema":1,"host_verified":true,"seats":[],"pins":[{"reason":"existing registration"}],"cameras":[]},"high_active":{"schema":1,"host_verified":true,"seats":[],"pins":[],"cameras":[]}}
 var fresh=save.create_slot("Fresh Fixture");var id:String=fresh.id
 save.activate_slot(id)
 check(not S.decide(req(id,true),certificate,registry,base,g,false).stream,"unverified artifact always chooses ordinary before build")
 var choice:=S.decide(req(id,true),certificate,registry,base,g,true)
 check(choice.stream and choice.mode==S.FRESH and choice.seats==[1,2],"certified fresh selected real slot + two local seats")
 check(choice.config.lower_active.seats.all(func(p):return not p.requires_here) and choice.config.high_active.seats.all(func(p):return not p.requires_here),"independent exact home point projects to neither bake")
 check(base.lower_active.seats.is_empty() and choice.config.lower_active.pins.size()==1,"no mutating base config; original mandatory pins retained")
 check(S.still_selected(choice,g,registry),"fresh selected slot still exact")
 var matrix:Dictionary=certificate.duplicate();matrix.tested_seats=[1,2];matrix.unsupported_modes=["lan_host","lan_guest","unknown_checkpoint"];matrix.tested_mode_seats={S.FRESH:[1,2],S.CONTINUE:[1]}
 check(S.decide(req(id,true,[1,2]),matrix,registry,base,g,true).stream,"explicit signed policy permits verified fresh two seats")
 var invalid:Dictionary=matrix.duplicate(true);invalid.tested_mode_seats[S.CONTINUE]=[1,1]
 check(not S.decide(req(id,true,[1,2]),invalid,registry,base,g,true).stream,"invalid duplicate matrix count fails closed before partial")
 check(not S.decide(req(id,true,[1]),certificate,registry,base,g,true).stream,"unsupported solo before partial")
 var home_draft=ResourceLoader.load("user://high-actual-authoring.draft.res") if ResourceLoader.exists("user://high-actual-authoring.draft.res") else null
 if is_instance_valid(home_draft):
  var actual:Array=home_draft.get_meta("survey").unassigned.spawn
  registry.home_points=PackedVector3Array(actual.slice(0,5))
  var all_cert:Dictionary=certificate.duplicate();all_cert.tested_seats=[1,2,3,4,5]
  for count in range(1,6):
   var ds:Array=[]
   for i in count:ds.append(i)
   var opt:=S.decide(req(id,true,ds),all_cert,registry,base,g,true)
   check(opt.stream and opt.positions.size()==count and opt.positions[count-1].at==actual[count-1],"actual native captured home root for selected "+str(count)+" seats")
   if count==1:check(opt.companion.at==actual[1] and opt.config.lower_active.seats.size()==1 and opt.config.lower_active.pins.size()==2,"actual second authored bunk pinned as independent AI companion, not numbered seat")
 check(not S.decide(req(id,true,[1,-2,3]),certificate,registry,base,g,true).stream,"unsupported sparse roster before partial")
 check(not S.decide(req(id,true,[1,1]),certificate,registry,base,g,true).stream,"duplicate device rejected")
 check(not S.decide(req(id,true,[1,2],true),certificate,registry,base,g,true).stream and not S.decide({"kind":"join","data":{"address":"test"}},certificate,registry,base,g,true).stream,"LAN host and guest both choose ordinary before partial")
 var lan:Dictionary=matrix.duplicate(true)
 lan.supported_modes=[S.FRESH,S.CONTINUE,"lan_host","lan_guest"];lan.unsupported_modes=["unknown_checkpoint"];lan.tested_mode_seats["lan_host"]=[1,2];lan.tested_mode_seats["lan_guest"]=[1];lan["tested_lan_host_rosters"]=[[1,2],[2,3]]
 var fresh_host:=S.decide(req(id,true,[1],true),lan,registry,base,g,true)
 check(fresh_host.stream and fresh_host.mode=="lan_host" and fresh_host.arrival_mode==S.FRESH and fresh_host.companion.at==registry.home_points[1],"certified LAN host fresh exact original home/companion")
 var joining:={"kind":"join","data":{"address":"127.0.0.1"}}
 var guest:=S.decide(joining,lan,registry,base,g,true)
 check(guest.stream and guest.mode=="lan_guest" and guest.arrival_mode==S.FRESH and guest.positions[0].at==registry.home_points[0] and guest.slot_id=="" and S.still_selected(guest,g,registry),"certified LAN guest local bootstrap never loads selected local save")
 check(not S.decide(joining,matrix,registry,base,g,true).stream,"earlier offline-only signed matrix never authorizes LAN guest")
 var saved=save.create_slot("Continue Fixture");var sid:String=saved.id
 write_progress(sid,{"checkpoint":[low.x,low.y,low.z],"seat_checkpoints":{"2":[high.x,high.y,high.z]}})
 save.activate_slot(sid)
 var path:="user://adventures/"+sid+".json";var old_sha:=FileAccess.get_sha256(path)
 var continued_host:=S.decide(req(sid,false,[1,2],true),lan,registry,base,g,true)
 check(continued_host.stream and continued_host.mode=="lan_host" and continued_host.arrival_mode==S.CONTINUE and continued_host.positions[1].at==hp[1],"certified LAN Continue keeps selected registered elevation checkpoints")
 var resumed:=S.decide(req(sid,false),certificate,registry,base,g,true)
 check(resumed.stream and resumed.mode==S.CONTINUE and resumed.save_sha256==old_sha,"actual selected existing save read-only preview")
 check(resumed.positions[0].at==lp[0] and resumed.positions[1].at==hp[1] and resumed.positions[0].owner=="lower" and resumed.positions[1].owner=="high","same XZ distinct elevation registered owner by exact seat")
 check(resumed.config.lower_active.seats[0].requires_here and not resumed.config.lower_active.seats[1].requires_here and resumed.config.high_active.seats[1].requires_here,"per-seat exact provider selection")
 check(g.checkpoint==marker and FileAccess.get_sha256(path)==old_sha and save.active_slot()==sid,"preview leaves actual Game and save unchanged")
 check(S.still_selected(resumed,g,registry),"unchanged selected actual save bytes")
 var solo_cert:Dictionary=certificate.duplicate();solo_cert.tested_seats=[1,2]
 check(not S.decide(req(sid,false,[1]),solo_cert,registry,base,g,true).stream,"solo Continue without explicit original companion floor registry chooses ordinary")
 registry.companion_returns={kl:{"at":low+Vector3(-1.5,.5,1.98),"owner":"lower"}}
 var solo:=S.decide(req(sid,false,[1]),solo_cert,registry,base,g,true)
 check(solo.stream and solo.companion.at==low+Vector3(-1.5,.5,1.98) and solo.config.lower_active.seats.size()==1 and solo.config.lower_active.pins[-1].requires_here,"exact original solo companion return separately pinned")
 check(S.decide(req(sid,false,[1]),matrix,registry,base,g,true).stream and not S.decide(req(sid,false,[1,2]),matrix,registry,base,g,true).stream,"explicit matrix certifies actual solo Continue without accidentally granting untested two-seat Continue")
 write_progress(sid,{"checkpoint":[99,99,99]})
 check(not S.still_selected(resumed,g,registry) and not S.decide(req(sid,false),certificate,registry,base,g,true).stream,"unknown saved checkpoint and changed digest fail closed")
 write_progress(sid,{"checkpoint":["bad"]})
 check(not S.decide(req(sid,false),certificate,registry,base,g,true).stream,"corrupt actual saved checkpoint falls full before partial")
 var partial_cert:Dictionary=certificate.duplicate();partial_cert.supported_modes=[S.FRESH]
 check(not S.decide(req(sid,false),partial_cert,registry,base,g,true).stream,"untested Continue profile cannot stream")
 check(not S.still_selected(choice,g,registry),"changing active slot invalidates earlier queued choice")
 print("STREAM TITLE scope ",good,"/",good+bad)
 quit(int(bad>0))
