extends SceneTree
## Native actual capsule on stacked independent collision floors at equal x/z.
## godot --headless --script res://tests/movement_admission_guard_qa.gd
const GUARD=preload("res://scripts/world/movement_admission_guard.gd")
class Walker extends CharacterBody3D:
	var stratum:String
	var resolver:Callable
	var active:=false
	var speed:=4.0
	var clipped:=0
	var pending:=PackedStringArray()
	var saw_preserved_gravity:=false
	func _physics_process(dt:float)->void:
		if is_on_floor():velocity.y=-.8
		else:velocity.y-=30.*dt
		velocity.x=speed if active else 0.
		velocity.z=0
		if active and is_on_floor():
			var wanted:=velocity*dt
			var clipped_motion:=GUARD.clip_grounded_motion(global_position,wanted,.35,stratum,resolver)
			if clipped_motion.blocked:
				clipped+=1
				pending=clipped_motion.requests
				saw_preserved_gravity=saw_preserved_gravity or is_equal_approx(clipped_motion.motion.y,wanted.y)
			velocity=clipped_motion.motion/dt
		move_and_slide()

var upper_ready:=false
var done:=0
var bad:=0
var root3:Node3D
func _initialize()->void:run.call_deferred()
func check(ok:bool,title:String)->void:
	done+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+title)
func resolve(stratum:String,at:Vector3,intent:String)->Dictionary:
	if stratum=="full-test":return {"state":"full"}
	if stratum=="void-test":return {"state":"void"}
	if stratum=="failed-test":return {"state":"failed","keys":["failed"]}
	if stratum not in ["upper","lower"]:return {"state":"unknown"}
	var floor_y:=8.0 if stratum=="upper" else 0.0
	if absf(at.y-floor_y)>.65:return {"state":"unknown"}
	var right:=at.x>=0.
	if stratum=="upper" and right and not upper_ready:
		return {"state":"pending","keys":["upper/right"]}
	return {"state":"ready","keys":[stratum+("/right" if right else "/left")]}
func slab(center_x:float,y:float)->StaticBody3D:
	var body:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new();shape.size=Vector3(6,.4,5)
	col.shape=shape;body.add_child(col)
	body.position=Vector3(center_x,y-.2,0)
	root3.add_child(body)
	return body
func walker(stratum:String,y:float)->Walker:
	var actor:=Walker.new()
	actor.stratum=stratum;actor.resolver=resolve
	actor.position=Vector3(-1.8,y+.04,0)
	actor.floor_snap_length=.18
	var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new()
	shape.radius=.35;shape.height=1.2
	col.shape=shape;col.position.y=.6
	actor.add_child(col);root3.add_child(actor)
	return actor
func frames(n:int)->void:
	for i in n:await physics_frame
func run()->void:
	root3=Node3D.new();root.add_child(root3)
	slab(-3,8.);slab(-3,0.);var lower_right:=slab(3,0.)
	var upper:=walker("upper",8.)
	var lower:=walker("lower",0.)
	await frames(30)
	check(upper.is_on_floor() and lower.is_on_floor(),"both actual capsules settled on separate floors")
	var targets:=[{"stratum":"upper","at":Vector3(2,8,0)},{"stratum":"lower","at":Vector3(2,0,0)}]
	var reservation:=GUARD.reserve_destinations(targets,resolve)
	check(not reservation.allowed and reservation.requests==PackedStringArray(["upper/right"]) and not reservation.rows[0].allowed and reservation.rows[1].allowed,"exact same x/z upper destination waits while lower remains ready")
	upper.active=true;lower.active=true
	await frames(60)
	check(upper.clipped>0 and upper.global_position.x<-.349,"upper capsule clipped before its footprint enters missing cell (%.3f)"%upper.global_position.x)
	check(upper.is_on_floor() and absf(upper.global_position.y-8.)<.08,"upper capsule never fell to unrelated lower floor")
	check(lower.is_on_floor() and lower.global_position.x>1.0 and absf(lower.global_position.y)<.08,"other lower player continues independently")
	check(upper.pending==PackedStringArray(["upper/right"]) and upper.saw_preserved_gravity,"one unresolved key, preserved gravity on blocked body")
	lower.active=false
	var right:=slab(3,8.)
	await frames(3)
	var space:=root3.get_world_3d().direct_space_state
	var q:=PhysicsRayQueryParameters3D.create(Vector3(2,9,0),Vector3(2,7,0))
	var hit:=space.intersect_ray(q)
	check(hit.get("collider")==right,"actual upper collider confirmed by native ray before residency ready")
	upper_ready=true
	reservation=GUARD.reserve_destinations(targets,resolve)
	check(reservation.allowed and reservation.requests.is_empty(),"both exact physical altitude destinations can now be reserved")
	await frames(45)
	check(upper.is_on_floor() and upper.global_position.x>1.4 and absf(upper.global_position.y-8.)<.08,"upper capsule resumes real motion across certified collision (%.3f)"%upper.global_position.x)
	var motion:=Vector3(1.0,-.05,0)
	check(GUARD.clip_grounded_motion(Vector3.ZERO,motion,.35,"full-test",resolve).motion==motion,"known full fallback preserves original movement")
	check(GUARD.clip_grounded_motion(Vector3.ZERO,motion,.35,"void-test",resolve).motion==motion,"explicit authored void preserves original fall possibility")
	check(not GUARD.reserve_destinations([{"at":Vector3.ZERO,"stratum":"void-test"}],resolve).allowed,"authored void is never a destination")
	check(GUARD.clip_grounded_motion(Vector3.ZERO,motion,.35,"unknown-layer",resolve).current_unready,"unknown provider cannot silently become safe")
	check(GUARD.clip_grounded_motion(Vector3.ZERO,motion,.35,"failed-test",resolve).current_unready,"failed provider fails closed")
	check(GUARD.clip_grounded_motion(Vector3.ZERO,Vector3(100,0,0),.35,"full-test",resolve).reason=="requires_destination_reservation","oversized teleport-like sweep requires explicit destination")
	check(not GUARD.reserve_destinations([{"at":Vector3.INF,"stratum":"upper"}],resolve).allowed,"nonfinite destination rejected")
	check(not GUARD.reserve_destinations([{"at":Vector3.ZERO,"stratum":""}],resolve).allowed,"missing stratum rejected")
	root3.queue_free();await process_frame
	print("MOVEMENT ADMISSION GUARD ",done-bad,"/",done)
	quit(int(bad>0))
