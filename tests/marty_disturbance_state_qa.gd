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
 check(s.row(1)==STATE.empty_row() and s.row(5)==STATE.empty_row(),"all seats start unaccepted")
 check(not s.investigate_niu_trace(1) and not s.report_to_marty(1),"report/trace unavailable before acceptance")
 check(s.accept(1) and not s.accept(1) and not s.accept(0) and not s.accept(6),"acceptance once only for registered slot range")
 check(s.row(2).stage==0 and STATE.journal_rows(s.row(2)).is_empty(),"no unaccepted journal or cross-seat progress")
 check(STATE.journal_rows(s.row(1)).size()==2 and STATE.journal_rows(s.row(1))[0].detail.contains("old Lantern Town"),"accepted Niu Hu disturbance report (field approach gated)")
 check(s.investigate_niu_trace(1) and not s.investigate_niu_trace(1) and s.row(1).stage==2,"trace exactly once")
 check(s.row(2).stage==0 and not s.report_to_marty(2),"no foreign report")
 check(s.report_to_marty(1) and not s.report_to_marty(1) and s.row(1).stage==3,"report once, not capture")
 check(STATE.journal_rows(s.row(1))[0].status=="Active" and STATE.journal_rows(s.row(1))[0].detail.contains("not repaired"),"report never marks disturbance falsely repaired")
 check(STATE.REPORTED_SITES.size()==5 and STATE.REPORTED_SITES[1][0]=="Niu Hu","five distinct owner workbook reports")
 check(s.row(1).has_talisman and not s.row(2).has_talisman and not s.give_talisman_at_marty(1),"new authentic acceptance gives one nonrepeatable owner device")
 s.restore_row(3,{"stage":3})
 check(s.row(3).stage==3 and not s.row(3).has_talisman and STATE.journal_rows(s.row(3))[0].detail.contains("Return to Marty"),"legacy accepted save retains stage, requires actual Marty")
 check(s.give_talisman_at_marty(3) and not s.give_talisman_at_marty(3) and s.row(3).has_talisman and not s.row(2).has_talisman,"legacy authentic issue only once and own seat")
 check(not s.give_talisman_at_marty(2),"unaccepted seat cannot receive legacy issue")
 check(not STATE.valid_wire({"stage":0,"has_talisman":true}) and not STATE.valid_wire({"stage":1}) and not STATE.valid_wire({"stage":1,"has_talisman":1}),"strict protocol13 rejects old rows, unearned and numeric bool")
 var saved:Dictionary=JSON.parse_string(JSON.stringify(s.row(1)))
 s.reset();s.restore_row(1,saved)
 check(s.row(1).stage==3 and s.row(1).has_talisman and s.row(2).stage==0,"JSON integral float save restores only owner")
 for bad in [{},{"stage":4},{"stage":-1},{"stage":2.2},{"stage":"3"},{"stage":true},{"stage":2,"capture":true},{"stage":0,"has_talisman":true},{"stage":2,"has_talisman":1},{"stage":INF},null]:
  s.restore_row(1,bad)
  check(s.row(1).stage==0,"reject invalid old-save record "+str(bad))
 check(STATE.valid_wire({"stage":1,"has_talisman":true,"stabilized_ids":[]}) and not STATE.valid_wire({"stage":1.0,"has_talisman":true,"stabilized_ids":[]}) and not STATE.valid_wire({"stage":2,"capture":true}),"strict wire excludes floats/extras")
 # Old wallet migration is separate from the strict current LAN schema.
 s.restore_row(2,{"stage":2,"has_talisman":true})
 check(s.row(2).stage==2 and s.row(2).has_talisman and s.row(2).stabilized_ids.is_empty(),"old protocol10 disk row preserves stage/device with empty receipt")
 check(not STATE.valid_wire({"stage":2,"has_talisman":true}),"old protocol10 wire shape cannot pass current schema")
 for invalid in [[STATE.TRACE_ID,STATE.TRACE_ID],["phantom_blizzard_fox"],[5],"niu_hu_crushing_chasm",{"id":STATE.TRACE_ID}]:
  var forged={"stage":2,"has_talisman":true,"stabilized_ids":invalid}
  check(not STATE.valid_wire(forged),"strict private wire rejects unknown/duplicate/non-list receipt "+str(invalid))
  s.restore_row(2,forged)
  check(s.row(2).stage==2 and s.row(2).has_talisman and s.row(2).stabilized_ids.is_empty(),"malformed disk receipt is discarded, old valid quest/device preserved")
 for forged in [{"stage":0,"has_talisman":true,"stabilized_ids":[STATE.TRACE_ID]},{"stage":2,"has_talisman":false,"stabilized_ids":[STATE.TRACE_ID]}]:
  check(not STATE.valid_wire(forged),"receipt without accepted personal device not wire valid")
  s.restore_row(2,forged)
  check(not s.has_stabilized_niu(2),"receipt without accepted personal device does not restore")
 var saved_receipt={"stage":2,"has_talisman":true,"stabilized_ids":[STATE.TRACE_ID]}
 check(STATE.valid_wire(saved_receipt),"exact canonical Niu Hu receipt accepted on strict current wire")
 s.restore_row(2,JSON.parse_string(JSON.stringify(saved_receipt)))
 check(s.has_stabilized_niu(2) and not s.has_stabilized_niu(1) and not s.has_stabilized_niu(3),"valid personal saved receipt restores exact owner only")
 check(STATE.journal_rows(s.row(2))[0].detail.contains("Four disturbances remain") and STATE.journal_rows(s.row(2))[0].status=="Active","personal first beast stabilization leaves other four active")
 var both=[STATE.TRACE_ID,STATE.FENGXI_ID]
 check(STATE.valid_wire({"stage":2,"has_talisman":true,"stabilized_ids":both}) and STATE.valid_wire({"stage":1,"has_talisman":true,"stabilized_ids":[STATE.FENGXI_ID]}),"strict protocol13 preserves canonical earlier ordered both or sole Fengxi receipt")
 for bad_ids in [[STATE.FENGXI_ID,STATE.TRACE_ID],[STATE.FENGXI_ID,STATE.FENGXI_ID],[STATE.TRACE_ID,STATE.FENGXI_ID,"phantom_blizzard_fox"]]:
  check(not STATE.valid_stabilized_ids(bad_ids),"strict protocol13 rejects order/duplicate/unresolved ID "+str(bad_ids))
 s.restore_row(3,{"stage":1,"has_talisman":true,"stabilized_ids":[STATE.FENGXI_ID]})
 check(s.has_stabilized_fengxi(3) and not s.has_stabilized_niu(3) and s.has_stabilized_niu(2) and not s.has_stabilized_fengxi(2),"separate saved personal canonical Niu Hu versus Fengxi receipt")
 s.restore_row(4,JSON.parse_string(JSON.stringify({"stage":2,"has_talisman":true,"stabilized_ids":both})))
 check(s.row(4).stabilized_ids==both and STATE.journal_rows(s.row(4))[0].detail.contains("Three disturbances remain") and s.row(4).has_talisman,"actual both personal canonical saved IDs and dynamic remaining journal")
 var all=[STATE.TRACE_ID,STATE.FENGXI_ID,STATE.XIANHE_ID]
 for ids in [[],[STATE.TRACE_ID],[STATE.FENGXI_ID],[STATE.XIANHE_ID],both,[STATE.TRACE_ID,STATE.XIANHE_ID],[STATE.FENGXI_ID,STATE.XIANHE_ID],all]:
  check(STATE.valid_wire({"stage":1,"has_talisman":true,"stabilized_ids":ids}),"strict canonical protocol13 subset "+str(ids))
 for ids in [[STATE.XIANHE_ID,STATE.TRACE_ID],[STATE.XIANHE_ID,STATE.FENGXI_ID],[STATE.TRACE_ID,STATE.XIANHE_ID,STATE.FENGXI_ID],[STATE.XIANHE_ID,STATE.XIANHE_ID],all+[STATE.XIANHE_ID],[STATE.TRACE_ID,STATE.FENGXI_ID,"phantom_blizzard_fox"]]:
  var forged={"stage":2,"has_talisman":true,"stabilized_ids":ids}
  check(not STATE.valid_wire(forged),"strict wire refuses out-of-order/duplicate/unresolved Xianhe IDs "+str(ids))
  s.restore_row(5,forged)
  check(s.row(5).has_talisman and s.row(5).stage==2 and s.row(5).stabilized_ids.is_empty(),"malformed disk preserves old valid quest/device only")
 s.restore_row(5,JSON.parse_string(JSON.stringify({"stage":1,"has_talisman":true,"stabilized_ids":[STATE.XIANHE_ID]})))
 check(s.has_stabilized_xianhe(5) and not s.has_stabilized_niu(5) and not s.has_stabilized_fengxi(5) and not s.has_stabilized_xianhe(2) and s.row(4).stabilized_ids==both,"new sole canonical receipt remains exact personal seat; old both retained")
 s.restore_row(5,JSON.parse_string(JSON.stringify({"stage":3,"has_talisman":true,"stabilized_ids":all})))
 check(s.row(5).stabilized_ids==all and s.row(5).has_talisman and STATE.journal_rows(s.row(5))[0].detail.contains("Two disturbances remain") and STATE.dialogue_for(3,0,all).contains("Xianhe"),"all three durable canonical IDs restore, retained device and two other unresolved")
 check(not STATE.valid_wire({"stage":0,"has_talisman":true,"stabilized_ids":[STATE.XIANHE_ID]}) and not STATE.valid_wire({"stage":1,"has_talisman":false,"stabilized_ids":[STATE.XIANHE_ID]}),"new canonical receipt still requires accepted personal device")
 check(not s.record_verified_xianhe(null,null,null,null) and not s.record_verified_xianhe_disposable_fixture(null,null,null,null,null),"current gate and nonexistent verified owner/actor/lease cannot mint live or detached receipt")
 var rr=s.row(2);rr.stabilized_ids.clear()
 check(s.has_stabilized_niu(2),"returned stabilized list cannot mutate actual durable row")
 var r:=s.row(1);r.stage=3
 check(s.row(1).stage==0,"returned dictionary not mutable storage")
 check(STATE.dialogue_for(0,0).contains("Five creatures") and STATE.dialogue_for(2,0).contains("Press Interact") and STATE.dialogue_for(3,0).contains("stabilize"),"quest-specific Marty dialogue")
 print("MARTY STATE SUMMARY ",passed,"/",passed+failed)
 s=null
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(1 if failed else 0)
