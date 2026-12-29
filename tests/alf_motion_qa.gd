extends "res://tests/cast_performance_qa.gd"
## godot --headless --fixed-fps 60 -s tests/alf_motion_qa.gd
var music: Script
const DETAIL := preload("res://scripts/visual/how_fine.gd")


func seat(prefix: String):
	var p = load("res://scripts/pet.gd").new()
	p.setup(Characters.named("Alf"),prefix)
	return mount(p)


func shape(mesh: ArrayMesh, faces: int) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ids := {}
	var rows := {}
	var directed := {}
	var seam := true
	var valid := true
	var closed := true
	check(mesh.get_blend_shape_count()==2 and mesh.get_surface_count()==1 and f.size()==3*faces,"fitted "+str(faces))
	for i in v.size():
		if not ids.has(v[i]):ids[v[i]]=ids.size()
		var row := {}
		var total := 0.
		for k in range(4*i,4*i+4):
			var w: float = a[Mesh.ARRAY_WEIGHTS][k]
			if w>0.:row[a[Mesh.ARRAY_BONES][k]]=w
			total += w
		valid = valid and absf(total-1.)<.00025
		if rows.has(v[i]):seam = seam and rows[v[i]]==row
		else:rows[v[i]]=row
	for j in range(0,f.size(),3):
		for k in 3:
			var edge := Vector2i(ids[v[f[j+k]]],ids[v[f[j+(k+1)%3]]])
			closed = closed and edge.x!=edge.y and not directed.has(edge)
			directed[edge]=true
	for edge: Vector2i in directed:
		closed = closed and directed.has(Vector2i(edge.y,edge.x))
	check(closed,"two opposing faces per welded edge")
	check(valid and seam,"normalized consistent skin across UV seams")
	var modes := mesh.surface_get_blend_shape_arrays(0)
	for index in modes.size():
		var threshold := .1*(Vector3(.014,.006,0.) if index==0 else Vector3(-.012,.014,-.017)).length()
		var moving := 0
		for delta: Vector3 in modes[index][Mesh.ARRAY_VERTEX]:
			if delta.length()>threshold:moving+=1
		check(moving==115,"movement limited to headband folds")
	return rows


func motion(p) -> void:
	var sk := rig(p)
	var ctl = sk.get_node("AlfMotion")
	var face = sk.get_node("FacePose")
	check(sk.get_bone_count()==22 and face.jaw==sk.find_bone("alf_jaw") and not face.muzzle,"original rig and dedicated jaw")
	sample(p,"idle",.2)
	var mouth := bone(p,"alf_jaw")
	face._apply_mouth(.9,1.,0.)
	check(not mouth.is_equal_approx(bone(p,"alf_jaw")),"voice moves the lip")
	ctl.clock = .31
	sample(p,"idle",.2,ctl)
	var ear := sk.find_bone("alf_ear.L")
	check(sk.get_bone_pose_rotation(ear).angle_to(sk.get_bone_rest(ear).basis.get_rotation_quaternion())>.19,"first ear flick")
	var toe := sk.find_bone("frontfetlock.L")
	var curl := 0.
	var planted := true
	for i in 48:
		sample(p,"run",i/48.*p.anim.get_animation("run").length,ctl)
		var angle := sk.get_bone_pose_rotation(toe).angle_to(sk.get_bone_rest(toe).basis.get_rotation_quaternion())
		curl = maxf(curl,angle)
		if sk.get_bone_global_pose(toe).origin.y<=sk.get_bone_global_rest(toe).origin.y+.013:
			planted = planted and angle<.001
	check(planted and curl>.035,"fetlock rolls only off the ground")
	sample(p,"moves/parting_hoof",.24,ctl,12)
	check(ctl.tilt.x<-.11,"attack snap")
	sample(p,"moves/soft_retreat_l",.28,ctl,12)
	check(ctl.tilt.y<-.17,"look left")
	sample(p,"moves/soft_retreat_r",.28,ctl,12)
	check(ctl.tilt.y>.17,"reverse the dodge")
	p.velocity = Vector3.RIGHT*6.
	sample(p,"idle",.2,ctl)
	check(ctl.pin.y>.02 and ctl.pin.length()<=.43,"inertial ear and tuft")
	p.fainted=true
	sample(p,"idle",.2,ctl)
	check(not ctl.last.is_finite(),"knockout releases the rig")
	p.fainted=false
	p.velocity = Vector3.ZERO


func concert(p,q,a) -> void:
	var sk := rig(p)
	var mat = sk.get_node("CastMaterials")
	var coat: MeshInstance3D = mat.coat
	var normal := shape(mat.body.mesh,7946)
	var playing := shape(load(music.FITTED_BODY),6854)
	var fur: Array = coat.mesh.surface_get_arrays(0)
	var near := {}
	for at: Vector3 in normal:
		if not playing.has(at):continue
		var grid := Vector3i((at*100000.).round())
		near[grid]=at
	var shared := 0
	var error := 0.
	for i in range(0,fur[Mesh.ARRAY_VERTEX].size(),5):
		var middle: Vector3 = (fur[0][i]+fur[0][i+1])*.5
		var out: Vector3 = (fur[1][i]+fur[1][i+1]).normalized()
		var grid := Vector3i(((middle+out*.00192)*100000.).round())
		# Mesh normal encoding may perturb an inset by one 10 um cell.
		if not near.has(grid):
			for off: Vector3i in [Vector3i.UP,Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				if near.has(grid+off):
					grid += off
					break
		if not near.has(grid):continue
		shared+=1
		for j in 22:
			error = maxf(error,absf(normal[near[grid]].get(j,0.)-playing[near[grid]].get(j,0.)))
	print("Fleece roots ",shared," influence difference ",error)
	check(shared==585 and error<.001,"fleece attached to both bodies")
	var original: Mesh = mat.body.mesh
	var paint: Material = mat.body.get_active_material(0)
	p.guitar_visual = music.make_for(p,p.model)
	var act = p.guitar_visual
	var notes = act.notes
	check(notes.slots.size()==(3 if DETAIL.lite else 5),"bounded note pool")
	mat.body.set_blend_shape_value(1,.27)
	p.guitar_time = 4.8
	var cues := 0
	var aligned := true
	var hopped := false
	var before := 0
	for i in 210:
		var next: float = p.guitar_notes.get("next_note",0.)
		p._guitar_tick(true,0.,1./60.)
		if next!=p.guitar_notes.get("next_note",0.):cues+=1
		if notes.count!=before:
			var tip: Vector3 = act.prop.transform*Vector3(-.023,0.,.056)
			aligned = aligned and tip.distance_to(notes.slots[notes.next-1].position)<.001
			before = notes.count
		for k in notes.slots.size():
			if notes.slots[k].visible and notes.slots[k].position.y>notes.starts[k].y+.27:hopped=true
		sample(p,"idle",.3,sk.get_node("AlfMotion"))
		if act.pose.active:act.pose._process_modification_with_delta(1./60.)
	check(notes.count==cues and cues>4 and aligned and hopped,"one rising accent per real player strum")
	check(act.patched and act.pose.rear>.99 and act.prop.basis.x.x<0.,"upside-down guitar and rear")
	check(mat.body.mesh==act.repaired and mat.body.get_active_material(0)==paint and mat.coat==coat,"single guitar, same paint and fleece")
	check(is_equal_approx(mat.body.get_blend_shape_value(1),.27),"headband holds its pose through the swap")
	check(not q.guitar_visual and rig(q).get_node("CastMaterials").body.mesh==original,"second player undisturbed")
	for i in 30:p._guitar_tick(false,0.,1./60.)
	check(not act.patched and mat.body.mesh==original and not act.prop.visible,"jump puts instrument away")
	check(notes.slots.all(func(n):return not n.visible),"no lingering notes")
	var far = load("res://scripts/far_animation_rest.gd").new()
	far.suspend(a,a.model)
	check(not rig(a).get_node("AlfMotion").active,"distant Alf pauses")
	far.resume(a)
	check(rig(a).get_node("AlfMotion").active,"nearby Alf resumes")
	a.start_guitar()
	a._play_tune()
	for i in 25:a.guitar_visual.tick(true,1./60.)
	check(a.guitar_visual.notes.count==1 and a.guitar_visual.notes.slots[0].visible,"live town player uses the same cue")
	a.hide()
	a.guitar_visual.tick(true,1./60.)
	check(not a.guitar_visual.notes.slots[0].visible,"hide clears note pool")


func run() -> void:
	music = load("res://scripts/props/alf_performance.gd")
	root.add_child(stage)
	var p = seat("p1_")
	var q = seat("p2_")
	var a = npc("Alf")
	for actor in [p,q,a]:
		check(rig(actor).has_node("AlfMotion") and rig(actor).has_node("CastMaterials"),"Alf installed")
	if failures==0:
		check_materials(p,"alf")
		motion(p)
		concert(p,q,a)
	stage.queue_free()
	await process_frame
	print("ALF MOTION QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
