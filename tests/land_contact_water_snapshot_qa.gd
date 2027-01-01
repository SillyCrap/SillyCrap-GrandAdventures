extends SceneTree
const LIFE=preload("res://scripts/land/life.gd")
const WATER=preload("res://scripts/land/features/water.gd")
const PATH=preload("res://scripts/land/path.gd")
const GROUND=preload("res://scripts/land/ground.gd")
class Land extends RefCounted:
	var g=GROUND.new(Vector2(-30,-30),Vector2(60,60),1.0)
	var rivers:Array=[]
	var lakes:Array=[]
class Thing extends Node3D:
	var land=Land.new()
var bad:=0
var checks:=0
func check(ok:bool,what:String)->void:
	checks+=1;bad+=int(not ok);print("PASS " if ok else "FAIL ",what)
func _initialize()->void:run.call_deferred()
func old(things:Array,where:Vector3)->Array:
	var out:Array=[]
	for t in things:
		if t.land.rivers.is_empty() and t.land.lakes.is_empty():continue
		var q:Vector2=WATER.depth(t.land,t.to_local(where))
		if q.x>.06:out.append([t,q,t.to_global(Vector3(0,q.y,0)).y])
	return out
func newer(entries:Array,where:Vector3)->Array:
	var out:Array=[]
	for entry in entries:
		var t:Node3D=entry[0]
		var q:Vector2=LIFE._water_at(entry,where)
		if q.x>.06:out.append([t,q,t.to_global(Vector3(0,q.y,0)).y])
	return out
func batch(things:Array,points:PackedVector3Array,fast:bool)->int:
	var entries:Array=LIFE._water_snapshot(things) if fast else []
	var tally:=0
	for p in points:tally+=(newer(entries,p) if fast else old(things,p)).size()
	return tally
func run()->void:
	var scene:=Node3D.new();root.add_child(scene)
	var rng:=RandomNumberGenerator.new();rng.seed=1226
	var things:Array=[]
	var points:=PackedVector3Array()
	for i in 25:
		var t:=Thing.new();scene.add_child(t)
		t.position=Vector3(float(i%5)*65,3.*(i%3),float(i/5)*70)
		t.rotation.y=.22*i;t.scale=Vector3(.95+.04*(i%3),1.1,1.12)
		things.append(t);t.add_to_group("land_things")
		if i%4==0:
			var line=PATH.through([Vector2(-24,-22),Vector2(-5,0),Vector2(10,25)],.5,123)
			line.y.resize(line.at.size());line.y.fill(.4);line.ready(12.)
			var half:=PackedFloat32Array();half.resize(line.at.size());half.fill(2.4)
			t.land.rivers.append({"line":line,"half":half})
		if i%7==0:
			var ring:Array=[];ring.resize(40);ring.fill(8.4)
			t.land.lakes.append({"at":Vector2(12,4),"ring":ring,"y":.6})
		if i%11==0:
			var inside:Dictionary={}
			for z in range(13,26):
				for x in range(10,20):inside[z*t.land.g.w+x]=-.2
			t.land.lakes.append({"inside":inside,"y":.8})
		for n in 100:points.append(t.to_global(Vector3(rng.randf_range(-26,28),rng.randf_range(-2,3),rng.randf_range(-26,28))))
	var entries:=LIFE._water_snapshot(things)
	check(entries.size()<things.size() and entries.size()>0,"dry region entries discarded only")
	check(points.size()==2500 and Array(points).all(func(p):return old(things,p)==newer(entries,p)),"exact actual river and both lake-shape depth/surface/ownership results")
	var near_entries:=LIFE._proximity_snapshot(things)
	check(Array(points).all(func(p):return LIFE.under(self,p)==LIFE._under_entries(p,near_entries)),"exact underfoot sample/mud/snow/green/road and ordered terrain selection")
	things[0].position+=Vector3(2,3,-5);things[3].rotation.y+=1
	entries=LIFE._water_snapshot(things)
	check(Array(points).all(func(p):return old(things,p)==newer(entries,p)),"next-tick transforms rebuilt after owner moves")
	var active:=PackedVector3Array();for n in 24:active.append(points[7*n])
	var old_times:Array[float]=[];var new_times:Array[float]=[]
	var total_old:=0;var total_new:=0
	for k in 7:
		for fast in ([true,false] if k%2==0 else [false,true]):
			var start:=Time.get_ticks_usec();var cnt:=0
			for n in 300:cnt+=batch(things,active,fast)
			(new_times if fast else old_times).append((Time.get_ticks_usec()-start)/300000.)
			if fast:total_new+=cnt
			else:total_old+=cnt
	old_times.sort();new_times.sort()
	check(total_old==total_new,"all timed water-contact results identical")
	print("WATER QUERY 24 actors 25 regions ",old_times[3]," -> ",new_times[3]," ms/tick median")
	print("WATER_SNAPSHOT ",checks-bad,"/",checks)
	quit(int(bad>0))
