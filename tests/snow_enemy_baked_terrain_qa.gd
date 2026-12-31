extends SceneTree
## Exact BakedLand collision-cell slice (not a full assembled-world test).
var DIRECTOR:Script
const EAST="snow_east_approach"
const WEST="snow_west_approach"
const REGIONS=[EAST,WEST,"snow_upper_east_approach","snow_spires_approach"]
class Level:
	extends RefCounted
	var high:Node3D
	var campfires=[]
class MainFixture:
	extends Node3D
	var state:=1
	var guest=false
	var net
	var exploration_map
	var players=[]
	var level:=Level.new()
	func is_playing():return state==1
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
class Seat:
	extends RefCounted
	var pet:Node3D
	var slot=1
	var remote=false
	var leaving=false
class Traveller:
	extends CharacterBody3D
	signal respawned
	var prefix="p1_"
	var controlled=true
	var menu_input_blocked=false
	var roster_dormant=false
	var puppet=false
	var knocks=0
	func can_return_to_checkpoint():return true
	func knocked(_d,_big=false):knocks+=1
	func respawn():position=Vector3(0,0,0);respawned.emit()
class TerrainSlice:
	extends Node3D
	var FALLS:GDScript=load("res://scripts/world/falls_land.gd")
	var baked
	func build()->void:
		baked=load("res://assets/land/high_mountain.res")
		var land:=Node3D.new();land.name="Land";add_child(land)
		var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.76,.82,.92);mat.roughness=.95
		var count:=0
		for q in baked.cells:
			var a:AABB=q[0].get_aabb()
			var region:=Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
			if not region.intersects(Rect2(23.,-315.,140.,95.)) and not region.intersects(Rect2(-187.,-582.,120.,155.)) and not region.intersects(Rect2(110.,-718.,65.,78.)):continue
			var shape:=CollisionShape3D.new()
			var solid:=ConcavePolygonShape3D.new()
			solid.set_faces(q[0].get_faces())
			shape.shape=solid;ground.add_child(shape)
			var mi:=MeshInstance3D.new();mi.mesh=q[0];mi.material_override=mat;land.add_child(mi)
			count+=1
		camp(ground)
		print("BAKED_TERRAIN ",baked.w,"x",baked.d," cells ",count)
	## Two Falls Camp stands in this mountain on ground of its own: its floor goes in with the rest.
	func camp(ground:StaticBody3D)->void:
		FALLS.old=load("res://scripts/world/lower_slopes.gd").ground_y
		var its:Node3D=FALLS.land().build();add_child(its)
		for shape in its.get_node("Ground").get_children():
			if shape is CollisionShape3D:shape.reparent(ground)
	func land_face_y(x:float,z:float)->float:
		if z>-306.0 and FALLS.covers(x,z):return FALLS.ground_y(x,z)
		var gx:=clampf((x-baked.from.x)/baked.step,0.,baked.w-1.001)
		var gz:=clampf((z-baked.from.y)/baked.step,0.,baked.d-1.001)
		var i:=int(gx);var j:=int(gz);var u:=gx-i;var v:=gz-j
		var n:int=baked.w;var h:PackedFloat32Array=baked.h;var o:=j*n+i
		return h[o]+(h[o+1]-h[o])*u+(h[o+n]-h[o])*v if u+v<=1.0 else h[o+1+n]+(h[o+n]-h[o+1+n])*(1.-u)+(h[o+1]-h[o+1+n])*(1.-v)
var checks:=0
var fail:=0
var cam:Camera3D
var rendering:=false

func _initialize():run.call_deferred()

func check(ok:bool,label:String):
	if ok:checks+=1
	else:fail+=1
	print(("PASS " if ok else "FAIL ")+label)

func at_ground(d,p:Vector2)->Vector3:
	var y:float=d.high.land_face_y(p.x,p.y)
	var hit:Dictionary=d._ground(Vector3(p.x,y,p.y),2.8,false)
	return Vector3(p.x,y,p.y) if hit.is_empty() else hit.position+Vector3.UP*.025

func frame(d,p,at)->void:
	p.global_position=at
	await physics_frame
	d._physics_process(1./60.)

func snapshot(id:String,tag:String)->void:
	if not rendering:return
	for i in 2:await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SNOW_QA_SHOTS")+"/"+id+"-"+tag+".png")

func checkpoints(main)->void:
	# Actual relevant authored upper-route fire/arrival coordinates; full
	# assembled world supplies every level.campfires entry dynamically.
	for at in [Vector3(2.28,13,-181.5),Vector3(-78.4,70.27,-429.2),Vector3(-97,96.9,-551.2),Vector3(-69.9,100.06,-568.1),Vector3(-101.6,107.2,-497),Vector3(-98.6,112,-525.2),
			Vector3(-188,84,-502.5),Vector3(-142.236,90.91792,-533.694),Vector3(-158,125.8,-601.5),
			Vector3(-8,104,-577.2),Vector3(54.675,105,-594.563),Vector3(118,106,-613.2),Vector3(197,115.45,-633.5),
			Vector3(157.4,131.5,-566.8),Vector3(87.,49.,-339.),Vector3(-76.5,146.9387,-741.),Vector3(-20.5,159.,-690.)]:
		var n:=Node3D.new();main.add_child(n);n.position=at;main.level.campfires.append(n)

func outside_all(d,p)->void:
	await frame(d,p,Vector3(1000.,50.,1000.))
	if d.zones.values().any(func(g):return g.active):
		for i in 14:d._physics_process(.1)

func enter_stretch(d,p,id:String,data:Dictionary,direction:int)->bool:
	var axis:Vector2=data.axis.normalized()*float(direction)
	var edge:Vector2=d._axis_edge(data,-float(direction))
	for j in range(10):
		var uv:=edge+axis*(-1.5+.40*j)
		var pos:=at_ground(d,uv)
		if d._ground(pos,1.5).is_empty():return false
		await frame(d,p,pos)
		if not d.pack_for(id).is_empty():return true
	return false

func validate_pack(d,p,id:String,data:Dictionary)->void:
	var pack:Array=d.pack_for(id)
	var positions:Array[Vector3]=[]
	for e in pack:
		var distance:float=e.global_position.distance_to(p.global_position)
		check(distance>=3.6 and distance<=12.0,"spawn at fair actual terrain distance")
		check(not d._ground(e.global_position,1.0).is_empty(),"spawn on actual baked ground")
		check(d._away_from_checkpoint(e.global_position),"spawn outside authored safe town/checkpoint catchments")
		check(d._supported_path(e.global_position,p.global_position),"supported approach/pursuit line")
		check(data.bounds.has_point(Vector2(e.global_position.x,e.global_position.z)),"spawn stays in selected road window")
		positions.append(e.global_position)
	var separated:=true
	for i in positions.size():
		for j in range(i+1,positions.size()):
			separated=separated and positions[i].distance_to(positions[j])>=1.35
	check(separated,"complete pack has clear separated positions")
	var generals:=pack.filter(func(a):return a.commander).size()
	check(generals>=1 and generals<=DIRECTOR.general_limit(id,p.global_position.y) and pack.size()<=5 and pack.size()-generals in [1,2],"ordinary eyes and bounded location/elevation generals")

func run()->void:
	DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
	rendering=not OS.get_environment("SNOW_QA_SHOTS").is_empty()
	var game=root.get_node("Game");game.reset()
	var main:=MainFixture.new();root.add_child(main)
	var high:=TerrainSlice.new();high.name="HighMountain";main.add_child(high);high.build();main.level.high=high
	main.exploration_map=load("res://scripts/exploration_map.gd").new()
	main.exploration_map.register_atlas_site("three_lantern_city",Vector3(85,49,-335))
	checkpoints(main)
	var p:=Traveller.new();var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.25;shape.height=1.0;c.shape=shape;c.position.y=.5;p.add_child(c);main.add_child(p)
	p.position=Vector3(-60.,50.,-300.)
	var seat:=Seat.new();seat.pet=p;main.players.append(seat)
	if rendering:
		var env:=WorldEnvironment.new();env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.55,.70,.88)
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.80,.88,1.);env.environment.ambient_light_energy=.48
		main.add_child(env)
		var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55,-30,0);sun.light_energy=.85;main.add_child(sun)
		cam=Camera3D.new();main.add_child(cam);cam.make_current();cam.fov=38.
	await physics_frame;await physics_frame
	var keys:Dictionary={}
	var windows:Dictionary={}
	for region in REGIONS:
		keys[region]={}
		windows[region]={}
	var anchors:Dictionary={}
	var live_done:Dictionary={}
	var last_d:Node3D
	for seed in range(1,17):
		game.reset()
		p.position=Vector3(-60.,50.,-300.)
		var d:Node3D=DIRECTOR.new().setup(main,seed,true);main.add_child(d);d.set_physics_process(false)
		await physics_frame
		var start:=Time.get_ticks_usec()
		d._physics_process(1./60.)
		print("SELECTION_MS ",seed," ",float(Time.get_ticks_usec()-start)/1000.)
		if seed==1:
			var rng_before:int=d.rng.state
			for tick in 300:d._physics_process(1./60.)
			check(REGIONS.all(func(region):return d.pack_for(region).is_empty()) and d.rng.state==rng_before,"waiting outside never spawns or rolls a random timer")
		for id in REGIONS:
			var data:Dictionary=d.selected_stretch(id)
			check(not data.is_empty(),"seed %d has safe selected regional stretch %s"%[seed,id])
			if data.is_empty():continue
			check(d._stretch_supported(data),"selected shifted road passes authored terrain/safe-area preflight")
			keys[id][data.key]=true
			windows[id][str(data.center.snapped(Vector2(.1,.1)))]=true
			print("SELECTED ",seed," ",id," ",data.key," ",data.center)
			# Every seed performs real entry/retreat; first occurrence of a
			# road band also performs actual timed emergence and pursuit.
			for direction in [1,-1]:
				await outside_all(d,p)
				p.knocks=0
				var entered:=await enter_stretch(d,p,id,data,direction)
				check(entered,"real baked boundary produces one pack seed %d %s %s/%d"%[seed,id,data.key,direction])
				if not entered:continue
				validate_pack(d,p,id,data)
				var pack:Array=d.pack_for(id)
				anchors[str(pack.back().global_position.snapped(Vector3(.1,.1,.1)))]=true
				var live_key:String=data.key+str(direction)
				if not live_done.has(live_key):
					live_done[live_key]=true
					var center:=Vector3.ZERO
					for e in pack:center+=e.global_position/float(pack.size())
					if rendering and not (id+"_shot") in live_done:
						live_done[id+"_shot"]=true
						cam.look_at_from_position(center+Vector3(3.8,4.8,6.5),center+Vector3.UP*.8)
						await snapshot(id,"buried")
						await create_timer(.36).timeout;await snapshot(id,"clawing")
						await create_timer(.38).timeout;await snapshot(id,"rising")
						await create_timer(.24).timeout;await snapshot(id,"shedding")
						await create_timer(maxf(.35,maxf(pack[0].emerge_duration,pack.back().emerge_duration)-.88)).timeout;await snapshot(id,"ready")
						if OS.get_environment("SNOW_VISUAL_ONLY")=="1":quit(0);return
					else:await create_timer(maxf(pack[0].emerge_duration,pack.back().emerge_duration)+.12).timeout
					check(p.knocks==0 and pack[0].shed_done and pack.back().shed_done and pack[0].emerge_left==0.0 and pack.back().emerge_left==0.0,"visible complete emergence before combat")
					var initial:Vector3=pack[0].global_position
					var telegraph:=false
					var first_hit:=-1.
					for j in 300:
						await physics_frame;d._physics_process(1./60.)
						for e in pack:
							if e.windup_until>0.0:telegraph=true
						if p.knocks>0 and first_hit<0.0:
							first_hit=pack[0].clock;break
					print("PURSUIT ",data.key,"/",direction," moved ",initial.distance_to(pack[0].global_position)," first hit s ",first_hit)
					check(telegraph and first_hit>=2.2,"actual enemy pursuit/telegraph precedes accepted damage")
					check(p.knocks<3 and pack[0].global_position.y>initial.y-4.5,"no immediate triple damage or cliff loss")
				var selection_before:Vector2=data.center
				await outside_all(d,p)
				check(d.pack_for(id).is_empty() and d.selected_stretch(id).center.is_equal_approx(selection_before),"retreat resets pack but retains same random stretch")
		if seed<16:
			d.queue_free();await physics_frame
		else:last_d=d
	for id in REGIONS:
		print("VARIATION ",id," distinct road bands=",keys[id].size()," distinct windows=",windows[id].size())
		check(keys[id].size()>=mini(2,DIRECTOR.STRETCHES[id].size()) and windows[id].size()>=3,"regional random selection varies across eligible road stretches/windows")
	print("FORMATION_VARIATION distinct commander positions ",anchors.size())
	check(anchors.size()>=12,"randomized actual spawn anchors vary within selected areas")
	# Clear/rearm contract uses the same actual Game region ID, not a
	# new key for every random position. Combat itself is covered by the
	# production Pet-input/roster QA; here isolate the clearance transition.
	var data:Dictionary=last_d.selected_stretch(EAST)
	await outside_all(last_d,p)
	check(await enter_stretch(last_d,p,EAST,data,1),"selected stretch starts one complete pack")
	for e in last_d.pack_for(EAST).duplicate():
		e.defeat(Vector3.RIGHT);last_d.actor_defeated(e)
	check(not game.snow_zone_ready(EAST),"entire random pack clear persists on region ID")
	await outside_all(last_d,p)
	await enter_stretch(last_d,p,EAST,data,-1)
	check(last_d.pack_for(EAST).is_empty(),"cooldown denies selected stretch entry")
	# Explicitly visit a different configured road in same cleared region.
	var alternative:Dictionary={}
	for other in DIRECTOR.STRETCHES[EAST]:
		if other.key!=data.key and last_d._stretch_supported(other) and not other.bounds.intersects(data.bounds):
			alternative=other;break
	if not alternative.is_empty():
		await outside_all(last_d,p)
		await enter_stretch(last_d,p,EAST,alternative,1)
		check(last_d.pack_for(EAST).is_empty(),"cooldown cannot be bypassed by another road in region")
	else:check(false,"different safe corridor available for cooldown check")
	# Simulate the actual travel ledger becoming ready; integrated test
	# separately drives real Pet moves through two actual town catchments.
	await outside_all(last_d,p)
	await enter_stretch(last_d,p,EAST,data,1)
	# Put traveller within old bounds without awarding clear.
	p.global_position=at_ground(last_d,data.center);await physics_frame;last_d._physics_process(.016)
	game.snow_encounters.restore({})
	last_d._physics_process(.016)
	check(last_d.pack_for(EAST).is_empty() and last_d.selected_stretch(EAST).key==data.key,"rearm while occupying old area does not reroll or spawn")
	await outside_all(last_d,p)
	var fresh:Dictionary=last_d.selected_stretch(EAST)
	check(not fresh.is_empty() and fresh.key!=data.key,"rearm chooses another safe stretch only after vacated")
	check(last_d.pack_for(EAST).is_empty(),"selection alone never spawns")
	# A non-colliding visible folk marker standing on a valid formation
	# center should be excluded without changing the selected region.
	var e1:Vector2=last_d._axis_edge(fresh,-1.)
	var approach:=at_ground(last_d,e1)
	var blocked: Array[Vector3]=[]
	var formation_center:Vector2
	for center in last_d._ordered_fixed_anchors(fresh,e1):
		var candidate:Array[Vector3]=last_d._formation(fresh,approach,center,0.0,true)
		if candidate.size()==3:
			blocked=candidate;formation_center=center;break
	var npc:=Node3D.new();main.add_child(npc)
	if not blocked.is_empty():npc.global_position=blocked[0]
	npc.add_to_group("folk")
	var crowd: Array[Vector3]=[npc.global_position]
	check(not blocked.is_empty() and last_d._formation(fresh,approach,formation_center,0.0,false,crowd).size()<3,"nonblocking visible NPC prevents otherwise valid emergence formation")
	var crowded_entry:=await enter_stretch(last_d,p,EAST,fresh,1)
	if crowded_entry:
		for e in last_d.pack_for(EAST):check(e.global_position.distance_to(npc.global_position)>=2.2,"random emergence avoids visible nonblocking NPC")
	else:
		check(last_d.pack_for(EAST).is_empty(),"crowded road fails closed instead of spawning into nonblocking NPC")
		await outside_all(last_d,p)
	npc.queue_free();await physics_frame
	if not crowded_entry:check(await enter_stretch(last_d,p,EAST,fresh,1),"after NPC leaves and fresh entry, selected road pack appears")
	check(last_d.pack_for(EAST).size()==3,"rearmed randomly selected stretch triggers on fresh safe entry")
	for e in last_d.pack_for(EAST).duplicate():
		e.defeat(Vector3.RIGHT);last_d.actor_defeated(e)
	# Source-authored sanctuary centers + entrances remain permanently
	# excluded even if a future road band is added around them.
	for uv:Vector2 in [Vector2(-285.,-16.),Vector2(-203.,-36.1),Vector2(-275.5,-11.5),Vector2(-194.94,-236.68),Vector2(-250.4291,-370.6425),Vector2(-272.6,-424.2),Vector2(-177.,-870.)]:
		var protected={"key":"a_sanctuary","bounds":Rect2(uv-Vector2(4,4),Vector2(8,8)),"center":uv,"axis":Vector2.RIGHT,"jitter":Vector2.ZERO}
		check(DIRECTOR.SAFE_EXCLUSIONS.any(func(area):return area.has_point(uv)) and not last_d._stretch_supported(protected),"permanent sanctuary exclusion prevents home/Bee-latis or hidden lake grounds from becoming an encounter")
	var saved:Dictionary=game.snow_encounters.save_state()
	last_d.queue_free();await physics_frame
	game.snow_encounters.restore(saved)
	var reload:Node3D=DIRECTOR.new().setup(main,999,true);main.add_child(reload);reload.set_physics_process(false)
	await outside_all(reload,p)
	check(reload.selected_stretch(EAST).is_empty() and not game.snow_zone_ready(EAST),"save/reload cannot reroll a cleared region")
	print("SNOW_RANDOM_BAKED_QA PASS=",checks," FAIL=",fail)
	quit(1 if fail else 0)

