extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var scene=Node3D.new();root.add_child(scene)
 var room=load("res://scripts/story/niu_mirror_lantern_site.gd").new();room.visible=false;scene.add_child(room);room.build()
 var layers=load("res://scripts/props/lantern_air.gd")
 var m:int=layers.private_layer("p1_");var m2:int=layers.private_layer("p2_")
 var owner=Camera3D.new();scene.add_child(owner);owner.cull_mask=(owner.cull_mask&~layers.PRIVATE_MASK)|m
 var passive=Camera3D.new();scene.add_child(passive);passive.cull_mask=(passive.cull_mask&~layers.PRIVATE_MASK)|m2
 var ready=room.set_review_render_lease(m)
 var nodes=room.find_children("*","GeometryInstance3D",true,false)
 var valid=ready and not nodes.is_empty() and nodes.all(func(n):return n.layers==m) and (owner.cull_mask&m)!=0 and (passive.cull_mask&m)==0
 print("NIU PRIVATE SITE LEASE ",valid," actual copied geometry ",nodes.size()," owner mask ",m," passive mask ",m2)
 room.release_review_render_lease()
 valid=valid and not room.visible and room.review_render_mask==0
 print("NIU PRIVATE SITE RELEASE ",not room.visible and room.review_render_mask==0)
 scene.queue_free();await process_frame
 quit(0 if valid else 1)
