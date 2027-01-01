extends Node3D
class_name JuiGrove
## Seven original Lantern Town bush positions and independent regional leases.
## The original berries, art and powers remain the same; only local regional
## bushes/ordinary berries are materialized, and there is exactly one Ja-Wu.
const SPOTS := [Vector2(24.4, 38.0), Vector2(18.4, 32.0), Vector2(-26.0, 47.6), Vector2(20.0, 51.8), Vector2(-36.6, 50.0),
	Vector2(-6.6, -24.0), Vector2(-27.0, 60.8)]
const HEIGHT := 1.7
const GUARD := 4.5
const GUARD_Y:=2.4
const CHASE:=10.0
const POLL:=.35
const PIN:=72.0
const KEEP:=95.0
const VIEW:=140.0
const VIEW_KEEP:=165.0
const RELOCATE_INTEREST:=180.0
const HERMIT_PIN:=32.0
const ART:="res://assets/models/props/jui_bush.glb"
const PLAN:=preload("res://scripts/world/jui_regions.gd")
const INTEREST:=preload("res://scripts/world/sky_point_interest.gd")
const SOLID:=1|8

# Public legacy positions/handles stay in their original order. Main uses
# only these seven for the original random PowerUp locations.
var bushes:Array=[]
var nodes:Array=[]
var wind:=Vector3(1,0,.3).normalized()
var regions:Dictionary={}
var main
var _clock:=0.0
var _poll:=0.0
var _t:=0.0
var _serial:=0
var transfers:=0
var _lan_whack:Array=[]
var _lan_whack_at:=-INF


func build(terrain:Terrain)->JuiGrove:
	name="JuiGrove"
	for i in SPOTS.size():
		var sp:Vector2=SPOTS[i]
		var at:=Vector3(sp.x,terrain.ground_y(sp.x,sp.y)-.05,sp.y)
		bushes.append(at)
		var id:="lantern_%d"%i
		var body:=_body(at,id,i)
		add_child(body)
		nodes.append(body)
		regions[id]={"legacy":true,"center":at,"spec":[at],"points":[at],"bodies":[body],"guard":at+Vector3(1.5,.2,0),
			"approach":at+Vector3(1.5,.2,0),"landed":true,"visual":false,"retry":0.0,"wind":Vector3.ZERO}
	for row:Array in PLAN.SITES:
		regions[row[0]]={"legacy":false,"center":row[1],"approach":row[1],"spec":row[2],"berry_at":row[3],"guard":row[4],
			"points":[],"bodies":[],"landed":false,"visual":false,"retry":0.0,"wind":Vector3.ZERO,"berry":null,"berry_state":{}}
	return self

func activate(host)->void:
	main=host
	_poll=0.0

func _body(at:Vector3,id:String,i:int)->StaticBody3D:
	var b:=StaticBody3D.new()
	b.name="JuiBush_%s_%d"%[id,i]
	b.add_to_group("juibush")
	b.set_meta("grove_id",id)
	b.position=at
	var cs:=CollisionShape3D.new()
	var cyl:=CylinderShape3D.new();cyl.radius=.45;cyl.height=HEIGHT*.6
	cs.shape=cyl;cs.position.y=cyl.height*.5
	b.add_child(cs)
	return b

func _mount_art(b:StaticBody3D,index:int)->void:
	if b.has_node("JuiBushArt"):return
	var scene:=load(ART) as PackedScene if ResourceLoader.exists(ART) else null
	if scene==null:return
	var model:=scene.instantiate() as Node3D
	model.name="JuiBushArt"
	model.scale=Vector3.ONE*HEIGHT
	model.rotation.y=float(index)*1.9
	Anime.toonify(model)
	b.add_child(model)
	for g:GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false):
		g.visibility_range_end=VIEW
		g.visibility_range_end_margin=6.0
	b.set_meta("art_index",index)

func _release_art(b:StaticBody3D)->void:
	var m:=b.get_node_or_null("JuiBushArt")
	if is_instance_valid(m):b.remove_child(m);m.queue_free()

func _floor(at:Vector3,rise:=.88,drop:=.88)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*rise,at-Vector3.UP*drop,SOLID)
	var space:=get_world_3d().direct_space_state
	# An arriving player or passing NPC is not part of the authored floor.
	# Ignore only actors, never a real wall/roof/prop collision.
	var exclusions:Array[RID]=[]
	for attempt in 5:
		q.exclude=exclusions
		var h:=space.intersect_ray(q)
		if h.is_empty():return {}
		if h.collider is CharacterBody3D:
			exclusions.append(h.rid)
			continue
		if not h.collider is StaticBody3D or h.normal.y<.78:return {}
		return h
	return {}

# Validate real native support + clear standing footprint before any new
# body/berry comes into the scene. No cliff, roof, fence or unsupported art.
func _clear_at(at:Vector3,width:=1.2)->Vector3:
	var h:=_floor(at)
	if h.is_empty():return Vector3.INF
	for edge in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var other:=_floor(h.position+edge*width*.42+Vector3.UP*.02,.35,.35)
		if other.is_empty() or absf(other.position.y-h.position.y)>.19:return Vector3.INF
	var shape:=BoxShape3D.new();shape.size=Vector3(width,1.72,width)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape;query.collision_mask=SOLID
	query.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*.97)
	for overlap:Dictionary in get_world_3d().direct_space_state.intersect_shape(query,32):
		if not overlap.collider is CharacterBody3D:return Vector3.INF
	return h.position+Vector3.UP*.035

func _route_clear(a:Vector3,b:Vector3,width:=1.10)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/.75))
	for i in range(1,n+1):
		if not _clear_at(a.lerp(b,float(i)/n),width).is_finite():return false
	return true

func _survey(id:String)->bool:
	var row:Dictionary=regions[id]
	if row.legacy:
		# Old positions are untouched. Only a safe, local guard station is
		# surveyed; an unsafe legacy bush still exists with no forced guard.
		var at:Vector3=row.center
		for dir in [Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.LEFT]:
			var p:=_clear_at(at+dir*1.65,.92)
			if p.is_finite():
				row.guard=p;row.approach=p;row.landed=true;return true
		row.landed=false
		return false
	var approach:=_clear_at(row.approach)
	var guard:=_clear_at(row.guard,.92)
	var berry_at:=_clear_at(row.berry_at)
	if not approach.is_finite() or not guard.is_finite() or not berry_at.is_finite():
		if OS.get_environment("JUI_SURVEY_DEBUG")=="1":print("JUI SURVEY points ",id," ",approach," ",guard," ",berry_at)
		return false
	if not _route_clear(approach,guard) or not _route_clear(approach,berry_at):
		if OS.get_environment("JUI_SURVEY_DEBUG")=="1":print("JUI SURVEY route ",id)
		return false
	var points:Array=[]
	for raw:Vector3 in row.spec:
		var p:=_clear_at(raw,1.20)
		if not p.is_finite() or not _route_clear(approach,p):
			if OS.get_environment("JUI_SURVEY_DEBUG")=="1":print("JUI SURVEY bush ",id," raw ",raw," found ",p)
			return false
		if p.distance_to(berry_at)<1.65 or p.distance_to(guard)<1.65 or p.distance_to(approach)<2.0:return false
		for other:Vector3 in points:
			if p.distance_to(other)<1.8:return false
		points.append(p-Vector3.UP*.085)
	# Once the bushes exist, do not block the player/guard lane to the
	# berry point. A 1.10m actor has room past each .45m trunk collider.
	for p:Vector3 in points:
		for target in [guard,berry_at]:
			var delta:Vector3=target-approach;delta.y=0
			var offset:Vector3=p-approach;offset.y=0
			var t:=clampf(offset.dot(delta)/maxf(.001,delta.length_squared()),0.,1.)
			if offset.distance_to(delta*t)<1.1:return false
	row.approach=approach;row.guard=guard;row.berry_at=berry_at;row.points=points;row.landed=true
	return true

func _mount(id:String)->void:
	var row:Dictionary=regions[id]
	if row.visual:
		if row.legacy and not row.landed and _clock>=float(row.retry):
			if not _survey(id):row.retry=_clock+2.
		return
	if _clock<float(row.retry):return
	if not row.legacy:
		if not _survey(id):
			row.retry=_clock+2.0;return
		for i in row.points.size():
			var b:=_body(row.points[i],id,i)
			add_child(b);row.bodies.append(b)
	else:
		if not _survey(id):row.retry=_clock+2.
	for i in row.bodies.size():
		_mount_art(row.bodies[i],i if not row.legacy else nodes.find(row.bodies[i]))
	row.visual=true
	if not row.legacy and not main.guest:_mount_berry(id)

func _mount_berry(id:String)->void:
	var row:Dictionary=regions[id]
	if is_instance_valid(row.berry) or main.guest:return
	var pu=load("res://scripts/props/power_up.gd").new().build(row.berry_at,main)
	pu.name="JuiRegionalBerry_"+id
	pu.grove_id=id
	main.add_child(pu);main.powerups.append(pu);row.berry=pu
	var saved:Dictionary=row.berry_state
	if saved.is_empty():
		# First local approach: real wind carries in a single ordinary berry.
		pu.visible=false;pu.monitoring=false;pu.gone_until=pu.t-.1
	else:
		pu.taken=int(saved.get("taken",0))
		pu.eaten_plain=int(saved.get("plain",0))
		var ready_at:float=saved.get("ready_at",0.0)
		if saved.get("available",false):
			# Completed offscreen drop is still the same berry/power.
			pu.drop_here(row.berry_at,saved.get("kind",""))
		else:
			pu.visible=false;pu.monitoring=false
			pu.gone_until=pu.t+maxf(-.1,ready_at-_clock)
	row.berry_state={}

func _release_berry(row:Dictionary,record:=true)->void:
	var pu=row.berry
	if not is_instance_valid(pu):row.berry=null;return
	if record:
		row.berry_state={"available":pu.visible,"kind":pu.kind,"ready_at":_clock+maxf(0.,pu.gone_until-pu.t),"taken":pu.taken,"plain":pu.eaten_plain}
	main.powerups.erase(pu)
	pu.monitoring=false
	if pu.get_parent():pu.get_parent().remove_child(pu)
	pu.queue_free();row.berry=null

func _release(id:String)->void:
	var row:Dictionary=regions[id]
	if not row.visual:return
	for b:StaticBody3D in row.bodies:
		if not is_instance_valid(b):continue
		if row.legacy:_release_art(b)
		else:remove_child(b);b.queue_free()
	if not row.legacy:
		row.bodies.clear()
		_release_berry(row,not main.guest)
	row.visual=false

func _seats()->PackedVector3Array:
	var out:=PackedVector3Array()
	if not is_instance_valid(main) or not main.is_playing():return out
	for seat in main.players:
		if not seat.leaving and is_instance_valid(seat.pet) and not seat.pet.roster_dormant:
			out.append(seat.pet.global_position)
	# Include any actual active sidekick, but not unselected dormant actors.
	for p in main.all_pets():
		if is_instance_valid(p) and not p.roster_dormant and p.visible and not out.has(p.global_position):out.append(p.global_position)
	return out

func _near(eyes:PackedVector3Array,at:Vector3,reach:float,max_y:=25.0)->bool:
	for eye:Vector3 in eyes:
		if absf(eye.y-at.y)<=max_y and eye.distance_squared_to(at)<=reach*reach:return true
	return false

func _wanted(row:Dictionary,eyes:PackedVector3Array,views:Array[Camera3D])->bool:
	var resident:bool=row.visual
	return _near(eyes,row.center,KEEP if resident else PIN) or INTEREST.any_view(views,row.center+Vector3.UP,.0+12.0,VIEW_KEEP if resident else VIEW)

func _seen_at(at:Vector3,eyes:PackedVector3Array,views:Array[Camera3D])->bool:
	# Never change the hermit's location within interactions or potentially
	# visible ranges of ANY local camera, not just Player 1.
	for seat in main.players:
		# Host has no remote camera orientation. Treat its full potential
		# model draw sphere as visible, never move across a remote view.
		if seat.remote and is_instance_valid(seat.pet) and seat.pet.global_position.distance_to(at)<155.:return true
	return _near(eyes,at,HERMIT_PIN,12.) or INTEREST.any_view(views,at+Vector3.UP*.7,8.,153.)

func _choose_hermit_region(h,eyes:PackedVector3Array,views:Array[Camera3D])->void:
	if main.guest or eyes.is_empty() or h.puppet or h.hidden_for_player:return
	var was:String=h.extra.get("grove_region","lantern_0")
	if not regions.has(was):was="lantern_0"
	if _seen_at(h.global_position,eyes,views) or _near(eyes,regions[was].center,30.,12.):return
	if h.state in ["flung","down","play","listen"] or h.power!="" or h.listening_to!=null:return
	var foe=h.extra.get("foe")
	if is_instance_valid(foe) and guarded(foe.global_position,was):return
	if h.clock<h.extra.get("next_whack",0.0)-.9:return
	var best:=""
	var d_best:=RELOCATE_INTEREST
	for id:String in regions:
		var row:Dictionary=regions[id]
		for eye:Vector3 in eyes:
			if absf(eye.y-row.center.y)>20.:continue
			var d:=eye.distance_to(row.center)
			if d<d_best:
				d_best=d;best=id
	if best.is_empty() or best==was:return
	var dest:Vector3=regions[best].guard
	# Destination is a literal surveyed pose, or the old bush's local
	# approach. Logical travel can occur before destination collision is
	# leased, but the rig stays absent until native local support exists.
	if _seen_at(dest,eyes,views):return
	if h.has_visual():
		if not h.can_release_visual():return
		h.release_visual()
	h.extra.erase("foe");h.extra.erase("chase_until");h.extra.erase("tend_until")
	h.extra.erase("seek");h.extra.erase("stuck_at");h.extra.erase("stuck_check")
	h.extra["bush_i"]=0
	h.extra["grove_region"]=best
	h.home=dest;h.target=dest;h.global_position=dest+Vector3.UP*.05;h.velocity=Vector3.ZERO
	h.state="idle";transfers+=1

var _threaded_grove_physics:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))

func _physics_process(dt:float)->void:
	if _threaded_grove_physics and is_instance_valid(main) and main.is_playing():_region_poll(dt)

func _region_poll(dt:float)->void:
	_poll-=dt
	if _poll<=0. and not main.guest:
		_poll=POLL
		var eyes:=_seats()
		var views:=INTEREST.cameras(main)
		for id:String in regions:
			var row:Dictionary=regions[id]
			if _wanted(row,eyes,views) or _remote_view_wanted(row):
				_mount(id)
				row.wind=Wind.at(row.center)
				if not row.legacy and row.visual:
					if not is_instance_valid(row.berry):_mount_berry(id)
			else:_release(id)
		var h=main.folk.by_name.get("Ja-Wu") if is_instance_valid(main.folk) else null
		if is_instance_valid(h):
			_choose_hermit_region(h,eyes,views)
			var id:=guard_region(h)
			# Correct a cold logical station to its actual surveyed support
			# before ANY imported rig/collider can acquire a visual lease.
			if not main.guest and not h.puppet and not h.has_visual() and guard_ready(id):
				var at:=guard_station(id)
				if h.global_position.distance_to(at)>.35:
					h.global_position=at+Vector3.UP*.05;h.home=at;h.target=at;h.velocity=Vector3.ZERO
		wind=wind_at(Vector3.ZERO)

func _process(dt:float)->void:
	if not is_instance_valid(main) or not main.is_playing():return
	_clock+=dt;_t+=dt
	if not _threaded_grove_physics:_region_poll(dt)
	# Only real leased visuals move. Trunk physics stays stationary/grounded.
	for row:Dictionary in regions.values():
		if not row.visual:continue
		var strength:=clampf((row.wind as Vector3).length()/3.,0.,1.)
		for b:StaticBody3D in row.bodies:
			var m:=b.get_node_or_null("JuiBushArt")
			if not is_instance_valid(m):continue
			var i:int=b.get_meta("art_index",0)
			var since:=_t-float(b.get_meta("gust",-99.))
			var shake:=sin(since*18.)*.12*exp(-since*2.5) if since<2. else 0.
			m.rotation.z=sin(_t*1.3+i)*.025*strength+shake
			m.rotation.x=sin(_t*1.7+i*2.)*.02*strength

func wind_at(at:Vector3)->Vector3:
	var local:=Wind.at(at)
	return local.normalized() if local.length_squared()>.0001 else Vector3(1,0,.3).normalized()

# Returns the closest bush on the same real elevation. The old "legacy"
# selector preserves all existing berry origins and local thief-cat behavior.
func nearest(at:Vector3,only:="")->Array:
	var best=null;var bd:=INF
	for id:String in regions:
		var row:Dictionary=regions[id]
		if not only.is_empty() and not (id==only or only=="legacy" and row.legacy):continue
		for b:Vector3 in row.points:
			if absf(b.y-at.y)>GUARD_Y:continue
			var d:=Vector2(b.x-at.x,b.z-at.z).length()
			if d<bd:bd=d;best=b
	return [best,bd]

func guarded(at:Vector3,only:="")->bool:
	return nearest(at,only)[1]<GUARD

func guard_region(h)->String:
	return h.extra.get("grove_region","lantern_0")

func guard_ready(id:String)->bool:
	return regions.has(id) and regions[id].visual and regions[id].landed

func guard_station(id:String)->Vector3:
	return regions[id].guard if regions.has(id) else Vector3.INF

func guard_points(id:String)->Array:
	if not guard_ready(id):return []
	var row:Dictionary=regions[id]
	return [row.guard,row.approach]

# Same patch/height and short, supported unobstructed chase. No horizontal
# shortcut across an unseen cliff or another floor/town.
func local_chase(h,foe,id:String,leaving:=false)->bool:
	if not guard_ready(id) or not is_instance_valid(foe):return false
	var at:Vector3=foe.global_position
	var origin:Vector3=h.global_position
	if absf(at.y-origin.y)>GUARD_Y or origin.distance_to(at)>CHASE:return false
	var near:=nearest(at,id)
	if near[0]==null or near[1]>(GUARD+3. if leaving else GUARD):return false
	var space:=get_world_3d().direct_space_state
	var excludes:Array[RID]=[h.get_rid()]
	if foe is CollisionObject3D:excludes.append(foe.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(origin+Vector3.UP*.55,at+Vector3.UP*.55,SOLID,excludes)
	if not space.intersect_ray(ray).is_empty():return false
	var toward:Vector3=(at-origin).slide(Vector3.UP)
	var step:=origin+toward.limit_length(1.2)
	var support:=_floor(step,.55,.60)
	return not support.is_empty()

func safe_step(h,toward:Vector3)->bool:
	var step:Vector3=h.global_position+toward.slide(Vector3.UP).limit_length(.9)
	if _floor(step,.55,.60).is_empty():return false
	var ray:=PhysicsRayQueryParameters3D.create(h.global_position+Vector3.UP*.55,step+Vector3.UP*.55,SOLID,[h.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func gust(bush:Vector3)->void:
	for row:Dictionary in regions.values():
		if not row.visual:continue
		for b:StaticBody3D in row.bodies:
			if b.global_position.distance_to(bush)<.5:
				b.set_meta("gust",_t)
				Sfx.play("whoosh",bush+Vector3.UP,-10.,randf_range(.8,1.1))
				return

## Authentic original berry art (used by legacy, regional and cats).
static func berry_model(size := .3)->Node3D:
	var path:="res://assets/models/props/jui_berry.glb"
	if ResourceLoader.exists(path):
		var m:Node3D=(load(path) as PackedScene).instantiate()
		m.scale=Vector3.ONE*size
		Anime.toonify(m)
		return m
	var mi:=MeshInstance3D.new();var sm:=SphereMesh.new();sm.radius=size*.4;sm.height=size*.8
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.75,.15,.12);sm.material=mat
	mi.mesh=sm
	return mi

# Host cannot see a remote camera; admit only the same finite skyline sphere
# near the real remote player and overlapping elevation band. No whole-map lease.
func _remote_view_wanted(row:Dictionary)->bool:
	var reach:=VIEW_KEEP if row.visual else VIEW
	for pl in main.players:
		if pl.remote and not pl.leaving and is_instance_valid(pl.pet):
			var p:Vector3=pl.pet.global_position
			if absf(p.y-row.center.y)<=32. and p.distance_squared_to(row.center)<=reach*reach:return true
	return false

func lan_grove_rows(focus:Vector3)->Array:
	var out:Array=[]
	for id:String in regions:
		var row:Dictionary=regions[id]
		if not row.visual or absf(focus.y-row.center.y)>32. or focus.distance_to(row.center)>VIEW_KEEP:continue
		# Exact host survey positions; authored legacy positions already exist.
		var points:PackedVector3Array=[]
		var shake:PackedFloat32Array=[]
		for b:StaticBody3D in row.bodies:
			if not is_instance_valid(b):continue
			points.append(b.global_position)
			shake.append(clampf(_t-float(b.get_meta("gust",-99.)),0.,3.))
		out.append(["g",id,points,row.wind,shake])
	if not _lan_whack.is_empty() and _clock-_lan_whack_at<=1.0 and focus.distance_to(_lan_whack[3])<55.:
		out.append(_lan_whack.duplicate())
	return out

func record_lan_whack(foe:Node3D)->void:
	if not is_instance_valid(main) or main.guest or not main.is_playing() or not foe is Pet or foe.puppet:return
	_lan_whack=["h",Time.get_ticks_usec(),foe.char_name,foe.global_position]
	_lan_whack_at=_clock

func apply_lan_layout(rows:Dictionary)->void:
	if not is_instance_valid(main) or not main.guest:return
	for id:String in regions:
		var row:Dictionary=regions[id]
		# If an already-running local scene became a guest, remove its
		# previous authoritative berry before accepting presentation leases.
		if not row.legacy and is_instance_valid(row.berry):_release_berry(row,false)
		if not rows.has(id):
			_release(id)
			continue
		var sample:Array=rows[id]
		var locations:PackedVector3Array=sample[2]
		if locations.size()!=row.spec.size():continue
		# Remote view consumes original host-supported geometry, never
		# recomputes or collides with a guest-local regional placement.
		var acceptable:=true
		for i in locations.size():
			if not locations[i].is_finite() or locations[i].distance_to(row.spec[i])>2.:acceptable=false;break
		if not acceptable:continue
		if not row.visual:
			if not row.legacy:
				for i in locations.size():
					var b:=_body(to_local(locations[i]),id,i)
					b.collision_layer=0;b.collision_mask=0
					add_child(b);row.bodies.append(b)
				row.points.assign(Array(locations))
			for i in row.bodies.size():
				var b:StaticBody3D=row.bodies[i]
				_mount_art(b,i if not row.legacy else nodes.find(b))
			row.visual=true
		row.wind=sample[3]
		for i in row.bodies.size():
			var b:StaticBody3D=row.bodies[i]
			b.set_meta("gust",_t-float(sample[4][i]))
