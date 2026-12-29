extends SceneTree
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failed+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func run()->void:
 var g=root.get_node("Game")
 var JUI=load("res://scripts/jui_conversion_state.gd")
 g.reset()
 check(not g.jui_conversions.row(1).doc_quest and g.marty_disturbance.row(1).stage==0,"fresh actual Game state has no accepted quests")
 check(not g.jui_conversions.accept_doc_quest(0) and not g.jui_conversions.accept_doc_quest(6),"Doc acceptance rejects illegal seats")
 check(g.jui_conversions.accept_doc_quest(2) and not g.jui_conversions.accept_doc_quest(2),"Doc one personal durable acceptance")
 check(g.marty_disturbance.accept(3),"Marty separate quest state")
 check(not g.jui_conversions.row(3).doc_quest and g.marty_disturbance.row(2).stage==0 and JUI.valid_wire(g.jui_conversions.row(2)),"separate owner state and canonical wire")
 check(g.jui_conversions.row(2).tools.is_empty() and g.jui_conversions.row(2).parts.is_empty(),"acceptance has no tool charge or recipe")
 var old:Dictionary=JUI.empty_row();old.erase("doc_quest")
 check(not JUI.valid_wire(old),"v8 five-key wire incompatible")
 var fake:Dictionary=JUI.empty_row();fake.doc_quest=1
 check(not JUI.valid_wire(fake),"invalid quest flag rejected")
 fake=JUI.empty_row();fake.doc_quest="true"
 check(not JUI.valid_wire(fake),"string quest flag rejected")
 var saved:Dictionary=JSON.parse_string(JSON.stringify(g.wallet_save()))
 g.restore_wallets(saved)
 check(g.jui_conversions.row(2).doc_quest and g.marty_disturbance.row(3).stage==1 and g.marty_disturbance.row(3).has_talisman,"actual persisted wallet JSON restores both progress tracks and device")
 check(not g.jui_conversions.row(1).doc_quest and not g.jui_conversions.row(3).doc_quest and g.marty_disturbance.row(2).stage==0 and not g.marty_disturbance.row(2).has_talisman,"roundtrip keeps seat privacy")
 old.berries=7
 g.restore_wallets({"2":{"gold":12,"honey":4,"jui":old},"3":{"jui":fake}})
 check(g.jui_conversions.row(2).berries==7 and g.gold_for(2)==12 and g.honey_for(2)==4,"legacy wallet berries and currency intact")
 check(not g.jui_conversions.row(2).doc_quest and not g.jui_conversions.row(3).doc_quest and g.marty_disturbance.row(3).stage==0,"legacy and invalid quest flags remain false")
 g.restore_wallets({"3":{"gold":5,"marty_disturbance":{"stage":2}}})
 check(g.marty_disturbance.row(3).stage==2 and not g.marty_disturbance.row(3).has_talisman and g.gold_for(3)==5,"actual pre-device accepted wallet keeps progress and awaits authentic Marty")
 g.reset()
 check(not g.jui_conversions.row(2).doc_quest and g.marty_disturbance.row(3).stage==0,"new adventure resets both")
 print("DOC MARTY WALLET ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
