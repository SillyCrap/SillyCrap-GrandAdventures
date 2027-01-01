extends SceneTree
## Native Camera3D geometry and real PetCamera/Settings input with two local
## SubViewports, actual collision wall, requested speed dolly & projection.
var good:=0
var bad:=0
class MenuBoard:
	var seats:Dictionary={}
	func player(slot):return seats.get(slot)
	func is_playing():return true

func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func frames(n:int)->void:
	for i in n:await process_frame
func box(parent:Node3D,at:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new();body.position=at;body.collision_layer=1;body.collision_mask=0
	var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;col.shape=shape
	body.add_child(col);parent.add_child(body);return body
func seat(world:Node3D,kind:String,prefix:String,at:Vector3)->Array:
	var p=load("res://scripts/pet.gd").new();p.setup(kind,prefix);p.position=at;p.controlled=true
	world.add_child(p);p.set_physics_process(false)
	var vp:=SubViewport.new();vp.size=Vector2i(640,360);vp.world_3d=world.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	world.add_child(vp)
	var c=load("res://scripts/pet_camera.gd").new().setup(p,prefix);vp.add_child(c);c.cam.current=true;c.snap()
	return [p,c,vp]
func slider(menu,board,slot:int)->HSlider:
	menu.main=board;menu.by_slot=slot
	var slide:=HSlider.new();slide.min_value=0;slide.max_value=4;slide.step=1
	var label:=Label.new();slide.add_child(label);root.add_child(slide)
	slide.value=board.player(slot).cam.view
	slide.value_changed.connect(menu._camera_pick.bind(label))
	return slide

func run():
	var w:=Node3D.new();root.add_child(w);box(w,Vector3(0,-.5,0),Vector3(90,1,90))
	var a:=seat(w,"stiffles","p1_",Vector3(-12,.02,0));var b:=seat(w,"larry","p2_",Vector3(12,.02,0))
	var p=a[0];var c=a[1];var c2=b[1];var cam:Camera3D=c.cam
	var board:=MenuBoard.new();board.seats={1:{"cam":c},2:{"cam":c2}}
	var m1=load("res://scripts/pause_menu.gd").new();var m2=load("res://scripts/pause_menu.gd").new()
	# The actual PauseMenu camera-slider callback (shared by controller,
	# touch and mouse) persists each seat's view and applies it to that camera.
	var pick:=slider(m1,board,1);var other:=slider(m2,board,2)
	pick.value=1;other.value=4
	await frames(120)
	var near_fov:float=cam.fov
	check(absf(c.distance-3.0)<.001 and near_fov>70. and near_fov<74.,"Adventure settles at actual walking dolly with wide lens %.3f" % near_fov)
	check(absf(c2.cam.fov-62.)<.001 and c2.view==4,"far High unchanged 62 degrees in independent second viewport")
	var old:=Camera3D.new();a[2].add_child(old);old.global_transform=cam.global_transform;old.fov=38.
	var point:=cam.to_global(Vector3(2.30,0,-3.))
	check(cam.is_position_in_frustum(point) and not old.is_position_in_frustum(point),"actual near projection sees side landmark legacy 38-degree lens excludes")
	var old_h:float=rad_to_deg(old.project_ray_normal(Vector2(640,180)).angle_to(-old.global_basis.z))*2.
	var new_h:float=rad_to_deg(cam.project_ray_normal(Vector2(640,180)).angle_to(-cam.global_basis.z))*2.
	print("NATIVE CAMERA horizontal old=",old_h," new=",new_h)
	check(new_h>old_h+30. and new_h<120.,"real edge rays widen without a new viewport or screen distortion pass")
	old.queue_free()
	var initial:=cam.fov;var peak:=0.;var previous:=initial
	pick.value=0
	for i in 95:
		await process_frame
		peak=maxf(peak,absf(cam.fov-previous));previous=cam.fov
	check(absf(cam.fov-78.)<.01 and c.view==0 and c.distance==1.6,"closest Shoulder preset settles into 78 degree optical angle")
	check(peak<.75,"actual close preset transition bounded per 60Hz frame %.3f" % peak)
	var p2_angle:float=c2.cam.fov
	pick.value=4;peak=0.;previous=cam.fov
	for i in 100:
		await process_frame
		peak=maxf(peak,absf(cam.fov-previous));previous=cam.fov
	check(absf(cam.fov-62.)<.001 and c.distance==6.2,"fully zoomed out original 62-degree High lens")
	check(peak<.75 and absf(c2.cam.fov-p2_angle)<.001,"wide-to-far changes smooth and preserve other player")
	check(int(load("res://scripts/save_game.gd").get_setting("camera_p1"))==4 and int(load("res://scripts/save_game.gd").get_setting("camera_p2"))==4,"actual settings callback retains local per-seat saved choices")
	pick.value=1
	await frames(120)
	previous=cam.fov;peak=0.
	p.velocity=Vector3(0,0,-float(p.speed)*1.12)
	for i in 230:
		await process_frame
		peak=maxf(peak,absf(cam.fov-previous));previous=cam.fov
	check(c.rush>.999 and absf(c.distance-5.6)<.002 and absf(cam.fov-64.)<.05,"actual speed pullback retains original flat-out 64-degree lens")
	check(peak<1.5,"speed-to-far lens continuous; peak %.3f" % peak)
	p.velocity=Vector3.ZERO;c.idle_look=0.;c.yaw=0.;await frames(280)
	check(c.rush<.005 and absf(cam.fov-near_fov)<.12,"slowing returns close optical angle without lingering zoom")
	var reach_before:float=c._eye_reach;var fov_before:float=cam.fov
	var barrier:=box(w,Vector3(-12,1.5,1.55),Vector3(7,4,.25))
	await physics_frame
	await frames(30);c.place_now()
	if bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false)):
		await physics_frame
		await process_frame
	var near_blocked:float=c._eye_reach
	check(near_blocked<reach_before-.8 and cam.global_position.z<barrier.global_position.z-.14,"native obstruction shortens spring without passing the wall")
	check(absf(cam.fov-fov_before)<.08,"collision-shortened eye does not pump FOV")
	barrier.queue_free();await physics_frame;await frames(120)
	check(c._eye_reach>near_blocked+.8 and absf(cam.fov-fov_before)<.08,"obstruction releases smoothly at unchanged projection")
	# A bubble pocket remains its original special-case camera override.
	var bubble:=Node.new();root.add_child(bubble);p.bubble_visit=bubble
	await frames(3)
	check(absf(cam.fov-71.)<.001 and absf(c.arm.spring_length-5.9)<.001,"existing Bubble World explicit lens and distance preserved")
	p.bubble_visit=null;bubble.queue_free();await frames(90)
	check(absf(cam.fov-near_fov)<.1,"normal optical lens restored after special view")
	# Observe the authentic ferry class mid-flight at a fixed route point.
	# This is an optical handoff test, not a simulated ferry traversal.
	var ferry=load("res://scripts/props/dolphin_ferry.gd").new().build(null,Vector3(-12,10,0),Vector3(-12,10,-70),Vector3(-15,10,0),Vector3(-15,10,-70))
	w.add_child(ferry);ferry.set_process(false);ferry.set_physics_process(false);ferry.flying=.5
	p.set_meta("dolphin_ride",ferry);p.frozen=true
	await frames(160)
	check(absf(cam.fov-65.)<.02 and c.arm.spring_length>20.,"actual mid-flight native ferry optical shot preserves authored 65-degree panorama")
	p.remove_meta("dolphin_ride");p.frozen=false;ferry.queue_free()
	await frames(160)
	check(absf(cam.fov-near_fov)<.15 and absf(c._ride_mix)<.02,"native ferry handoff restores requested close Adventure lens")
	# Transport mixing uses planned camera not obstruction. Exercise the
	# exact native camera's optical stage, with actual rail tests separately.
	c._rail_mix=1.;c.cam.fov=38.
	for i in 100:
		c.cam.fov=38.;c._update_exploration_lens(1./60.)
	check(absf(c.cam.fov-38.)<.001,"full rail optical layer inherits original authored base before burst")
	check(cam.projection==Camera3D.PROJECTION_PERSPECTIVE and c2.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"native 3D projections only; no special lens scene or HUD warp")
	pick.queue_free();other.queue_free();m1.free();m2.free();w.queue_free();await process_frame
	print("ADAPTIVE CAMERA QA ",good,"/",good+bad);quit(int(bad>0))
