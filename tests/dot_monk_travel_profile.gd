extends SceneTree
class SeatProbe extends Node3D:
	var roster_dormant:=false
class Host extends Node3D:
	var players:Array=[];var pets:Array=[];var folk:Node
	func is_playing()->bool:return true
	func all_pets()->Array:return pets
class FolkProbe extends Node:
	var installs:=0
	func install_monk_folk(_f):installs+=1
	func install_saddle_folk(_f):installs+=1
func _initialize()->void:run.call_deferred()
func active_render(vp:SubViewport)->bool:
	RenderingServer.force_draw(false,0.)
	var img:=vp.get_texture().get_image()
	if img==null or img.is_empty():return false
	var c:=img.get_pixel(0,0)
	for y in [0.2,0.5,0.8]:
		for x in [0.2,0.5,0.8]:
			if img.get_pixel(int(x*(img.get_width()-1)),int(y*(img.get_height()-1))).is_equal_approx(c)==false:return true
	return false
func run()->void:
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA":quit(3);return
	var graphical:=DisplayServer.get_name()!="headless"
	if graphical:root.mode=Window.MODE_MINIMIZED
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var home=load("res://scripts/world/stump_home.gd").FIRE
	var interest={"fresh_local":true,"points":[home]}
	var owner_name:="monk" if "--monk" in OS.get_cmdline_user_args() else "saddle"
	var place=load("res://scripts/world/%s_place.gd"%owner_name)
	var land=place.LAND
	var host:=Host.new();host.name="Main";root.add_child(host);host.folk=FolkProbe.new();host.add_child(host.folk)
	for i in 5:
		var pet:=SeatProbe.new();host.add_child(pet);pet.position=home;host.pets.append(pet)
	var t:=Time.get_ticks_usec();var p:Node3D=place.new().prepare(null,null,interest);host.add_child(p);p.set_process(false)
	print("TRAVEL_PROFILE ",owner_name," cold=",not p.is_resident()," initial_ms=",(Time.get_ticks_usec()-t)/1000.)
	if p.is_resident():quit(2);return
	var vp:=SubViewport.new();vp.size=Vector2i(640,360);vp.world_3d=host.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	var cam:=Camera3D.new();vp.add_child(cam);cam.current=true;cam.far=800.
	var center:Vector2=land.BOX.get_center();var look:=Vector3(center.x,land.ground_y(center.x,center.y)+3.,center.y)
	var outside:=Vector3(land.BOX.end.x+place.PREFETCH_LEAD-1.,look.y+18.,center.y)
	host.pets[4].position=outside;cam.position=outside+Vector3(4,4,8);cam.look_at(look)
	if not p._interest(host,place.PREFETCH_LEAD) or p._interest(host,place.ADMIT_LEAD):quit(2);return
	if graphical:
		var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,-50,0);host.add_child(sun)
		var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.45,.62,.83);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.75,.8,.9);env.environment.ambient_light_energy=.8;host.add_child(env)
	await process_frame
	print("TRAVEL_RENDER BEFORE ",graphical and active_render(vp))
	if owner_name=="monk" and "--qa-monk-assembly" in OS.get_cmdline_user_args():
		var request_before:=Time.get_ticks_usec();p._assembly.prefetch(self);var request_ms:=float(Time.get_ticks_usec()-request_before)/1000.
		var deadline:=Time.get_ticks_msec()+5000
		while not p._assembly.poll() and Time.get_ticks_msec()<deadline:await process_frame
		print("TRAVEL_ASSEMBLY_PREFETCH requested_ms=",request_ms," ready=",not p._assembly._rows.is_empty()," total_ms=",float(Time.get_ticks_usec()-request_before)/1000.)
		if p._assembly._rows.is_empty():quit(6);return
	p._begin_stage();var steps:=0;var total_ms:=0.;var max_ms:=0.
	while true:
		var label:String=str(p._todo[0][0]) if not p._todo.is_empty() else "part_transition"
		var before:=Time.get_ticks_usec();var finished:bool=p._one_step();var elapsed:float=float(Time.get_ticks_usec()-before)/1000.
		if finished:break
		steps+=1;total_ms+=elapsed;max_ms=maxf(max_ms,elapsed)
		var remain:=clampf(float(steps)/45.,0.,1.)*49.
		host.pets[4].position=outside-Vector3(remain,0,0);cam.position=host.pets[4].position+Vector3(4,4,8);cam.look_at(look)
		if graphical:RenderingServer.force_draw(false,0.)
		await process_frame
		print("TRAVEL_STEP ",owner_name," ",steps," part=",p._part," label=",label," build_ms=",elapsed," frame_ms=",float(Time.get_ticks_usec()-before)/1000.)
		if not p._interest(host,place.PREFETCH_LEAD) or p.is_resident():quit(5);return
	# _one_step returned true at end; restore final empty step boundary so
	# the unchanged production method executes actual tidy/atomic publish.
	p._part=place.PARTS.size()-1
	host.pets[4].position=outside-Vector3(51,0,0);cam.position=host.pets[4].position+Vector3(4,4,8);cam.look_at(look)
	if owner_name=="monk" and "--qa-monk-assembly" in OS.get_cmdline_user_args():print("TRAVEL_ASSEMBLY_HITS ",p._assembly.hits," misses=",p._assembly.misses)
	var pub:=Time.get_ticks_usec();p._advance(host,true);var pub_ms:float=float(Time.get_ticks_usec()-pub)/1000.
	if graphical:RenderingServer.force_draw(false,0.)
	await process_frame
	print("TRAVEL_PUBLICATION ",owner_name," build_ms=",pub_ms," frame_ms=",float(Time.get_ticks_usec()-pub)/1000.," steps=",steps," total_ms=",total_ms," max_ms=",max_ms," resident=",p.is_resident()," folk=",host.folk.installs," rendered=",graphical and active_render(vp))
	var ok:bool=p.is_resident() and host.folk.installs==1
	host.queue_free();vp.queue_free();await process_frame;await process_frame;quit(0 if ok else 4)