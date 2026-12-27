extends SceneTree
const Adapter = preload("res://scripts/visual/bear_boxing_motion.gd")
func _initialize(): call_deferred("run")
func run():
 var args:=OS.get_cmdline_user_args()
 var doc:=GLTFDocument.new()
 var s:=GLTFState.new()
 assert(doc.append_from_file(args[0],s)==OK)
 var n:=doc.generate_scene(s)
 root.add_child(n)
 var d:=n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var b:=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var old:=d.get_animation_library(&"")
 assert(not Adapter.apply(d,b,"belton"))
 assert(Adapter.apply(d,b,"bear"))
 assert(Adapter.apply(d,b,"bear"))
 for key in old.get_animation_list():assert(d.get_animation(key)==old.get_animation(key))
 for key in Adapter.CLIPS:assert(d.has_animation(key))
 assert(d.get_animation("bear_boxing_shuffle").loop_mode==Animation.LOOP_LINEAR)
 assert(d.get_animation("bear_gorilla_run").loop_mode==Animation.LOOP_LINEAR)
 print("Adapter genuine normal Bear: ",3+old.get_animation_list().size()+Adapter.CLIPS.size()+2," checks passed")
 n.free()
 quit()
