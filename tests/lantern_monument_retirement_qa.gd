extends SceneTree
## Native actual source region baseline/candidate compare. No fixture geometry.
## -- baseline out.json, or candidate out.json with same baseline reference.
var pass_count:=0
var fail_count:=0
var lower=load("res://scripts/world/lower_slopes.gd")
var land=load("res://scripts/world/lantern_land.gd")
var farm=load("res://scripts/world/farm_land.gd")
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	pass_count+=int(ok);fail_count+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
	return ok
func digest(value:Variant)->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(value))
	return ctx.finish().hex_encode()
func shape_stamp(c:CollisionShape3D)->String:
	var shape:=c.shape
	return digest([c.global_transform,c.disabled,shape.get_class(),PhysicsServer3D.shape_get_data(shape.get_rid())])
func inside_any(n:Node,roots:Array)->bool:
	for p in roots:
		if n==p or p.is_ancestor_of(n):return true
	return false
func shape_rows(n:Node,excluding:Array=[])->Array:
	var rows:Array=[]
	for c:CollisionShape3D in n.find_children("*","CollisionShape3D",true,false):
		if c.shape and c.get_parent() is StaticBody3D and not inside_any(c,excluding):
			rows.append(shape_stamp(c))
	rows.sort()
	return rows
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["baseline","candidate"]:quit(2);return
	var is_baseline:=args[0]=="baseline"
	land.old=lower.ground_y
	farm.old=lower.ground_y
	var town=load("res://scripts/world/lantern_place.gd").new().build(null)
	root.add_child(town)
	await physics_frame
	await physics_frame
	check(town.made.size()==35,"exact 35 authored town entity roots: "+str(town.made.size()))
	check(town.houses().size()==16,"all 15 houses and pagoda remain")
	check(town.pots.size()==18,"all 18 original smashable pots remain")
	check(is_instance_valid(town.land) and town.land.is_inside_tree(),"genuine terrain built")
	check(is_instance_valid(town.snowman) and town.snowman.is_inside_tree(),"original snowman built")
	check(is_instance_valid(town.sky) and town.sky.is_inside_tree(),"SkyLanterns built after statue call location")
	check(is_instance_valid(town.flock) and town.flock.is_inside_tree(),"Flock built after statue call location")
	check(town.statues.size()==(3 if is_baseline else 0),"expected monument roots")
	var old_shapes:Array=[]
	for st in town.statues:
		old_shapes.append_array(shape_rows(st))
	old_shapes.sort()
	check(old_shapes.size()==(6 if is_baseline else 0),"six actual old plinth + statue-only collider shapes or none")
	var static_shapes=shape_rows(town,town.statues)
	var root_rows:Array=[]
	for key in town.made:
		var n:Node3D=town.made[key]
		root_rows.append([str(key),n.global_transform,shape_rows(n)])
	var pots:Array=[]
	for n in town.pots:pots.append([n.global_transform,n.kind])
	var snapshot={
		"roots":digest(root_rows),"nonstatue_static_colliders":digest(static_shapes),"nonstatue_static_shapes":static_shapes.size(),
		"pots":digest(pots),"snowman":str(town.snowman.global_transform),"sky":str(town.sky.global_transform),"flock":str(town.flock.global_transform),
		"old_statue_static_shapes":old_shapes.size()
	}
	print("ACTUAL_SOURCE_CENSUS ",JSON.stringify(snapshot))
	if is_baseline:
		var w:=FileAccess.open(args[1],FileAccess.WRITE)
		if check(w!=null,"baseline evidence file created"):
			w.store_string(JSON.stringify(snapshot))
			w.close()
	else:
		var r:=FileAccess.open(args[1],FileAccess.READ)
		if check(r!=null,"original baseline evidence available"):
			var orig:Dictionary=JSON.parse_string(r.get_as_text())
			for key in ["roots","nonstatue_static_colliders","nonstatue_static_shapes","pots","snowman","sky","flock"]:
				check(int(snapshot[key])==int(orig[key]) if key=="nonstatue_static_shapes" else str(snapshot[key])==str(orig[key]),"unchanged native original "+key)
		check(town.find_children("Statue_*","Node3D",true,false).is_empty(),"no named old monument trees")
		var label_exists:=false
		for label:Label3D in town.find_children("*","Label3D",true,false):
			if label.text=="OUR HERO":label_exists=true
		check(not label_exists,"no legacy plaque")
	print("LANTERN MONUMENT NATIVE ",pass_count,"/",pass_count+fail_count)
	town.queue_free()
	await process_frame
	quit(int(fail_count>0))
