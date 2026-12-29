extends SceneTree
## Actual authored original native motion library audit and independent
## party sequencing; no physical contacts, receipt or ENet claimed here.
var count=0
var passed=0
func check(ok:bool,msg:String):count+=1;passed+=int(ok);print("NIU PARTY NATIVE SEQUENCE ","PASS " if ok else "FAIL ",msg)
func _initialize():run.call_deferred()
func run():
 var sequence=load("res://scripts/story/niu_capture_battle_sequence.gd")
 var motion=load("res://scripts/story/niu_capture_motion_contract.gd")
 var model=(load(motion.CURRENT_SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
 var anim=model.find_children("*","AnimationPlayer",true,false)[0]
 anim.add_animation_library("NiuhuReview",load(motion.PREFIX+"motion_review/niu_combat_motion_review.tres"))
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(motion.PREFIX+"motion_review/niu_review_motion_manifest.json"))
 var a=Node3D.new();var b=Node3D.new();var c=Node3D.new();var replacement=Node3D.new()
 for n in [a,b,c,replacement]:root.add_child(n)
 var lease=RefCounted.new();var other=RefCounted.new();var members={1:a,2:b,3:c}
 var owner=func(p,t):return p==a and t==lease and members.get(1)==a
 var member=func(p,slot,t):return t==lease and members.get(slot)==p
 var s=sequence.new()
 check(s.arm_native_party(a,lease,owner,member,2,model,manifest),"actual original weighted native motion library arms party sequence")
 check(s.enroll_party_member(a,a,1,lease) and s.enroll_party_member(a,b,2,lease) and s.enroll_party_member(a,c,3,lease),"exact three current membership identities")
 check(not s.enroll_party_member(a,replacement,2,lease),"foreign replacement same slot denied until real departure")
 var attack:int=s.begin_attack(a,lease)
 check(attack>0 and not s.accept_party_beast_contact(a,b,2,lease,attack,true),"no hit before authored contact marker")
 check(s.accept_marker(a,lease,attack,"telegraph") and s.accept_marker(a,lease,attack,"commit") and s.accept_marker(a,lease,attack,"contact_on"),"actual ordered authored native window")
 check(s.accept_party_beast_contact(a,a,1,lease,attack,true) and s.accept_party_beast_contact(a,b,2,lease,attack,true) and not s.accept_party_beast_contact(a,b,2,lease,attack,true),"one real-evidence outgoing event per distinct body in same window")
 check(not s.accept_party_beast_contact(a,c,3,lease,attack,false) and not s.accept_party_beast_contact(a,replacement,2,lease,attack,true) and not s.accept_beast_contact(a,lease,attack,true),"passive/foreign and old single-owner callback denied")
 var recoil=s.accept_party_player_contact(a,b,2,lease,1,true)
 check(recoil>attack and s.accept_party_player_contact(a,b,2,lease,1,true)==0 and not s.accept_marker(a,lease,attack,"contact_off"),"first actual-evidence member attack interrupts current native stamp")
 check(s.accept_marker(a,lease,recoil,"recoil_peak") and s.accept_marker(a,lease,recoil,"settle"),"original native recoil markers")
 check(s.remove_party_member(a,b,2,lease),"actual old membership retired")
 members[2]=replacement
 check(s.enroll_party_member(a,replacement,2,lease) and s.accept_party_player_contact(a,b,2,lease,2,true)==0,"new exact identity cannot replay old body's epoch/contact")
 var yield_token=s.accept_party_player_contact(a,a,1,lease,1,true)
 check(yield_token>recoil and s.accept_marker(a,lease,yield_token,"yield_begin") and s.accept_marker(a,lease,yield_token,"yield_hold"),"distinct actual primary same epoch independently accepted, genuine native yield")
 check(s.request_party_stabilize(a,c,3,lease,false,true)==0 and s.request_party_stabilize(a,c,3,other,true,true)==0 and s.request_stabilize(a,lease,true,true)==0,"device ownership/lease and party-only source path enforced")
 var t=s.request_party_stabilize(a,c,3,lease,true,true)
 check(t>yield_token and s.party_stabilizer()==c and s.party_stabilizer_slot()==3 and s.accept_marker(a,lease,t,"device_contact",true),"actual member stabilizer distinct from native primary owner")
 members.erase(3)
 check(not s.accept_marker(a,lease,t,"seal_complete",true) and s.snapshot().phase==s.Phase.YIELDED and not s.snapshot().awarded,"lost actual member cancels native final marker despite claimed presence")
 var t2=s.request_party_stabilize(a,a,1,lease,true,true)
 check(t2>t and s.accept_marker(a,lease,t2,"device_contact",true) and s.accept_marker(a,lease,t2,"seal_complete",true) and s.snapshot().complete_review and not s.snapshot().awarded,"actual native marker sequence completes with valid current member, no receipt")
 s=null;sequence=null;motion=null;anim=null;manifest=null;members.clear();lease=null;other=null
 for n in [a,b,c,replacement,model]:n.queue_free()
 for i in 8:await process_frame
 print("NIU PARTY NATIVE SEQUENCE SUMMARY ",passed,"/",count);quit(int(passed!=count))
