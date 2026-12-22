extends SceneTree
## Scoped by default: actual upper terrain/carve, Frostbite structures,
## freight pier and Cliffworks rail geometry with real production heroes.
## --full-main uses the same probes on the fully assembled main scene.
var high
var cliff
var wharf
var level
var game
var state
var failures:=0
var passes:=0
var respawns:=0
const SITES:=["FrostbiteTrailFire","BrassworksYardFire","CliffworksDryDeckFire"]
const IDS:=["monastery","brassworks","cliffworks"]
func _initialize()->void:run.call_deferred()
func check(ok:bool,caption:String)->void:
	print("RESTORED CP ","PASS " if ok else "FAIL ",caption)
	if ok:passes+=1
	else:failures+=1
func quiet(n):
	n.set_process(false);n.set_physics_process(false)
	for c in n.get_children():quiet(c)
func run():
	state=root.get_node("Game")
	var full:bool="--full-main" in OS.get_cmdline_user_args()
	var heroes:Array=[]
	if full:
		game=load("res://scenes/main.tscn").instantiate()
		game.force_mobile_budget=true
		root.add_child(game);current_scene=game
		while game.pause==null or not game.is_processing():await process_frame
		game.start(1,0)
		for i in 16:await physics_frame
		level=game.level;high=level.high;cliff=level.mine.line_hub.cliff
		wharf=level.find_child("MountGloomWharf",true,false)
		heroes=[game.player(1).pet,game.player(2).pet]
		quiet(game)
	else:
		var stub:=GDScript.new()
		stub.source_code="extends Node3D\nvar campfires: Array = []\n"
		stub.reload()
		level=stub.new();root.add_child(level)
		high=load("res://scripts/high_mountain.gd").new();level.add_child(high)
		high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
		high.heights.resize(high.w*high.d)
		for j in high.d:
			for i in high.w:high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
		var surface:Array=high._mesh()
		var cut:PackedFloat32Array=load("res://scripts/jade_bores.gd").carve(high,surface)
		var ground:=StaticBody3D.new();ground.name="Ground"
		var shape:=HeightMapShape3D.new();shape.map_width=high.w;shape.map_depth=high.d;shape.map_data=cut
		var cs:=CollisionShape3D.new();cs.shape=shape;cs.scale=Vector3(high.STEP,1,high.STEP)
		ground.position=Vector3((high.X0+high.X1)*.5,0.,(high.Z0+high.Z1)*.5);ground.add_child(cs);high.add_child(ground)
		var frost=load("res://scripts/climb_towns.gd").new();level.add_child(frost)
		frost._monastery(frost._pad("monastery"),high)
		wharf=load("res://scripts/mount_gloom_wharf.gd").new()
		wharf.build(Vector3(-205,172,-905),Vector3(-50,193,-945),load("res://scripts/mount_gloom.gd").lava_material(),true)
		level.add_child(wharf)
		cliff=load("res://scripts/jade_cliff_line.gd").new().build(high);level.add_child(cliff)
		var cart=load("res://scripts/jade_shuttle_cart.gd").new().build(cliff.lower_to_middle,Vector3.INF,Vector3.INF,true)
		cart.enable_dispatch(cliff.lower_board,cliff.middle_board_in);level.add_child(cart)
		quiet(frost);quiet(wharf);quiet(cliff);quiet(cart)
		await load("res://scripts/upper_route_checkpoints.gd").install(level)
		for i in 2:
			var p=load("res://scripts/pet.gd").new()
			p.setup("stiffles" if i==0 else "larry","p%d_"%(i+1))
			p.position=Vector3(-250,250,-950);level.add_child(p)
			p.set_physics_process(false)
			heroes.append(p)
	for t in 8:await physics_frame
	state.seed_checkpoint_for(2)
	var fires:Array=[]
	for i in SITES.size():
		var fire=level.get_node_or_null(SITES[i])
		check(fire!=null,"installed "+SITES[i])
		if not fire:
			quit(1);return
		fires.append(fire)
		var okay:bool=fire.seat_pads.size()==5 and fire.get_meta("checkpoint_site")==IDS[i]
		for point:Vector3 in fire.seat_pads:
			okay=okay and (point-fire.global_position).slide(Vector3.UP).length()>1.25
			for p:Vector3 in fire.seat_pads:
				if p!=point:okay=okay and p.slide(Vector3.UP).distance_to(point.slide(Vector3.UP))>=1.0
		check(okay,fire.name+" distinct five pads clear of solid bowl")
		check(not state.register_restored_checkpoint_alias("bogus",fire.checkpoint_position()),"unknown alias cannot redirect")
		check(not state.register_restored_checkpoint_alias(IDS[i],fire.checkpoint_position()+Vector3(100.,0,0)),"unrelated coordinate cannot redirect")
	# Physical wagon is 1.80m wide. Fire and respawn centers stay
	# further than 1.8m from the real route, including wagon/rider margin.
	var clear:=true
	for spot:Vector3 in [fires[2].global_position]+Array(fires[2].seat_pads):
		var nearest:=INF
		for i in cliff.route.size()-1:
			var a:Vector3=cliff.route[i];var b:Vector3=cliff.route[i+1]
			var p:=Vector2(spot.x,spot.z)
			nearest=minf(nearest,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.z),Vector2(b.x,b.z))))
		print("CLIFF CART CLEARANCE ",spot," track center gap=",nearest)
		clear=clear and nearest>1.8
	check(clear,"Cliffworks fire and five respawn pads clear active wagon envelope")
	var frost_route:Array=[]
	for x:float in [-65.,-70.,-74.,-76.,-80.,-85.]:
		var z:float=lerpf(-738.,-737.5,clampf((x+66.)/-14.,0.,1.))
		frost_route.append(Vector3(x,high.land_face_y(x,z),z))
	var brass_route:Array=[]
	for a:Vector2 in [Vector2(-8.94,34.54),Vector2(-11.5,34.54),Vector2(-15.2,34.54),Vector2(-17.62,36.34)]:
		brass_route.append(wharf.to_global(Vector3(a.x,.84,a.y)))
	var cliff_route:Array=[]
	for index in range(9,-1,-2):cliff_route.append(cliff.lower_footway[index])
	cliff_route.append(cliff.lower_footway[0])
	cliff_route.append(cliff.lower_board+cliff.outer[0]*.35)
	var routes:=[frost_route,brass_route,cliff_route]
	for seat in [1,2]:
		var p=heroes[seat-1];var other=heroes[2-seat]
		other.collision_layer=0;other.set_physics_process(false)
		p.collision_layer=1;p.set_physics_process(true)
		p.respawned.connect(func():respawns+=1)
		for i in fires.size():
			var f=fires[i];var route:Array=routes[i]
			var other_cp:Vector3=state.checkpoint_for(3-seat)
			state.set_checkpoint(Vector3(4,0.5,2),seat)
			var initial:Vector3=route[0]
			p.revive(initial+Vector3.UP*.12);p.forced={"move":Vector3.ZERO}
			for t in 12:await physics_frame
			var start_count:=respawns
			var good:bool=await walk(p,route,p.char_name+" "+String(f.name)+" public approach")
			if not good:continue
			check(state.checkpoint_for(seat).is_equal_approx(f.checkpoint_position()),p.char_name+" walked to and banked "+String(f.name))
			check(state.checkpoint_for(3-seat).is_equal_approx(other_cp),p.char_name+" other seat untouched")
			var reverse:=route.duplicate();reverse.reverse()
			await walk(p,reverse,p.char_name+" "+String(f.name)+" continuous return")
			check(respawns==start_count,p.char_name+" no spontaneous recovery")
			await recover(p,f,seat,false)
			await walk(p,[route[mini(2,route.size()-1)]],p.char_name+" walks away from current pad")
			# Emulate an earlier save's exact stored center, which may have a
			# now-buried height. Do not modify checkpoint value during restore.
			var old:Vector3=state.RESTORED_CHECKPOINT_CENTERS[IDS[i]][0]
			state.set_checkpoint(old,seat)
			check(state.checkpoint_for(seat).is_equal_approx(old),"alias lookup keeps saved center before recovery")
			await recover(p,f,seat,true)
			# A returned pad can lie inside its own campfire's volume.
			# Normal physical entry may then update the legacy center to
			# that site's current center; that is not an unrelated reset.
			var cp_value:Vector3=state.checkpoint_for(seat)
			check((cp_value.is_equal_approx(old) or cp_value.is_equal_approx(f.checkpoint_position())) and state.checkpoint_for(3-seat).is_equal_approx(other_cp),"same legacy/current site progression, other seat preserved")
		p.set_physics_process(false);p.collision_layer=0
	print("RESTORED CP RESULT ",passes," passed / ",failures," failed")
	quit(int(failures>0))
func recover(p,f,seat:int,legacy:bool)->void:
	var before:=respawns
	var pad:Vector3=state.checkpoint_spawn_for(seat)
	check(pad.is_equal_approx(f.seat_pads[seat-1]),p.char_name+" "+("legacy" if legacy else "current")+" center resolves to own physical pad")
	p.forced={"move":Vector3.ZERO};p.respawn()
	for i in 40:await physics_frame
	check(respawns==before+1 and p.is_on_floor() and (p.global_position-pad).slide(Vector3.UP).length()<.55 and absf(p.global_position.y-pad.y)<1.5,p.char_name+" deliberate "+("legacy" if legacy else "current")+" return grounded at dry pad")
func walk(p,route:Array,caption:String)->bool:
	var count:=respawns
	for at:Vector3 in route:
		var arrived:=false
		for tick in 340:
			var delta:Vector3=(at-p.global_position).slide(Vector3.UP)
			if delta.length()<.44 and absf(at.y-p.global_position.y)<1.3 and p.is_on_floor():
				arrived=true;break
			if respawns!=count or p.fainted:break
			p.forced={"move":delta.normalized()*.68};await physics_frame
		if not arrived:
			print("STALL ",caption," pet=",p.global_position," target=",at," respawns=",respawns-count)
			for j in p.get_slide_collision_count():
				var hit=p.get_slide_collision(j);print("BLOCK ",hit.get_collider().get_path()," n=",hit.get_normal())
			check(false,caption);return false
	p.forced={"move":Vector3.ZERO}
	for i in 110:await physics_frame
	check(respawns==count,caption)
	return respawns==count
