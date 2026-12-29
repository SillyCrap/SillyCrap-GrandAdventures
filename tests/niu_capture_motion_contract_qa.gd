extends SceneTree
const GATE=preload("res://scripts/story/niu_capture_motion_contract.gd")
var checks=0
var failed=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1
	print("NIU CAPTURE CONTRACT ",("PASS " if ok else "FAIL "),label)
func run()->void:
	var pack=load(GATE.CURRENT_SOURCE) as PackedScene
	check(pack!=null,"actual authentic Niu Hu locomotion source loads")
	var source=pack.instantiate() as Node3D
	root.add_child(source)
	var manifest=GATE.current_preview()
	var audit=GATE.inspect(source,manifest)
	print("ACTUAL NIU CLIPS ",audit.get("available",[])," BONE COUNT ",audit.get("bone_count",0)," AUDIT ",audit)
	check(not audit.ready,"actual source cannot arm a campaign battle")
	check(audit.bone_count==36,"actual native source 36 controls")
	check(audit.roles.has("idle") and audit.roles.has("walk") and audit.roles.has("ready"),"three authentic moving locomotion clips verified")
	check(not audit.roles.has("attack") and not audit.roles.has("yield") and not audit.roles.has("recoil") and not audit.roles.has("stabilize"),"four genuine gameplay motions are missing")
	manifest.clips.attack="Niu Hu — Raised Paw Preview"
	var renamed=GATE.inspect(source,manifest)
	check(not renamed.ready and "Preview is not combat motion: attack" in renamed.issues,"explicit raised paw preview cannot masquerade as attack")
	manifest.clips.attack="Niu Hu — Grounded Ready Transition"
	var same=GATE.inspect(source,manifest)
	check(not same.ready and "Absent/ambiguous/reused native clip: attack" in same.issues,"existing ready role cannot be reused as an attack")
	manifest.clips.attack="Niu Hu — Invented Crushing Strike"
	var nonexistent=GATE.inspect(source,manifest)
	check(not nonexistent.ready and "Absent/ambiguous/reused native clip: attack" in nonexistent.issues,"invented clip name cannot arm")
	var fake=Node3D.new();root.add_child(fake)
	check(not GATE.inspect(fake,manifest).ready,"unrelated substitute model refused")
	fake.queue_free();source.queue_free();await process_frame
	print("NIU CAPTURE CONTRACT SUMMARY ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
