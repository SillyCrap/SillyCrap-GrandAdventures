extends RefCounted
## Hide-and-seek uses the real three Lantern rat kids and existing market
## stalls. A route must have a walkable collision-supported corridor, room
## for an ordinary playable body, and an actual obscuring market stall.
const KIDS := ["Tiny","Bean","Dot"]
# Real collision-surveyed approach polylines around these existing stalls.
# Separate districts prevent stacking children at one hiding place.
const CANDIDATES := [
	[
		["soup",[Vector2(.5,52.5),Vector2(-4,52.5),Vector2(-4,46.5),Vector2(-6.5,46.5),Vector2(-6.5,48.5)]],
		["bits",[Vector2(.5,52.5),Vector2(5,52.5),Vector2(5,52),Vector2(5.5,52),Vector2(5.5,48.5),Vector2(7.5,48.5),Vector2(7.5,49.5)]],
		["bits",[Vector2(.5,52.5),Vector2(3,52.5),Vector2(3,56.5),Vector2(5,56.5),Vector2(5,55.5),Vector2(6.5,55.5),Vector2(6.5,54.5),Vector2(7.5,54.5),Vector2(7.5,53.5)]],
	],
	[
		["song",[Vector2(.5,52.5),Vector2(5,52.5),Vector2(5,52),Vector2(5.5,52),Vector2(5.5,48.5),Vector2(6,48.5),Vector2(6,46.5),Vector2(8,46.5),Vector2(8,42.5)]],
		["song",[Vector2(.5,52.5),Vector2(5,52.5),Vector2(5,52),Vector2(5.5,52),Vector2(5.5,48.5),Vector2(6,48.5),Vector2(6,46.5),Vector2(8,46.5),Vector2(8,43.5)]],
	],
	[
		["milk",[Vector2(.5,52.5),Vector2(4.5,52.5),Vector2(4.5,37.5),Vector2(5.5,37.5),Vector2(5.5,36.5),Vector2(7.5,36.5),Vector2(7.5,35.5)]],
		["gloves",[Vector2(.5,52.5),Vector2(-3.5,52.5),Vector2(-3.5,44.5),Vector2(-4,44.5),Vector2(-4,37.5),Vector2(-4.5,37.5),Vector2(-4.5,35.5),Vector2(-6,35.5),Vector2(-6,33)]],
		["tea",[Vector2(.5,52.5),Vector2(.5,22),Vector2(8,22),Vector2(8,24)]],
	],
]
const LAND:=preload("res://scripts/world/lantern_land.gd")
const HUB:=Vector2(.5,52.5)
const REACH:=1.65

static func _static_ray(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	var excluded:Array[RID]=[]
	for attempt in 16:
		q.exclude=excluded
		var hit:=space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is CharacterBody3D:return hit
		excluded.append(hit.rid)
	return {}

static func _floor(space:PhysicsDirectSpaceState3D, xy:Vector2)->Vector3:
	var y:=LAND.ground_y(xy.x,xy.y)
	var hit:=_static_ray(space,Vector3(xy.x,y+1.1,xy.y),Vector3(xy.x,y-1.1,xy.y))
	if hit.is_empty() or hit.normal.y<.78 or absf(hit.position.y-y)>.65:return Vector3.INF
	return hit.position+Vector3.UP*.04

static func _clear(space:PhysicsDirectSpaceState3D, point:Vector3)->bool:
	if not point.is_finite():return false
	var shape:=BoxShape3D.new();shape.size=Vector3(1.05,.82,1.05)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8|(1<<22)
	q.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.52)
	for hit in space.intersect_shape(q,16):
		if not hit.collider is CharacterBody3D:return false
	return true

static func _route(main,candidate:Array,diagnose:=false)->Array:
	var stand=main.level.town.made.get("Stall_"+candidate[0])
	if not is_instance_valid(stand):
		if diagnose:print("HIDE NO STALL ",candidate[0])
		return []
	var space:PhysicsDirectSpaceState3D=stand.get_world_3d().direct_space_state
	var points:Array=candidate[1]
	var route:Array=[]
	for i in points.size():
		var at:=_floor(space,points[i])
		if not _clear(space,at):
			if diagnose:print("HIDE BLOCK POINT ",candidate[0]," ",points[i]," ",at)
			return []
		if i>0:
			var previous:Vector3=route[-1]
			var steps:=maxi(1,ceili(points[i-1].distance_to(points[i])/.4))
			for j in range(1,steps+1):
				var pt:=_floor(space,points[i-1].lerp(points[i],float(j)/steps))
				if not _clear(space,pt) or absf(pt.y-previous.y)>.23:
					if diagnose:print("HIDE BLOCK SEGMENT ",candidate[0]," ",points[i-1].lerp(points[i],float(j)/steps)," ",pt," from ",previous)
					return []
				previous=pt
		route.append(at)
	var peek:=_floor(space,Vector2(HUB.x,stand.global_position.z))
	if not peek.is_finite():return []
	var occlusion:=_static_ray(space,peek+Vector3.UP*.65,route[-1]+Vector3.UP*.32)
	if occlusion.is_empty():
		if diagnose:print("HIDE NO COVER ",candidate[0]," ",route[-1])
		return []
	return route

static func choose(main,seed_value:int,preferred:Array=[])->Dictionary:
	if not is_instance_valid(main.level) or not is_instance_valid(main.level.town):return {}
	var result:Array=[];var layout:Array=[]
	for i in KIDS.size():
		var pool:Array=CANDIDATES[i]
		var start:=absi(hash("%d:%d"%[seed_value,i]))%pool.size()
		if preferred.size()==3 and (preferred[i] is int or preferred[i] is float) and int(preferred[i])>=0 and int(preferred[i])<pool.size():
			start=int(preferred[i])
		var chosen:Array=[]
		for offset in pool.size():
			var index:=(start+offset)%pool.size()
			var way:=_route(main,pool[index])
			if not way.is_empty():
				chosen=way;layout.append(index);break
		if chosen.is_empty():return {}
		result.append(chosen)
	return {"routes":result,"layout":layout}

static func plans(main,seed_value:int)->Array:
	return choose(main,seed_value).get("routes",[])

## The original children stand in an orbit around the snowman. Run
## around its outside to the main street, never through its snow body.
static func leave_snowman(n:Npc,centre:Vector3,way:Array)->Array:
	var path:Array=[]
	var d:=n.global_position-centre;d.y=0.
	if d.length()>.25 and d.length()<2.4:
		var a:=atan2(d.z,d.x)
		var steps:=maxi(1,ceili(absf(a)/.4))
		for i in range(steps+1):
			var angle:=lerpf(a,0.0,float(i)/steps)
			var r:=centre+Vector3(cos(angle)*1.45,0,sin(angle)*1.45)
			r.y=LAND.ground_y(r.x,r.z)+.04
			path.append(r)
	path.append_array(way)
	return path

static func count(mask:int)->int:
	return int(bool(mask&1))+int(bool(mask&2))+int(bool(mask&4))

static func kid(main,i:int):
	return main.folk.by_name.get(KIDS[i])

static func clear_actor(n:Npc)->void:
	n.hide_seek_clear()

static func assign(n:Npc,route:Array,mode:String)->void:
	n.extra["hide_seek_path"]=route.duplicate()
	n.extra["hide_seek_mode"]=mode
	for key in ["seek","seek_until","mark","chaser","flee_until","mischief_until","next_run","next_play","admire_until","talking_to"]:
		n.extra.erase(key)
	n.state="walk"
	n.listening_to=null
	n.velocity=Vector3.ZERO

static func can_find(p:Pet,n:Npc)->bool:
	if not is_instance_valid(n) or n.extra.get("hide_seek_mode","")!="hidden" or not n.has_visual():return false
	if p.global_position.distance_to(n.global_position)>REACH:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.55,n.global_position+Vector3.UP*.30,1,[p.get_rid(),n.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
