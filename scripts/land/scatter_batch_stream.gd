extends Node3D
## Candidate only. One original Things collision owner and one Lawn per
## baked land; publish original scatter batches once beside the exact
## terrain providers. No reroll, asset substitution or eviction.
const DRESS := preload("res://scripts/land/dress.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
enum BatchState { MISSING, PREPARED, ATTACHED, READY, FAILED }
var _terrain
var _land
var _all: Array
var _rows := {}
var _paints := {}
var _things: Node3D
var _wanted := {}
var _proxy_wanted := {}
var _tick := 0.0
const BIN := 64.0
var _bins := {}
var _wide_keys := []
var _max_far := 0.0
var _attaching := {}
var _last_publication_frame := -1


func configure(land, sown: Dictionary, terrain: Node3D, all: Array) -> bool:
	if is_inside_tree() or sown.is_empty() or not is_instance_valid(terrain):return false
	_terrain=terrain;_land=land;_all=all
	var staged:={}
	for k in all:
		if k.get("near",false) or not sown.has(k.name):continue
		var heap:bool=FINE.lite and k.has("white") and k.has("plain")
		for i in sown[k.name].size():
			var q:Variant=sown[k.name][i]
			if not q is Array or q.size()!=3 or not q[0] is int or not q[1] is PackedFloat32Array or not q[2] is Array:return false
			var where:Array=q[2]
			if where.is_empty() or q[1].size()!=where.size()*20:return false
			var make:=DRESS.meshes(land,k,heap)
			var kind:int=q[0]
			if kind<0 or kind>=make.size():return false
			var shape:AABB=make[kind].get_aabb()
			if k.has("plain"):shape=shape.merge(DRESS.meshes(land,k,true)[kind].get_aabb())
			if k.has("speck"):shape=shape.merge(DRESS.meshes(land,k,true,"speck")[kind].get_aabb())
			var bounds:=AABB()
			var first:=true
			for item:Variant in where:
				if not item is Array or item.size()!=2 or not item[0] is Transform3D:return false
				var at:Transform3D=item[0]
				if not at.origin.is_finite() or terrain.interested(at.origin,0.).is_empty():return false
				var box:AABB=at*shape
				if not box.position.is_finite() or not box.end.is_finite():return false
				bounds=box if first else bounds.merge(box);first=false
			var deps:=PackedStringArray()
			var radius:=Vector2(bounds.size.x,bounds.size.z).length()*.5
			for id in terrain.interested(bounds.get_center(),radius):
				if _overlap(bounds,terrain.bounds(id)):deps.append(id)
			if deps.is_empty():return false
			var key:=String(k.name)+":"+str(i)
			staged[key]={"kind":k,"source":q,"bounds":bounds,"deps":deps,"state":BatchState.MISSING,
				"proxy":null,"frame":-1,"shape_count":0,"retries":0,"retry_at":0.}
	_rows=staged
	for key in _rows:
		var box:AABB=_rows[key].bounds
		_max_far=maxf(_max_far,float(_rows[key].kind.get("far",120.))+DRESS.CELL*.7)
		var x0:=floori(box.position.x/BIN);var x1:=floori(box.end.x/BIN)
		var z0:=floori(box.position.z/BIN);var z1:=floori(box.end.z/BIN)
		if (x1-x0+1)*(z1-z0+1)>4096:_wide_keys.append(key);continue
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var bin:=Vector2i(x,z)
				if not _bins.has(bin):_bins[bin]=[]
				_bins[bin].append(key)
	return not _rows.is_empty()


static func _overlap(a:AABB,b:AABB)->bool:
	return a.position.x<=b.end.x and a.end.x>=b.position.x and a.position.z<=b.end.z and a.end.z>=b.position.z


static func _distance(box:AABB,at:Vector3)->float:
	var dx:=maxf(0.,maxf(box.position.x-at.x,at.x-box.end.x))
	var dz:=maxf(0.,maxf(box.position.z-at.z,at.z-box.end.z))
	return sqrt(dx*dx+dz*dz)


static func _distance3d(box:AABB,at:Vector3)->float:
	var horizontal:=_distance(box,at)
	var dy:=maxf(0.,maxf(box.position.y-at.y,at.y-box.end.y))
	return Vector2(horizontal,dy).length()


func _near_rows(at:Vector3,radius:float)->Array:
	var x0:=floori((at.x-radius)/BIN);var x1:=floori((at.x+radius)/BIN)
	var z0:=floori((at.z-radius)/BIN);var z1:=floori((at.z+radius)/BIN)
	# Callers only iterate this list. No deduplication is needed for one
	# bin unless a very wide batch also covers it.
	if x0 == x1 and z0 == z1 and _wide_keys.is_empty():
		return _bins.get(Vector2i(x0,z0), [])
	if (x1-x0+1)*(z1-z0+1)>4096:return _rows.keys()
	var out:={}
	for key in _wide_keys:out[key]=true
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			for key in _bins.get(Vector2i(x,z),[]):out[key]=true
	return out.keys()


func _deps_ready(row: Dictionary, detached:=false)->bool:
	for id in row.deps:
		var state_:int=_terrain.state(id)
		if state_!=_terrain.CellState.READY and not (detached and state_==_terrain.CellState.PREPARED):return false
	return true


# Before initial cell construction, pin any complete original scatter batch
# which intersects a true physical admission point (not every atlas route).
func admission_dependencies(points:Array)->PackedStringArray:
	var ids_:=PackedStringArray()
	for p in points:
		if not p is Vector3:continue
		for key in _near_rows(p,1.5):
			var row:Dictionary=_rows[key]
			if _distance(row.bounds,p)<=1.5:
				for id in row.deps:
					if not ids_.has(id):ids_.append(id)
	return ids_


func prepare(root:Node3D,focus:Array)->void:
	_things=DRESS.make_things(_land,root)
	DRESS.make_lawn(_land,root,_all,_terrain)
	for key in _rows:
		var row:Dictionary=_rows[key]
		if _deps_ready(row,true):
			_publish(key,true)
		elif _near_visible(row,focus):
			_make_proxy(key)
	# Batches outside the real startup focus have no MultiMesh or collision.


func _near_visible(row:Dictionary,points:Array)->bool:
	# Original far range, plus original 48m batch margin; no new low quality
	# impostor. Terrain plain skyline is already retained independently.
	var far:float=row.kind.get("far",120.)+DRESS.CELL*.7
	for p in points:
		if p is Vector3 and _distance3d(row.bounds,p)<=far:return true
	return false


func _paint(k:Dictionary)->Material:
	if not _paints.has(k.name):_paints[k.name]=DRESS.material(_land,k)
	return _paints[k.name]


func _make_proxy(key:String)->void:
	var row:Dictionary=_rows[key]
	if row.state!=BatchState.MISSING or is_instance_valid(row.proxy):return
	var holder:=Node3D.new();holder.name="ScatterFar"
	add_child(holder,true)
	DRESS.put_far_proxy(_land,holder,row.kind,row.source,_paint(row.kind))
	row.proxy=holder


func _publish(key:String, detached:=false)->void:
	var row:Dictionary=_rows[key]
	if row.state!=BatchState.MISSING:return
	var holder:=Node3D.new();holder.name="ScatterBatch";holder.set_meta("scatter_batch_id",key)
	add_child(holder,true)
	DRESS.put_batch(_land,holder,_things,row.kind,row.source,_paint(row.kind))
	if is_instance_valid(row.proxy):row.proxy.hide();row.proxy.queue_free();row.proxy=null
	row.shape_count=_things._next_shape_index
	row.state=BatchState.PREPARED if detached else BatchState.ATTACHED
	row.frame=Engine.get_physics_frames()
	if not detached:_attaching[key]=true


func _ready()->void:
	for key in _rows:
		var row:Dictionary=_rows[key]
		if row.state==BatchState.PREPARED:
			row.state=BatchState.ATTACHED
			row.frame=Engine.get_physics_frames()
			_attaching[key]=true


# Called by actual terrain manager with combined seat/velocity/camera focus.
# Select whole deterministic batches; do not reroll per region or duplicate.
func request_points(points:Array,lead:float,visual_points:Array=[])->void:
	var physical_rank:={}
	var visual_rank:={}
	_proxy_wanted.clear()
	for p in points:
		if not p is Vector3 or not p.is_finite():continue
		for key in _near_rows(p,maxf(_max_far,lead)):
			var row:Dictionary=_rows[key]
			if row.state==BatchState.MISSING:
				var distance:=_distance3d(row.bounds,p)
				physical_rank[key]=minf(physical_rank.get(key,INF),distance)
				visual_rank[key]=minf(visual_rank.get(key,INF),distance)
	# Camera positions are visual-only, in true XYZ. They must never call
	# request_cell_keys or make a Things collision body by themselves.
	for p in visual_points:
		if not p is Vector3 or not p.is_finite():continue
		# The physical pass included the entire visual radius at this position.
		if p in points:continue
		for key in _near_rows(p,_max_far):
			var row:Dictionary=_rows[key]
			if row.state==BatchState.MISSING and not is_instance_valid(row.proxy):
				visual_rank[key]=minf(visual_rank.get(key,INF),_distance3d(row.bounds,p))
	for key in physical_rank:
		var row:Dictionary=_rows[key]
		var distance:float=physical_rank[key]
		if distance<=lead:
			_wanted[key]=distance
			_terrain.request_cell_keys(row.deps)
	for key in visual_rank:
		var row:Dictionary=_rows[key]
		var distance:float=visual_rank[key]
		if distance<=float(row.kind.get("far",120.))+DRESS.CELL*.7 and not is_instance_valid(row.proxy):
			_proxy_wanted[key]=distance


# Only one entry from each queue can be published per rendered frame.
# Keep the nearest eligible entry in one pass. Never wait on a nearer
# blocked row if another one already has all its physical providers.
func _next_batch(queue: Dictionary, physical: bool) -> String:
	var best := INF
	var selected := ""
	for key in queue:
		var distance: float = queue[key]
		if distance >= best:
			continue
		if physical and not _deps_ready(_rows[key]):
			continue
		selected = key
		best = distance
		if best == 0.0:
			break # distances are non-negative, including exact sweeps
	return selected


func _physics_process(dt:float)->void:
	if not is_instance_valid(_things):return
	_tick+=dt
	# Catch-up physics ticks share the same render frame. Reserve a maximum
	# of one physical batch and one far proxy publication for this frame;
	# certification below still runs at physics cadence.
	var frame:=Engine.get_process_frames()
	if _last_publication_frame!=frame:
		_last_publication_frame=frame
		var key := _next_batch(_wanted, true)
		if not key.is_empty():
			_publish(key)
			_wanted.erase(key)
			_proxy_wanted.erase(key)
		var visible := _next_batch(_proxy_wanted, false)
		if not visible.is_empty():
			_make_proxy(visible)
			_proxy_wanted.erase(visible)
	# One actual body count per frame, not per shape. Check the original
	# Things shape insertion indices remain registered before admission.
	var waiting:=false
	for key in _attaching:
		var row:Dictionary=_rows[key]
		if row.state==BatchState.ATTACHED and Engine.get_physics_frames()>=row.frame+2 and _tick>=row.retry_at:
			waiting=true;break
	if not waiting:return
	var count:=PhysicsServer3D.body_get_shape_count(_things.get_rid())
	for key in _attaching.keys():
		var row:Dictionary=_rows[key]
		if row.state!=BatchState.ATTACHED or Engine.get_physics_frames()<row.frame+2 or _tick<row.retry_at:continue
		if count>=row.shape_count:
			row.state=BatchState.READY;_attaching.erase(key)
		else:
			row.retries+=1;row.retry_at=_tick+.25
			if row.retries>=3:row.state=BatchState.FAILED;_attaching.erase(key)


func decor_ready(at:Vector3)->bool:
	if not at.is_finite() or not is_instance_valid(_things) or not _things.is_inside_tree():return false
	for key in _near_rows(at,1.5):
		var row:Dictionary=_rows[key]
		if _distance(row.bounds,at)<=1.5 and row.state!=BatchState.READY:return false
	return true


func status()->Dictionary:
	var counts:={"missing":0,"prepared":0,"attached":0,"ready":0,"failed":0,"proxies":0}
	for row in _rows.values():
		var key:String=["missing","prepared","attached","ready","failed"][row.state]
		counts[key]+=1
		if is_instance_valid(row.proxy):counts.proxies+=1
	return counts


## Conservative actual moving-body 3D broadphase. Request every original
## intersecting batch and exact terrain deps; no camera-only collision.
func sweep_ready(box:AABB)->bool:
	var center:=box.get_center()
	var radius:=Vector2(box.size.x,box.size.z).length()*.5
	var ready:=true
	for key in _near_rows(center,radius):
		var row:Dictionary=_rows[key]
		if not row.bounds.grow(.1).intersects(box):continue
		if row.state!=BatchState.READY:
			ready=false
			_wanted[key]=0.
			_terrain.request_cell_keys(row.deps)
	return ready
