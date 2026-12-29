extends SceneTree
## Deterministic ledger scope only; genuine physical member and native hit
## verification belong to integrated actual actor and real ENet Main tests.
func _initialize():run.call_deferred()
var count=0
var passed=0
func check(ok:bool,msg:String):
 count+=1;passed+=int(ok);print("NIU PARTY CONTRIBUTION ","PASS " if ok else "FAIL ",msg)
func run():
 var src=load("res://scripts/story/niu_party_contribution.gd");var ledger=src.new();var actor=Node.new();root.add_child(actor)
 var a=Node.new();var b=Node.new();var c=Node.new();var d=Node.new();var replacement=Node.new();var lease=RefCounted.new()
 for n in [a,b,c,d,replacement]:root.add_child(n)
 var live={1:a,2:b,3:c,4:d};var native:Dictionary={};var finish={"who":null,"slot":0,"generation":0}
 var member=func(p,slot,t):return t==lease and live.get(slot)==p
 var contact=func(p,slot,t,epoch,generation):
  var key=[p,slot,epoch,generation]
  if not native.has(key) or t!=lease:return false
  native.erase(key);return true
 var final=func(p,slot,t,generation):return t==lease and finish.who==p and finish.slot==slot and finish.generation==generation
 check(ledger.setup(actor,lease,member,contact,final),"actual actor-local ledger setup")
 check(ledger.join(a,1,lease) and ledger.join(b,2,lease) and ledger.join(c,3,lease) and ledger.join(d,4,lease),"four exact current members, no implicit fifth")
 check(not ledger.join(replacement,1,lease) and not ledger.join(replacement,5,lease),"wrong actor/slot refused")
 check(not ledger.record_native_contact(a,1,lease,1,1) and ledger.contributions(1)==0,"no accepted native event, no proximity credit")
 native[[a,1,1,1]]=true
 check(ledger.record_native_contact(a,1,lease,1,1) and not ledger.record_native_contact(a,1,lease,1,1),"one actual accepted event per epoch and generation")
 native[[b,2,1,2]]=true
 check(ledger.record_native_contact(b,2,lease,1,2),"same native action epoch independently qualified on different seat")
 native[[d,4,1,3]]=true
 check(ledger.record_native_contact(d,4,lease,1,3) and ledger.leave(d,4,lease),"leaving participant loses old lease contribution")
 live[4]=replacement
 check(ledger.join(replacement,4,lease) and ledger.contributions(4)==0,"replacement exact body cannot inherit native contribution")
 check(ledger.finish_native_marker(a,1,lease,8).is_empty(),"no genuine source final marker, no seal")
 finish.who=a;finish.slot=1;finish.generation=8
 check(ledger.finish_native_marker(a,1,lease,8)==[1,2],"only actual contributing current members; passive and replacement denied")
 var t1=ledger.sealed_for(a,1,lease);var t2=ledger.sealed_for(b,2,lease)
 check(t1!=null and t2!=null and t1!=t2 and ledger.sealed_for(c,3,lease)==null and ledger.sealed_for(replacement,4,lease)==null,"independent opaque exact per-member receipt tokens")
 check(not ledger.consume(a,1,lease,t2,8) and not ledger.consume(b,2,lease,RefCounted.new(),8) and not ledger.consume(a,1,lease,t1,9),"foreign/arbitrary/stale native marker tokens denied")
 check(ledger.consume(a,1,lease,t1,8) and not ledger.consume(a,1,lease,t1,8),"exact receipt one consumption")
 live.erase(2)
 check(not ledger.consume(b,2,lease,t2,8),"lost current native member cannot consume late token")
 check(ledger.finish_native_marker(a,1,lease,8).is_empty() and not ledger.join(c,3,lease),"finished party cannot reseal or rejoin")
 ledger.revoke();check(ledger.sealed_for(a,1,lease)==null and ledger.contributions(1)==0,"session revocation clears transient tokens/contribution")
 for n in [actor,a,b,c,d,replacement]:n.queue_free()
 ledger=null;src=null;native.clear();live.clear();finish.clear()
 for i in 8:await process_frame
 print("NIU PARTY CONTRIBUTION SUMMARY ",passed,"/",count);quit(int(passed!=count))
