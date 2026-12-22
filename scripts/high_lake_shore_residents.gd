extends Node3D
## Small scenic routines, not extra network actors or collision obstacles.
const MARKET_ROUTE:=[Vector2(-34.5,-779.3),Vector2(-33.4,-777.3),Vector2(-34.5,-775.2),
	Vector2(-37.8,-774.6),Vector2(-39.7,-773.7),Vector2(-39.3,-771.9),Vector2(-40.2,-769.2),
	Vector2(-36.5,-767.6),Vector2(-32.8,-769.8),Vector2(-31.4,-773.5),Vector2(-32.4,-778.2)]
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const WATCH:=[Vector2(93.8,-769.4),Vector2(91.6,-769.1),Vector2(91.2,-771.3),Vector2(93.2,-771.8)]
const ASSETS:=[
	["Bramble","ratkid",.55,2.10,0.0,MARKET_ROUTE],
	["Pip","ratkid",.49,2.10,1.13,MARKET_ROUTE],
	["Button","ratkid",.46,2.10,2.40,MARKET_ROUTE],
	["BirchLookout","ram",1.16,.67,1.30,WATCH],
]
const MARKET_WALKERS:=[
	["Sedge","rat",.98,.92,3.4,0,1],
	["Meri","ram",1.18,.92,12.1,0,1],
	["Puff","walter",1.03,.94,1.0,0,-1],
	["Tansy","cat_honey",1.09,.94,11.0,0,-1],
	["Nori","gomez",1.08,.86,4.1,4,1],
	["Chive","ram",1.20,.86,13.5,4,1],
	["Tobin","rat",.99,.89,3.4,4,-1],
	["Plum","walter",1.05,.89,12.2,4,-1],
	["CopperCourier","cat_frantic",.87,1.81,1.4,0,1],
	["CloverRunner","rat",.90,1.67,7.0,0,-1],
	["GingerMessenger","rat",.98,1.91,8.1,4,1],
	["Flit","cat_frantic",.88,1.74,1.7,4,-1],
]
var _cast:Array=ASSETS.duplicate()
var land
var clock:=0.
var _poll:=0.
var _game:Node
var _actors:Array[Node3D]=[]
var _clips:Array[AnimationPlayer]=[]
var _active:Array[bool]=[]
var _routes:Array=[]
var _next_track:Array[float]=[]
var _distance:Array[float]=[]

func build(terrain)->Node3D:
	name="HighLakeMarketAndShoreResidents"
	land=terrain
	for row:Array in MARKET_WALKERS:
		_cast.append([row[0],row[1],row[2],row[3],row[4],_market_walk(row[5],row[6])])
	for info:Array in _cast:
		var actor:=Node3D.new()
		actor.name=String(info[0])
		actor.set_meta("resident_model",info[1])
		actor.set_meta("resident_role","market_walker" if _actors.size()>=ASSETS.size() else ("woods_tag" if info[1]=="ratkid" else "lake_watch"))
		add_child(actor)
		_actors.append(actor)
		_clips.append(null)
		_active.append(false)
		_next_track.append(0.)
		var route:Array=info[5]
		_routes.append(route)
		var length:=0.
		for i in route.size():
			length+=(route[i] as Vector2).distance_to(route[(i+1)%route.size()])
		_distance.append(length)
		actor.position=_foot(_point(route,fposmod(float(info[4])*float(info[3]),length)))
	set_meta("market_rat_kids",3)
	set_meta("market_walkers",MARKET_WALKERS.size())
	set_meta("market_runners",4)
	return self

func _market_walk(first:int,heading:int)->Array:
	var walk:=MARKET.sidewalk(first)
	var out:Array=[]
	var back:Array=[]
	for i in walk.size():
		var p:Vector3=walk[i]
		var v:Vector3=(walk[mini(i+1,walk.size()-1)]-walk[maxi(i-1,0)]).slide(Vector3.UP).normalized()
		var side:=Vector2(v.z,-v.x)
		var center:=Vector2(p.x,p.z)
		var s:=.29*smoothstep(0.,6.,float(mini(i,walk.size()-1-i)))
		out.append(center+side*s)
		back.push_front(center-side*s)
	var loop:=out+back
	if heading<0:
		loop=back+out
	return loop

func _ready()->void:
	_game=get_tree().root.get_node_or_null("Main")

func _fit(i:int)->void:
	var info:Array=_cast[i]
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
		var running:=i<3 or (i>=ASSETS.size() and float(info[3])>1.3)
		for hint:String in (["run","jog","walk","idle"] if running else ["walk","idle"]):
			if ap.has_animation(hint):
				ap.play(hint,.12,1.23 if running else .84)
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
		var info:Array=_cast[i]
		var route:Array=_routes[i]
		var rate:float=info[3]
		var offset:float=info[4]
		var lane:=fposmod(clock*rate+offset*rate,_distance[i])
		var p:=_point(route,lane)
		var aim:=_point(route,fposmod(lane+.24,_distance[i]))-p
		var target:=_foot(p)
		if i>=ASSETS.size():
			var market:Node=get_parent().get_node_or_null("HighLakeSnowJungleShops/CliffsideMarketTerrace")
			if is_instance_valid(market):target.y=maxf(target.y,market.bridge_deck_at(p)+.015)
		target.y+=maxf(0.,sin(clock*9.2+offset*2.5))*.061 if i<3 else 0.
		if i>=ASSETS.size() and rate>1.3:
			target.y+=maxf(0.,sin(clock*9.4+offset))*.044
			if clock>=_next_track[i]:
				_next_track[i]=clock+.23
				var snow:Node=get_parent().get_node_or_null("RockyLakeshoreDescent")
				if is_instance_valid(snow):
					var foot:=target+Vector3(aim.y,0.,-aim.x).normalized()*.23*sin(clock*13.+offset)
					snow.stamp_if_snow(foot,.146,.42,.28)
		_actors[i].position=target
		_actors[i].rotation.y=lerp_angle(_actors[i].rotation.y,atan2(aim.x,aim.y),minf(1.,9.*dt))
		_actors[i].rotation.z=.085*sin(clock*8.1+offset) if i<3 else .015*sin(clock*4.3)
