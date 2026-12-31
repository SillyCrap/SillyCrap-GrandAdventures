extends Node3D
## Candidate only. One original Things collision owner and one Lawn per
## baked land; publish original scatter batches once beside the exact
## terrain providers. No reroll, asset substitution or eviction.
const DRESS := preload("res://scripts/land/dress.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
# SHAPE_READY: exact native scatter geometry is registered, but at least
# one of its original terrain dependencies still needs a floor certificate.
# It is deliberately NOT an admission-ready batch.
enum BatchState { MISSING, PREPARED, ATTACHED, READY, FAILED, SHAPE_READY }
var _terrain
var _land
var _all: Array
var _rows := {}
var _paints := {}
var _things: Node3D
var _wanted := {}
var _exact_wanted:Dictionary={}
# Only explicit native swept/arrival/snow requests wait for missing floor
# certificates. Unclaimed optional rows do not create a per-tick backlog.
var _support_waiting:Dictionary={}
const VISUAL_RESCAN_MARGIN:=16.0
var _visual_anchors:Array=[]
var _visual_live:Array=[]
var _visual_boundary:Dictionary={}
var _visual_initialized:=false
var _visual_drift:=0.0
var _proxy_wanted := {}
var _tick := 0.0
const BIN := 64.0
var _bins := {}
var _wide_keys := []
# Different original far ranges: putting every bush, rock and pine
# through the maximum 553.6m scan is unnecessary even during a cold turn.
# Each row belongs to one conservative 32m upper-range bucket.
const VISUAL_BAND:=32.0
var _visual_bins:Dictionary={}
var _visual_wide:Dictionary={}
var _visual_row_index:Dictionary={}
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
			# Standing numeric Things solids are fixed-height cylinders,
			# not the drawing mesh AABB. Protect their exact native extent.
			# Cut stumps instead use their exact original static triangles;
			# their actual mesh bounds already describe the physical extent.
			# Original visual AABB and terrain dependency envelope stay intact.
			var physical_bounds:=bounds
			var solid:Variant=k.get("solid","")
			if not solid is String and not k.has("loose") and k.name!="stump":
				for item in where:
					var at:Transform3D=item[0]
					var r:=maxf(snappedf(float(solid)*at.basis.x.length(),.05),.05)
					physical_bounds=physical_bounds.merge(AABB(at.origin+Vector3(-r,-.3,-r),Vector3(2.*r,4.,2.*r)))
			var deps:=PackedStringArray()
			var radius:=Vector2(bounds.size.x,bounds.size.z).length()*.5
			for id in terrain.interested(bounds.get_center(),radius):
				if _overlap(bounds,terrain.bounds(id)):deps.append(id)
			if deps.is_empty():return false
			var key:=String(k.name)+":"+str(i)
			staged[key]={"kind":k,"source":q,"bounds":bounds,"physical_bounds":physical_bounds,"deps":deps,"state":BatchState.MISSING,
				"proxy":null,"frame":-1,"shape_count":0,"retries":0,"retry_at":0.}
	return _index_rows(staged)

func _index_rows(staged:Dictionary)->bool:
	_rows=staged
	for key in _rows:
		var box:AABB=_rows[key].bounds
		var far:float=float(_rows[key].kind.get("far",120.))+DRESS.CELL*.7
		_max_far=maxf(_max_far,far)
		var band:=ceili((far+VISUAL_RESCAN_MARGIN)/VISUAL_BAND)
		if not _visual_bins.has(band):_visual_bins[band]={};_visual_wide[band]=[]
		var index:Dictionary=_visual_bins[band]
		var physical_box:AABB=_rows[key].physical_bounds
		var px0:=floori(physical_box.position.x/BIN);var px1:=floori(physical_box.end.x/BIN)
		var pz0:=floori(physical_box.position.z/BIN);var pz1:=floori(physical_box.end.z/BIN)
		if (px1-px0+1)*(pz1-pz0+1)>4096:_wide_keys.append(key)
		else:
			for pz in range(pz0,pz1+1):
				for px in range(px0,px1+1):
					var pbin:=Vector2i(px,pz)
					if not _bins.has(pbin):_bins[pbin]=[]
					_bins[pbin].append(key)
		var x0:=floori(box.position.x/BIN);var x1:=floori(box.end.x/BIN)
		var z0:=floori(box.position.z/BIN);var z1:=floori(box.end.z/BIN)
		if (x1-x0+1)*(z1-z0+1)>4096:
			_visual_wide[band].append(key);_visual_row_index[key]=[band,[]];continue
		var visual_cells:Array=[]
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var bin:=Vector2i(x,z)
				if not index.has(bin):index[bin]=[]
				index[bin].append(key);visual_cells.append(bin)
		_visual_row_index[key]=[band,visual_cells]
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


# Buckets are disjoint; within each bucket only duplicate bin members
# need deduplication. A band's radius rounds UP from every exact original
# far range plus cache margin, so it cannot omit any eligible row.
# Visit each broadphase bucket only once for the entire live point union.
# Adjacent predicted points usually overlap most bins.
func _near_visual_union(points:Array)->Array:
	var candidates:Array=[]
	if points.is_empty():return candidates
	for band in _visual_bins:
		var radius:float=float(band)*VISUAL_BAND
		var index:Dictionary=_visual_bins[band]
		if index.is_empty() and _visual_wide[band].is_empty():continue
		var found:Dictionary={}
		for key in _visual_wide[band]:found[key]=true
		var visited:Dictionary={}
		for at:Vector3 in points:
			var x0:=floori((at.x-radius)/BIN);var x1:=floori((at.x+radius)/BIN)
			var z0:=floori((at.z-radius)/BIN);var z1:=floori((at.z+radius)/BIN)
			if (x1-x0+1)*(z1-z0+1)>4096:
				for bin in index:
					for key in index[bin]:found[key]=true
				break
			for z in range(z0,z1+1):
				for x in range(x0,x1+1):
					var bin:=Vector2i(x,z)
					if visited.has(bin):continue
					visited[bin]=true
					for key in index.get(bin,[]):found[key]=true
		candidates.append_array(found.keys())
	return candidates


# This candidate is deliberately one-way: a published proxy stays until
# the original physical batch replaces it, and a published batch cannot
# return to MISSING. Remove its now-irrelevant visual broadphase keys
# exactly once, not every subsequent cold camera turn.
func _retire_visual_index(key:String)->void:
	if not _visual_row_index.has(key):return
	var entry:Array=_visual_row_index[key]
	_visual_row_index.erase(key)
	_visual_boundary.erase(key)
	var band:int=entry[0]
	var cells:Array=entry[1]
	if cells.is_empty():
		_visual_wide[band].erase(key);return
	var index:Dictionary=_visual_bins[band]
	for bin in cells:
		if not index.has(bin):continue
		index[bin].erase(key)
		if index[bin].is_empty():index.erase(bin)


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


func _source_row(key:String)->Array:
	return _rows[key].source

func _make_proxy(key:String)->void:
	var row:Dictionary=_rows[key]
	if row.state!=BatchState.MISSING or is_instance_valid(row.proxy):return
	var source:=_source_row(key)
	if source.is_empty():row.state=BatchState.FAILED;return
	var holder:=Node3D.new();holder.name="ScatterFar"
	add_child(holder,true)
	DRESS.put_far_proxy(_land,holder,row.kind,source,_paint(row.kind),row.bounds)
	row.proxy=holder
	_retire_visual_index(key)


func _publish(key:String, detached:=false)->void:
	var row:Dictionary=_rows[key]
	if row.state!=BatchState.MISSING:return
	var source:=_source_row(key)
	if source.is_empty():row.state=BatchState.FAILED;return
	var holder:=Node3D.new();holder.name="ScatterBatch";holder.set_meta("scatter_batch_id",key)
	add_child(holder,true)
	DRESS.put_batch(_land,holder,_things,row.kind,source,_paint(row.kind),row.bounds)
	if is_instance_valid(row.proxy):row.proxy.hide();row.proxy.queue_free();row.proxy=null
	row.shape_count=_things._next_shape_index
	row.state=BatchState.PREPARED if detached else BatchState.ATTACHED
	_retire_visual_index(key)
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
static func _distance_sq(box:AABB,at:Vector3)->float:
	var dx:=maxf(0.,maxf(box.position.x-at.x,at.x-box.end.x))
	var dz:=maxf(0.,maxf(box.position.z-at.z,at.z-box.end.z))
	var dy:=maxf(0.,maxf(box.position.y-at.y,at.y-box.end.y))
	return dx*dx+dy*dy+dz*dz


func request_points(points:Array,lead:float,visual_points:Array=[])->void:
	var physical_rank:={}
	var lead_sq:=lead*lead
	var visual_union:Dictionary={}
	for p in points:
		if not p is Vector3 or not p.is_finite():continue
		visual_union[p]=true
		# Physical work is rigorously recalculated by the actual lead,
		# not the much larger visual radius or a quantized position.
		for key in _near_rows(p,lead):
			var row:Dictionary=_rows[key]
			if row.state!=BatchState.MISSING:continue
			var distance_sq:=_distance_sq(row.bounds,p)
			if distance_sq<=lead_sq:physical_rank[key]=minf(physical_rank.get(key,INF),distance_sq)
	for p in visual_points:
		if p is Vector3 and p.is_finite():visual_union[p]=true
	_refresh_visual(visual_union.keys())
	# Never keep speculative rows from an already departed area. Swept
	# body demands are a separate exact queue and cannot be discarded.
	_wanted=physical_rank
	# Absolute baked static transforms do not need speculative terrain body
	# registration. Keep the original full scatter visual/interaction row;
	# exact body, destination and snow requests still demand ALL floor deps.
	for key in _exact_wanted.keys():
		var row:Dictionary=_rows[key]
		if row.state==BatchState.MISSING:_wanted[key]=-1.
		else:_exact_wanted.erase(key)


# The minimum distance to a fixed AABB over corresponding points is
# 1-Lipschitz under their maximum drift. A conservative 16m cache envelope
# amortizes normal movement and changing velocity predictions. It is NOT
# visibility range: entry/exit at each original far threshold remains exact.
# A seat/camera count change or larger drift resamples the current union.
# Only rows within the envelope around the minimum original distance can
# change membership; a distant second point cannot force interior refresh.
func _refresh_visual(points:Array)->void:
	_visual_live=points.duplicate()
	var drift_sq:=0.
	var reuse:=_visual_initialized and _visual_anchors.size()==points.size()
	if reuse:
		for i in points.size():
			var anchor:Vector3=_visual_anchors[i]
			var point:Vector3=points[i]
			drift_sq=maxf(drift_sq,anchor.distance_squared_to(point))
			if drift_sq>VISUAL_RESCAN_MARGIN*VISUAL_RESCAN_MARGIN:reuse=false;break
	if not reuse:
		_visual_initialized=true
		_visual_anchors=points.duplicate()
		_visual_drift=0.
		_visual_boundary.clear()
		_proxy_wanted.clear()
		for key in _near_visual_union(points):
			var row:Dictionary=_rows[key]
			if row.state!=BatchState.MISSING or is_instance_valid(row.proxy):continue
			var distance_sq:=_nearest_visual_sq(row.bounds)
			var far:float=row.kind.get("far",120.)+DRESS.CELL*.7
			if distance_sq<=far*far:_proxy_wanted[key]=distance_sq
			var low:=maxf(0.,far-VISUAL_RESCAN_MARGIN)
			var high:=far+VISUAL_RESCAN_MARGIN
			if distance_sq>=low*low and distance_sq<=high*high:_visual_boundary[key]=true
		return
	_visual_drift=sqrt(drift_sq)
	for key in _visual_boundary.keys():
		var row:Dictionary=_rows[key]
		if row.state!=BatchState.MISSING or is_instance_valid(row.proxy):
			_visual_boundary.erase(key);_proxy_wanted.erase(key);continue
		var distance_sq:=_nearest_visual_sq(row.bounds)
		var far:float=row.kind.get("far",120.)+DRESS.CELL*.7
		if distance_sq<=far*far:_proxy_wanted[key]=distance_sq
		else:_proxy_wanted.erase(key)


func _nearest_visual_sq(box:AABB)->float:
	var best:=INF
	for p:Vector3 in _visual_live:best=minf(best,_distance_sq(box,p))
	return best


# Cache interior membership, not selection priority. An old distance minus
# maximum point drift is a conservative lower bound. Only candidates that
# could beat the current best need an exact current-distance evaluation.
# A stable key tie-break is explicit for equal optional visual distances.
func _next_visual_batch()->String:
	var chosen:=""
	var best:=INF
	for key in _proxy_wanted:
		var ranked:float=_proxy_wanted[key]
		var lower:=maxf(0.,sqrt(ranked)-_visual_drift)
		if lower*lower>best+0.0001:continue
		var distance_sq:=ranked if _visual_drift==0. else _nearest_visual_sq(_rows[key].bounds)
		if distance_sq<best or (distance_sq==best and (chosen.is_empty() or key<chosen)):
			best=distance_sq;chosen=key
	return chosen


# Exact requests from real swept bodies or genuinely nearby authored
# support windows survive speculative interest retirement. Never mark an
# attached/failed row ready or resubmit it.
func request_batch_keys(keys:PackedStringArray)->bool:
	var ready:=true
	for key in keys:
		if not _rows.has(key):ready=false;continue
		var row:Dictionary=_rows[key]
		if row.state==BatchState.READY:continue
		if row.state==BatchState.SHAPE_READY and _deps_ready(row):
			row.state=BatchState.READY
			_support_waiting.erase(key)
			continue
		ready=false
		if row.state in [BatchState.MISSING,BatchState.ATTACHED,BatchState.SHAPE_READY]:
			# Support may still be cold even when the original shape is
			# registered. Exact entry must never bypass its full original deps.
			_terrain.request_cell_keys(row.deps)
		if row.state in [BatchState.ATTACHED,BatchState.SHAPE_READY]:_support_waiting[key]=true
		if row.state==BatchState.MISSING:
			_exact_wanted[key]=true
			_wanted[key]=-1.
	return ready


# Only one entry from each queue can be published per rendered frame.
# Keep the nearest eligible entry in one pass. Exact demand requires
# certified original terrain before native scatter publication; optional
# static scenery can register its own shape without unrelated terrain.
func _next_batch(queue: Dictionary, physical: bool) -> String:
	var best := INF
	var selected := ""
	for key in queue:
		var distance: float = queue[key]
		if distance >= best:
			continue
		if physical and _exact_wanted.has(key) and not _deps_ready(_rows[key]):
			continue
		selected = key
		best = distance
		if best <= (-1.0 if physical else 0.0):
			break # exact physical requests outrank optional non-negative distances
	return selected


func pending_optional(kind:String)->bool:
	if _last_publication_frame==Engine.get_process_frames():return false
	if kind=="visual":return not _proxy_wanted.is_empty()
	if kind!="scatter":return false
	var key:=_next_batch(_wanted,true)
	return not key.is_empty() and not _exact_wanted.has(key)

func _allow_publication(kind:String,mandatory:bool)->bool:
	return not is_instance_valid(_terrain) or not _terrain.has_method("allow_publication") or _terrain.allow_publication(kind,mandatory)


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
		if not key.is_empty() and _allow_publication("scatter",_exact_wanted.has(key)):
			_publish(key)
			_wanted.erase(key)
			_exact_wanted.erase(key)
			_proxy_wanted.erase(key)
		var visible := _next_visual_batch()
		if not visible.is_empty() and _allow_publication("visual",false):
			_make_proxy(visible)
			_proxy_wanted.erase(visible)
	# A one-shot mandatory request must finish on its own after its
	# exact floor certificates arrive, even if the caller never polls again.
	for key in _support_waiting.keys():
		var row:Dictionary=_rows[key]
		if row.state==BatchState.SHAPE_READY and _deps_ready(row):row.state=BatchState.READY
		if row.state in [BatchState.READY,BatchState.FAILED]:_support_waiting.erase(key)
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
			row.state=BatchState.READY if _deps_ready(row) else BatchState.SHAPE_READY
			_attaching.erase(key)
		else:
			row.retries+=1;row.retry_at=_tick+.25
			if row.retries>=3:row.state=BatchState.FAILED;_attaching.erase(key)


func decor_ready(at:Vector3)->bool:
	if not at.is_finite() or not is_instance_valid(_things) or not _things.is_inside_tree():return false
	var keys:=PackedStringArray()
	for key in _near_rows(at,1.5):
		var row:Dictionary=_rows[key]
		if _distance(row.bounds,at)<=1.5:keys.append(key)
	# A real checkpoint/transport admission isn't an optional camera halo.
	return request_batch_keys(keys)


func status()->Dictionary:
	var counts:={"missing":0,"prepared":0,"attached":0,"ready":0,"failed":0,"shape_ready":0,"proxies":0}
	for row in _rows.values():
		var key:String=["missing","prepared","attached","ready","failed","shape_ready"][row.state]
		counts[key]+=1
		if is_instance_valid(row.proxy):counts.proxies+=1
	return counts


## Conservative actual moving-body 3D broadphase. Request every original
## intersecting batch and exact terrain deps; no camera-only collision.
func sweep_ready(box:AABB)->bool:
	var center:=box.get_center()
	var radius:=Vector2(box.size.x,box.size.z).length()*.5+.1
	var keys:=PackedStringArray()
	for key in _near_rows(center,radius):
		var row:Dictionary=_rows[key]
		if (row.get("physical_bounds",row.bounds) as AABB).grow(.1).intersects(box):keys.append(key)
	return request_batch_keys(keys)
