extends SceneTree
## Exact BakedLand collision-cell slice (not a full assembled-world test).
var DIRECTOR:Script
const EAST="snow_east_approach"
const WEST="snow_west_approach"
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
	var controlled=true
	var menu_input_blocked=false
	var roster_dormant=false
	var puppet=false
	var knocks=0
	func can_return_to_checkpoint():return true
	func knocked(_d,_big=false):knocks+=1
	func respawn():position=Vector3(0,0,0)
class TerrainSlice:
	extends Node3D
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
			if not region.intersects(Rect2(60.,-315.,90.,85.)) and not region.intersects(Rect2(-186.,-515.,70.,90.)):continue
			var shape:=CollisionShape3D.new()
			var solid:=ConcavePolygonShape3D.new()
			solid.set_faces(q[0].get_faces())
			shape.shape=solid;ground.add_child(shape)
			var mi:=MeshInstance3D.new();mi.mesh=q[0];mi.material_override=mat;land.add_child(mi)
			count+=1
		print("BAKED_TERRAIN ",baked.w,"x",baked.d," cells ",count)
	func land_face_y(x:float,z:float)->float:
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

func run()->void:
	rendering=not OS.get_environment("SNOW_QA_SHOTS").is_empty()
	DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
	var game=root.get_node("Game");game.reset()
	var main:=MainFixture.new();root.add_child(main)
	var high:=TerrainSlice.new();high.name="HighMountain";main.add_child(high);high.build();main.level.high=high
	var d:Node3D=DIRECTOR.new().setup(main);main.add_child(d);d.set_physics_process(false)
	var p:=Traveller.new();var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.25;shape.height=1.0;c.shape=shape;c.position.y=.5;p.add_child(c);main.add_child(p)
	var seat:=Seat.new();seat.pet=p;main.players.append(seat)
	if rendering:
		var env:=WorldEnvironment.new();env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.55,.70,.88)
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.80,.88,1.);env.environment.ambient_light_energy=.48
		main.add_child(env)
		var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55,-30,0);sun.light_energy=.85;main.add_child(sun)
		cam=Camera3D.new();main.add_child(cam);cam.make_current();cam.fov=38.
	await physics_frame;await physics_frame
	for id in [EAST,WEST]:
		var begin:=Vector2(70,-262) if id==EAST else Vector2(-140,-452)
		var end:=Vector2(130,-290) if id==EAST else Vector2(-158,-508)
		for direction in [1,-1]:
			p.knocks=0
			var a:=begin if direction==1 else end
			var b:=end if direction==1 else begin
			var success:=false
			var last:=Vector3.INF
			for i in 160:
				var xy:=a.lerp(b,float(i)/159.)
				var v:=at_ground(d,xy)
				var support:Dictionary=d._ground(v,1.0)
				check(not support.is_empty(),"authored trail supported %s/%s/%d"%[id,direction,i])
				if last.is_finite():
					check(absf(v.y-last.y)<1.4,"trail grade traversable %s/%s/%d"%[id,direction,i])
				await frame(d,p,v)
				last=v
				if d.pack_for(id).size()==3:
					success=true
					break
			check(success,"real baked entry produces complete pack %s/%s"%[id,direction])
			if success:
				var pack:Array=d.pack_for(id)
				var min_dist:=INF
				var center:=Vector3.ZERO
				for e in pack:
					center+=e.global_position/3.
					min_dist=minf(min_dist,p.global_position.distance_to(e.global_position))
					check(not d._ground(e.global_position,1.0).is_empty(),"actual spawn is on baked ground")
				check(min_dist>=3.6,"fair spawn clearance from traveller")
				check(pack[0].global_position.distance_to(pack[1].global_position)>2.0,"round enemies have separate emergence positions")
				if rendering and direction==1:
					cam.look_at_from_position(center+Vector3(3.8,4.8,6.5),center+Vector3.UP*.8)
					await snapshot(id,"buried")
					await create_timer(.46).timeout
					await snapshot(id,"rising")
					await create_timer(.24).timeout
					await snapshot(id,"shedding")
					await create_timer(.35).timeout
					await snapshot(id,"ready")
					if OS.get_environment("SNOW_VISUAL_ONLY")=="1":quit(0);return
				else:await create_timer(1.05).timeout
				check(p.knocks==0,"no untelegraphed hit during emergence")
				check(pack[0].shed_done and pack[2].shed_done,"crown snow shedding complete")
				# Actual enemy physics pursuit along real baked collision.
				var start:Vector3=pack[0].global_position
				var telegraph_seen:=false
				var first_hit_at:=-1.0
				for j in 180:
					await physics_frame
					d._physics_process(1./60.)
					for e in pack:
						if e.windup_until>0.0:telegraph_seen=true
					if p.knocks>0 and first_hit_at<0.0:first_hit_at=pack[0].clock
				print("PURSUIT ",id,"/",direction," moved ",start.distance_to(pack[0].global_position)," knocks ",p.knocks," first hit s ",first_hit_at)
				check(telegraph_seen and first_hit_at>=2.2,"actual pursuit and telegraph before first hit")
				check(p.knocks<3,"no unavoidable immediate triple hit")
				check(pack[0].global_position.y>start.y-4.5,"no cliff drop or disappearance")
			await frame(d,p,at_ground(d,b))
			check(d.pack_for(id).is_empty(),"real trail exit resets incomplete pack")
	print("SNOW_BAKED_QA PASS=",checks," FAIL=",fail)
	quit(1 if fail else 0)
