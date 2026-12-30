extends Node3D
## Unnamed scenic patrol crews on the rebuilt public roads. No new pavement,
## no physics obstacles, no NPC/shop identity, no damage or economy hooks.
## Native collision support is checked before either crew is admitted.
const WHEELS = preload("res://scripts/visual/honey_wagon_wheels.gd")
const LENGTH := 2.24
const LEAD := 1.85
const PACE := 1.16
const RADIUS := 42.0
const NEAR := 36.0
var key:String
var city:Node3D
var center:Vector3
var line:Array
var route_radius:=1.15
var route_rejected:=false
var raw:=PackedVector3Array()
var scan_index:=0
var scan_box:BoxShape3D
var points := PackedVector3Array()
var lengths := PackedFloat32Array()
var ups := PackedVector3Array()
var choice := -1
var wagon_root:Node3D
var draft:Node3D
var driver:Node3D
var wheel_motion:Node3D
var draft_anim:AnimationPlayer
var ropes:Array[MeshInstance3D]=[]
var active:=false
var running:=false
var yielding:=false
var s:=0.
var pause:=0.
var scan:=0.
var retry:=0.
var net_valid:=false
var net_row:Array=[]
var net_s:=0.

static func install(high:Node3D, city_region:bool)->Node3D:
	if not city_region:return null # The pass failed its native clearance survey.
	var lane:=new()
	lane.key="city_road_patrol" if city_region else "saddle_road_patrol"
	lane.name="CityRoadPatrol" if city_region else "SaddleRoadPatrol"
	lane.city=high.get_node_or_null("Three Lantern City") if city_region else null
	lane.line=[Vector3(117.893707275391,47.7000007629395,-337.390502929688),Vector3(115.518707275391,47.9137496948242,-336.963012695312),Vector3(113.143707275391,48.127498626709,-336.535522460938),Vector3(110.768707275391,48.3412475585938,-336.108001708984),Vector3(108.393707275391,48.5550003051758,-335.680511474609),Vector3(106.125,48.6749992370605,-335.600006103516),Vector3(103.75,48.7700004577637,-335.600006103516),Vector3(101.375,48.8649978637695,-335.600006103516),Vector3(99,48.9599990844727,-335.600006103516),Vector3(97.0224151611328,49,-335.930694580078),Vector3(95.0274124145508,49,-336.548187255859),Vector3(93.0324096679688,49,-337.165679931641),Vector3(91.0374145507812,49,-337.783172607422),Vector3(88.9550476074219,49.0175018310547,-338.456176757812),Vector3(86.6750411987305,49.064998626709,-339.239929199219),Vector3(84.3950424194336,49.1124992370605,-340.023651123047),Vector3(82.1150436401367,49.1599998474121,-340.807403564453)] if city_region else []
	lane.route_radius=1.15 if city_region else 1.15
	lane.center=lane.line[0].lerp(lane.line.back(),.5)
	lane.add_to_group(&"lan_police_state")
	high.add_child(lane)
	return lane

static func capsule(line:Array, radius:float)->PackedVector3Array:
	var pts:=PackedVector3Array()
	for i in line.size():
		var p:Vector3=line[i]
		var t:Vector3=line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		t.y=0; t=t.normalized()
		pts.append(p+Vector3.UP.cross(t)*radius)
	var end:Vector3=line.back(); var d:Vector3=end-line[-2]; d.y=0;d=d.normalized()
	for j in range(1,13):
		var a:=PI*float(j)/12.;pts.append(end+radius*(Vector3.UP.cross(d)*cos(a)+d*sin(a)))
	for i in range(line.size()-2,-1,-1):
		var p:Vector3=line[i];var t:Vector3=line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		t.y=0;t=t.normalized();pts.append(p-Vector3.UP.cross(t)*radius)
	var start:Vector3=line[0];d=line[1]-start;d.y=0;d=d.normalized()
	for j in range(1,12):
		var a:=PI*float(j)/12.;pts.append(start-radius*(Vector3.UP.cross(d)*cos(a)+d*sin(a)))
	var dense:=PackedVector3Array()
	for i in pts.size():
		var a:Vector3=pts[i];var b:Vector3=pts[(i+1)%pts.size()];var n:=maxi(1,ceili(a.distance_to(b)/.4))
		for j in n:dense.append(a.lerp(b,float(j)/n))
	return dense


func ground(p:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.15,p-Vector3.UP*1.55,1)
	q.collide_with_bodies=true;q.collide_with_areas=false
	return get_world_3d().direct_space_state.intersect_ray(q)

# Native exact geometry, bounded to 12 footprint probes per physics tick.
# Do not force either cart onto a changed/blocked road after a world rebuild.
func _reject()->bool:
	route_rejected=true;raw.clear();points.clear();ups.clear();lengths.clear()
	return false

func _choose(wanted:=-1)->bool:
	if choice>=0:return wanted<=0
	if wanted>0 or route_rejected or (is_instance_valid(city) and not city.is_resident()):return false
	if raw.is_empty():
		raw=capsule(line,route_radius);scan_index=0;points.clear();ups.clear()
		scan_box=BoxShape3D.new();scan_box.size=Vector3(1.24,1.39,LENGTH)
	var world:=get_world_3d().direct_space_state
	for i in range(scan_index,mini(scan_index+12,raw.size())):
		var p:=raw[i];var dir:Vector3=raw[(i+1)%raw.size()]-raw[posmod(i-1,raw.size())];dir.y=0;dir=dir.normalized()
		var side:=Vector3.UP.cross(dir);var mid:=ground(p)
		if mid.is_empty() or mid.normal.y<.94:return _reject()
		var base:Vector3=mid.position
		for d in [dir*1.12+side*.63,dir*1.12-side*.63,-dir*1.12+side*.63,-dir*1.12-side*.63,dir*.72,-dir*.72]:
			var h:=ground(p+d)
			if h.is_empty() or absf(h.position.y-base.y)>.38 or h.normal.y<.93:return _reject()
		var normal:Vector3=mid.normal;var f:Vector3=(dir-normal*dir.dot(normal)).normalized();var right:Vector3=normal.cross(f).normalized()
		var q:=PhysicsShapeQueryParameters3D.new();q.shape=scan_box;q.transform=Transform3D(Basis(right,normal,f),base+normal*.91);q.collision_mask=1;q.collide_with_areas=false
		for hit in world.intersect_shape(q,12):
			if hit.collider is StaticBody3D:return _reject()
		points.append(base);ups.append(normal)
	scan_index=points.size()
	if scan_index<raw.size():return false
	lengths.clear();lengths.append(0.)
	for i in points.size():lengths.append(lengths[-1]+points[i].distance_to(points[(i+1)%points.size()]))
	choice=0;raw.clear()
	return true

func total()->float:return 0. if lengths.is_empty() else lengths[-1]
func at(distance:float)->Vector3:
	var d:=fposmod(distance,total())
	var i:=clampi(lengths.bsearch(d,false)-1,0,points.size()-1)
	return points[i].lerp(points[(i+1)%points.size()],(d-lengths[i])/maxf(.0001,lengths[i+1]-lengths[i]))
func tangent(distance:float)->Vector3:
	return (at(distance+.24)-at(distance-.24)).normalized()
func up_at(distance:float)->Vector3:
	var d:=fposmod(distance,total())
	var i:=clampi(lengths.bsearch(d,false)-1,0,points.size()-1)
	return ups[i].lerp(ups[(i+1)%points.size()],(d-lengths[i])/maxf(.0001,lengths[i+1]-lengths[i])).normalized()

func actor(model:String,size:float)->Node3D:
	var scene:=load("res://assets/models/folk/%s.glb"%model) as PackedScene
	if scene==null:return null
	var a:=scene.instantiate() as Node3D;a.scale=Vector3.ONE*size
	for m:MeshInstance3D in a.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(a)
	return a

func animation(a:Node3D)->AnimationPlayer:
	var found:=a.find_children("*","AnimationPlayer",true,false)
	return found[0] as AnimationPlayer if not found.is_empty() else null

func wake()->void:
	if active or choice<0:return
	wagon_root=Node3D.new();wagon_root.name="RoadPoliceWagon";add_child(wagon_root)
	var kit:=Kit.place(wagon_root,"honey_wagon",Vector3.ZERO,0.,LENGTH)
	if kit==null:sleep();return
	wheel_motion=WHEELS.configure(kit)
	draft=actor("yak",.86);driver=actor("badger",.72)
	if draft==null or driver==null:
		if is_instance_valid(driver):driver.queue_free()
		sleep();return
	draft.name="RoadPatrolMule";driver.name="RoadPatrolConstable"
	draft_anim=animation(draft)
	driver.reparent(wagon_root,false);driver.position=Vector3(-LENGTH*.18,LENGTH*.24,0);driver.rotation.y=-PI*.5
	var seat:=animation(driver)
	if seat:
		var pose:=&"sit" if seat.has_animation(&"sit") else &"crouch"
		if seat.has_animation(pose):seat.play(pose);seat.seek(seat.get_animation(pose).length*.52,true);seat.pause()
	for i in 2:
		var rope:=MeshInstance3D.new();var m:=CylinderMesh.new();m.top_radius=.028;m.bottom_radius=.028;m.height=1.;m.material=Mats.dark_wood();rope.mesh=m;add_child(rope);ropes.append(rope)
	active=true;running=true;yielding=false;pause=0.;s=0.
	place()
	if is_instance_valid(wheel_motion):wheel_motion.reset_motion()

func sleep()->void:
	active=false;running=false
	for n in [wagon_root,draft]+ropes:
		if is_instance_valid(n):remove_child(n);n.queue_free()
	wagon_root=null;draft=null;driver=null;wheel_motion=null;draft_anim=null;ropes.clear()

func place()->void:
	if not active:return
	var f:=tangent(s);var side:=f.cross(up_at(s)).normalized();var up:=side.cross(f).normalized()
	wagon_root.global_transform=Transform3D(Basis(-f,up,-side),at(s))
	if is_instance_valid(wheel_motion):wheel_motion.update_roll()
	var d:=tangent(s+LEAD);var dcross:=up_at(s+LEAD).cross(d).normalized();var du:=d.cross(dcross).normalized()
	draft.global_transform=Transform3D(Basis(dcross,du,d).scaled(Vector3.ONE*.86),at(s+LEAD))
	if draft_anim:
		var wanted:=&"walk" if running and not yielding and draft_anim.has_animation(&"walk") else &"idle"
		if draft_anim.has_animation(wanted) and (draft_anim.current_animation!=wanted or not draft_anim.is_playing()):draft_anim.play(wanted,.15)
	for i in ropes.size():
		var off:float=(i-.5)*.66
		var a:=wagon_root.to_global(Vector3(-LENGTH*.44,.31,off))
		var b:=draft.to_global(Vector3(off*.45,.32,-.35))
		var r:=ropes[i];r.global_position=(a+b)*.5
		var axis:Vector3=(b-a).normalized();var across:=axis.cross(Vector3.UP).normalized()
		r.global_basis=Basis(across,axis*a.distance_to(b),across.cross(axis).normalized())

func nearby(main:Node, radius:float)->bool:
	for pet in main.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and pet.global_position.distance_to(center)<radius:return true
	return false
func _yield_to_people(main:Node)->bool:
	var ahead:=at(s+LEAD+1.3)
	for pet in main.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and pet.global_position.distance_to(ahead)<1.55:return true
	return false

func _physics_process(dt:float)->void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main==null or not main.is_playing():return
	if main.guest:
		retry=maxf(0.,retry-dt)
		if not net_row.is_empty() and not active and not route_rejected:
			if _choose(int(net_row[3])):apply_police_network_state(net_row)
		if active and net_valid:
			var delta:=wrapf(net_s-s,-total()*.5,total()*.5)
			s=fposmod(s+delta*minf(1.,dt*12.),total());place()
		return
	scan-=dt;retry=maxf(0.,retry-dt)
	if scan<=0.:
		scan=.40
		if active and not nearby(main,RADIUS):sleep()
		elif not active and not nearby(main,RADIUS) and route_rejected:
			route_rejected=false
	if not active:
		if nearby(main,NEAR) and not route_rejected and _choose():wake()
		if not active:return
	yielding=running and _yield_to_people(main)
	if running:
		if not yielding:
			s+=dt*PACE
			if s>=total():s=fposmod(s,total());running=false;pause=2.2
	else:
		pause-=dt
		if pause<=0.:running=true
	place()

func police_network_key()->String:return key
func police_network_anchor()->Vector3:return center
func police_network_state()->Array:return [active,s,running and not yielding,choice]
func apply_police_network_state(row:Array)->void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main==null or not main.guest or row.size()!=4 or not row[0] is bool or not row[2] is bool:return
	if not row[0]:clear_police_network_state();return
	if not (row[1] is int or row[1] is float) or not is_finite(float(row[1])) or not row[3] is int or row[3]<0 or row[3]!=0:return
	if not active:
		net_row=row.duplicate()
		if choice!=int(row[3]):return
		wake()
	if not active or choice!=row[3]:return
	var target:=fposmod(float(row[1]),total())
	if not net_valid or absf(wrapf(target-s,-total()*.5,total()*.5))>4.:
		s=target;place()
		if is_instance_valid(wheel_motion):wheel_motion.reset_motion()
	net_s=target;running=row[2];yielding=false;net_valid=true;net_row=[]
func clear_police_network_state()->void:
	net_valid=false;net_row=[]
	if active:sleep()
