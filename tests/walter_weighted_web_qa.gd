extends SceneTree
## Native imported mesh contact and weighted toe-tip flight through two real Pets.

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, desc: String) -> bool:
	if not ok:
		printerr("WALTER WEB FAIL: ",desc)
		quit(1)
	return ok


func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func get_skin_name(skin: Skin, sk: Skeleton3D, slot: int) -> StringName:
	var name := skin.get_bind_name(slot)
	if not name.is_empty():
		return name
	return sk.get_bone_name(skin.get_bind_bone(slot))


func weighted_vertex(a: Array, i: int, skin: Skin, sk: Skeleton3D) -> Vector3:
	var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
	var joint_array: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var influences := int(joint_array.size() / a[Mesh.ARRAY_VERTEX].size())
	var result := Vector3.ZERO
	for k in influences:
		var index := i * influences + k
		if weights[index] <= 0.0001:
			continue
		var bind := joint_array[index]
		var j := sk.find_bone(get_skin_name(skin,sk,bind))
		result += (sk.get_bone_global_pose(j) * skin.get_bind_pose(bind) * p) * weights[index]
	return result


func weight_on(a: Array, i: int, skin: Skin, sk: Skeleton3D, keys: Array) -> float:
	var joint_array: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var influences := int(joint_array.size() / a[Mesh.ARRAY_VERTEX].size())
	var total := 0.0
	for k in influences:
		var index := i * influences + k
		if weights[index] <= .0001:
			continue
		if get_skin_name(skin,sk,joint_array[index]) in keys:
			total += weights[index]
	return total


func run() -> void:
	var game := Node3D.new()
	root.add_child(game)
	current_scene=game
	var game_pet := load("res://scripts/pet.gd") as GDScript
	var defs := load("res://scripts/characters.gd") as GDScript
	var flyers := []
	for j in 2:
		var pet = game_pet.new()
		pet.setup(defs.named("Walter"), "p%d_" % (j+1))
		pet.controlled = true
		pet.facing = Vector3.BACK
		pet.forced = {"move":Vector3.ZERO}
		pet.position = Vector3(-6+12*j,1,0)
		game.add_child(pet)
		flyers.append(pet)

	var p = flyers[0]
	var other = flyers[1]
	var rig: Node3D = p.model
	var mesh := rig.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var sk := rig.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var skin := mesh.skin
	var l := sk.find_bone("foot.L")
	var r := sk.find_bone("foot.R")
	var data := mesh.mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var in_contact := {}
	var area := 0.0
	var toe := -1
	var toe_z := -INF
	var bound := [0.0,0.0]
	var wing := [0.0,0.0]
	var scarf_vertices:=0
	for k in pts.size():
		var v := pts[k]
		var side := 0 if v.x < 0.0 else 1
		var wing_joints := ["upperarm.L","forearm.L","walter_flipper_tip.L"] if side==0 else ["upperarm.R","forearm.R","walter_flipper_tip.R"]
		var bound_weight := weight_on(data,k,skin,sk,wing_joints)
		var scarf_weight := weight_on(data,k,skin,sk,["walter_scarf_tail","walter_scarf_tip"])
		if scarf_weight>.65:
			scarf_vertices+=1
		# The original trailing scarf was incorrectly bound to the left wing.
		# Now it is independently articulated cloth, not the torso silhouette.
		if v.y>.43 and v.y<.70 and bound_weight<.15 and scarf_weight<.15:
			bound[side] = maxf(bound[side],absf(v.x))
		if v.y>.45 and bound_weight>.75:
			wing[side] = maxf(wing[side],absf(v.x))
		if v.x>.10 and v.y>.0001 and v.y<.016 and normals[k].y<-.3 and weight_on(data,k,skin,sk,["foot.R","walter_web_toes.R"])>.9:
			in_contact[k] = true
			if v.z > toe_z:
				toe_z = v.z
				toe = k
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		if in_contact.has(a) and in_contact.has(b) and in_contact.has(c):
			area += absf((pts[b]-pts[a]).cross(pts[c]-pts[a]).y) * .5
	print("WEB NEUTRAL area ",area," contact vertices ",in_contact.size()," weighted toe ",pts[toe] if toe>=0 else Vector3.INF,
		" wing/body x gaps ",wing[0]-bound[0]," / ",wing[1]-bound[1])
	if not check(area>.008 and in_contact.size()>65 and toe_z>.120,"heel-only fake contact or toes not on foot bone"):return
	if not check(wing[0]-bound[0]>.16 and wing[1]-bound[1]>.16,"neutral flipper lost outboard separation"):return
	if not check(scarf_vertices>50,"trailing scarf should have its own articulated weights"):return

	var floor := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60,1,100)
	col.shape = box
	floor.add_child(col)
	floor.position.y = -.50
	game.add_child(floor)
	await ticks(22)
	if not check(p.is_on_floor() and other.is_on_floor(),"floor before flight"):return
	var initial: float = p.global_position.y
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(8)
	if not check(p.walter_flight==0.0 and p.global_position.y>initial,"first belly jump started flight"):return
	p.forced.jump=true
	await ticks(6)
	if not check(p.walter_flight>0.0 and p.cur_anim=="flap" and other.walter_flight==0.0,"owner-only second jump lost"):return
	var motor := sk.get_node("WalterAirPaddle")
	var tip_samples := PackedVector3Array()
	var lifts := PackedFloat32Array()
	motor.modification_processed.connect(func():
		if motor.paddle_strength()>.85:
			var delta := weighted_vertex(data,toe,skin,sk) - sk.get_bone_global_pose(r).origin
			tip_samples.append(delta)
			lifts.append(sk.get_bone_global_pose(l).origin.z-sk.get_bone_global_pose(r).origin.z))
	var highest := 0.0
	var longest := 0.0
	for tick in 114:
		await ticks(1)
		highest = maxf(highest,p.global_position.y-initial)
		longest = maxf(longest,motor.flutter_cycles)
	var tip_min := INF
	var tip_max := -INF
	var crossings := 0
	var last_sign := 0
	for k in tip_samples.size():
		tip_min = minf(tip_min,tip_samples[k].y)
		tip_max = maxf(tip_max,tip_samples[k].y)
		var wing_phase := 1 if lifts[k]>.014 else (-1 if lifts[k]<-.014 else 0)
		if wing_phase!=0:
			if last_sign!=0 and last_sign!=wing_phase:
				crossings += 1
			last_sign=wing_phase
	print("WEIGHTED FLUTTER right toe vertical range ",tip_min," .. ",tip_max," / ",tip_samples.size(),
		" frames; foot alternations ",crossings,", cycles ",longest,", climb ",highest)
	if not check(tip_samples.size()>30 and tip_max-tip_min>.018 and crossings>=7,"visible weighted right web fails to kick"):return
	if not check(highest>2.3 and longest>5.0 and p.walter_flight==0.0 and other.walter_flight==0.0,"flight or seat regression"):return
	print("WALTER WEB NATIVE PASS")
	quit(0)
