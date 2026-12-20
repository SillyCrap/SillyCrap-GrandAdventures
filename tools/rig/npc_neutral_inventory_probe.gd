extends SceneTree
func _initialize() -> void: call_deferred(&"run")
func run() -> void:
	for key in ["bear","queenbee","badger","yak","jui_herder","rat","ratkid","medusa","chick","cat_honey","walter_mini"]:
		var path: String = "res://assets/models/folk/"+key+".glb"
		var m: Node3D=(load(path) as PackedScene).instantiate()
		root.add_child(m)
		var sks:=m.find_children("*","Skeleton3D",true,false)
		var anims:=m.find_children("*","AnimationPlayer",true,false)
		var names:=PackedStringArray()
		var tracks:=PackedStringArray()
		if not sks.is_empty():
			var sk:=sks[0] as Skeleton3D
			for i in sk.get_bone_count(): names.append(sk.get_bone_name(i))
		if not anims.is_empty():
			tracks=(anims[0] as AnimationPlayer).get_animation_list()
		print("NPC RIG ",key," bones ",names," clips ",tracks)
		m.free()
	quit()
