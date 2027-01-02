extends SceneTree
## Actual Main welcome banner and actual PauseMenu roster cards; no world boot.
const BIND=preload("res://scripts/ui/context_interaction_prompt.gd")
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
 print("GUIDE BINDING ", "PASS " if ok else "FAIL ",what)
 passed+=int(ok);failed+=int(not ok)
func frames(n:int):
 for i in n:await physics_frame
func card(menu,actor:String)->String:
 var roster=load("res://scripts/dev_cheats.gd").roster_entries(menu.main,menu.by_slot)
 for i in roster.size():
  if roster[i].name==actor:
   menu._char(i,0);return menu.roster_moves
 return ""
func run():
 var game=load("res://tests/rosterall_actual_fixture_main.gd").new()
 root.add_child(game);current_scene=game
 var a=game.player(1);var b=game.player(2)
 var input=root.get_node("Game")
 a.device=-1;b.device=-1;input.bind_pad(1,-1);input.bind_pad(2,-1)
 game.hint_label=Label.new();game.add_child(game.hint_label)
 game._initial_hint_left=60.
 game.players.erase(b)
 game._hint()
 var swap:=BIND.binding_label(1,-1,"swap")
 var leave:=BIND.binding_label(1,-1,"leave")
 var start:=BIND.binding_label(1,-1,"start")
 check(game.hint_label.visible and game.hint_label.text.contains(swap) and game.hint_label.text.contains(leave) and game.hint_label.text.contains(start),"actual keyboard first-minute banner names Tab, Escape and Enter, not controller letters")
 var menu=game.pause;menu.by_slot=1
 var one:=card(menu,"Stiffles")
 check(one.contains("F") and one.contains("C") and one.contains("Z") and not one.contains("RB"),"actual P1 keyboard roster card names F, C and direct combat Z")
 game.players.append(b);menu.by_slot=2
 game._hint()
 var two:=card(menu,"Carl")
 var p2_action:=BIND.binding_label(2,-1,"action")
 var p2_jump:=BIND.binding_label(2,-1,"jump")
 var p2_sig:=BIND.binding_label(2,-1,"signature")
 check(two.contains(p2_action) and two.contains(p2_jump) and two.contains(p2_sig) and not two.contains("RB"),"actual P2 keyboard roster card uses its own input events")
 check(game.hint_label.text.contains(BIND.binding_label(2,-1,"leave")) and not game.hint_label.text.contains("switch Stiffles"),"split banner names P2 leave and never offers solo swap")
 game.players.erase(b);a.device=7;input.bind_pad(1,7);menu.by_slot=1
 game._hint()
 check(game.hint_label.text.contains("Y") and game.hint_label.text.contains("Back"),"physical mapped Xbox-style pad retains actual Y/Back")
 var dual:=BIND.binding_label(1,7,"swap",false,"DualSense Wireless Controller")
 var nintendo:=BIND.binding_label(1,7,"swap",false,"Nintendo Switch Pro Controller")
 check(dual=="Triangle" and nintendo=="X","existing physical pad brand mapping unchanged")
 check(BIND.binding_label(1,7,"leave",false,"DualSense Wireless Controller")=="Create" and BIND.binding_label(1,7,"start",false,"Nintendo Switch Pro Controller")=="Plus","seat binding names PlayStation and Nintendo leave/pause buttons")
 menu.open(1);menu._show("chars")
 var pad:=card(menu,"Stiffles")
 check(pad.contains("X") and pad.contains("RB") and pad.contains("LT"),"pad roster names ordinary controls and actual direct strike")
 var preview=menu.turntable.get_child(0)
 game._title_device_changed(7,false)
 check(menu.roster_moves.contains("F") and not menu.roster_moves.contains("RB") and menu.turntable.get_child(0)==preview,"open card refreshes after real controller disconnect without recreating preview")
 menu.close()
 a.device=-1;input.bind_pad(1,-1)
 game.force_touch=true
 game.touch=load("res://scripts/touch_controls.gd").new().setup(game);game.add_child(game.touch)
 game.touch.set_process(false);game.touch.active=true;game.touch.shown=true;game.touch._layout()
 game._hint()
 check(BIND.seat_binding_label(game,a,"start",true)=="Tap II" and BIND.seat_binding_label(game,a,"leave",true)=="","touch names actual pause control and does not invent a leave button")
 check(game.hint_label.text.contains("Tap Y") and game.hint_label.text.contains("Tap II") and not game.hint_label.text.contains("Hold Back") and not game.hint_label.text.contains("Hold Escape"),"touch banner describes actual visible controls")
 var touch:=card(menu,"Casey")
 check(touch.contains("Still Swig") and touch.contains("Move Dodge") and touch.contains("Strike") and not touch.contains("RB"),"touch prospective Casey card names his actual context-sensitive virtual buttons")
 game.force_touch=false;game.touch.active=false;game.touch.shown=false;game.touch.queue_free();await process_frame
 await frames(30)
 check(game.play_as(a,"Carl"),"genuine ordinary roster selection to noncanonical hero")
 check(not game.hint_label.text.contains("switch Stiffles"),"solo noncanonical hero is no longer promised unavailable Y/Tab swap")
 game._tick_initial_hint(60.)
 game._hint()
 check(not game.hint_label.visible and game._initial_hint_left==0.,"expired first-minute hints never restart")
 game.queue_free();await process_frame
 print("GUIDE BINDING QA ",passed,"/",passed+failed)
 quit(int(failed>0))
