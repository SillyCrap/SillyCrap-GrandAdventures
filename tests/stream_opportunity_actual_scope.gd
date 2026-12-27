extends SceneTree
## Real original prepared high terrain/scatter rows, no full world. Reference
## reproduces prior current-position selection against exact same resources.
const RT=preload("res://scripts/land/baked_stream_runtime.gd")
const SCATTER=preload("res://scripts/land/scatter_batch_stream.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
var checked:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checked+=1;failed+=int(not ok);print("STREAM OPPORTUNITY ","PASS " if ok else "FAIL ",label)
func previous(scatter:Node,rt:Node,points:Array,cameras:Array,lead:float)->Dictionary:
	var physical:Dictionary={}
	var visual:Dictionary={}
	for p in points:
		for k in scatter._near_rows(p,maxf(scatter._max_far,lead)):
			var row:Dictionary=scatter._rows[k]
			if row.state!=SCATTER.BatchState.MISSING:continue
			var d:float=SCATTER._distance3d(row.bounds,p)
			physical[k]=minf(physical.get(k,INF),d);visual[k]=minf(visual.get(k,INF),d)
	for p in cameras:
		if p in points:continue
		for k in scatter._near_rows(p,scatter._max_far):
			var row:Dictionary=scatter._rows[k]
			if row.state==SCATTER.BatchState.MISSING and not is_instance_valid(row.proxy):visual[k]=minf(visual.get(k,INF),SCATTER._distance3d(row.bounds,p))
	var wanted:Dictionary={}
	var proxy:Dictionary={}
	var requested:Array[String]=[]
	for k in physical:
		var row:Dictionary=scatter._rows[k]
		if physical[k]<=lead:
			wanted[k]=true
			# Static optional scatter no longer queues unrelated terrain;
			# native exact swept demands still retain complete original deps.
	for k in visual:
		var row:Dictionary=scatter._rows[k]
		if visual[k]<=float(row.kind.get("far",120.))+DRESS.CELL*.7 and not is_instance_valid(row.proxy):proxy[k]=true
	for p in points:
		for key in rt._anisotropic_interest(p):
			if rt.state(key)==RT.CellState.MISSING and not requested.has(key):requested.append(key)
	return {"wanted":wanted,"proxy":proxy,"requested":requested}
func same(a:Array,b:Array)->bool:
	var x:=a.duplicate();var y:=b.duplicate();x.sort();y.sort();return x==y
func run()->void:
	var path:="user://high-prepared-audit.prepared-draft.res"
	var prepared=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var draft=ResourceLoader.load("user://high-actual-authoring.draft.res")
	if not is_instance_valid(prepared) or not is_instance_valid(draft):quit(2);return
	var plan:Dictionary=draft.get_meta("plan").duplicate(true)
	plan.schema=2;plan.auto_interest=false;plan.native_route_certificate=true;plan.admission_owner_verified=true
	plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint
	plan.lead_radius=48.;plan.vertical_lead=40.
	var hut:=Vector3(-288.05,-27.73,-15.35)
	var west:=Vector3(-82.56,-30.95,-41.22)
	var jade:=Vector3(-118.10,-31.47,-100.82)
	var high:Vector3=plan.required.continue[-1]
	var rt:=RT.new()
	var land=prepared.land()
	var active:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":hut,"requires_here":false}],"pins":[],"cameras":[]}
	check(rt.configure_plan(plan,prepared.cells,land.skin(),24.*prepared.step,active),"exact prepared high native source table")
	if failed:quit(2);return
	var scatter:=SCATTER.new()
	check(scatter.configure(land,prepared.strewn,rt,DRESS.chosen(land)),"actual original 343-cell baked scatter geometry and dependency bounds")
	if failed:quit(2);return
	rt.scatter_stream=scatter
	print("STREAM OPPORTUNITY actual rows ",scatter._rows.size()," cells ",rt.ids().size()," original maximum far radius ",scatter._max_far," source ",FileAccess.get_sha256(path))
	var scenarios:Array=[[hut],[west,west+Vector3(-5,0,0),west+Vector3(-10,0,0),west+Vector3(-20,0,0)],[jade,jade+Vector3(0,0,-5),jade+Vector3(0,0,-10),jade+Vector3(0,0,-20)],[high],[west,high]]
	for points in scenarios:
		var cameras:Array=[points[0]+Vector3(0,2.5,4)]
		var expected:=previous(scatter,rt,points,cameras,48.)
		rt.request_points(points,cameras)
		check(same(expected.wanted.keys(),scatter._wanted.keys()) and same(expected.proxy.keys(),scatter._proxy_wanted.keys()) and same(expected.requested,rt._requested),"exact original current-point physical/visual/dependency selection "+str(points[0]))
	# Move the real two-seat/camera union by sub-margin steps and across
	# a rescan boundary. Compare every exact visual set and the next
	# selected actual nearest key (deterministic lexical tie).
	for i in 11:
		var points:Array=[west+Vector3(2.3*i,.05*i,-1.4*i),high+Vector3(1.2*i,-.08*i,.3*i)]
		var cameras:Array=[points[0]+Vector3(0.,2.5,4.+.04*i)]
		var expected:=previous(scatter,rt,points,cameras,48.)
		rt.request_points(points,cameras)
		check(same(expected.proxy.keys(),scatter._proxy_wanted.keys()) and same(expected.wanted.keys(),scatter._wanted.keys()),"exact boundary-crossing row set "+str(i))
		var chosen:=scatter._next_visual_batch()
		var want:=""
		var distance:=INF
		for k in expected.proxy:
			var d:=INF
			for point in points+cameras:d=minf(d,SCATTER._distance_sq(scatter._rows[k].bounds,point))
			if d<distance or (d==distance and (want.is_empty() or k<want)):distance=d;want=k
		check(chosen==want,"exact nearest visual selection and lexical tie "+str(i))
	# Actual distant movement/switch between original upper authored
	# checkpoint and lower road: old permanent queue keeps hundreds of
	# optional rows, candidate keeps only present union + explicit demands.
	rt.request_points([high],[])
	var old_high:Array=scatter._wanted.keys()
	var old_cells:Array=rt._requested.duplicate()
	check(not old_high.is_empty() and not old_cells.is_empty(),"real upper approach enqueues optional original batches/cells")
	var target_key:String=old_high[0]
	var at:Vector3=scatter._rows[target_key].bounds.get_center()
	check(not scatter.sweep_ready(AABB(at-Vector3.ONE*.1,Vector3.ONE*.2)),"actual exact swept cold scatter refuses passage")
	check(not scatter.request_batch_keys(PackedStringArray([target_key])),"explicit nearby authored support also refuses until actual readiness")
	var exact:Array=scatter._exact_wanted.keys()
	var exact_cells:Array=rt._exact_requested.keys()
	check(target_key in exact and not exact_cells.is_empty(),"actual exact collision dependency separated from optional queue")
	rt.request_points([jade],[])
	var baseline:=previous(scatter,rt,[jade],[],48.)
	var stale:Array=old_high.filter(func(k):return not k in baseline.wanted and not k in exact)
	var stale_cells:Array=old_cells.filter(func(k):return not k in baseline.requested and not k in exact_cells)
	check(not stale.is_empty() and stale.all(func(k):return not scatter._wanted.has(k)),"retire only departed optional physical batches")
	check(not stale_cells.is_empty() and stale_cells.all(func(k):return not rt._requested.has(k)),"retire only departed optional terrain work")
	check(exact.all(func(k):return scatter._wanted.has(k)) and exact_cells.all(func(k):return rt._requested.has(k)),"actual blocked-body request retained across another seat's movement")
	print("STREAM OPPORTUNITY retired ",stale.size()," batches, ",stale_cells.size()," terrain cells, exact retained ",exact.size()," batches/",exact_cells.size()," cells")
	# Distinct active transport reservations persist beside a live physical
	# union and idempotent duplicate calls do not replace it.
	var pinpoint:Vector3=plan.required.continue[0]
	check(rt.reserve_destination("qa-real-transport",pinpoint),"actual destination pin accepted under exact terrain owner")
	var pin_keys:PackedStringArray=rt._destination_pins["qa-real-transport"].keys_
	rt.request_points([west],[])
	check(Array(pin_keys).all(func(k):return rt._requested.has(k)),"destination remains queued with live West seat")
	var before:Array=rt._requested.duplicate()
	check(rt.reserve_destination("qa-real-transport",pinpoint) and rt._requested==before,"same exact destination reservation idempotent")
	rt.release_destination("qa-real-transport")
	check(not rt._destination_pins.has("qa-real-transport") and exact_cells.all(func(k):return rt._requested.has(k)),"release only own destination; real blocked-body requests retained")
	# Fresh candidate comparison with reference's exact current-point scan.
	rt._exact_requested.clear();scatter._exact_wanted.clear()
	var points:Array=[jade,jade+Vector3(0,0,-5),jade+Vector3(0,0,-10),jade+Vector3(0,0,-20)]
	var cameras:Array=[jade+Vector3(1,3,4)]
	var old_times:Array[float]=[]
	var new_times:Array[float]=[]
	for pass_i in 7:
		for fast in ([true,false] if pass_i%2==0 else [false,true]):
			var start:=Time.get_ticks_usec()
			for i in 10:
				# Exact distinct point sets (normal walking), not the new
				# stationary cache; same input differences for both.
				var q:Array=points.map(func(p):return p+Vector3(float(i)*.03,0,0))
				if fast:rt.request_points(q,cameras)
				else:previous(scatter,rt,q,cameras,48.)
			(new_times if fast else old_times).append((Time.get_ticks_usec()-start)/10000.)
	old_times.sort();new_times.sort()
	rt.request_points(points,cameras)
	var before_stationary:Array=rt._requested.duplicate()
	var start:=Time.get_ticks_usec()
	for i in 500:rt.request_points(points,cameras)
	var stationary_us:=float(Time.get_ticks_usec()-start)/500.
	check(rt._requested==before_stationary,"identical stationary interest leaves real pending queue intact")
	# Cold turn/movement beyond cache margin; alternate two genuine
	# road camera points whose positions differ sufficiently. No warmed
	# equality cache is permitted in this separate measurement.
	var old_cold:Array[float]=[]
	var new_cold:Array[float]=[]
	for pass_i in 5:
		for fast in ([true,false] if pass_i%2==0 else [false,true]):
			var cold_start:=Time.get_ticks_usec()
			for j in 6:
				var q:Array=points.map(func(p):return p+Vector3(float(j%2)*20.,0,0))
				if fast:rt.request_points(q,cameras)
				else:previous(scatter,rt,q,cameras,48.)
			(new_cold if fast else old_cold).append((Time.get_ticks_usec()-cold_start)/6000.)
	old_cold.sort();new_cold.sort()
	rt.request_points(points,cameras)
	var next:=scatter._next_visual_batch()
	if not next.is_empty():
		# Real far model publication while detached; reproduce the
		# queue erase which the production process does on commit.
		scatter._make_proxy(next);scatter._proxy_wanted.erase(next)
		rt.request_points(points,cameras)
		check(is_instance_valid(scatter._rows[next].proxy) and not scatter._proxy_wanted.has(next),"identical union does not requeue already published authentic proxy")
		var moved:Array=points.map(func(p):return p+Vector3(.1,0,0))
		rt.request_points(moved,cameras)
		var exact_live:=previous(scatter,rt,moved,cameras,48.)
		check(not scatter._proxy_wanted.has(next) and same(exact_live.proxy.keys(),scatter._proxy_wanted.keys()),"sub-margin cache with resident proxy state still has exact pending visual set")
	print("STREAM OPPORTUNITY actual cold >16m rebuild median ",old_cold[2]," -> ",new_cold[2]," ms/query")
	print("STREAM OPPORTUNITY actual moving current-union median ",old_times[3]," -> ",new_times[3]," ms/query; identical stationary union ",stationary_us/1000.," ms/query (no publication/GPU included)")
	print("STREAM OPPORTUNITY ",checked-failed,"/",checked)
	scatter.free();rt.free();quit(int(failed>0))
