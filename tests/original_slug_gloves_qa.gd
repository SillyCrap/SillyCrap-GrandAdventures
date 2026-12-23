extends SceneTree
func _initialize()->void: run.call_deferred()
var failed:=false
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);failed=true
 else:print("PASS ",why)
func run()->void:
 var powers=load("res://scripts/powers.gd")
 var holder:=Node3D.new();root.add_child(holder)
 var slug=load("res://scripts/honey_slug.gd").new().build(true);holder.add_child(slug)
 await process_frame
 powers._gloves_on(holder,1.,slug,"super_slug")
 var gear:Array=holder.get_meta("power_glove_anchors",[])
 check(gear.size()==2,"two gloves mounted on real original hand bones")
 if gear.size()!=2:quit(1);return
 for i in 2:
  check(gear[i].get_parent()==slug.elbows[i] and gear[i].get_child(0).mesh.get_surface_count()==2,"fitted cuff mesh and hand attachment")
 var before:Vector3=gear[0].get_child(0).global_position
 slug.swig=2.35
 slug.pose(.6,1.,0.,true)
 await process_frame
 check(gear[0].get_child(0).global_position.distance_to(before)>.07,"left fitted glove follows actual articulated sip hand")
 powers._gloves_off(holder)
 await process_frame
 check(slug.elbows[0].get_node_or_null("SlugBoxingGear0")==null and slug.elbows[1].get_node_or_null("SlugBoxingGear1")==null,"temporary gloves unequip independently")
 holder.queue_free();await process_frame
 print("AUTHENTIC SLUG GLOVES ", "FAIL" if failed else "PASS");quit(1 if failed else 0)
