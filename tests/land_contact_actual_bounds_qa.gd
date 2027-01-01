extends SceneTree
## Exact shipped authored regional water/ground plans, no generated scene
## replacements. Compares production candidate against the verbatim old
## per-tick contact expressions. CPU query benchmark, not FPS/GPU proof.
const LIFE:=preload("res://scripts/land/life.gd")
const WATER:=preload("res://scripts/land/features/water.gd")
class Thing extends Node3D:
	var land
var things:Array=[]
var checks:=0
var bad:=0
var old_calls:=0
var new_calls:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:bad+=1
	print("LAND ACTUAL ", "PASS " if ok else "FAIL ",label)
func add_land(land,name_:String)->Thing:
	if land==null:return null
	var t:=Thing.new();t.name=name_;t.land=land
	root.add_child(t);things.append(t);return t
func old_water_snapshot()->Array:
	var entries:Array=[]
	for t in things:
		if t.land.rivers.is_empty() and t.land.lakes.is_empty():continue
		entries.append([t,t.global_transform.affine_inverse()])
	return entries
func old_water_at(entry:Array,where:Vector3)->Vector2:
	return WATER.depth(entry[0].land,(entry[1] as Transform3D)*where)
func old_under(where:Vector3)->Dictionary:
	for t in things:
		var here:Vector3=t.to_local(where);var g=t.land.g
		if not g.box().has_point(Vector2(here.x,here.z)) or absf(here.y-g.height(here.x,here.z))>1.6:continue
		var out:Dictionary={"land":t.land,"things":t,"y":t.to_global(Vector3(here.x,g.height(here.x,here.z),here.z)).y}
		for key in ["snow","mud","wet","green","road","scree"]:out[key]=g.read(g.layer(key),here.x,here.z)
		return out
	return {}
func exact(points:PackedVector3Array)->Dictionary:
	var a:=old_water_snapshot();var b:=LIFE._water_snapshot(things)
	var near:=LIFE._proximity_snapshot(things)
	var water_bad:=0;var under_bad:=0;var wet:=0;var excluded:=0
	for p in points:
		for i in a.size():
			var old:=old_water_at(a[i],p);var newer:=LIFE._water_at(b[i],p)
			if old!=newer:water_bad+=1
			if old.x>.06:wet+=1
			var local:Vector3=(b[i][1] as Transform3D)*p
			if b[i][2] is Rect2 and not b[i][2].has_point(Vector2(local.x,local.z)):excluded+=1
		if old_under(p)!=LIFE._under_entries(p,near):under_bad+=1
	return {"water_bad":water_bad,"under_bad":under_bad,"wet":wet,"excluded":excluded,"pairs":points.size()*a.size()}
func run_batch(points:PackedVector3Array,fast:bool)->int:
	var entries:=LIFE._water_snapshot(things) if fast else old_water_snapshot()
	var near:=LIFE._proximity_snapshot(things)
	var matches:=0
	for p in points:
		if not LIFE._near_land(p,near):continue
		var wet:=false
		for e in entries:
			var q:Vector2=LIFE._water_at(e,p) if fast else old_water_at(e,p)
			if q.x>.06:wet=true;matches+=1
		if not wet:
			var under:=LIFE._under_entries(p,near) if fast else old_under(p)
			if not under.is_empty():matches+=1
	return matches
func benchmark(label:String,points:PackedVector3Array):
	var before:Array[float]=[];var after:Array[float]=[]
	var before_count:=0;var after_count:=0
	for i in 30:run_batch(points,false);run_batch(points,true)
	for k in 4:
		for fast in ([false,true] if k%2==0 else [true,false]):
			for i in 150:
				var t:=Time.get_ticks_usec()
				var c:=run_batch(points,fast)
				var elapsed:=float(Time.get_ticks_usec()-t)/1000.
				if fast:after.append(elapsed);after_count+=c
				else:before.append(elapsed);before_count+=c
	before.sort();after.sort()
	check(before_count==after_count,label+" benchmark results exact")
	print("LAND ACTUAL BENCH ",label," ",points.size()," actors, ",things.size()," regions, ",before.size()," ticks each; p50 ",before[before.size()/2]," -> ",after[after.size()/2]," ms; p95 ",before[int(ceil(before.size()*.95))-1]," -> ",after[int(ceil(after.size()*.95))-1]," ms")
func run():
	var lower=load("res://scripts/world/lower_slopes.gd")
	var planner=load("res://tools/land/region_bake_cache.gd").new()
	var sha:=FileAccess.get_sha256(lower.FILE)
	var bog:=add_land(planner.fresh_live_plan("bog",sha),"Bog")
	var lantern:=add_land(planner.fresh_live_plan("lantern",sha),"Lantern")
	var jade:=add_land(planner.fresh_live_plan("jade",sha),"Jade")
	var farm_source=load("res://scripts/world/farm_land.gd")
	farm_source.old=func(x:float,z:float):return lower.ground_y(x,z)
	var farm:=add_land(farm_source.land(),"Farm")
	var city:=add_land(load("res://assets/land/three_lantern_city.res").land(),"City")
	var monk:=add_land(load("res://assets/land/monk_forest.res").land(),"Monk")
	var saddle:=add_land(load("res://assets/land/saddle.res").land(),"Saddle")
	var mountain:=add_land(load("res://assets/land/high_mountain.res").land(),"HighMountain")
	var base:=add_land(load("res://assets/land/lower_slopes.res").land(),"LowerSlopes")
	check(things.size()==9,"nine exact original authored plans loaded")
	if things.size()!=9:quit(2);return
	var actor_points:=PackedVector3Array()
	var city_source=load("res://scripts/world/city_land.gd")
	for line in [city_source.MAIN,city_source.PAPER,city_source.SPRING,city_source.LANE]:
		for p:Vector3 in line:
			actor_points.append(city.to_global(Vector3(p.x,city.land.height(p.x,p.z)+.02,p.z)))
	actor_points=actor_points.slice(0,51)
	var bog_points:=PackedVector3Array()
	var bog_source=load("res://scripts/world/bog_land.gd")
	for line in [bog_source.EAST,bog_source.LANE,bog_source.SHORE]:
		for p:Vector2 in line:bog_points.append(bog.to_global(Vector3(p.x,bog.land.height(p.x,p.y)+.02,p.y)))
	bog_points=bog_points.slice(0,24)
	var samples:=PackedVector3Array()
	samples.append_array(actor_points);samples.append_array(bog_points)
	var rng:=RandomNumberGenerator.new();rng.seed=2191
	for t in things:
		var g=t.land.g
		var box:Rect2=g.box()
		for i in 350:
			var p:=box.position+Vector2(rng.randf(),rng.randf())*box.size
			samples.append(t.to_global(Vector3(p.x,g.height(p.x,p.y)+rng.randf_range(-1.,1.),p.y)))
		for r in t.land.rivers:
			var line=r.line
			for i in range(0,line.at.size(),maxi(1,line.at.size()/30)):
				var p:Vector2=line.at[i]
				var n:Vector2=line.way(i).orthogonal()
				for width in [-r.half[i]-.81,-r.half[i]-.79,0., r.half[i]+.79,r.half[i]+.81]:
					var at:Vector2=p+n*width
					for y in [-.35,.07]:
						samples.append(t.to_global(Vector3(at.x,line.y[i]+y,at.y)))
		for l in t.land.lakes:
			if l.has("inside"):
				var keys:Array=l.inside.keys()
				for i in range(0,keys.size(),maxi(1,keys.size()/40)):
					var p:Vector2=g.spot(keys[i])
					for offs in [Vector2.ZERO,Vector2(.49,.49)*g.step,Vector2(-.49,-.49)*g.step]:
						for y in [-.3,.07]:samples.append(t.to_global(Vector3(p.x+offs.x,l.y+y,p.y+offs.y)))
			elif l.has("ring"):
				for i in 40:
					var p:Vector2=l.at+Vector2.from_angle(TAU*i/40.)*(float(l.ring[i])+.49)
					samples.append(t.to_global(Vector3(p.x,l.y-.3,p.y)))
	var result:=exact(samples)
	print("LAND ACTUAL WITNESSES ",samples.size()," probes ",result)
	check(result.water_bad==0 and result.under_bad==0 and result.wet>0 and result.excluded>0,"exact water depth including dry layer + real wet contacts, terrain/mud/snow/owner parity")
	# Same source data under moved/rotated owner; world-space cache is never
	# retained. This matches the moving sky island contract.
	var orig:Transform3D=city.transform
	city.position+=Vector3(10,3,-7);city.rotation.y+=.17
	result=exact(samples)
	check(result.water_bad==0 and result.under_bad==0,"moved owner next-tick native inverse and original wet/underfoot results match")
	city.transform=orig
	benchmark("Three Lantern City streets",actor_points)
	benchmark("Honey Bog routes",bog_points)
	for t in things:t.free()
	print("LAND ACTUAL RESULT ",checks-bad,"/",checks)
	quit(int(bad>0 or checks!=5))
