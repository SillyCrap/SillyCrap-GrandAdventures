extends Node3D
## Small scenic routines, not extra network actors or collision obstacles.
const MARKET_ROUTE:=[Vector2(-34.5,-779.3),Vector2(-33.4,-777.3),Vector2(-34.5,-775.2),
	Vector2(-37.8,-774.6),Vector2(-39.7,-773.7),Vector2(-39.3,-771.9),Vector2(-40.2,-769.2),
	Vector2(-36.5,-767.6),Vector2(-32.8,-769.8),Vector2(-31.4,-773.5),Vector2(-32.4,-778.2)]
const CRUISE:=[Vector2(96.8,-777.2),Vector2(98.5,-779.0),Vector2(99.0,-782.0),
	Vector2(96.9,-781.2),Vector2(96.4,-778.6)]
const WATCH:=[Vector2(93.8,-769.4),Vector2(91.6,-769.1),Vector2(91.2,-771.3),Vector2(93.2,-771.8)]
const ASSETS:=[
	["Bramble","ratkid",.55,2.10,0.0,MARKET_ROUTE],
	["Pip","ratkid",.49,2.10,1.13,MARKET_ROUTE],
	["Button","ratkid",.46,2.10,2.40,MARKET_ROUTE],
	["Mallow","cat_honey",1.05,.89,.31,CRUISE],
	["BirchLookout","ram",1.16,.67,1.30,WATCH],
]
var land
var clock:=0.
var _poll:=0.
var _game:Node
var _actors:Array[Node3D]=[]
var _clips:Array[AnimationPlayer]=[]
var _active:Array[bool]=[]
var _routes:Array=[]
var _distance:Array[float]=[]

func build(terrain)->Node3D:
	name="HighLakeMarketAndShoreResidents"
	land=terrain
	for info:Array in ASSETS:
		var actor:=Node3D.new()
		actor.name=String(info[0])
		actor.set_meta("resident_model",info[1])
		actor.set_meta("resident_role","woods_tag" if info[1]=="ratkid" else ("lakeshore_walk" if info[1]=="cat_honey" else "lake_watch"))
		add_child(actor)
		_actors.append(actor)
		_clips.append(null)
		_active.append(false)
		var route:Array=info[5]
		_routes.append(route)
		var length:=0.
		for i in route.size():
			length+=(route[i] as Vector2).distance_to(route[(i+1)%route.size()])
		_distance.append(length)
		actor.position=_foot(route[0])
	set_meta("market_rat_kids",3)
	return self

func _ready()->void:
	_game=get_tree().root.get_node_or_null("Main")

func _fit(i:int)->void:
	var info:Array=ASSETS[i]
	var root:=_actors[i]
	if root.get_child_count()>0:return
	var pack:=load("res://assets/models/folk/%s.glb"%info[1]) as PackedScene
	if not pack:return
	var model:=pack.instantiate() as Node3D
	root.add_child(model)
	var bounds:=Kit._bounds(model)
	var s:float=float(info[2])/maxf(bounds.size.y,.15)
	model.scale=Vector3.ONE*s
	model.position.y=-bounds.position.y*s+.012
	for mesh in model.find_children("*","GeometryInstance3D",true,false):
		(mesh as GeometryInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for item in model.find_children("*","AnimationPlayer",true,false):
		var ap:=item as AnimationPlayer
		for hint:String in (["run","jog","walk","idle"] if i<3 else ["walk","idle"]):
			if ap.has_animation(hint):
				ap.play(hint,.12,1.16 if i<3 else .79)
				_clips[i]=ap
				break
		if is_instance_valid(_clips[i]):break

func _foot(p:Vector2)->Vector3:
	return Vector3(p.x,land.land_face_y(p.x,p.y),p.y)

func _point(route:Array,along:float)->Vector2:
	for i in route.size():
		var a:Vector2=route[i]
		var b:Vector2=route[(i+1)%route.size()]
		var span:=a.distance_to(b)
		if along<=span:return a.lerp(b,along/maxf(.001,span))
		along-=span
	return route[0]

func _process(dt:float)->void:
	clock+=dt
	_poll-=dt
	if _poll<=0.:
		_poll=.37
		for i in _actors.size():
			var close:=not is_instance_valid(_game)
			if is_instance_valid(_game):
				for slot in _game.players:
					if not slot.remote and not slot.leaving and is_instance_valid(slot.pet) and slot.pet.global_position.distance_squared_to(_actors[i].global_position)<39.*39.:
						close=true
						break
			_active[i]=close
			if close:_fit(i)
			_actors[i].visible=close
			if is_instance_valid(_clips[i]):_clips[i].active=close
	for i in _actors.size():
		if not _active[i]:continue
		var info:Array=ASSETS[i]
		var route:Array=_routes[i]
		var rate:float=info[3]
		var offset:float=info[4]
		var lane:=fposmod(clock*rate+offset*rate,_distance[i])
		var p:=_point(route,lane)
		var aim:=_point(route,fposmod(lane+.24,_distance[i]))-p
		var target:=_foot(p)
		target.y+=maxf(0.,sin(clock*9.2+offset*2.5))*.061 if i<3 else 0.
		_actors[i].position=target
		_actors[i].rotation.y=lerp_angle(_actors[i].rotation.y,atan2(aim.x,aim.y),minf(1.,9.*dt))
		_actors[i].rotation.z=.085*sin(clock*8.1+offset) if i<3 else .015*sin(clock*4.3)
