extends SceneTree
const STATE=preload("res://scripts/jui_conversion_state.gd")
const TOOLS=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
var pass_count:=0
var fail_count:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 pass_count+=int(ok);fail_count+=int(not ok);print("DOC WORKSHOP STATE ","PASS " if ok else "FAIL ",label)
func run():
 var s=STATE.new()
 check(s.installed_tools().is_empty() and not s.personal_machine_access(1),"new adventure no installed item or entitlement")
 for tool:String in TOOLS.TOOLS:
  var spec:Dictionary=TOOLS.TOOLS[tool]
  check(s.collect_dungeon_tool(1,spec.dungeon,spec.receipt) and not s.installed(tool),"actual authored receipt fixture carried not world-installed "+tool)
  check(s.deliver_tool(1,tool) and s.installed(tool) and s.personal_machine_access(1,tool),"first delivery installs exact world tool and personal entitlement "+tool)
  check(not s.personal_machine_access(2,tool) and not s.deliver_tool(2,tool),"other seat no machine permission or fake receipt "+tool)
  var before:Array=s.installed_tools()
  check(s.collect_dungeon_tool(2,spec.dungeon,spec.receipt) and s.deliver_tool(2,tool) and s.personal_machine_access(2,tool) and s.installed_tools()==before,"other genuine receipt gives personal permission, no duplicate world tool "+tool)
  check(not s.deliver_tool(2,tool) and s.installed_tools()==before,"repeat same seat cannot reinstall "+tool)
 check(s.installed_tools().size()==5 and STATE.valid_installed_wire(s.installed_tools()),"all five unique canonical public installed IDs")
 check(not STATE.valid_installed_wire(["unknown"]) and not STATE.valid_installed_wire(["hall_optical_tool","hall_optical_tool"]) and not STATE.valid_installed_wire(["knives_jade_fan","hall_optical_tool"]),"malformed/noncanonical public installed wire rejected")
 var installed:Array=s.installed_tools();var own=s.row(1);var other=s.row(2)
 s.reset_personal()
 check(s.installed_tools()==installed and not s.personal_machine_access(1) and not s.personal_machine_access(2),"world install is independent of personal wallet refresh")
 s.restore_row(2,other)
 check(s.installed_tools()==installed and s.personal_machine_access(2) and not s.personal_machine_access(1),"only restored personal receipt grants permission")
 s.reset();s.restore_row(1,own);s.restore_installed(null)
 check(s.installed_tools()==installed and s.personal_machine_access(1),"legacy save migrates genuine delivered canonical rows")
 s.reset();s.restore_installed(installed)
 check(s.installed_tools()==installed and not s.personal_machine_access(1),"explicit saved world tools survive absent original earning seat")
 s.store_berry(1)
 check(not s.convert(1,"honey") and s.row(1).parts.is_empty(),"no unapproved recipe from installed global tool")
 s.reset()
 check(s.installed_tools().is_empty(),"new adventure clears actual shared installs")
 print("DOC WORKSHOP STATE SUMMARY ",pass_count,"/",pass_count+fail_count);_finish.call_deferred(int(fail_count>0))

func _finish(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for n in fx.get_children():
   if n is AudioStreamPlayer or n is AudioStreamPlayer3D:n.stop();n.stream=null
 for i in 20:await process_frame
 quit(status)
