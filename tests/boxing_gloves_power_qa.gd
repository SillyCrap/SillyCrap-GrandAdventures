extends SceneTree
## Run on a disposable profile; real Main, all selectable characters, five seats.

func _initialize() -> void:
	call_deferred("run")


func require(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("BOXING POWER FAIL: ", reason)
		quit(1)
	return ok


func step(frames: int) -> void:
	for i in frames:
		await physics_frame


func gloves(p) -> Array[Node]:
	var result: Array[Node] = []
	for m in p.model_root.find_children("*", "MeshInstance3D", true, false):
		if m.is_in_group("power_glove"):
			result.append(m)
	return result


func run() -> void:
	for hero in ["larry", "stiffles"]:
		var base := (load("res://assets/models/%s.glb" % hero) as PackedScene).instantiate()
		var bare := base.find_children("glove_*", "MeshInstance3D", true, false).is_empty()
		base.free()
		if not require(bare, hero+" still has an embedded boxing glove"):return
	var powers = load("res://scripts/powers.gd")
	var game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 500:
		if game.pause!=null and game.is_processing():break
		await process_frame
	if not require(game.pause!=null,"Main startup"):return
	game.start(0,0)
	var players: Array = [game.player(1)]
	for i in range(2, Characters.MAX_PLAYERS+1):
		players.append(game.join(i,i-1))
	for seat in players:
		if not require(seat!=null,"five local seats"):return
	# As in roster_cards_qa, allow the actual arrival animation to finish.
	for i in 150:
		if not players[4].pet.dozing:break
		await process_frame
	if not require(not players[4].pet.dozing,"seat 5 arrival complete"):return
	for def: Dictionary in Characters.ALL:
		var label: String=def.name
		var a=players[0]
		var b=players[4]
		if a.pet.char_name!=label and not require(game.play_as(a,label),label+" selection seat 1"):return
		if b.pet.char_name!=label and not require(game.play_as(b,label),label+" duplicate selection seat 5"):return
		var p=a.pet
		var buddy=b.pet
		if not require(p!=buddy and gloves(p).is_empty() and gloves(buddy).is_empty(),label+" baseline has gloves"):return
		powers.grant(p,"gloves")
		var pair:=gloves(p)
		if not require(p.power=="gloves" and pair.size()==2 and gloves(buddy).is_empty(),label+" glove pickup or seat bleed"):return
		var anchors: Array=p.model_root.get_meta("power_glove_anchors",[])
		if not require(anchors.size()==2,label+" got placeholder gloves"):return
		for i in anchors.size():
			var anchor: BoneAttachment3D=anchors[i]
			var glove := anchor.get_child(0) as MeshInstance3D
			var sk:=anchor.get_parent() as Skeleton3D
			if not require(glove!=null and glove.mesh.get_surface_count()==2 and anchor.bone_idx>=0,label+" missing separate cuff or valid bone"):return
			if p.who in ["larry","stiffles"]:
				if not require(anchor.bone_name==["FL_hoof","FR_hoof"][i],label+" wrong hoof attachment"):return
			else:
				if not require(String(anchor.bone_name).ends_with([".L",".R"][i]),label+" wrong side"):return
			sk.force_update_all_bone_transforms()
			var bone_pose := sk.get_bone_global_pose(anchor.bone_idx)
			if not require(anchor.transform.origin.distance_to(bone_pose.origin)<.01,label+" glove doesn't track limb bone"):return
			var expected := sk.to_global(bone_pose*glove.position)
			if not require(glove.global_position.distance_to(expected)<.02,label+" glove fitting transform is detached"):return
		powers.grant(p,"gloves")
		if not require(gloves(p).size()==2,label+" duplicate glove power stacked meshes"):return
		powers.grant(buddy,"gloves")
		p.power_t=p.power_until
		powers.tick(p,.02)
		if not require(p.power=="" and gloves(p).is_empty() and gloves(buddy).size()==2,label+" timeout or cross-seat cleanup"):return
		powers.grant(buddy,"honey")
		if not require(buddy.power=="honey" and gloves(buddy).is_empty(),label+" switching power left gloves equipped"):return
		powers.end(buddy)
		await step(1)
		print("BOXING POWER ",label," bare / equipped / replaced / expired / isolated")
	powers.grant(players[4].pet,"gloves")
	for i in range(4):
		if not require(gloves(players[i].pet).is_empty(),"seat 5 equipment appeared on seat %d"%(i+1)):return
	powers.end(players[4].pet)
	# The unlock is not forced or saved, but give the exact articulated
	# Super Slug model the same equipment and exercise both animated elbows.
	var slug_root:=Node3D.new()
	root.add_child(slug_root)
	var slug = load("res://scripts/honey_slug.gd").new().build(true)
	slug_root.add_child(slug)
	powers._gloves_on(slug_root,1.,slug,"super_slug")
	var slug_gear: Array=slug_root.get_meta("power_glove_anchors",[])
	if not require(slug_gear.size()==2,"Super Slug needs both fitted gloves"):return
	for side in slug_gear.size():
		if not require(slug_gear[side].get_parent()==slug.elbows[side] and slug_gear[side].get_child(0).mesh.get_surface_count()==2,
				"Super Slug glove is not on its animated elbow"):return
	var original: Vector3 = slug_gear[0].get_child(0).global_position
	slug.swig=2.35
	slug.pose(.6,3.2,1.,true)
	await process_frame
	if not require(original.distance_to(slug_gear[0].get_child(0).global_position)>.07,"Super Slug glove not following its hand"):return
	powers._gloves_off(slug_root)
	if not require(slug.elbows[0].get_node_or_null("SlugBoxingGear0")==null,"Super Slug glove didn't unequip"):return
	print("BOXING POWER PASS: ",Characters.ALL.size()," roster definitions across five local seats plus articulated Super Slug")
	quit()
