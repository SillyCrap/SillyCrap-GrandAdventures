extends SceneTree
var checks:=0
var bad:=0
func c(ok:bool,label:String):
 checks+=1;bad+=int(not ok);print("FIXED OWNER NATIVE GROUP ", "PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var src=load("res://scripts/world/bound_fixed_land_qa.gd")
 var n:Resource=ResourceLoader.load("user://bound-region-author/named_checkpoints/owner.res")
 var f:Resource=ResourceLoader.load("user://bound-region-author/fixed_high/owner.res")
 var rr:Resource=ResourceLoader.load("user://world_stream_checkpoint_registry.draft.res")
 var named:Dictionary=n.get_meta("native_owner_record").named
 var reg:Dictionary=rr.get_meta("checkpoint_registry_v1")
 var fixed_record:Dictionary=f.get_meta("native_owner_record")
 var original:Dictionary=fixed_record.regions
 var host=load("res://scripts/world/world_stream_host_candidate.gd")
 var expected={"saddle":["lantern_pass","wind_bell","carl_terrace","gomez_stop"],"monk":["monk_forest"],"city":["three_lantern_city","boots_old_turnout"]}
 for id in expected:
  var rows:Dictionary=src._complete_bound_sites(id,original[id].sites,named,reg)
  c(rows.size()==expected[id].size() and rows.has_all(expected[id]),"actual original exact owner grouping "+id)
  c(rows.values().all(func(row):return row.owners.all(func(owner):return owner==src.RECORDS[id][9])),"actual all native five-pad paths exact "+id)
  c(src._registry_matches(rows,reg),"actual complete original registry aliases "+id)
 var combined:Dictionary=host._fixed_cold_sites(fixed_record,n.get_meta("native_owner_record"),reg)
 c(combined.size()==7 and combined.has_all(["lantern_pass","wind_bell","carl_terrace","gomez_stop","monk_forest","three_lantern_city","boots_old_turnout"]),"actual compiled host cross-bound complete seven original cold sites")
 var r:Dictionary=named.duplicate(true);r.boots_old_turnout.owners[0]="high"
 c(src._complete_bound_sites("city",original.city.sites,r,reg).is_empty(),"mixed-owner site fails closed")
 c(host._fixed_cold_sites(fixed_record,{"schema":1,"named":r},reg).is_empty(),"compiled host mixed-owner group fails closed")
 r=named.duplicate(true);r.carl_terrace.fire="UnknownFire"
 c(src._complete_bound_sites("saddle",original.saddle.sites,r,reg).is_empty(),"wrong original source fire fails closed")
 r=named.duplicate(true);r.gomez_stop.aliases.append(Vector3i(0,1,2))
 c(src._complete_bound_sites("saddle",original.saddle.sites,r,reg).is_empty(),"unsurveyed alias fails closed")
 var changed:Dictionary=reg.duplicate(true);changed.owners[named.boots_old_turnout.key][0]="high"
 c(src._complete_bound_sites("city",original.city.sites,named,changed).is_empty(),"actual registry owner mismatch refuses")
 print("FIXED OWNER NATIVE GROUP FINAL ",checks-bad,"/",checks);quit(0 if bad==0 else 1)
