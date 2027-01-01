extends RefCounted
## Immutable numeric snapshots only. Live nodes, gameplay rules, loader
## requests and scene mutations belong to the stream manager on the main
## thread. Each pool task owns exactly one output slot.
const MIN_ACTORS:=128
const MAX_PARTS:=4
var positions:=PackedVector3Array()
var heights:=PackedFloat64Array()
var eyes:=PackedVector3Array()
var pets:=PackedVector3Array()
var cameras:Array=[]
var results:Array=[]
var pin_squared:=0.
var wake_pad:=0.
var job:=-1

static func parts_for(count:int,cores:int)->int:
	if cores<4 or count<MIN_ACTORS:return 0
	return mini(mini(cores-2,MAX_PARTS),ceili(float(count)/96.))

func start(parts:int)->bool:
	if parts<=0 or positions.is_empty():return false
	results.resize(parts)
	job=WorkerThreadPool.add_group_task(_scan,parts,parts,false,"NPC visibility and distance")
	return job>=0

func _visible(point:Vector3,radius:float,reach:float)->bool:
	var limit:=(reach+radius)*(reach+radius)
	for view:Array in cameras:
		var at:Vector3=view[0]
		if at.distance_squared_to(point)>limit:continue
		var inside:Vector3=view[1]
		var seen:=true
		for plane:Plane in view[2]:
			if plane.distance_to(point)*signf(plane.distance_to(inside)) < -radius:
				seen=false
				break
		if seen:return true
	return false

func _scan(part:int)->void:
	var rows:Array=[]
	var first:=floori(float(part)*positions.size()/results.size())
	var stop:=floori(float(part+1)*positions.size()/results.size())
	for i in range(first,stop):
		var pos:=positions[i]
		var height:=heights[i]
		var pinned:=false
		for pet:Vector3 in pets:
			if pet.distance_squared_to(pos)<pin_squared:
				pinned=true
				break
		if not pinned:
			var point:=pos+Vector3.UP*height*.5
			if not point.is_finite() or not _visible(point,maxf(2.,height*1.6)+8.,maxf(135.,height*75.)+wake_pad):continue
		var best:=INF
		for eye:Vector3 in eyes:best=minf(best,eye.distance_squared_to(pos))
		rows.append([i,sqrt(best)])
	results[part]=[OS.get_thread_caller_id(),rows]
