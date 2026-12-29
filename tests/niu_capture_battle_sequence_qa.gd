extends SceneTree
const STATE=preload("res://scripts/story/niu_capture_battle_sequence.gd")
const MOTION=preload("res://scripts/story/niu_capture_motion_contract.gd")
var checks=0
var failed=0
var live=true
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1
	print("NIU SEQUENCE REVIEW ",("PASS " if ok else "FAIL "),label)
func run()->void:
	var owner=Node3D.new();root.add_child(owner)
	var other=Node3D.new();root.add_child(other)
	var lease=RefCounted.new();var foreign=RefCounted.new()
	var authority=func(o,l):return live and o==owner and l==lease
	var native=STATE.new()
	var model=(load(MOTION.CURRENT_SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
	check(not native.arm_native_review(owner,lease,authority,2,model,MOTION.current_preview()),"actual authentic current preview cannot arm native sequence")
	check(native.begin_attack(owner,lease)==0 and native.request_stabilize(owner,lease,true,true)==0,"disabled native sequence grants no action regardless request")
	model.free()
	var s=STATE.new()
	check(s._begin_review_sequence(owner,lease,authority,2),"explicit detached sequencing fixture, not actual creature")
	var a=s.begin_attack(owner,lease)
	check(a>0 and s.begin_attack(owner,lease)==0,"one attack at a time")
	check(not s.accept_beast_contact(owner,lease,a,true),"no hit before authored contact window")
	check(not s.accept_marker(other,lease,a,"telegraph") and not s.accept_marker(owner,foreign,a,"telegraph"),"foreign owner or lease cannot advance")
	check(not s.accept_marker(owner,lease,a,"contact_on"),"no skipped telegraph/commit")
	check(s.accept_marker(owner,lease,a,"telegraph") and s.accept_marker(owner,lease,a,"commit") and s.accept_marker(owner,lease,a,"contact_on"),"ordered authored markers open contact")
	check(not s.accept_beast_contact(owner,lease,a,false),"no physical contact evidence, no hit")
	check(s.accept_beast_contact(owner,lease,a,true) and not s.accept_beast_contact(owner,lease,a,true),"one verified contact, reject duplicate")
	check(s.accept_marker(owner,lease,a,"contact_off") and not s.accept_beast_contact(owner,lease,a,true),"closed contact cannot hit")
	check(s.accept_marker(owner,lease,a,"recover"),"authored recovery returns ready")
	var a2=s.begin_attack(owner,lease)
	check(a2>a and not s.accept_marker(owner,lease,a,"telegraph"),"stale marker rejected")
	check(s.accept_player_contact(other,lease,1,true)==0 and s.accept_player_contact(owner,lease,1,false)==0,"foreign or passive owner cannot damage")
	var r=s.accept_player_contact(owner,lease,1,true)
	check(r>a2 and not s.accept_marker(owner,lease,a2,"telegraph") and s.accept_player_contact(owner,lease,1,true)==0,"verified ram interrupts attack once")
	check(s.accept_marker(owner,lease,r,"recoil_peak") and s.accept_marker(owner,lease,r,"settle"),"actual recoil order required")
	check(s.accept_player_contact(owner,lease,1,true)==0,"ram epoch cannot repeat on next neutral")
	var y=s.accept_player_contact(owner,lease,2,true)
	check(y>r and s.request_stabilize(owner,lease,true,true)==0,"zero review hit count is not yet collectible")
	check(s.accept_marker(owner,lease,y,"yield_begin") and s.accept_marker(owner,lease,y,"yield_hold"),"yield motion ends before device allowed")
	check(s.request_stabilize(owner,lease,false,true)==0 and s.request_stabilize(owner,lease,true,false)==0 and s.request_stabilize(other,lease,true,true)==0,"device ownership/reach/owner required")
	var t=s.request_stabilize(owner,lease,true,true)
	check(t>y and not s.accept_marker(owner,lease,t,"seal_complete",true),"cannot skip physical device contact")
	check(s.accept_marker(owner,lease,t,"device_contact",true) and not s.accept_marker(owner,lease,t,"seal_complete",false),"lost presence cancels stabilization")
	var t2=s.request_stabilize(owner,lease,true,true)
	check(t2>t and not s.accept_marker(owner,lease,t,"seal_complete",true),"stale stabilization receipt rejected")
	check(s.accept_marker(owner,lease,t2,"device_contact",true) and s.accept_marker(owner,lease,t2,"seal_complete",true),"explicit restored presence completes review sequence")
	check(s.snapshot().complete_review and not s.snapshot().awarded and s.request_stabilize(owner,lease,true,true)==0,"review completion gives no award or replay")
	var abort=STATE.new();check(abort._begin_review_sequence(owner,lease,authority,1),"fresh aborted fixture")
	var attack=abort.begin_attack(owner,lease);live=false
	check(not abort.accept_marker(owner,lease,attack,"telegraph") and not abort.accept_beast_contact(owner,lease,attack,true),"lost real authority denies progress")
	check(abort.abort(owner,lease) and not abort.snapshot().awarded,"cancellation invalidates sequence without award")
	owner.free();other.free();native=null;s=null;abort=null;authority=Callable();lease=null;foreign=null
	await process_frame;await process_frame
	print("NIU SEQUENCE REVIEW SUMMARY ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
