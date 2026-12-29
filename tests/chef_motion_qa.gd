extends "res://tests/cast_performance_qa.gd"
## godot --headless --fixed-fps 60 -s tests/chef_motion_qa.gd
const CHEF := preload("res://scripts/visual/chef_gait.gd")
const REBASE := preload("res://scripts/visual/chef_elbow_rebase.gd")
const ARM := [&"upperarm.R",&"forearm.R",&"wrist.R",&"paw_digits.R"]
var finger_center := Vector3.ZERO

class SlapHost extends Node3D:
	var players: Array = []
	func local_split_menu_mode() -> bool:return true


func seat(prefix: String):
	var p = load("res://scripts/pet.gd").new()
	p.setup(Characters.named("Chef Whiskers"),prefix)
	return mount(p)


func town(role: String):
	var cat = load("res://scripts/npc.gd").new()
	return mount(cat.setup({"model":"cat_frantic","role":role,"name":"Chef Whiskers",
		"at":Vector3.ZERO,"vary":false,"height":.95,"resident_visual":true},null))


func shell(p) -> void:
	var sk := rig(p)
	var mat = sk.get_node("CastMaterials")
	var body: MeshInstance3D = mat.body
	var mesh: ArrayMesh = body.mesh
	var skin := body.skin
	var native := (load("res://assets/models/folk/cat_frantic.glb") as PackedScene).instantiate()
	var raw := native.find_child(str(body.name),true,false) as MeshInstance3D
	var box: Array = [null]
	p._aabb(native,Transform3D.IDENTITY,box,true)
	check(is_equal_approx(p.body_h,box[0].size.y*p.model.scale.x),"gameplay height uses the original scan")
	check(sk.get_bone_count()==29 and skin.get_bind_count()==29,"all 29 Chef controls")
	check(sk.get_node("ChefHatCrown").mesh==native.find_child("ChefHatCrown",true,false).mesh,"original crown and cap")
	check(mesh.get_surface_count()==3 and mesh.get_blend_shape_count()==2,"paint, cap, pupil inlay and waistcoat modes")
	var ids := {}
	var directed := {}
	var rows := {}
	var closed := true
	var seam := true
	var weights_ok := true
	var separated := true
	var pupils := true
	var paw_faces := 0
	var fingers := 0
	for s in mesh.get_surface_count():
		check(mesh.surface_get_material(s)==raw.mesh.surface_get_material(s),"retained artwork "+str(s))
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var stride := int(b.size()/v.size())
		var arm := PackedByteArray()
		var weld := PackedInt32Array()
		for i in v.size():
			if not ids.has(v[i]):ids[v[i]]=ids.size()
			var id: int = ids[v[i]]
			weld.append(id)
			var total := 0.
			var right := 0.
			var row := {}
			for k in stride:
				var j := i*stride+k
				var name := skin.get_bind_name(b[j])
				var weight := w[j]
				if weight>0.:row[name]=weight
				if name in ARM:right+=weight
				if name==&"paw_digits.R" and weight>.7:
					finger_center += v[i]
					fingers+=1
				if s==2 and weight>0.:pupils = pupils and name==&"head"
				total += weight
			weights_ok = weights_ok and absf(total-1.)<.00025
			separated = separated and (right==0. or right>.9997)
			arm.append(1 if right>.5 else 0)
			if rows.has(id):seam = seam and rows[id]==row
			else:rows[id] = row
		for i in range(0,f.size(),3):
			var first := arm[f[i]]
			paw_faces += first
			closed = closed and (v[f[i+1]]-v[f[i]]).cross(v[f[i+2]]-v[f[i]]).length_squared()>1.e-16
			for j in 3:
				separated = separated and first==arm[f[i+j]]
				var edge := Vector2i(weld[f[i+j]],weld[f[i+(j+1)%3]])
				closed = closed and not directed.has(edge)
				directed[edge] = true
	for edge: Vector2i in directed:
		closed = closed and directed.has(Vector2i(edge.y,edge.x))
	check(closed,"closed oriented body and arm including both material seams")
	check(seam and weights_ok,"normalized skin and equal weights across every texture cut")
	check(separated and paw_faces>1067 and fingers>20,"sealed arm has no weighted bridge to face")
	check(pupils,"no mouth, paw or leg motion reaches either pupil")
	finger_center /= maxi(1,fingers)
	print("Chef shell ",ids.size()," welded vertices, ",paw_faces," independent arm triangles")
	var coat: MeshInstance3D = mat.coat
	check(coat.skin==skin and coat.mesh.surface_get_array_len(0)==425*5,"tufts share original bind")
	check(coat.mesh._surfaces[0].get("lods",[]).size()==4,"two lighter fur levels")
	check(coat.visibility_range_end==(13. if mat.FINE.lite else 25.),"platform fur cutoff")
	for mode in coat.mesh.surface_get_blend_shape_arrays(0):
		var delta: PackedVector3Array = mode[Mesh.ARRAY_VERTEX]
		var pinned := true
		for i in range(0,delta.size(),5):
			pinned = pinned and delta[i].is_zero_approx() and delta[i+1].is_zero_approx() and delta[i+4].length()>.001
		check(pinned,"fur moves only beyond the root")
	for mode in mesh.surface_get_blend_shape_arrays(0):
		var count := 0
		for delta: Vector3 in mode[Mesh.ARRAY_VERTEX]:
			if delta.length()>.001:count+=1
		check(count>100 and count<3000,"localized waistcoat motion")
	native.free()


func paw(a) -> Vector3:
	var sk := rig(a)
	var j := sk.find_bone("paw_digits.R")
	return sk.get_bone_global_pose(j)*sk.get_bone_global_rest(j).affine_inverse()*finger_center


func performance(p) -> void:
	var sk := rig(p)
	var ctl = sk.get_node("ChefMotion")
	check(REBASE.matches(p.anim,p.anim.get_animation("walk"),CHEF.WALK),"playable walk retained")
	check(REBASE.matches(p.anim,p.anim.get_animation("run"),CHEF.RUN),"playable run retained")
	for clip in ["idle","walk","run","moves/honey_slap","moves/cat_pounce_l","moves/cat_pounce_r"]:
		ctl._reset()
		var attached := true
		var contacts := true
		var min_paw := Vector3.INF
		var max_paw := -Vector3.INF
		var first := Vector3.ZERO
		var last := Vector3.ZERO
		var counter := 0.
		for i in 48:
			var t := i/48.
			var time: float = t*p.anim.get_animation(clip).length
			sample(p,clip,time)
			var left := bone(p,"toe_pad.L")
			var right := bone(p,"toe_pad.R")
			var jaw := sk.get_bone_pose(sk.find_bone("jaw"))
			ctl._process_modification_with_delta(1./60.)
			contacts = contacts and left.is_equal_approx(bone(p,"toe_pad.L")) and right.is_equal_approx(bone(p,"toe_pad.R"))
			contacts = contacts and jaw.is_equal_approx(sk.get_bone_pose(sk.find_bone("jaw")))
			if i==19 and clip=="moves/honey_slap":
				check(ctl.swipe and ctl.swipe.visible and ctl.swipe.stroke.get_surface_count()==1,"honey arc follows the contact swing")
				var tip: Vector3 = sk.to_local(ctl.swipe.points[-1])
				check(tip.distance_to(paw(p))<.1 and ctl.swipe.points.size()<=9,"short stroke on the leading digits")
			var digit := paw(p)
			min_paw = min_paw.min(digit)
			max_paw = max_paw.max(digit)
			if i==9:first=digit
			if i==22:last=digit
			counter += (right.origin.z-.01)*(digit.z-.115)
			var pivot: Vector3 = ctl.SHOULDER
			for joint in [&"chest",&"upperarm.R"]:
				var j := sk.find_bone(joint)
				var map := sk.get_bone_global_pose(j)*sk.get_bone_global_rest(j).affine_inverse()
				if joint==&"chest":pivot=map*ctl.SHOULDER
				else:attached = attached and pivot.distance_to(map*ctl.SHOULDER)<.00002
		print(clip," finger range ",min_paw," ",max_paw," stride ",counter)
		check(not ctl.swipe or not ctl.swipe.visible,clip+" no lingering slash")
		check(attached,clip+" locked shoulder socket")
		check(contacts,clip+" planted toes and lip sync retained")
		if clip=="idle":check(min_paw.y>.61,"frantic paw returns to temple")
		if clip in ["walk","run"]:
			check(max_paw.y<.39 and min_paw.y>.045,"naturally lowered "+clip+" paw")
			check(max_paw.z-min_paw.z>.16 and counter<-.13,"arm opposes right foot through "+clip)
		if clip=="moves/honey_slap":
			check(first.x-last.x>.44 and max_paw.z>.34,"paw crosses forward through contact window")
		if clip.begins_with("moves/cat_pounce"):check(max_paw.x>.35,clip+" paw flares out")


func roles(a,p,q) -> void:
	var ctl = rig(p).get_node("ChefMotion")
	var other = rig(q).get_node("ChefMotion")
	var mat = rig(p).get_node("CastMaterials")
	var peer = rig(q).get_node("CastMaterials")
	check(mat.body.mesh==peer.body.mesh and mat.body!=peer.body,"shared mesh, independent poses")
	mat.step(1./60.,Vector3(-3.,0.,-4.),Vector3(-2.,-7.,2.),1.,1.)
	check(mat._cloth.y>.08 and mat._fur.x>.1 and peer._cloth.is_zero_approx(),"cloth and fur respond independently")
	ctl._reset()
	ctl.air = null
	sample(p,"idle",.10,ctl,2)
	var base := bone(p,"chef_hat_crown")
	p.position.x += .125
	sample(p,"idle",.10,ctl,4)
	check(ctl.crown.length()>.015 and ctl.crown.length()<=.1501,"bounded inertial crown motion")
	check(not bone(p,"chef_hat_crown").basis.is_equal_approx(base.basis) and other.crown.is_zero_approx(),"only moving seat tips its hat")
	sample(p,"idle",.10,ctl,120)
	check(ctl.crown.length()<.001,"hat settles")
	p.position.z+=10.
	sample(p,"idle",.10,ctl)
	check(ctl.crown.is_zero_approx() and ctl.rate.is_zero_approx(),"teleport resets hat")
	p.fainted=true
	sample(p,"walk",.18)
	var wrist := bone(p,"wrist.R")
	ctl._process_modification_with_delta(1./60.)
	check(wrist.is_equal_approx(bone(p,"wrist.R")),"knockdown retains authority")
	p.fainted=false
	var far = load("res://scripts/far_animation_rest.gd").new()
	var kitchen = rig(a).get_node("ChefMotion")
	far.suspend(a,a.model)
	check(not kitchen.active,"distant resting cat suspends acting")
	far.resume(a)
	check(kitchen.active,"nearby cat resumes")
	sample(a,"walk",.11,kitchen,18)
	check(paw(a).y<.42,"kitchen cat lowers the same paw")
	a.alt_model("cat_honey")
	a._swap(true)
	check(a.alt.visible and not a.model.visible and a.anim==a.alt_anim,"original jar carry displayed")
	check(not a.alt.find_child("ChefMotion",true,false) and not a.alt.find_child("GuardHairs",true,false),"carry skin left alone")
	kitchen._process_modification_with_delta(1./60.)
	check(not kitchen.last_head.is_finite(),"hidden chef clears secondary motion")
	a._swap(false)
	check(a.model.visible and a.anim==a.main_anim,"restores primary chef")
	var farm = town("farm_cat")
	check(not rig(farm).has_node("ChefMotion") and not rig(farm).has_node("CastMaterials"),"farm role unchanged")
	var host := SlapHost.new()
	host.players=[{"pet":p,"leaving":false},{"pet":q,"leaving":false}]
	root.add_child(host)
	host.add_to_group("stiffles_graphics_host")
	p.position=Vector3(0.,1.1,0.)
	q.position=Vector3(0.,1.1,1.5)
	p.facing=Vector3.BACK
	p.controlled=true
	q.controlled=true
	check(p._chef_slap() and p._chef_slap_until>p.power_t and q.squish_t>0.,"actual local Honey Slap squishes nearby buddy")
	host.free()


func run() -> void:
	root.add_child(stage)
	var p = seat("p1_")
	var q = seat("p2_")
	var a = town("cat")
	for person in [p,q,a]:
		check(rig(person).has_node("ChefMotion") and rig(person).has_node("CastMaterials"),"chef installed")
	if failures==0:
		shell(p)
		performance(p)
		roles(a,p,q)
	stage.queue_free()
	await process_frame
	print("CHEF MOTION QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
