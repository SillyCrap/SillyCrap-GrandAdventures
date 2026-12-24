extends SceneTree
const MOD = preload("res://scripts/story/opening_queen_expression.gd")
const MOTION = preload("res://scripts/queen_body_motion.gd")
var errors := 0
var count := 0
func check(ok: bool, name: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("FAIL ",name)
	else:
		print("PASS ",name)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var model: Node = load("res://assets/models/folk/queenbee.glb").instantiate()
	root.add_child(model)
	var sk: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
	var motion = MOTION.new().setup(sk)
	var mod = MOD.new()
	sk.add_child(mod)
	var allowed := ["QueenHead","QueenNeck","QueenJaw","QueenAntenna.L","QueenAntenna.R","QueenAntennaMid.L","QueenAntennaMid.R","QueenAntennaTip.L","QueenAntennaTip.R"]
	for name in allowed:
		check(sk.find_bone(name)>=0, "authored bone "+name)
	var signatures := []
	for style in ["plea","exasperated","reveal","listen", ""]:
		var peaks := {}
		var protected := 0.0
		var snapshots := []
		mod.cue("Right. The honey has vanished!",3.0,style)
		var jaw_peak := 0.0
		for tick in range(140):
			motion.tick(0.02,false)
			var base := []
			for i in sk.get_bone_count():
				base.append(sk.get_bone_pose_rotation(i))
			mod._process_modification_with_delta(0.02)
			for i in sk.get_bone_count():
				var bname := sk.get_bone_name(i)
				var delta: float = (base[i] as Quaternion).angle_to(sk.get_bone_pose_rotation(i))
				if bname in allowed:
					peaks[bname] = maxf(peaks.get(bname,0.0),delta)
				else:
					protected = maxf(protected,delta)
			if tick in [35,70,100]:
				var i := sk.find_bone("QueenHead")
				snapshots.append((base[i] as Quaternion).inverse()*sk.get_bone_pose_rotation(i))
			if tick == 139:
				check((base[sk.find_bone("QueenHead")] as Quaternion).angle_to(sk.get_bone_pose_rotation(sk.find_bone("QueenHead")))<0.001,"eases to native base "+style)
		jaw_peak = peaks.get("QueenJaw",0.0)
		check(protected<0.001,"untouched non facial controls "+style)
		check(peaks.get("QueenHead",0.0)>0.014 and peaks.get("QueenHead",0.0)<0.16,"purposeful bounded crown motion "+style)
		check(peaks.get("QueenNeck",0.0)>0.004 and peaks.get("QueenNeck",0.0)<0.06,"bounded neck motion "+style)
		check(peaks.get("QueenAntennaMid.L",0.0)>0.01 and peaks.get("QueenAntennaTip.R",0.0)>0.01,"multi-joint antenna follow "+style)
		check(jaw_peak <0.001 if style=="listen" else jaw_peak >0.01 and jaw_peak<0.09,"jaw appropriate "+style)
		print("PEAKS ",style," ",peaks," untouched=",protected)
		if not style.is_empty(): signatures.append(snapshots)
	for i in range(signatures.size()):
		for j in range(i+1,signatures.size()):
			check((signatures[i][0] as Quaternion).angle_to(signatures[j][0])>0.012,"distinct posing %d / %d"%[i,j])
	mod.cue("Right. Again.",2.0)
	check(mod.acting_style=="exasperated","legacy cue reaction")
	mod.cue("",2.0,"listen")
	check(mod.acting_style=="listen", "empty-line listening supported")
	print("QUEEN QA ",count-errors,"/",count)
	quit(errors)
