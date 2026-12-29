extends SceneTree
func _initialize():call_deferred("run")
func run():
 var n=0;var total=0
 for p in ["scripts/jui_conversion_state.gd","scripts/game.gd","scripts/save_game.gd","scripts/jui_conversion_runtime.gd","scripts/rider_waite_guides_actor.gd","scripts/rider_waite_guide_plan.gd","scripts/story/mansion_workbench.gd","scripts/story/doc_workshop_display.gd","scripts/pause_menu.gd","scripts/main.gd","tests/doc_workshop_actual_main_qa.gd","tests/doc_workshop_install_state_qa.gd","tests/doc_workshop_display_scope_qa.gd"]:
  total+=1
  var s=load("res://"+p) as Script
  var ok:bool=is_instance_valid(s) and s.can_instantiate();n+=int(ok);print("DOC WORKSHOP PARSE ","PASS " if ok else "FAIL ",p)
 print("DOC WORKSHOP PARSE SUMMARY ",n,"/",total);quit(int(n!=total))
