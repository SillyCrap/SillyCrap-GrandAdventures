extends SceneTree
const STATE=preload("res://scripts/story/marty_disturbance_state.gd")
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failed+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func run()->void:
 var s=STATE.new()
 check(s.row(1)=={"stage":0,"has_talisman":false} and s.row(5)=={"stage":0,"has_talisman":false},"all seats start unaccepted")
 check(not s.investigate_niu_trace(1) and not s.report_to_marty(1),"report/trace unavailable before acceptance")
 check(s.accept(1) and not s.accept(1) and not s.accept(0) and not s.accept(6),"acceptance once only for registered slot range")
 check(s.row(2).stage==0 and STATE.journal_rows(s.row(2)).is_empty(),"no unaccepted journal or cross-seat progress")
 check(STATE.journal_rows(s.row(1)).size()==2 and STATE.journal_rows(s.row(1))[0].detail.contains("old Lantern Town"),"accepted Niuhu disturbance report (field approach gated)")
 check(s.investigate_niu_trace(1) and not s.investigate_niu_trace(1) and s.row(1).stage==2,"trace exactly once")
 check(s.row(2).stage==0 and not s.report_to_marty(2),"no foreign report")
 check(s.report_to_marty(1) and not s.report_to_marty(1) and s.row(1).stage==3,"report once, not capture")
 check(STATE.journal_rows(s.row(1))[0].status=="Active" and STATE.journal_rows(s.row(1))[0].detail.contains("not repaired"),"report never marks disturbance falsely repaired")
 check(STATE.REPORTED_SITES.size()==5 and STATE.REPORTED_SITES[1][0]=="Niuhu","five distinct owner workbook reports")
 check(s.row(1).has_talisman and not s.row(2).has_talisman and not s.give_talisman_at_marty(1),"new authentic acceptance gives one nonrepeatable owner device")
 s.restore_row(3,{"stage":3})
 check(s.row(3).stage==3 and not s.row(3).has_talisman and STATE.journal_rows(s.row(3))[0].detail.contains("Return to Marty"),"legacy accepted save retains stage, requires actual Marty")
 check(s.give_talisman_at_marty(3) and not s.give_talisman_at_marty(3) and s.row(3).has_talisman and not s.row(2).has_talisman,"legacy authentic issue only once and own seat")
 check(not s.give_talisman_at_marty(2),"unaccepted seat cannot receive legacy issue")
 check(not STATE.valid_wire({"stage":0,"has_talisman":true}) and not STATE.valid_wire({"stage":1}) and not STATE.valid_wire({"stage":1,"has_talisman":1}),"strict protocol10 device wire rejects old rows, unearned and numeric bool")
 var saved:Dictionary=JSON.parse_string(JSON.stringify(s.row(1)))
 s.reset();s.restore_row(1,saved)
 check(s.row(1).stage==3 and s.row(1).has_talisman and s.row(2).stage==0,"JSON integral float save restores only owner")
 for bad in [{},{"stage":4},{"stage":-1},{"stage":2.2},{"stage":"3"},{"stage":true},{"stage":2,"capture":true},{"stage":0,"has_talisman":true},{"stage":2,"has_talisman":1},{"stage":INF},null]:
  s.restore_row(1,bad)
  check(s.row(1).stage==0,"reject invalid old-save record "+str(bad))
 check(STATE.valid_wire({"stage":1,"has_talisman":true}) and not STATE.valid_wire({"stage":1.0,"has_talisman":true}) and not STATE.valid_wire({"stage":2,"capture":true}),"strict wire excludes floats/extras")
 var r:=s.row(1);r.stage=3
 check(s.row(1).stage==0,"returned dictionary not mutable storage")
 check(STATE.dialogue_for(0,0).contains("Five creatures") and STATE.dialogue_for(2,0).contains("Press Interact") and STATE.dialogue_for(3,0).contains("stabilize"),"quest-specific Marty dialogue")
 print("MARTY STATE SUMMARY ",passed,"/",passed+failed)
 quit(1 if failed else 0)
