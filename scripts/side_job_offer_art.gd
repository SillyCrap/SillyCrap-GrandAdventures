extends Node3D
## Local-only billboard on each visible eligible NPC. Camera-private layer.
const LAYERS:=preload("res://scripts/props/lantern_air.gd")
var main
var live:Dictionary={}
var elapsed:=0.
func setup(owner)->Node3D:
	main=owner;name="NearbySideJobOffers";return self
func clear()->void:
	for n in live.values():
		if is_instance_valid(n):n.hide();n.queue_free()
	live.clear()
func apply(rows:Array)->void:
	var wanted:Dictionary={}
	if main.is_playing() and main.get("in_cutscene")!=true:
		for row in rows:
			var actor=main.folk.by_name.get(row[0]) if is_instance_valid(main.folk) else null
			if not is_instance_valid(actor) or actor.hidden_for_player or not actor.has_visual() or not actor.is_visible_in_tree() or not actor.model.is_visible_in_tree():continue
			var key:String="%s:%d"%[row[0],row[1]]
			wanted[key]=actor
			if live.has(key):continue
			var label:=Label3D.new();label.text="!";label.font_size=96;label.outline_size=15;label.modulate=Color(1.,.8,.12);label.outline_modulate=Color(.23,.07,.02);label.pixel_size=.006
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.no_depth_test=false
			label.layers=LAYERS.private_layer("p%d_"%int(row[1]));label.set_meta("actor",actor)
			# Follow the real animated head when the imported rig exposes one.
			for skeleton in actor.model.find_children("*","Skeleton3D",true,false):
				for i in skeleton.get_bone_count():
					var bone:=str(skeleton.get_bone_name(i)).to_lower()
					if bone=="head" or bone.ends_with(":head") or bone.ends_with("_head"):
						label.set_meta("head_skeleton",skeleton);label.set_meta("head_bone",i);break
				if label.has_meta("head_skeleton"):break
			add_child(label);live[key]=label
	for key in live.keys():
		if not wanted.has(key):live[key].hide();live[key].queue_free();live.erase(key)
func _process(dt:float)->void:
	elapsed+=dt
	if not main.is_playing() or main.get("in_cutscene")==true:clear();return
	for key in live.keys():
		var label:Label3D=live[key];var actor=label.get_meta("actor")
		if not is_instance_valid(actor) or not actor.has_visual() or actor.hidden_for_player or not actor.is_visible_in_tree() or not actor.model.is_visible_in_tree():
			label.hide();label.queue_free();live.erase(key);continue
		var anchor:Vector3=actor.model.global_position+Vector3.UP*(actor.height+.38)
		var skeleton=label.get_meta("head_skeleton") if label.has_meta("head_skeleton") else null
		if is_instance_valid(skeleton):
			var head:Vector3=skeleton.global_transform*skeleton.get_bone_global_pose(int(label.get_meta("head_bone"))).origin
			anchor=Vector3(head.x,maxf(anchor.y,head.y+actor.height*.36),head.z)
		label.global_position=anchor+Vector3.UP*.10*sin(elapsed*5.+float(actor.get_instance_id()%7))
		label.scale=Vector3.ONE*(1.+.10*sin(elapsed*7.));label.rotation.z=.10*sin(elapsed*5.)
