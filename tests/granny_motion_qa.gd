extends "res://tests/traveller_motion_qa.gd"
## godot --headless --fixed-fps 60 -s tests/granny_motion_qa.gd

func props(p) -> void:
	var sk := rig(p)
	var original := (load("res://assets/models/folk/ram.glb") as PackedScene).instantiate()
	for part in ["GrannyRam_CompleteCane","GrannyRam_HangingWindChime","GrannyRam_Spectacles"]:
		var native := original.find_child(part,true,false) as MeshInstance3D
		var actual := sk.find_child(part,true,false) as MeshInstance3D
		check(actual!=null and native!=null and native.mesh==actual.mesh,part+" preserved source mesh")
	original.free()
	var cane := sk.get_node("GrannyRam_CompleteCane") as MeshInstance3D
	var a := cane.mesh.surface_get_arrays(0)
	var tip := PackedVector3Array()
	var rigid := true
	var stride: int = a[Mesh.ARRAY_WEIGHTS].size()/a[Mesh.ARRAY_VERTEX].size()
	for i in a[Mesh.ARRAY_VERTEX].size():
		if a[Mesh.ARRAY_VERTEX][i].y<.02:tip.append(a[Mesh.ARRAY_VERTEX][i])
		for j in stride:
			var row: int = i*stride+j
			if a[Mesh.ARRAY_WEIGHTS][row]>.001:
				rigid = rigid and cane.skin.get_bind_name(a[Mesh.ARRAY_BONES][row])==&"cane.prop"
	check(rigid and tip.size()>=12,"entire cane bound to the hand prop")
	var ctl = sk.get_node("GrannyMotion")
	var inv := sk.get_bone_global_rest(sk.find_bone("cane.prop")).affine_inverse()
	for clip in ["idle","walk","fidget","run","moves/cane_sweep","moves/cane_pivot_l","moves/cane_pivot_r"]:
		ctl._reset()
		var low := INF
		var high := -INF
		var grip := true
		var support := true
		var pinned := true
		var acting := 0.
		var clearance := INF
		for i in 48:
			var phase: float = i*p.anim.get_animation(clip).length/48.
			sample(p,clip,phase)
			var before := bone(p,"cane.prop")
			var hand := bone(p,"hand_cane.R").affine_inverse()*before
			var hoof_l := bone(p,"hoof.L")
			var hoof_r := bone(p,"hoof.R")
			var head := bone(p,"head")
			var jaw := sk.get_bone_pose(sk.find_bone("jaw"))
			var hook := sk.get_bone_pose(sk.find_bone("chime.hang")).origin
			var bridge := sk.get_bone_pose(sk.find_bone("spectacles.prop")).origin
			ctl._process_modification_with_delta(1./60.)
			var after := bone(p,"cane.prop")
			grip = grip and (bone(p,"hand_cane.R")*hand).is_equal_approx(after)
			support = support and bone(p,"hoof.L").is_equal_approx(hoof_l) and bone(p,"hoof.R").is_equal_approx(hoof_r)
			var native_low := INF
			for v in tip:native_low = minf(native_low,(before*inv*v).y)
			if native_low>=.0015:support = support and before.is_equal_approx(after)
			pinned = pinned and sk.get_bone_pose(sk.find_bone("jaw")).is_equal_approx(jaw)
			pinned = pinned and sk.get_bone_pose(sk.find_bone("chime.hang")).origin.is_equal_approx(hook)
			pinned = pinned and sk.get_bone_pose(sk.find_bone("spectacles.prop")).origin.is_equal_approx(bridge)
			var bell := bone(p,"chime.hang").origin
			clearance = minf(clearance,Vector2(bell.x,bell.z).length())
			acting = maxf(acting,(head.basis.z-bone(p,"head").basis.z).length())
			var pose := after*inv
			var y := INF
			for v in tip:y = minf(y,(pose*v).y)
			low = minf(y,low)
			high = maxf(y,high)
		print(clip," ferrule ",low," to ",high," hook ",clearance," head ",acting)
		check(grip,clip+" rigid cane grip")
		check(support,clip+" authored foot and support tracks")
		check(pinned,clip+" jaw, chime knot and nose bridge")
		if clip=="idle":check(low>.001 and high<.003,"idle plant")
		if clip=="walk":check(low>.001 and low<.003 and high>.035 and high<.046,"walking plant and lift")
		if clip=="fidget":
			check(low>.001 and high<.006,"listening plant")
			check(clearance>.26,"fidget hook clears hood and chest")
		if clip.begins_with("moves/"):
			check(acting>.087,clip+" readable anticipation")
			check(low>=0.,clip+" ferrule stays clear of floor")


func reactions(a,p) -> void:
	var ctl = rig(a).get_node("GrannyMotion")
	var other = rig(p).get_node("GrannyMotion")
	var air = root.get_node("Wind")
	var saved: Vector3 = air.current
	air.current = Vector3.ZERO
	other._reset()
	sample(a,"idle",.2,ctl,4)
	var first := bone(a,"chime.hang")
	var before := bone(a,"head")
	a.extra["rang"] = 1
	sample(a,"idle",.2,ctl,13)
	var listening := bone(a,"head")
	check(first.basis.y.distance_to(bone(a,"chime.hang").basis.y)>.04,"ring excites actual chime")
	check(ctl.attention>.45 and before.basis.z.distance_to(listening.basis.z)>.09,"NPC turns toward a ring")
	check(ctl.frames.length()>.001,"glasses trail the head")
	check(other.attention==0. and other.swing.is_zero_approx(),"actor-local ring response")
	sample(a,"idle",.2,ctl,185)
	check(ctl.attention<.001 and ctl.swing.length()<.003 and ctl.frames.length()<.001,"bell and lenses settle")
	air.current = Vector3(-7.,0.,2.)
	sample(a,"idle",.2,ctl,28)
	var sheltered: float = ctl.swing.length()
	a.position.y = 205.
	sample(a,"idle",.2,ctl,28)
	check(ctl.swing.length()>sheltered+.04 and ctl.swing.length()<=.601,"exposed chime catches local gust")
	air.current = Vector3.ZERO
	a.position.x += 10.
	sample(a,"idle",.2,ctl)
	check(ctl.swing.is_zero_approx() and ctl.speed.is_zero_approx(),"teleport clears inertia")
	a.position.x += .09
	sample(a,"idle",.2,ctl)
	check(ctl.speed.length()>1.,"hook acceleration moves chime")
	a.hide()
	sample(a,"idle",.2,ctl)
	check(not ctl.last_anchor.is_finite() and ctl.swing.is_zero_approx(),"hidden actor resets")
	a.show()
	p.fainted = true
	sample(p,"moves/cane_sweep",.45)
	var head := bone(p,"head")
	var bell := bone(p,"chime.hang")
	other._process_modification_with_delta(1./60.)
	check(bone(p,"head").is_equal_approx(head) and bone(p,"chime.hang").is_equal_approx(bell),"yield to knockdown")
	p.fainted = false
	air.current = saved


func run() -> void:
	root.add_child(stage)
	var g = npc("Granny Ram")
	var p = load("res://scripts/pet.gd").new()
	p.setup(Characters.named("Granny Ram"),"p1_")
	mount(p)
	for a in [g,p]:
		check(rig(a).has_node("CastMaterials") and rig(a).has_node("GrannyMotion"),"ordinary Granny installed")
	if not failures:
		pair(g,p,"ram")
		props(p)
		reactions(g,p)
	stage.queue_free()
	await process_frame
	print("GRANNY QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
