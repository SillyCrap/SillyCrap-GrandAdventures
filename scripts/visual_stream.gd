extends RefCounted
## Real imported visual leases. The CharacterBody, names, routines, dialogue,
## quest targets and network actor slots remain intact. One pending resource
## path and at most two model instances per tick, independent of platform.
const GROUP:=&"streaming_npc_visual"
const POINT_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const INTERACTION_PIN:=32.0
const PIN_KEEP:=40.0
const REQUESTS:=1
const MOUNTS:=2
const RELEASES:=4
const POLL:=0.20
const WAKE_PAD:=45.0
const RELEASE_PAD:=85.0
var requests:Dictionary={}
var survey:Array=[]
var until:=0.0
var mounted:=0
var released:=0
var failed:Dictionary={} # path -> wall-clock retry deadline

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
	if not is_instance_valid(host) or not host.is_inside_tree():return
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
		for pet in host.all_pets():
			if is_instance_valid(pet) and pet.visible:eyes.append(pet.global_position);pets.append(pet.global_position)
	var actual:Camera3D=host.get_viewport().get_camera_3d()
	if is_instance_valid(actual) and not eyes.is_empty():eyes.append(actual.global_position)
	until-=dt
	if force or until<=0.0:
		until=POLL
		survey=[]
		var removed:=0
		for item in host.get_tree().get_nodes_in_group(GROUP):
			if not item is Npc or not item.stream_visual:continue
			var n:=item as Npc
			var away:=distance_at(n,eyes)
			if n.has_visual():
				if removed<RELEASES and not wanted(n,pets,views,true) and n.can_release_visual():
					n.release_visual()
					released+=1;removed+=1
			elif not eyes.is_empty() and wanted(n,pets,views,false):
				survey.append([n,away])
		survey.sort_custom(func(a,b):return a[1]<b[1])
	# Treat the completion as a single lease on the loader, not a permanent
	# cache. Poll before get, never block the main frame on a pending request.
	var count:=0
	for path:String in requests.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			failed[path]=Time.get_ticks_msec()+10000
			requests.erase(path)
			continue
		var resource:=ResourceLoader.load_threaded_get(path) as PackedScene
		requests.erase(path)
		if resource==null:
			failed[path]=Time.get_ticks_msec()+10000;continue
		for row in survey:
			var n:Npc=row[0]
			if count>=MOUNTS:break
			if not is_instance_valid(n) or n.has_visual() or n.hidden_for_player or n.visual_path()!=path:continue
			if eyes.is_empty() or not wanted(n,pets,views,false):continue
			n.mount_visual(resource);count+=1;mounted+=1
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
		elif ResourceLoader.has_cached(path):
			var resource:=ResourceLoader.load(path,"PackedScene") as PackedScene
			if resource!=null:n.mount_visual(resource);mounted+=1;count+=1
		elif requests.size()<REQUESTS:
			var err:=ResourceLoader.load_threaded_request(path,"PackedScene",false)
			if err==OK:
				requests[path]=true;failed.erase(path)
			else:failed[path]=Time.get_ticks_msec()+10000
		if count>=MOUNTS:break

func report(host)->Dictionary:
	var r:={"resident":0,"logical":0,"mounted":mounted,"released":released,"pending":requests.size(),"failed":failed.keys()}
	for n in host.get_tree().get_nodes_in_group(GROUP):
		if not n is Npc:continue
		r.logical+=1
		if n.has_visual():r.resident+=1
	return r
