extends RefCounted
## Real imported visual leases. The CharacterBody, names, routines, dialogue,
## quest targets and network actor slots remain intact. At most two model
## instances mount per tick. Two independent resource paths may load on a
## sufficiently resourced desktop; constrained platforms retain one.
const GROUP:=&"streaming_npc_visual"
const POINT_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const VIEW_BATCH=preload("res://scripts/world/npc_view_batch.gd")
const INTERACTION_PIN:=32.0
const PIN_KEEP:=40.0
const REQUESTS:=1
const DESKTOP_REQUESTS:=2
const REQUEST_CORES:=8
const REQUEST_AVAILABLE_BYTES:=4*1024*1024*1024
const REQUEST_BUDGET_POLL:=2.0
const FINE:=preload("res://scripts/visual/how_fine.gd")
const MOUNTS:=2
# Soft budget on scene mutations only. An individual mount/free is atomic.
# Preserve two cheap mounts, but do not start another after a costly one.
const MUTATION_USEC:=1800
const QUEUE_LOOKAHEAD:=8
var _release_queue:Array=[]
var _release_yielded:=false
const CHEF_ALT:="res://assets/models/folk/cat_honey.glb"
const RELEASES:=4
const POLL:=0.20
const WAKE_PAD:=45.0
const RELEASE_PAD:=85.0
var requests:Dictionary={}
# Instances keep meshes and materials alive but can drop their PackedScene.
# Bridge only a current, visible batch across paced frames. Never keep an
# idle model library, and never exceed the active path limit between ticks.
var _batch:Dictionary={}
var survey:Array=[]
var chef_alt_survey:Array=[]
var until:=0.0
var mounted:=0
var released:=0
var failed:Dictionary={} # path -> wall-clock retry deadline
var request_limit:=REQUESTS
var _budget_left:=0.0
var _survey_cores:=0
var _trace_workers:bool=preload("res://scripts/world_frame_profile.gd").enabled()
var _job:VIEW_BATCH
var _actors:Array=[]
var _special:Array=[]
var worker_batches:=0
var worker_threads:=0
var worker_fallbacks:=0
static var _abandoned:Array=[]

# Exactly one ResourceLoader request lease per path across Main lifetimes.
# Active managers own their own lease weakly; a departing manager leaves an
# orphan that the next world's manager may adopt without issuing another
# request. Only a completed/failed orphan is consumed by the SceneTree.
static var _lease_owners:Dictionary={}
var _bound_host_id:=0
var _closed:=false

static func _lease_owner(path:String):
	var ref=_lease_owners.get(path)
	return ref.get_ref() if ref is WeakRef else null

static func _collect_orphan_leases(tree:SceneTree)->void:
	for i in range(_abandoned.size()-1,-1,-1):
		var batch:VIEW_BATCH=_abandoned[i]
		if WorkerThreadPool.is_group_task_completed(batch.job):
			WorkerThreadPool.wait_for_group_task_completion(batch.job)
			_abandoned.remove_at(i)
	for path:String in _lease_owners.keys():
		if is_instance_valid(_lease_owner(path)):continue
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status==ResourceLoader.THREAD_LOAD_LOADED or status==ResourceLoader.THREAD_LOAD_FAILED:
			ResourceLoader.load_threaded_get(path)
		_lease_owners.erase(path)
	if _lease_owners.is_empty() and _abandoned.is_empty():
		var callback:=_collect_orphan_leases.bind(tree)
		if tree.process_frame.is_connected(callback):tree.process_frame.disconnect(callback)

# Normal Main replacement remains non-blocking and can transfer a lease.
# At final SceneTree root exit there can be no future frame or adopter:
# consume exactly our outstanding engine requests before ObjectDB teardown.
static func _finish_tree_leases()->void:
	for batch:VIEW_BATCH in _abandoned:
		WorkerThreadPool.wait_for_group_task_completion(batch.job)
	_abandoned.clear()
	for path:String in _lease_owners.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
		_lease_owners.erase(path)

static func _watch_leases(tree:SceneTree)->void:
	if tree==null or (_lease_owners.is_empty() and _abandoned.is_empty()):return
	var callback:=_collect_orphan_leases.bind(tree)
	if not tree.process_frame.is_connected(callback):tree.process_frame.connect(callback)
	if not tree.root.tree_exiting.is_connected(_finish_tree_leases):
		tree.root.tree_exiting.connect(_finish_tree_leases,CONNECT_ONE_SHOT)

func _close_host(tree:SceneTree)->void:
	# No blocking get on a departing Main; the persistent tree heartbeat
	# drains or transfers the genuine lease after this scene is gone.
	_closed=true
	if _job!=null:
		if tree.root.is_inside_tree() and not tree.root.is_queued_for_deletion():
			_abandoned.append(_job)
			_watch_leases(tree)
		else:
			WorkerThreadPool.wait_for_group_task_completion(_job.job)
		_job=null
	_actors.clear()
	_special.clear()
	for path:String in requests.keys():
		if _lease_owner(path)==self:_lease_owners[path]=null
	requests.clear()
	_batch.clear()
	survey.clear()
	chef_alt_survey.clear()
	_release_queue.clear()

func _bind_host(host)->bool:
	if _closed:return false
	var id:int=host.get_instance_id()
	if _bound_host_id==0:
		_bound_host_id=id
		host.tree_exiting.connect(_close_host.bind(host.get_tree()),CONNECT_ONE_SHOT)
	return _bound_host_id==id

func _begin_request(path:String,tree:SceneTree)->void:
	if _lease_owners.has(path):
		# Do not duplicate an active manager's request. A just-departed
		# world's request can transfer to this manager with no second load.
		if is_instance_valid(_lease_owner(path)):return
	else:
		var err:=ResourceLoader.load_threaded_request(path,"PackedScene",false)
		if err!=OK:
			failed[path]=Time.get_ticks_msec()+10000
			return
	_lease_owners[path]=weakref(self)
	requests[path]=true
	failed.erase(path)
	_watch_leases(tree)

func _forget_request(path:String)->void:
	requests.erase(path)
	if _lease_owner(path)==self:_lease_owners.erase(path)

## Runtime policy uses actual available RAM, not total installed memory.
## Missing/unknown information, handheld/mobile or low memory stay at the
## proven single path. Existing in-flight work drains after a downgrade;
## no cancellation of shared engine resource requests.
static func request_budget(cores:int,available_bytes:int,constrained:bool)->int:
	return DESKTOP_REQUESTS if not constrained and cores>=REQUEST_CORES and available_bytes>=REQUEST_AVAILABLE_BYTES else REQUESTS

func _refresh_budget(host,dt:float)->void:
	_budget_left-=maxf(0.,dt)
	if _budget_left>0.:return
	_budget_left=REQUEST_BUDGET_POLL
	var memory:=OS.get_memory_info()
	var available:int=int(memory.get("available",memory.get("free",0)))
	var constrained:bool=OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web") or OS.get_environment("SteamDeck")=="1" or FINE.lite or FINE.plain_materials() or (host.has_method("_mobile_mode") and host._mobile_mode())
	request_limit=request_budget(OS.get_processor_count(),available,constrained)
	_survey_cores=0 if constrained or "--no-thread" in OS.get_cmdline_user_args() or "--serial-npc-survey" in OS.get_cmdline_user_args() else OS.get_processor_count()

static func reach(actor:Npc,buffer:float)->float:
	return maxf(135.0,actor.height*75.0)+buffer

static func distance_at(actor:Npc,eyes:PackedVector3Array)->float:
	var best:=INF
	for eye:Vector3 in eyes:
		best=minf(best,eye.distance_squared_to(actor.global_position))
	return sqrt(best)

# Near actors retain a gameplay lease for their physical body, dialogue,
# and safe reactions; farther visual leases belong only to actual views.
static func wanted(actor:Npc,pets:PackedVector3Array,views:Array[Camera3D],resident:bool,frusta:Variant=null)->bool:
	if actor.hidden_for_player:return false
	if actor.role=="herder" and not actor.puppet:
		var grove=actor.extra.get("grove")
		if is_instance_valid(grove) and not grove.guard_ready(grove.guard_region(actor)):return false
	for eye:Vector3 in pets:
		if eye.distance_squared_to(actor.global_position)<pow(PIN_KEEP if resident else INTERACTION_PIN,2.):return true
	if actor.extra.has("opening_story_target") and not pets.is_empty():return true
	var radius:=maxf(2.,actor.height*1.6)+(18.0 if resident else 8.0)
	return POINT_INTEREST.any_view(views,actor.global_position+Vector3.UP*actor.height*.5,radius,reach(actor,RELEASE_PAD if resident else WAKE_PAD),frusta)

func _batch_needed(path:String,pets:PackedVector3Array,views:Array[Camera3D])->bool:
	for row in survey:
		if not is_instance_valid(row[0]) or not row[0].is_inside_tree():continue
		var n:Npc=row[0]
		if not n.has_visual() and n.visual_path()==path and wanted(n,pets,views,false):return true
	if path==CHEF_ALT:
		for row in chef_alt_survey:
			if is_instance_valid(row[0]) and _chef_alt_needed(row[0],pets,views):return true
	return false

func _trim_batch(pets:PackedVector3Array,views:Array[Camera3D])->void:
	if _batch.is_empty():return
	var kept:=0
	for path:String in _batch.keys():
		if kept<request_limit and _batch_needed(path,pets,views):
			kept+=1
		else:
			_batch.erase(path)

# Periodic candidate selection may span frames. Keep the last
# demand list valid while the pool runs. Every mount still calls wanted()
# with live actors, pets and views, including quest and grove exclusions.
func _dispatch(items:Array,eyes:PackedVector3Array,pets:PackedVector3Array,views:Array[Camera3D])->bool:
	if _job!=null or eyes.is_empty() or VIEW_BATCH.parts_for(items.size(),_survey_cores)==0:return false
	var batch:=VIEW_BATCH.new()
	batch.eyes=eyes
	batch.pets=pets
	batch.pin_squared=INTERACTION_PIN*INTERACTION_PIN
	batch.wake_pad=WAKE_PAD
	for cam in views:
		var center:=cam.get_viewport().get_visible_rect().size*.5
		batch.cameras.append([cam.global_position,cam.project_position(center,lerpf(cam.near,cam.far,.5)),cam.get_frustum()])
	for item in items:
		if not item is Npc or not item.stream_visual:continue
		var n:=item as Npc
		if n.has_visual() or n.extra.has("opening_story_target") or n.role=="herder":
			_special.append(n)
			continue
		if n.hidden_for_player:continue
		_actors.append(n)
		batch.positions.append(n.global_position)
		batch.heights.append(n.height)
	# When almost everyone is resident there is little math to do.
	if batch.start(VIEW_BATCH.parts_for(_actors.size(),_survey_cores)):
		_job=batch
		return true
	_actors.clear()
	_special.clear()
	return false

func _collect_batch()->bool:
	if _job==null or not WorkerThreadPool.is_group_task_completed(_job.job):return false
	var batch:=_job
	_job=null
	WorkerThreadPool.wait_for_group_task_completion(batch.job)
	var ok:=true
	var ids:={}
	for part in batch.results:
		if part==null:ok=false
		else:ids[part[0]]=true
	if not ok:
		_actors.clear()
		_special.clear()
		# A failed task gets a serial retry before any more pool jobs.
		_survey_cores=0
		worker_fallbacks+=1
		until=0.
		return false
	if _actors.is_empty():return false # invalidated by forced or overdue scan
	worker_threads=ids.size()
	worker_batches+=1
	if _trace_workers and worker_batches==1:
		print("NPC WORKERS first batch candidates=",_actors.size()," parts=",batch.results.size()," worker_threads=",worker_threads)
	survey=[]
	for part in batch.results:
		for row:Array in part[1]:
			var actor=_actors[row[0]]
			if is_instance_valid(actor) and actor.is_inside_tree() and actor.stream_visual and not actor.has_visual():
				survey.append([actor,row[1]])
	_actors.clear()
	return true

func tick(host,dt:float,force:=false)->void:
	if not is_instance_valid(host) or not host.is_inside_tree() or not _bind_host(host):return
	until-=dt
	if not force and _job==null and until>0.0 and requests.is_empty() and survey.is_empty() and chef_alt_survey.is_empty() and _release_queue.is_empty():
		_budget_left-=maxf(0.,dt)
		return
	var eyes:=PackedVector3Array()
	var pets:=PackedVector3Array()
	var views:=POINT_INTEREST.cameras(host)
	# Use active seats plus their cameras (including cinematic/remote ones).
	# Before players are assigned, do not build the entire roster.
	for seat in host.players:
		if is_instance_valid(seat.pet) and not seat.pet.roster_dormant:
			eyes.append(seat.pet.global_position);pets.append(seat.pet.global_position)
		if "cam" in seat and is_instance_valid(seat.cam):eyes.append(seat.cam.global_position)
		if "vp" in seat and is_instance_valid(seat.vp):
			var actual:Camera3D=seat.vp.get_camera_3d()
			if is_instance_valid(actual):eyes.append(actual.global_position)
	if not eyes.is_empty():
		_refresh_budget(host,dt)
		for pet in host.all_pets():
			if is_instance_valid(pet) and pet.visible:eyes.append(pet.global_position);pets.append(pet.global_position)
	var actual:Camera3D=host.get_viewport().get_camera_3d()
	if is_instance_valid(actual) and not eyes.is_empty():eyes.append(actual.global_position)
	# Never wait for unfinished work on a gameplay frame. If a job misses
	# the next survey or a forced refresh supersedes it, forget its node
	# mapping and fall back synchronously until the job is reclaimed.
	var overdue:=_job!=null and (force or until<=0. or eyes.is_empty())
	if overdue:
		_actors.clear()
		_special.clear()
	var ready:=_collect_batch()
	var refresh:=force or until<=0.0
	var items:Array=[]
	if refresh:
		until=POLL*.5 if force else POLL
		items=host.get_tree().get_nodes_in_group(GROUP)
		if not force and not overdue and _dispatch(items,eyes,pets,views):
			refresh=false
		else:
			survey=[]
			if overdue:worker_fallbacks+=1
	if ready or refresh:
		if ready:
			items=_special
			_special=[]
		chef_alt_survey=[]
		_release_queue.clear()
		# No scene mutation during this pass. A single projection per
		# camera suffices until we recheck demand at publication below.
		var frusta:={}
		for item in items:
			if not is_instance_valid(item) or not item is Npc or not item.is_inside_tree() or not item.stream_visual:continue
			var n:=item as Npc
			if n.has_visual():
				var check_release:=_release_queue.size()<RELEASES
				var check_alt:bool=not eyes.is_empty() and n.chef_alt_wanted()
				if not check_release and not check_alt:continue
				var keep:=wanted(n,pets,views,true,frusta)
				if check_release and not keep and n.can_release_visual():
					_release_queue.append(n)
				elif check_alt and keep:
					chef_alt_survey.append([n,distance_at(n,eyes)])
			elif not eyes.is_empty() and wanted(n,pets,views,false,frusta):
				survey.append([n,distance_at(n,eyes)])
		survey.sort_custom(func(a,b):return a[1]<b[1])
		chef_alt_survey.sort_custom(func(a,b):return a[1]<b[1])
	if eyes.is_empty():_batch.clear()
	var deadline:=Time.get_ticks_usec()+MUTATION_USEC
	# Re-check each deferred release at its actual camera/interaction
	# position. A sustained stream of costly frees must not starve mounts.
	if not _release_yielded or eyes.is_empty():
		while not _release_queue.is_empty():
			var actor=_release_queue.pop_front()
			if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.can_release_visual():continue
			if wanted(actor,pets,views,true):continue
			actor.release_visual()
			released+=1
			if Time.get_ticks_usec()>=deadline:
				_release_yielded=true
				_trim_batch(pets,views)
				return
	_release_yielded=false
	# Treat the completion as a single lease on the loader, not a permanent
	# cache. Poll before get, never block the main frame on a pending request.
	var count:=0
	# A hidden carry dependency never jumps ahead of a ready visible model.
	var paths:=requests.keys()
	if paths.has(CHEF_ALT):paths.erase(CHEF_ALT);paths.append(CHEF_ALT)
	for path:String in paths:
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(path)
			failed[path]=Time.get_ticks_msec()+10000
			_forget_request(path)
			continue
		# Retain a completed loader lease when another ready path has
		# already used this frame's mount allowance. Do not fetch/drop/
		# re-request the second resource merely because both finished.
		if _full(count,deadline) and not eyes.is_empty():continue
		var resource:=ResourceLoader.load_threaded_get(path) as PackedScene
		_forget_request(path)
		if resource==null:
			failed[path]=Time.get_ticks_msec()+10000;continue
		for row in survey:
			if _full(count,deadline):break
			if not is_instance_valid(row[0]) or not row[0].is_inside_tree():continue
			var n:Npc=row[0]
			if n.has_visual() or n.hidden_for_player or n.visual_path()!=path:continue
			if eyes.is_empty() or not wanted(n,pets,views,false):continue
			n.mount_visual(resource);count+=1;mounted+=1
		if path==CHEF_ALT and not _full(count,deadline):
			count+=_install_chef_alts(resource,pets,views,MOUNTS-count,deadline)
		if not eyes.is_empty():_batch[path]=resource
	if eyes.is_empty():return
	var outstanding:=false
	var lookahead:=QUEUE_LOOKAHEAD
	for row in survey:
		if _full(count,deadline):
			outstanding=true
			# Leave room to refill vacant worker slots after a heavy mount,
			# without walking an entire warm crowd again on this frame.
			if requests.size()>=request_limit or lookahead<=0:break
			lookahead-=1
		if not is_instance_valid(row[0]) or not row[0].is_inside_tree():continue
		var n:Npc=row[0]
		if n.has_visual() or n.hidden_for_player:continue
		var path:=n.visual_path()
		# No work can be issued for a pending path or a failed load on
		# cooldown. Recheck the live view when work can actually proceed.
		if requests.has(path) or (failed.has(path) and Time.get_ticks_msec()<int(failed[path])):
			outstanding=true
			continue
		if not wanted(n,pets,views,false):continue
		if _lease_owners.has(path):
			outstanding=true
			if requests.size()<request_limit:_begin_request(path,host.get_tree())
			continue
		# Obtain a strong reference without a synchronous fallback to disk
		# if the last instance was freed between a cache test and load.
		var resource:=_batch.get(path) as PackedScene
		if resource==null and not path.is_empty():
			resource=ResourceLoader.get_cached_ref(path) as PackedScene
		if resource==null and n.authentic_visual_available():
			outstanding=true
			if requests.size()<request_limit:_begin_request(path,host.get_tree())
		elif _full(count,deadline):
			outstanding=true
		else:
			n.mount_visual(resource)
			mounted+=1
			count+=1
	if not outstanding:survey.clear()
	if not _full(count,deadline) and not chef_alt_survey.is_empty():
		_request_chef_alt(host,pets,views,MOUNTS-count,deadline)
	_trim_batch(pets,views)

static func _full(count:int,deadline:int)->bool:
	return count>=MOUNTS or (count>0 and Time.get_ticks_usec()>=deadline)

func _chef_alt_needed(n:Npc,pets:PackedVector3Array,views:Array[Camera3D])->bool:
	return is_instance_valid(n) and n.is_inside_tree() and n.chef_alt_wanted() and wanted(n,pets,views,true)

func _install_chef_alts(bundle:PackedScene,pets:PackedVector3Array,views:Array[Camera3D],limit:int,deadline:int)->int:
	var installed:=0
	for row in chef_alt_survey:
		if installed>=limit or (installed>0 and Time.get_ticks_usec()>=deadline):break
		if not is_instance_valid(row[0]):continue
		var n:Npc=row[0]
		if not _chef_alt_needed(n,pets,views):continue
		n.mount_chef_alt(bundle)
		if is_instance_valid(n.alt):installed+=1
	return installed

func _request_chef_alt(host,pets:PackedVector3Array,views:Array[Camera3D],limit:int,deadline:int)->void:
	if not chef_alt_survey.any(func(row):return is_instance_valid(row[0]) and _chef_alt_needed(row[0],pets,views)):
		chef_alt_survey.clear()
		return
	if failed.has(CHEF_ALT) and Time.get_ticks_msec()<int(failed[CHEF_ALT]):return
	if requests.has(CHEF_ALT):return
	if _lease_owners.has(CHEF_ALT):
		if requests.size()<request_limit:_begin_request(CHEF_ALT,host.get_tree())
	else:
		var resource:=_batch.get(CHEF_ALT) as PackedScene
		if resource==null:resource=ResourceLoader.get_cached_ref(CHEF_ALT) as PackedScene
		if resource!=null:_install_chef_alts(resource,pets,views,limit,deadline)
		elif requests.size()<request_limit:_begin_request(CHEF_ALT,host.get_tree())

func report(host)->Dictionary:
	var r:={"resident":0,"logical":0,"mounted":mounted,"released":released,"pending":requests.size(),"request_limit":request_limit,"failed":failed.keys(),"worker_batches":worker_batches,"last_worker_threads":worker_threads,"worker_fallbacks":worker_fallbacks}
	for n in host.get_tree().get_nodes_in_group(GROUP):
		if not n is Npc:continue
		r.logical+=1
		if n.has_visual():r.resident+=1
	return r
