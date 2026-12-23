extends SceneTree
## The static geometry validation lives in the bake. This one checks Godot's
## imported scene and every original animation channel, independent of Main QA.
const ORIGINAL := preload("res://assets/models/folk/cheeks.glb")
const PLAYABLE := preload("res://assets/models/folk/cheeks_playable_airhorn.glb")
const HORN_NAME := "CheeksIndependentAirHorn"

func _initialize() -> void: run.call_deferred()

func expect(ok: bool, detail: String) -> bool:
	if not ok:
		printerr("CHEEKS AIRHORN FAIL: ",detail)
		quit(1)
	return ok

func run() -> void:
	var stock := ORIGINAL.instantiate()
	var hero := PLAYABLE.instantiate()
	root.add_child(stock)
	root.add_child(hero)
	var horn := hero.find_child(HORN_NAME,true,false) as MeshInstance3D
	var hero_meshes := hero.find_children("*","MeshInstance3D",true,false)
	if not expect(hero_meshes.size()==2 and horn!=null and horn.skin!=null and stock.find_child(HORN_NAME,true,false)==null,
		"missing separate skinned horn or modified stock NPC"): return
	var body := hero_meshes[0] as MeshInstance3D if hero_meshes[0]!=horn else hero_meshes[1] as MeshInstance3D
	horn.hide()
	if not expect(body.visible and not horn.visible and body.mesh!=horn.mesh,"hiding the horn affected the repaired body"):return
	horn.show()
	var a := stock.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var b := hero.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	if not expect(a.get_animation_list()==b.get_animation_list() and b.get_animation_list().size()==8,"lost an original clip"):return
	var sk := hero.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var sk0 := stock.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	if not expect(sk.get_bone_count()==18 and sk0.get_bone_count()==18 and horn.skin.get_bind_count()==18,
		"changed the original skeleton or its skin bindings"):return
	for i in 18:
		if not expect(sk.get_bone_name(i)==sk0.get_bone_name(i) and sk.get_bone_rest(i).is_equal_approx(sk0.get_bone_rest(i)),
			"changed bind pose for bone "+str(i)):return
	for side in ["L","R"]:
		var toe:=sk.find_bone("toe_fan."+side)
		if not expect(toe>=0 and sk.get_bone_parent(toe)==sk.find_bone("foot."+side),"missing isolated toe fan on "+side):return
	for clip in a.get_animation_list():
		var original := a.get_animation(clip)
		var repaired := b.get_animation(clip)
		if not expect(is_equal_approx(original.length,repaired.length) and original.get_track_count()==repaired.get_track_count(),
			"changed clip duration or channels in "+clip):return
		for i in original.get_track_count():
			var j := repaired.find_track(original.track_get_path(i),original.track_get_type(i))
			if not expect(j>=0 and original.track_get_key_count(i)==repaired.track_get_key_count(j),
				"changed key count in "+clip):return
			for key in original.track_get_key_count(i):
				var old: Variant = original.track_get_key_value(i,key)
				var new: Variant = repaired.track_get_key_value(j,key)
				var same: bool = old==new
				if old is Vector3: same=old.is_equal_approx(new)
				if old is Quaternion: same=old.is_equal_approx(new) or old.is_equal_approx(-new)
				if not expect(same and is_equal_approx(original.track_get_key_time(i,key),repaired.track_get_key_time(j,key)),
					"changed authored key in "+clip+" at "+str(i)+":"+str(key)):return
	print("CHEEKS AIRHORN IMPORT PASS: separate skinned assembly, independently hideable, 16 original binds + two matched toe fan controls, 8 unchanged clips")
	stock.free()
	hero.free()
	quit(0)
