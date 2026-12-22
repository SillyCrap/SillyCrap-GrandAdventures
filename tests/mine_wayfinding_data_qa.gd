extends SceneTree
## Fast native heightfield, public atlas data and signs (no full world).
var failures:=0
var samples:=0
var heights:Dictionary={}
var high

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,word:String)->void:
	print("MINE DATA ","PASS " if ok else "FAIL ",word)
	if not ok:failures+=1

func _sample(x:int,z:int)->float:
	var key:=Vector2i(x,z)
	if not heights.has(key):heights[key]=high.height_at(float(x),float(z))
	return float(heights[key])

func surface(p:Vector2)->float:
	# Same sampled triangular interpolation as HighMountain.land_face_y.
	var x:=floori(p.x/4.)*4
	var z:=floori(p.y/4.)*4
	var u:float=(p.x-float(x))/4.
	var v:float=(p.y-float(z))/4.
	var a:=_sample(x,z);var b:=_sample(x+4,z)
	var c:=_sample(x,z+4);var d:=_sample(x+4,z+4)
	if u+v<=1.:return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1.-u)+(b-d)*(1.-v)

func run()->void:
	high=load("res://scripts/high_mountain.gd").new()
	var road: Array=high.MINE_SPUR
	var max_angle:=0.
	var inclines: Array[float]=[]
	var min_wear:=1.
	for j in road.size()-1:
		var a:Vector3=road[j]
		var b:Vector3=road[j+1]
		var from:=Vector2(a.x,a.y)
		var to:=Vector2(b.x,b.y)
		var direction:=(to-from).normalized()
		var side:=Vector2(direction.y,-direction.x)
		var steps:=ceili(from.distance_to(to)/.5)
		for i in steps:
			var p:=from.lerp(to,float(i)/steps)
			var q:=from.lerp(to,float(i+1)/steps)
			for off:float in [-1.,0.,1.]:
				var u:=p+side*off;var v:=q+side*off
				var slope:=rad_to_deg(atan2(absf(surface(u)-surface(v)),u.distance_to(v)))
				inclines.append(slope)
				max_angle=maxf(max_angle,slope)
				samples+=1
			min_wear=minf(min_wear,high._trail_wear(p.x,p.y))
	inclines.sort()
	var p95: float = inclines[floori(float(inclines.size()-1)*.95)]
	# A short alpine descent may be steeper; remain comfortably below
	# the real pet floor limit (50°) and prove actual bidirectional walking.
	check(max_angle<33.0 and p95<24.0,"actual coarse-grid longitudinal grade max %.2f°, 95th percentile %.2f° across %d samples"%[max_angle,p95,samples])
	check(min_wear>.86,"mine worn ground continuous at center, min %.3f"%min_wear)
	var bores=load("res://scripts/jade_bores.gd")
	check(bores._can_cut(Vector2(-180,-800)) and bores._can_cut(Vector2(-156,-796)),"ordinary portal and Falls rail still eligible for actual carve")
	var exploration=load("res://scripts/exploration_map.gd").new()
	var ink:Control=load("res://scripts/treasure_map_ink.gd").new()
	root.add_child(ink)
	var snap:Dictionary=exploration.snapshot(1)
	ink.set_map(snap.entries,snap.visited,snap.marker_id,snap.rumors)
	var mine_waypoint:Dictionary=ink.PUBLIC_MINE
	var mine_entry:Dictionary={}
	for site in exploration.SITES:
		if site.id=="jade_mine":mine_entry=site
	check(mine_waypoint.uv==mine_entry.uv and mine_waypoint.id=="jade_mine","public named waypoint matches exact chart discovery location")
	check(not ink._known.has("jade_mine") and not snap.visited.has("jade_mine") and not exploration.to_save().has("jade_mine") and snap.discovered==1,"public hint does not unlock, count or save discovery")
	check(not mine_waypoint.title.to_lower().contains("secret") and not ink._known.has("golden_chasm") and not ink._known.has("old_survey_walk"),"secret destinations remain undiscovered")
	check(exploration.observe(1,Vector3(-174,160,-800),true),"ordinary mine discovery still triggers on foot")
	snap=exploration.snapshot(1)
	ink.set_map(snap.entries,snap.visited,snap.marker_id,snap.rumors)
	check(ink._known.has("jade_mine") and snap.discovered==2,"discovered mine replaces public hint with regular map record")
	ink.queue_free();high.free();await process_frame
	print("MINE DATA FAILURES=",failures)
	quit(int(failures>0))
