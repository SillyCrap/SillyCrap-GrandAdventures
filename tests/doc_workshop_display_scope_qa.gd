extends SceneTree
const DISPLAY=preload("res://scripts/story/doc_workshop_display.gd")
const STATE=preload("res://scripts/jui_conversion_state.gd")
var pass_count:=0
var fail_count:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 pass_count+=int(ok);fail_count+=int(not ok);print("DOC WORKSHOP NATIVE DISPLAY ","PASS " if ok else "FAIL ",label)
func run():
 var manor=load("res://scripts/scary_mansion.gd").new()
 var wood:Material=manor._mat(manor.WOOD);var stone:Material=manor._mat(manor.STONE);manor.free()
 var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#b28b4d");brass.metallic=.68
 var steel:=StandardMaterial3D.new();steel.albedo_color=Color("#28383b");steel.metallic=.65
 var display=DISPLAY.new().build(wood,stone,brass,steel);root.add_child(display);await process_frame
 var ids:Array=STATE.TOOLS.TOOLS.keys()
 check(display.refresh(ids,false),"actual five genuine original visual assets fit native display")
 check(display.displays.size()==5 and display.find_children("*","Label3D",true,false).is_empty(),"only five physical native visual items, no floating labels")
 var prev:Dictionary=display.displays.duplicate()
 var all=true
 for tool:String in ids:
  var item:Node3D=display.displays.get(tool);var bay:Node3D=display.bays.get(tool)
  if not is_instance_valid(item) or not is_instance_valid(bay):all=false;continue
  var inv:Transform3D=bay.global_transform.affine_inverse();var box:=AABB();var found:=false
  for geo:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
   if geo.mesh==null:continue
   var b:AABB=(inv*geo.global_transform)*geo.mesh.get_aabb();box=b if not found else box.merge(b);found=true
  var safe:bool=found and absf(box.position.y)<.002 and box.size.x<=.851 and box.size.y<=1.081 and box.size.z<=.721 and item.get_meta("doc_installed_tool")==tool
  print("DOC SHELF EXACT ORIGINAL SLOT ",tool," ",box," uniform scale ",item.scale)
  all=all and safe
 check(all,"all five exact original source visuals sit on actual physical individual counter bays, no overlap")
 check(display.refresh(ids,true) and display.displays==prev,"repeat state never duplicates or replaces any original item")
 check(display.refresh(["hall_optical_tool"],false) and display.displays.size()==1 and display.displays.hall_optical_tool==prev.hall_optical_tool,"world-save change removes only absent physical items")
 check(not display.refresh(["fake_tool"],false) and display.displays.size()==1,"unknown public visual request cannot create item")
 display.queue_free();await process_frame;await process_frame
 print("DOC WORKSHOP NATIVE DISPLAY SUMMARY ",pass_count,"/",pass_count+fail_count);_finish.call_deferred(int(fail_count>0))

func _finish(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for n in fx.get_children():
   if n is AudioStreamPlayer or n is AudioStreamPlayer3D:n.stop();n.stream=null
 for i in 20:await process_frame
 quit(status)
