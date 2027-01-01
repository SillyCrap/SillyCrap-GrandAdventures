extends SceneTree
## Exact roster files and automatic Godot pre/post skeleton processing.
const POSE := preload("res://scripts/visual/fighter_pose.gd")
const DEF := preload("res://scripts/combat/defense.gd")
const FILE := {"casey":"casey_overdrive","cheeks":"cheeks_playable_airhorn","walter":"walter_playable"}
class Model extends CharacterBody3D:
	var amount := Vector2.ZERO
	func fighter_pose()->Vector2:return amount
var checks := 0
var failed := 0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(label)

func sample(sk:Skeleton3D)->Array:
	var pose := []
	for i in sk.get_bone_count():pose.append(sk.get_bone_pose(i))
	return pose

func _initialize():run.call_deferred()

func run():
	check(POSE.POSES.size()==13 and DEF.PROFILE.size()==13,"Roster coverage")
	for who in DEF.PROFILE:
		var path := "res://assets/models/%s.glb"%who if who in ["stiffles","larry"] else "res://assets/models/folk/%s.glb"%FILE.get(who,who)
		var model := Model.new()
		var imported:Node = load(path).instantiate()
		model.add_child(imported)
		root.add_child(model)
		var sk := imported.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var anim := imported.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim:anim.stop()
		var layer := POSE.new()
		var bound := layer.bind(sk,model,who)
		check(bound,who+" landmarks")
		if not bound:
			layer.free()
			model.free()
			continue
		sk.add_child(layer)
		var samples := []
		layer.modification_processed.connect(func():samples.append(sample(sk)))
		for pose in [Vector2.ZERO,Vector2(1.2,0.),Vector2(0.,1.),Vector2(0.,-1.),Vector2.ZERO]:
			model.amount=pose
			sk.set_bone_pose_rotation(0,sk.get_bone_pose_rotation(0))
			await process_frame
			await process_frame
			check(not samples.is_empty(),who+" automatic modification")
			if samples.is_empty():continue
			var changed := 0
			for i in sk.get_bone_count():
				var before:Transform3D=samples[0][i]
				var after:Transform3D=samples.back()[i]
				var moved := not before.basis.is_equal_approx(after.basis)
				if moved:changed+=1
				check(after.is_finite() and before.origin.is_equal_approx(after.origin) and before.basis.get_scale().is_equal_approx(after.basis.get_scale()),who+" chain length")
				if moved:check(layer.rows.any(func(r):return r[0]==i),who+" protected joint")
			check(changed>=2 if pose!=Vector2.ZERO else changed==0,who+" visible pose and full release")
		model.free()
	print("Fighter poses ",checks-failed,"/",checks)
	quit(int(failed>0))
