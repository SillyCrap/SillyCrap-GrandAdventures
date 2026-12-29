extends RefCounted
## Host actor-local contribution ledger. This is never a wire handler or
## saved entitlement. Its native caller owns exact accepted contact and
## actual final marker evidence. Each eligible physical member can receive
## one opaque generation-bound receipt; passive proximity is not credit.
var source:Node
var lease:RefCounted
var verify_member:Callable
var verify_contact:Callable
var verify_final:Callable
var rows:Dictionary={}
var sealed:Dictionary={}
var closed=false
var final_generation=-1
var final_stabilizer=0

func setup(actor:Node,realm_lease:RefCounted,member:Callable,contact:Callable,final:Callable)->bool:
 if is_instance_valid(source) or not is_instance_valid(actor) or not is_instance_valid(realm_lease) or not member.is_valid() or not contact.is_valid() or not final.is_valid():return false
 source=actor;lease=realm_lease;verify_member=member;verify_contact=contact;verify_final=final;return true
func _member(p:Node,slot:int,token:RefCounted)->bool:
 return not closed and is_instance_valid(source) and is_instance_valid(p) and slot>=1 and slot<=5 and token!=null and token==lease and verify_member.is_valid() and bool(verify_member.call(p,slot,token))
func join(p:Node,slot:int,token:RefCounted)->bool:
 if final_generation>=0 or not _member(p,slot,token) or rows.has(slot):return false
 rows[slot]={"actor":p,"contacts":0,"epoch":-1,"last_event":-1};return true
func leave(p:Node,slot:int,token:RefCounted)->bool:
 if token!=lease or not rows.has(slot) or rows[slot].actor!=p:return false
 # A replacement/reconnected body cannot inherit prior contribution.
 rows.erase(slot);sealed.erase(slot);return true
func record_native_contact(p:Node,slot:int,token:RefCounted,epoch:int,event_generation:int)->bool:
 if final_generation>=0 or not _member(p,slot,token) or not rows.has(slot) or rows[slot].actor!=p or epoch<=int(rows[slot].epoch) or event_generation<=int(rows[slot].last_event) or epoch<1 or event_generation<1 or not verify_contact.is_valid():return false
 # The actual battle actor has already checked contact/sweep/LOS and
 # original mapped action epoch. This callback consumes its one-use
 # accepted native event, not a user-supplied damage/proximity flag.
 if not bool(verify_contact.call(p,slot,token,epoch,event_generation)):return false
 rows[slot].epoch=epoch;rows[slot].last_event=event_generation;rows[slot].contacts+=1;return true
func can_stabilize(p:Node,slot:int,token:RefCounted)->bool:
 return final_generation<0 and _member(p,slot,token) and rows.has(slot) and rows[slot].actor==p
func finish_native_marker(stabilizer:Node,slot:int,token:RefCounted,generation:int)->Array:
 if generation<1 or not can_stabilize(stabilizer,slot,token) or not verify_final.is_valid() or not bool(verify_final.call(stabilizer,slot,token,generation)):return []
 final_generation=generation;final_stabilizer=slot
 var qualified:Array=[]
 for member_slot:int in rows:
  var row:Dictionary=rows[member_slot]
  if not _member(row.actor,member_slot,token):continue
  if member_slot!=slot and int(row.contacts)<=0:continue
  sealed[member_slot]={"actor":row.actor,"token":RefCounted.new(),"generation":generation};qualified.append(member_slot)
 qualified.sort();return qualified
func sealed_for(p:Node,slot:int,token:RefCounted)->RefCounted:
 if not _member(p,slot,token) or not sealed.has(slot) or sealed[slot].actor!=p or int(sealed[slot].generation)!=final_generation:return null
 return sealed[slot].token
func consume(p:Node,slot:int,token:RefCounted,opaque:RefCounted,generation:int)->bool:
 if generation!=final_generation or final_generation<1 or opaque==null or sealed_for(p,slot,token)!=opaque:return false
 sealed.erase(slot);return true
func contributions(slot:int)->int:return int(rows.get(slot,{}).get("contacts",0))
func revoke()->void:
 closed=true;rows.clear();sealed.clear();source=null;lease=null;verify_member=Callable();verify_contact=Callable();verify_final=Callable()
