extends SceneTree
const MANSION := preload("res://scripts/scary_mansion.gd")
const PLAN := preload("res://scripts/scary_mansion_plan.gd")
const PICKUP := preload("res://scripts/tarot_mansion_pickup.gd")
const SAVE_GAME := preload("res://scripts/save_game.gd")
const STEP_UP := preload("res://scripts/step_up.gd")
class Mountain extends Node3D:
	var noise:FastNoiseLite
	func _init()->void:
		noise=FastNoiseLite.new();noise.seed=71;noise.frequency=.012;noise.fractal_octaves=4
	func height_at(x:float,z:float)->float:
		# Current HighMountain base noise expression, then actual estate grade.
		# Full-map unrelated landform grades are intentionally excluded in scope.
		# The authored CORE and centered final stairs use full estate grade.
		var t:=clampf((-z-240.)/690.,0.,1.)
		var h:=18.+t*175.+noise.get_noise_2d(x,z)*34.+absf(noise.get_noise_2d(x*.4+300.,z*.4))*30.
		h-=smoothstep(170.,255.,absf(x))*150.
		h-=smoothstep(-940.,-995.,z)*160.
		return PLAN.grade(x,z,h)
	func land_face_y(x:float,z:float)->float:
		var lo:=Vector2(floorf(x/4.)*4.,floorf(z/4.)*4.)
		var u:=(x-lo.x)/4.;var v:=(z-lo.y)/4.
		var a:=height_at(lo.x,lo.y);var b:=height_at(lo.x+4.,lo.y)
		var c:=height_at(lo.x,lo.y+4.);var d:=height_at(lo.x+4.,lo.y+4.)
		return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func build()->void:
		var width:=33;var depth:=33;var values:=PackedFloat32Array()
		for row in depth:
			for col in width:values.append(height_at(-80.+4.*col,-760.+4.*row))
		var body:=StaticBody3D.new();body.name="ScopedEstateGrade"
		body.position=Vector3(-80.+float(width-1)*2.,0.,-760.+float(depth-1)*2.)
		var hm:=HeightMapShape3D.new();hm.map_width=width;hm.map_depth=depth;hm.map_data=values
		var cs:=CollisionShape3D.new();cs.shape=hm;cs.scale=Vector3(4.,1.,4.);body.add_child(cs);add_child(body)
class Hero extends Pet:
	var char_name:=""
	var width:=0.
	var body_h:=1.05
	var target:=Vector3.INF
	var model:Node3D
	var anim:AnimationPlayer
	var goal_speed:=3.5
	func _aabb(node:Node,xf:Transform3D,acc:Array,top:=false)->void:
		var t:=xf
		if node is Node3D and not top:t=xf*(node as Node3D).transform
		if node is MeshInstance3D:
			var b:AABB=t*(node as MeshInstance3D).get_aabb()
			acc[0]=b if acc[0]==null else (acc[0] as AABB).merge(b)
		for c in node.get_children():_aabb(c,t,acc)
	func _find_anim(n:Node)->AnimationPlayer:
		if n is AnimationPlayer:return n
		for c in n.get_children():
			var a:=_find_anim(c)
			if a:return a
		return null
	func build(who:String,seat:int)->Hero:
		char_name=who.capitalize();name=char_name+"ScopedSourceBody"
		width=.9 if who=="stiffles" else 1.1
		model=(load("res://assets/models/%s.glb"%who) as PackedScene).instantiate();add_child(model)
		var a:Array=[null];_aabb(model,Transform3D.IDENTITY,a,true)
		assert(a[0]!=null)
		var box:AABB=a[0];body_h=box.size.y
		model.position=Vector3(-(box.position.x+box.size.x*.5),-box.position.y,-(box.position.z+box.size.z*.5))
		var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(width,body_h*.9,width)
		col.shape=shape;col.position.y=body_h*.45;add_child(col)
		floor_snap_length=.6;floor_max_angle=deg_to_rad(50.)
		anim=_find_anim(model)
		if anim and anim.has_animation("idle"):anim.play("idle")
		prefix="p%d_"%seat
		return self
	func _physics_process(dt:float)->void:
		var to:=target-global_position if target.is_finite() else Vector3.ZERO;to.y=0.
		var d:=to.normalized()*minf(goal_speed,to.length()/maxf(dt,.001))
		velocity.x=d.x;velocity.z=d.z
		var was_floor:=is_on_floor();velocity.y-=30.*dt
		var before:=Vector2(velocity.x,velocity.z)
		move_and_slide()
		if was_floor:STEP_UP.over(self,before,width*.5,dt)
		if to.length()>.05:
			model.rotation.y=atan2(to.x,to.z)
			if anim and anim.has_animation("walk") and anim.current_animation!="walk":
				anim.get_animation("walk").loop_mode=Animation.LOOP_LINEAR;anim.play("walk",.15)
		elif anim and anim.has_animation("idle") and anim.current_animation!="idle":anim.play("idle",.15)
class PlayerMock:
	var slot: int
	var pet: Pet
	var remote := false
	var leaving := false
	var map_notice
class LevelMock extends Node3D:
	var ice
class MainMock extends Node3D:
	var guest := false
	var playing := true
	var players:Array=[]
	var level:=LevelMock.new()
	var quests
	var weather
	var quest_compass
	var story
	var narrator
	var exploration_map
	var last_flash:=""
	func _ready()->void:add_child(level)
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func is_playing()->bool:return playing
	func _flash(message:String)->void:last_flash=message
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)
func frames(n:=4)->void:
	for i in range(n):await physics_frame
	await process_frame
func add_player(main:MainMock,slot:int,at:Vector3)->PlayerMock:
	var p:=Hero.new().build("stiffles" if slot==1 else "larry",slot)
	main.add_child(p);p.position=at
	var owner:=PlayerMock.new();owner.slot=slot;owner.pet=p;main.players.append(owner)
	print("ACTUAL SOURCE HERO ",p.char_name," width=",p.width," height=",p.body_h)
	return owner
func walk(p:Hero,points:Array[Vector3])->bool:
	for target in points:
		p.target=target
		var reached:=false
		for _i in range(1200):
			await physics_frame
			var delta:=p.global_position-target
			if Vector2(delta.x,delta.z).length()<.18 and absf(delta.y)<.45:reached=true;break
		if not reached:
			push_error("route blocked at "+str(p.global_position)+" target "+str(target))
			return false
	p.target=Vector3.INF
	await frames(6)
	return true
func ray_floor(at:Vector3,y_tolerance:float=.12)->bool:
	var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.8,at-Vector3.UP*.8,1)
	q.collide_with_areas=false
	var hit:=root.world_3d.direct_space_state.intersect_ray(q)
	return not hit.is_empty() and absf(hit.position.y-at.y)<y_tolerance
func _run()->void:
	var main:=MainMock.new();root.add_child(main)
	var high:=Mountain.new();main.level.add_child(high);high.build()
	var manor:=MANSION.install(main.level,high)
	await frames()
	check(manor!=null and manor.position==PLAN.CENTER,"exact actual mansion installed")
	var pickup=manor.get_node_or_null(PICKUP.PICKUP_NAME)
	check(pickup!=null,"actual production append hook creates card")
	if pickup==null:quit(1);return
	check(pickup.get_parent()==manor and pickup.position==PICKUP.HOME+Vector3.UP*PICKUP.HOVER,"pickup exact approved LowerCourt local point")
	check(PICKUP.install(manor)==pickup,"no duplicate installation")
	var route: Array[Vector3]=[
		PLAN.CENTER+Vector3(0,-7.8,44),PLAN.CENTER+Vector3(0,-4.3,33),
		PLAN.CENTER+Vector3(0,-4.3,29),PLAN.CENTER+Vector3(0,0,18),
		PLAN.CENTER+Vector3(0,0,10),PLAN.CENTER+Vector3(0,0,0),PLAN.CENTER+Vector3(0,0,-10)]
	for i in range(3,route.size()):
		check(ray_floor(route[i]),"actual floor ray at "+str(route[i]-PLAN.CENTER))
	var center:=PLAN.CENTER+Vector3(0,0,-10)
	var ray:=PhysicsRayQueryParameters3D.create(center+Vector3.UP*3.0,center+Vector3.UP*.1,1)
	ray.collide_with_areas=false
	check(root.world_3d.direct_space_state.intersect_ray(ray).is_empty(),"card ground location has unobstructed headroom")
	var game=root.get_node("Game");game.reset()
	var p1:=add_player(main,1,PLAN.CENTER+Vector3(17,0,-15))
	var p2:=add_player(main,2,PLAN.CENTER+Vector3(17,0,-15))
	var art:=pickup.get_node("FloatingTarotArt") as Node3D
	await frames(30)
	check(game.tarot_for(1).is_empty() and game.tarot_for(2).is_empty(),"no pickup before actual route")
	var inbound:Array[Vector3]=[]
	for p in [Vector3(0,-7.8,43.7),Vector3(0,-4.3,33),Vector3(0,-4.3,29),Vector3(0,0,18),Vector3(0,0,15),Vector3(0,0,10),Vector3(0,0,5),Vector3(0,0,0),Vector3(0,0,-6),Vector3(0,0,-10)]:
		inbound.append(PLAN.CENTER+p)
	var outbound:Array[Vector3]=[]
	for i in range(inbound.size()-2,-1,-1):outbound.append(inbound[i])
	for seat in [1,2]:
		var owner=main.player(seat)
		var other=main.player(3-seat)
		other.pet.global_position=PLAN.CENTER+Vector3(17,0,-15)
		other.pet.target=Vector3.INF
		owner.pet.global_position=PLAN.CENTER+Vector3(0,-7.8,43.9)+Vector3.UP*.15
		owner.pet.velocity=Vector3.ZERO
		await frames(12)
		check(await walk(owner.pet,inbound),"actual fitted hero P%d walks original stair, gate and LowerCourt"%seat)
		check(game.tarot_for(seat)==[1] and game.tarot_progression.state(seat).phase=="found","physical route independently awards P%d first card"%seat)
		if seat==1:
			check(game.tarot_for(2).is_empty() and art.visible,"P2 untouched, visual remains for P2")
		else:
			check(game.tarot_for(1)==[1] and not art.visible,"first seat retained, card hidden after both")
		check(await walk(owner.pet,outbound),"actual fitted hero P%d walks return down original stair"%seat)
	check(game.honey==0 and game.tarot_progression.required_pot_entitlements(1).is_empty(),"no boss reward or honey")
	check(SAVE_GAME.save(main,"user://tarot-mansion-actual.json"),"actual save")
	p2.pet.position=PLAN.CENTER+Vector3(0,0,10)
	game.reset();await frames()
	check(art.visible,"new game card visible")
	check(SAVE_GAME.load_into(main,"user://tarot-mansion-actual.json"),"actual restore")
	await frames()
	check(game.tarot_for(1)==[1] and game.tarot_for(2)==[1] and not art.visible,"both acquired states survive restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tarot-mansion-actual.json"))
	print("Actual Rider-Waite geometry + physical Tarot pickup: ",passed," PASS; ",failed," FAIL")
	quit(1 if failed else 0)
