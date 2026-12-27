extends SceneTree
## Real exact baked rows, actual per-row exhaustive reference independent of
## the broadened anchor cache and spatial union. Source-only, no full Main.
const RT=preload("res://scripts/land/baked_stream_runtime.gd")
const SCATTER=preload("res://scripts/land/scatter_batch_stream.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("VISUAL UNION ","PASS " if ok else "FAIL ",label)
func make_points(i:int,seat_count:int)->Array:
 var origins:Array=[Vector3(-82.56,-30.95,-41.22),Vector3(-118.1,-31.47,-100.82),Vector3(0,100,-482),Vector3(113,177,-613),Vector3(-268,-55,-10)]
 var points:Array=[]
 for seat in seat_count:
  var p:Vector3=origins[seat]+Vector3(-i*.21,.015*i,-i*.24)
  var vel:=Vector3(-2.4+sin(i*.24+seat)*.8,cos(i*.1+seat)*.3,-4.2+cos(i*.4+seat))
  points.append(p)
  for sec in range(1,5):points.append(p+vel*float(sec))
  points.append(p+Vector3(sin(i*.22+seat)*3.,2.5,4.+cos(i*.21+seat)*2.))
 return points
func exhaustive(scatter:Node,points:Array)->Array:
 var want:Array=[]
 var next:=""
 var nearest:=INF
 for key:String in scatter._rows:
  var row:Dictionary=scatter._rows[key]
  if row.state!=SCATTER.BatchState.MISSING or is_instance_valid(row.proxy):continue
  var d:=INF
  for at:Vector3 in points:d=minf(d,SCATTER._distance_sq(row.bounds,at))
  var far:float=row.kind.get("far",120.)+DRESS.CELL*.7
  if d>far*far:continue
  want.append(key)
  if d<nearest or (d==nearest and (next.is_empty() or key<next)):nearest=d;next=key
 want.sort()
 return [want,next]
func actual_index_entries(scatter:Node)->int:
 var count:=0
 for band:Dictionary in scatter._visual_bins.values():
  for bin:Array in band.values():count+=bin.size()
 for wide:Array in scatter._visual_wide.values():count+=wide.size()
 return count
func run():
 var path:="user://high-prepared-audit.prepared-draft.res"
 var prepared=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var draft=ResourceLoader.load("user://high-actual-authoring.draft.res")
 var plan:Dictionary=draft.get_meta("plan").duplicate(true)
 plan.schema=2;plan.auto_interest=false;plan.native_route_certificate=true;plan.admission_owner_verified=true
 plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint
 plan.lead_radius=48.;plan.vertical_lead=40.
 var land=prepared.land()
 var active:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":Vector3(-288.05,-27.73,-15.35),"requires_here":false}],"pins":[],"cameras":[]}
 var rt:=RT.new()
 check(rt.configure_plan(plan,prepared.cells,land.skin(),24.*prepared.step,active),"actual original 343-cell prepared source")
 var scatter:=SCATTER.new()
 check(scatter.configure(land,prepared.strewn,rt,DRESS.chosen(land)),"actual original 5,884 scatter rows")
 if bad:quit(2);return
 var index_count:=actual_index_entries(scatter)
 var max_boundary:=0
 var scenarios:Array=[]
 for i in 18:
  var count:=1+int(i>=6)+3*int(i>=12)
  scenarios.append(make_points(i*4,count))
 scenarios.append([])
 scenarios.append(make_points(7,5))
 scenarios.append(make_points(137,5))
 scenarios.append(make_points(138,5))
 scenarios.append(make_points(139,1))
 # Exact threshold crossings using a native row's real box and original far.
 var row:Dictionary=scatter._rows.values()[0]
 var b:AABB=row.bounds
 var f:float=row.kind.get("far",120.)+DRESS.CELL*.7
 for offset in [0.02,-0.02,-15.99,-16.01,0.01,16.01,-0.01]:
  scenarios.append([Vector3(b.end.x+f+offset,b.get_center().y,b.get_center().z)])
 for i in scenarios.size():
  var points:Array=scenarios[i]
  var exact:=exhaustive(scatter,points)
  scatter._refresh_visual(points)
  var actual:=scatter._proxy_wanted.keys();actual.sort()
  check(actual==exact[0] and scatter._next_visual_batch()==exact[1],"exact exhaustive membership + lexical nearest #%d, %d actual points"%[i,points.size()])
  max_boundary=maxi(max_boundary,scatter._visual_boundary.size())
 check(actual_index_entries(scatter)==index_count and scatter._visual_row_index.size()==scatter._rows.size(),"original index membership/size unchanged across all cache resets")
 print("VISUAL UNION index ",index_count," entries ",scatter._rows.size()," rows, max transient boundary ",max_boundary)
 # Optional A/B against exact prior script, never required by production test.
 if "--benchmark-prior" in OS.get_cmdline_user_args():
  var old_script=load("res://tests/visual_rank_baseline.gd")
  var old=old_script.new()
  assert(old.configure(land,prepared.strewn,rt,DRESS.chosen(land)))
  for seat_count in [1,5]:
   var candidate:Array[float]=[];var baseline:Array[float]=[];var mismatch:=0
   var resets:=[0,0]
   for i in 120:
    var count:int=seat_count if seat_count==5 else (2 if i>=60 and i<90 else 1)
    var points:=make_points(i,count)
    for prior in ([true,false] if i%2==0 else [false,true]):
     var target=old if prior else scatter
     var anchors:Array=target._visual_anchors.duplicate()
     var t:=Time.get_ticks_usec()
     target._refresh_visual(points)
     (baseline if prior else candidate).append((Time.get_ticks_usec()-t)/1000.)
     if target._visual_anchors!=anchors:resets[int(not prior)]+=1
    var x:Array=old._proxy_wanted.keys();x.sort()
    var y:=scatter._proxy_wanted.keys();y.sort()
    mismatch+=int(x!=y or old._next_visual_batch()!=scatter._next_visual_batch())
   baseline.sort();candidate.sort()
   check(mismatch==0,"moving %d-seat exact prior A/B membership and nearest, 120 unions"%seat_count)
   print("VISUAL UNION A/B ",seat_count," seats, cold ",resets," p50 ",baseline[60]," -> ",candidate[60]," p95 ",baseline[114]," -> ",candidate[114]," p99 ",baseline[118]," -> ",candidate[118]," max ",baseline[-1]," -> ",candidate[-1]," ms refresh")
   check(actual_index_entries(old)==actual_index_entries(scatter),"same persistent index entries versus prior 2m margin")
  old.free()
 scatter.free();rt.free();print("VISUAL UNION scope ",good,"/",good+bad);quit(int(bad>0))
