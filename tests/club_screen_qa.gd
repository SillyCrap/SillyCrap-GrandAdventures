extends SceneTree
## Real authored club screen and native resource/seat gating. Headless does
## not decode a live video; the actual display and speakers need device QA.
class TestPet extends Node3D:
	var controlled := true
	var puppet := false
	var roster_dormant := false
class Seat extends RefCounted:
	var pet: Node3D
	var remote := false
	var leaving := false
class Net extends RefCounted:
	func is_guest()->bool:return true
class TestHost extends Node3D:
	var players:Array=[]
	var guest:=false
	var net:RefCounted
	var playing:=true
	func is_playing()->bool:return playing
class LocalMountain extends Node3D:
	var source
	func build()->void:source=load("res://scripts/high_mountain.gd").new()
	func land_face_y(x:float,z:float)->float:return source.height_at(x,z)
	func _exit_tree()->void:source.free()
var checks:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failed+=1;push_error("FAIL "+label)
func run()->void:
	var world:=TestHost.new();root.add_child(world);world.add_to_group(&"stiffles_graphics_host")
	var ground:=LocalMountain.new();world.add_child(ground);ground.build()
	var club=load("res://scripts/boots_pants_club.gd").install(world,ground)
	await process_frame
	var screen=club.get_node_or_null("ClubBigScreen")
	check(is_instance_valid(screen),"authored club creates one screen")
	if not is_instance_valid(screen):quit(1);return
	check(screen.position.is_equal_approx(Vector3(14.85,7.35,-4.55)),"authored atrium mounting preserved")
	check(screen._picture.mesh.size.is_equal_approx(Vector2(3.6,2.025)),"physical 16:9 screen")
	for i in range(3):await physics_frame
	var sight:=PhysicsRayQueryParameters3D.create(club.to_global(Vector3(14.85,2.0,3.6)),screen.global_position,1)
	var blocker:=root.world_3d.direct_space_state.intersect_ray(sight)
	check(blocker.is_empty(),"actual dance floor has a clear collision sightline to atrium screen")
	check(screen._film_available and ResourceLoader.exists(screen.FILM,"VideoStream"),"original game intro exists and loads")
	var intro:=load(screen.FILM) as VideoStream;check(intro!=null,"authentic native video resource")
	var audio:=load(screen.AUDIO) as AudioStreamOggVorbis;check(audio!=null and absf(audio.get_length()-27.52)<.15,"existing soundtrack native import and duration")
	check(screen._viewport==null and screen._audio.stream==null and not screen._glow.visible,"empty club has no video target, soundtrack or glow")
	check(club.get_node_or_null("CanItRunStifflesPoster")!=null and club.get_node_or_null("ClubArcadeCoordinator")!=null and club.get_node_or_null("DeckMusic")!=null,"poster, arcade and club soundtrack remain")
	check(not screen._someone_near(),"no seat never activates")
	var first:=Seat.new();first.pet=TestPet.new();world.add_child(first.pet);world.players=[first]
	first.pet.global_position=club.to_global(Vector3(14.85,0.,0.))
	check(screen._someone_near(),"local player on dance floor activates")
	first.remote=true;check(not screen._someone_near(),"remote seat does not wake screen")
	first.remote=false;first.leaving=true;check(not screen._someone_near(),"departing seat does not wake screen")
	first.leaving=false;first.pet.roster_dormant=true;check(not screen._someone_near(),"dormant roster does not wake screen")
	first.pet.roster_dormant=false;first.pet.controlled=false;check(not screen._someone_near(),"uncontrolled companion does not wake screen")
	first.pet.controlled=true;first.pet.puppet=true;check(not screen._someone_near(),"host puppet does not wake screen")
	first.pet.puppet=false;first.pet.hide();check(not screen._someone_near(),"hidden pet does not wake screen")
	first.pet.show();first.pet.global_position=club.to_global(Vector3(14.85,0.,-22.5));check(not screen._someone_near(),"outside club approach does not wake decoder early")
	first.pet.global_position=club.to_global(Vector3(14.85,0.,100.));check(not screen._someone_near(),"far player does not activate")
	var second:=Seat.new();second.pet=TestPet.new();world.add_child(second.pet);world.players.append(second)
	second.pet.global_position=club.to_global(Vector3(14.85,0.,0.));check(screen._someone_near(),"P2 can wake screen independently")
	world.playing=false;check(not screen._someone_near(),"title does not wake screen")
	world.playing=true;world.guest=true;world.net=Net.new();check(not screen._someone_near(),"guest sees only own seat, not another local host player")
	first.pet.global_position=second.pet.global_position;first.pet.controlled=false;first.pet.puppet=true;check(screen._someone_near(),"guest camera's own host-rendered avatar can wake screen")
	world.guest=false;world.net=null;first.pet.controlled=true;first.pet.puppet=false
	check(screen._audio.bus==(&"Music" if AudioServer.get_bus_index(&"Music")>=0 else &"Master"),"film soundtrack follows existing volume bus")
	screen.set_process(false) # deterministic manual headless target lifecycle
	screen._make_viewport();await process_frame
	check(screen._viewport.size==Vector2i(1280,720) and screen._viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"lazy native viewport remains disabled until decoding")
	screen._stop_film();await process_frame
	check(screen._viewport==null and screen._player==null and screen._audio.stream==null and screen._picture.material_override.albedo_texture==null and not screen._glow.visible,"leaving releases target, overlay and soundtrack")
	screen._film_available=false;screen._set_active(true);check(not screen.playing and screen._viewport==null,"missing original film remains dark without retry or fake replacement")
	print("CLUB SCREEN ",checks-failed,"/",checks)
	world.queue_free();await process_frame;await process_frame
	quit(1 if failed else 0)
