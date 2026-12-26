extends SceneTree
## Native SubViewport projection and per-seat rubber-band motion fixture.
var checks:=0
var fails:=0
var layer
var scene:Node3D
var speaker
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:fails+=1;push_error(msg)
	else:print("PASS "+msg)
func camera_for(size_:Vector2i,seat:int,at:Vector3)->Camera3D:
	var vp:=SubViewport.new()
	vp.size=size_;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	scene.add_child(vp)
	var cam:=Camera3D.new()
	cam.cull_mask=1|layer.private_layer("p%d_"%seat)
	vp.add_child(cam);cam.position=at;cam.current=true
	cam.add_to_group("player_cam")
	return cam
func phase(cam:Camera3D,s=null)->String:
	if s==null:s=speaker
	return str(s._view_motion.get(cam.get_instance_id(),{}).get("phase","hidden"))
func tick(dt:float,s=null):
	if s==null:s=speaker
	s._process(dt)
func place_center(cam:Camera3D,px:Vector2,s=null):
	if s==null:s=speaker
	var center:Vector3=s.bubble.global_position
	var depth:float=s._depth(cam,center)
	cam.global_position+=center-cam.project_position(px,depth)
func settles(cam:Camera3D,s=null)->bool:
	if s==null:s=speaker
	return phase(cam,s)=="steady" and s.bubble.visible and (s.bubble.layers & cam.cull_mask)!=0
func run():
	scene=Node3D.new();root.add_child(scene);current_scene=scene
	layer=load("res://scripts/props/lantern_air.gd")
	var a:=camera_for(Vector2i(640,360),1,Vector3(0,1.6,5))
	var b:=camera_for(Vector2i(360,640),2,Vector3(8,1.6,5))
	var c:=camera_for(Vector2i(480,320),3,Vector3(8,1.6,5))
	var d:=camera_for(Vector2i(480,320),4,Vector3(8,1.6,5))
	var e:=camera_for(Vector2i(480,320),5,Vector3(8,1.6,5))
	await process_frame
	var source=load("res://scripts/speech.gd")
	speaker=source.new().setup(1.1,load("res://assets/sfx/voices/carl_1.wav"),1.)
	scene.add_child(speaker);speaker.set_process(false)
	var beats: Array=[]
	speaker.voice_beat.connect(func(seconds:float,whole:bool):beats.append([seconds,whole]))
	speaker.say("Whoa! A lovely view.")
	check(phase(a)=="in" and phase(b)=="hidden" and speaker.speaking() and beats.size()==1,"fully visible seat springs in, clipped seat doesn't; original audio/state active")
	tick(.12)
	var st:Dictionary=speaker._view_motion[a.get_instance_id()]
	check(is_instance_valid(st.pull_bg) and st.pull_bg.visible and st.pull_bg.layers==layer.private_layer("p1_"),"rubber-band draw private to entering seat")
	var before:Vector2=st.anchor
	tick(.12)
	check(st.anchor.distance_to(Vector2(320,180))<before.distance_to(Vector2(320,180)),"entry moves toward readable character anchor")
	tick(.12)
	check(settles(a) and not st.has("pull_bg"),"entry settles into canonical original draw")
	check(speaker.label.text=="Whoa! A lovely view." and speaker.reaction.layers & a.cull_mask !=0 and speaker.reaction.layers & b.cull_mask!=0,"reaction and actual words independent of fit")
	b.global_position=Vector3(0,1.6,5)
	c.global_position=Vector3(0,1.6,5)
	d.global_position=Vector3(0,1.6,5)
	e.global_position=Vector3(0,1.6,5)
	tick(.01)
	check(settles(a) and phase(b)=="in" and phase(e)=="in","second through fifth seats may enter independently")
	tick(.35)
	check([a,b,c,d,e].all(func(cam):return settles(cam)),"all five fully readable seats share original bubble via private layers")
	var b_mask:int=layer.private_layer("p2_")
	place_center(b,Vector2(3.,320.))
	tick(.01)
	check(phase(b)=="out" and settles(a) and (speaker.bubble.layers & b_mask)==0,"side-clipped bubble leaves canonical P2 only, P1 remains")
	tick(.08)
	var leave:Dictionary=speaker._view_motion[b.get_instance_id()]
	check(is_instance_valid(leave.pull_bg) and leave.pull_bg.visible and (leave.pull_bg.material_override as StandardMaterial3D).albedo_color.a<1.,"exiting bubble pulls and fades rather than static half-image")
	tick(.12)
	check(phase(b)=="hidden" and not leave.has("pull_bg") and settles(a),"partial bubble fully removed within short bounded departure")
	# View-edge hysteresis. In recovery band it stays hidden; beyond it,
	# springs once. On leaving from steady band, still fully readable.
	b.global_position=Vector3(0,1.6,5)
	var center:Vector2=b.unproject_position(speaker.bubble.global_position)
	var radius:Vector2=speaker._screen_radius(b,center)
	place_center(b,Vector2(radius.x+4.,320.))
	tick(.01)
	check(phase(b)=="hidden","small hidden-edge jitter does not trigger a new spring")
	place_center(b,Vector2(radius.x+15.,320.))
	tick(.01);tick(.35)
	check(settles(b),"return well inside portrait viewport re-enters and settles")
	place_center(b,Vector2(radius.x+4.,320.));tick(.01)
	check(settles(b),"fully readable hold margin avoids edge flicker")
	b.rotation.y=PI;tick(.01)
	check(phase(b)=="out" and settles(a),"behind-camera character retracts only in turned seat")
	tick(.2)
	check(phase(b)=="hidden" and speaker.speaking() and beats.size()==1,"camera turning never restarts audio or clears active text")
	# Top/bottom/right: center can be in view while rectangle clips.
	b.rotation.y=0.;b.global_position=Vector3(0,1.6,5)
	for pixel in [Vector2(180,3),Vector2(180,637),Vector2(357,320)]:
		place_center(b,pixel);tick(.01)
		check(phase(b)=="hidden","clip at portrait top, bottom or right stays hidden")
	# Active cutscene replacement takes over the same viewport even though
	# only the normal pet camera is registered as a player_cam.
	var replacement:=Camera3D.new();replacement.cull_mask=b.cull_mask
	b.get_viewport().add_child(replacement);replacement.position=Vector3(0,1.6,5);replacement.make_current()
	tick(.01);tick(.35)
	check(settles(replacement) and not speaker._view_motion.has(b.get_instance_id()),"current replacement camera wins and old motion is recycled")
	var guide=load("res://scripts/narrator_daughter_speech.gd").new().setup(1.1,null,1.)
	scene.add_child(guide);guide.set_process(false)
	guide.city_mask=1<<18;a.cull_mask|=guide.city_mask
	guide.say("Hello from the city.")
	tick(.35,guide)
	check(settles(a,guide) and phase(replacement,guide)=="hidden","city access permission preserved before fitting")
	replacement.cull_mask|=guide.city_mask;tick(.01,guide)
	check(phase(replacement,guide)=="in","newly authorized city seat independently springs")
	replacement.cull_mask &= ~guide.city_mask;tick(.01,guide)
	check(not guide._view_motion.has(replacement.get_instance_id()) and settles(a,guide),"revoked city access immediately drops private transient")
	# Mobile peripheral policy remains unchanged for pets; ordinary speech in
	# portrait above was exercised using real native projection.
	var mobile_script=load("res://scripts/touch_controls.gd")
	if mobile_script!=null:
		mobile_script.active=true
		speaker.peripheral=true;tick(.01)
		check(not speaker.bubble.visible and speaker._view_motion.is_empty() and speaker.speaking(),"mobile pet peripheral text remains non-spatial")
		mobile_script.active=false
	print("SPEECH CAMERA SPRING QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)
