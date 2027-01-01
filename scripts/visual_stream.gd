extends RefCounted
## Real imported visual leases. The CharacterBody, names, routines, dialogue,
## quest targets and network actor slots remain intact. At most two model
## instances mount per tick. Two independent resource paths may load on a
## sufficiently resourced desktop; constrained platforms retain one.
const GROUP:=&"streaming_npc_visual"
const POINT_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const INTERACTION_PIN:=32.0
const PIN_KEEP:=40.0
const REQUESTS:=1
const DESKTOP_REQUESTS:=2
const REQUEST_CORES:=8
const REQUEST_AVAILABLE_BYTES:=4*1024*1024*1024
const REQUEST_BUDGET_POLL:=2.0
const FINE:=preload("res://scripts/visual/how_fine.gd")
const MOUNTS:=2
const CHEF_ALT:="res://assets/models/folk/cat_honey.glb"
const RELEASES:=4
const POLL:=0.20
const WAKE_PAD:=45.0
const RELEASE_PAD:=85.0
var requests:Dictionary={}
var survey:Array=[]
var chef_alt_survey:Array=[]
var until:=0.0
var mounted:=0
var released:=0
var failed:Dictionary={} # path -> wall-clock retry deadline
var request_limit:=REQUESTS
var _budget_left:=0.0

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
	for path:String in _lease_owners.keys():
		if is_instance_valid(_lease_owner(path)):continue
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status==ResourceLoader.THREAD_LOAD_LOADED or status==ResourceLoader.THREAD_LOAD_FAILED:
			ResourceLoader.load_threaded_get(path)
		_lease_owners.erase(path)
	if _lease_owners.is_empty():
		var callback:=_collect_orphan_leases.bind(tree)
		if tree.process_frame.is_connected(callback):tree.process_frame.disconnect(callback)

# Normal Main replacement remains non-blocking and can transfer a lease.
# At final SceneTree root exit there can be no future frame or adopter:
# consume exactly our outstanding engine requests before ObjectDB teardown.
static func _finish_tree_leases()->void:
	for path:String in _lease_owners.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
		_lease_owners.erase(path)

static func _watch_leases(tree:SceneTree)->void:
	if tree==null or _lease_owners.is_empty():return
	var callback:=_collect_orphan_leases.bind(tree)
	if not tree.process_frame.is_connected(callback):tree.process_frame.connect(callback)
	if not tree.root.tree_exiting.is_connected(_finish_tree_leases):
		tree.root.tree_exiting.connect(_finish_tree_leases,CONNECT_ONE_SHOT)

func _close_host()->void:
	# No blocking get on a departing Main; the persistent tree heartbeat
	# drains or transfers the genuine lease after this scene is gone.
	_closed=true
	for path:String in requests.keys():
		if _lease_owner(path)==self:_lease_owners[path]=null
	requests.clear()
	survey.clear()
	chef_alt_survey.clear()

func _bind_host(host)->bool:
	if _closed:return false
	var id:int=host.get_instance_id()
	if _bound_host_id==0:
		_bound_host_id=id
		host.tree_exiting.connect(_close_host,CONNECT_ONE_SHOT)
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

static func reach(actor:Npc,buffer:float)->float:
	return maxf(135.0,actor.height*75.0)+buffer

static func distance_at(actor:Npc,eyes:PackedVector3Array)->float:
	var best:=INF
	for eye:Vector3 in eyes:
		best=minf(best,eye.distance_squared_to(actor.global_position))
	return sqrt(best)

# Near actors retain a gameplay lease for their physical body, dialogue,
# and safe reactions; farther visual leases belong only to actual views.
static func wanted(actor:Npc,pets:PackedVector3Array,views:Array[Camera3D],resident:bool)->bool:
	if actor.hidden_for_player:return false
	if actor.role=="herder" and not actor.puppet:
		var grove=actor.extra.get("grove")
		if is_instance_valid(grove) and not grove.guard_ready(grove.guard_region(actor)):return false
	for eye:Vector3 in pets:
		if eye.distance_squared_to(actor.global_position)<pow(PIN_KEEP if resident else INTERACTION_PIN,2.):return true
	if actor.extra.has("opening_story_target") and not pets.is_empty():return true
	var radius:=maxf(2.,actor.height*1.6)+(18.0 if resident else 8.0)
	return POINT_INTEREST.any_view(views,actor.global_position+Vector3.UP*actor.height*.5,radius,reach(actor,RELEASE_PAD if resident else WAKE_PAD))

func tick(host,dt:float,force:=false)->void:
	if not is_instance_valid(host) or not host.is_inside_tree() or not _bind_host(host):return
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
	until-=dt
	if force or until<=0.0:
		until=POLL
		survey=[]
		chef_alt_survey=[]
		var removed:=0
		for item in host.get_tree().get_nodes_in_group(GROUP):
			if not item is Npc or not item.stream_visual:continue
			var n:=item as Npc
			var away:=distance_at(n,eyes)
			if n.has_visual():
				if removed<RELEASES and not wanted(n,pets,views,true) and n.can_release_visual():
					n.release_visual()
					released+=1;removed+=1
				elif not eyes.is_empty() and n.chef_alt_wanted() and wanted(n,pets,views,true):
					chef_alt_survey.append([n,away])
			elif not eyes.is_empty() and wanted(n,pets,views,false):
				survey.append([n,away])
		survey.sort_custom(func(a,b):return a[1]<b[1])
		chef_alt_survey.sort_custom(func(a,b):return a[1]<b[1])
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
		if count>=MOUNTS and not eyes.is_empty():continue
		var resource:=ResourceLoader.load_threaded_get(path) as PackedScene
		_forget_request(path)
		if resource==null:
			failed[path]=Time.get_ticks_msec()+10000;continue
		for row in survey:
			var n:Npc=row[0]
			if count>=MOUNTS:break
			if not is_instance_valid(n) or n.has_visual() or n.hidden_for_player or n.visual_path()!=path:continue
			if eyes.is_empty() or not wanted(n,pets,views,false):continue
			n.mount_visual(resource);count+=1;mounted+=1
		if path==CHEF_ALT:
			count+=_install_chef_alts(resource,pets,views,MOUNTS-count)
		# No resource stored here; instances share actual imported resources
		# while any are alive. Cache hits use ResourceLoader's own weak cache.
	if count>=MOUNTS or eyes.is_empty():return
	for row in survey:
		var n:Npc=row[0]
		if not is_instance_valid(n) or n.has_visual() or n.hidden_for_player:continue
		if not wanted(n,pets,views,false):continue
		var path:=n.visual_path()
		if not n.authentic_visual_available():
			n.mount_visual(null);mounted+=1;count+=1
		elif failed.has(path) and Time.get_ticks_msec()<int(failed[path]):
			continue
		elif requests.has(path):
			continue
		elif _lease_owners.has(path):
			if requests.size()<request_limit:_begin_request(path,host.get_tree())
		elif ResourceLoader.has_cached(path):
			var resource:=ResourceLoader.load(path,"PackedScene") as PackedScene
			if resource!=null:n.mount_visual(resource);mounted+=1;count+=1
		elif requests.size()<request_limit:
			_begin_request(path,host.get_tree())
		if count>=MOUNTS:break
	# Low-priority dependency: only after the ordinary visible demand scan.
	# Uses the same adaptive request cap and shared orphan lease lifecycle.
	if count<MOUNTS and not eyes.is_empty() and not chef_alt_survey.is_empty():
		_request_chef_alt(host,pets,views,MOUNTS-count)

func _chef_alt_needed(n:Npc,pets:PackedVector3Array,views:Array[Camera3D])->bool:
	return is_instance_valid(n) and n.chef_alt_wanted() and wanted(n,pets,views,true)

func _install_chef_alts(bundle:PackedScene,pets:PackedVector3Array,views:Array[Camera3D],limit:int)->int:
	var installed:=0
	for row in chef_alt_survey:
		if installed>=limit:break
		var n:Npc=row[0]
		if not _chef_alt_needed(n,pets,views):continue
		n.mount_chef_alt(bundle)
		if is_instance_valid(n.alt):installed+=1
	return installed

func _request_chef_alt(host,pets:PackedVector3Array,views:Array[Camera3D],limit:int)->void:
	if not chef_alt_survey.any(func(row):return _chef_alt_needed(row[0],pets,views)):return
	if failed.has(CHEF_ALT) and Time.get_ticks_msec()<int(failed[CHEF_ALT]):return
	if requests.has(CHEF_ALT):return
	if _lease_owners.has(CHEF_ALT):
		if requests.size()<request_limit:_begin_request(CHEF_ALT,host.get_tree())
	elif ResourceLoader.has_cached(CHEF_ALT):
		var resource:=ResourceLoader.load(CHEF_ALT,"PackedScene") as PackedScene
		if resource!=null:_install_chef_alts(resource,pets,views,limit)
	elif requests.size()<request_limit:
		_begin_request(CHEF_ALT,host.get_tree())

func report(host)->Dictionary:
	var r:={"resident":0,"logical":0,"mounted":mounted,"released":released,"pending":requests.size(),"request_limit":request_limit,"failed":failed.keys()}
	for n in host.get_tree().get_nodes_in_group(GROUP):
		if not n is Npc:continue
		r.logical+=1
		if n.has_visual():r.resident+=1
	return r
