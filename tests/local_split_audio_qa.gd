extends SceneTree
## Scoped native mixer, actual Main._listen, five ordinary same-world
## SubViewports, the original Pet and Sfx playback path. No whole world
## or physical audio hardware, no duplicated emitter per local seat.
var passed:=0
var failed:=0
var main
var world:Node3D
var views:Array=[]
var cameras:Array=[]
var captures:Dictionary={}
var baseline:=false
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	passed+=int(ok);failed+=int(not ok)
	print("LOCAL AUDIO ","PASS " if ok else "FAIL ",label)
func frames(n:int):
	for i in n:await physics_frame
func make_listener(slot:int,at:Vector3):
	var vp:=SubViewport.new();vp.size=Vector2i(320,180)
	vp.world_3d=root.world_3d;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var cam:=Camera3D.new();vp.add_child(cam);cam.global_position=at;cam.make_current()
	views.append(vp);cameras.append(cam)
	main.players.append({"slot":slot,"vp":vp,"remote":false,"leaving":false})
func cap(bus:String)->AudioEffectCapture:
	var i:=AudioServer.get_bus_index(bus)
	var c:=AudioEffectCapture.new();c.buffer_length=2.
	AudioServer.add_bus_effect(i,c);captures[bus]=c
	return c
func levels(c:AudioEffectCapture)->Vector3:
	var data:=c.get_buffer(c.get_frames_available())
	var l:=0.;var r:=0.;var peak:=0.
	for f in data:
		l+=f.x*f.x;r+=f.y*f.y;peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	return Vector3(sqrt(l/maxi(1,data.size())),sqrt(r/maxi(1,data.size())),peak)
func near(a:Vector3,b:Vector3,fraction:=.08)->bool:
	return absf(a.x-b.x)<=maxf(.00002,b.x*fraction) and absf(a.y-b.y)<=maxf(.00002,b.y*fraction) and absf(a.z-b.z)<=maxf(.00002,b.z*fraction)
func tone()->AudioStreamWAV:
	# A short nonmusical diagnostic sine burst, only for native mix measurement.
	var data:=PackedByteArray();data.resize(44100*2)
	for i in 44100:
		var v:=int(sin(float(i)*TAU*720./44100.)*7000.)
		data.encode_s16(i*2,v)
	var w:=AudioStreamWAV.new();w.format=AudioStreamWAV.FORMAT_16_BITS;w.mix_rate=44100;w.stereo=false;w.data=data;return w
func sample(p,c:AudioEffectCapture)->Vector3:
	p.stop()
	await create_timer(.15).timeout
	c.clear_buffer()
	p.play()
	await create_timer(.72).timeout
	var v:=levels(c)
	p.stop()
	return v
func run():
	baseline=OS.get_environment("AUDIO_BASELINE")=="1"
	var ms:Script=load("res://scripts/main.gd")
	main=ms.new() # do not enter tree: avoids entire world startup
	world=Node3D.new();root.add_child(world)
	root.audio_listener_enable_3d=false
	var sfx=root.get_node("Sfx")
	sfx.wind.stop();sfx.storm.stop();sfx.set_process(false)
	for i in 5:make_listener(i+1,Vector3(float(i)*120.,1.,0.))
	await frames(4);main._listen()
	var flags:=views.map(func(v):return v.audio_listener_enable_3d)
	ck(flags==([true,false,false,false,false] if baseline else [true,true,true,true,true]),"actual Main listener policy "+str(flags))
	var c:=cap("SFX")
	var p:=AudioStreamPlayer3D.new();p.stream=tone();p.bus="SFX";p.unit_size=2.;p.max_distance=22.;p.max_db=-12.;p.volume_db=-12.;p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE;p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	world.add_child(p);p.global_position=Vector3(1.,1.,-2.)
	var p1:=await sample(p,c)
	p.global_position=Vector3(121.,1.,-2.)
	var p2:=await sample(p,c)
	print("MIX P1/P2 ",p1," / ",p2)
	ck(p1.length()>.003 and p1.z<.2,"actual P1 local spatial mix audible and bounded")
	if baseline:
		ck(p2.length()<.00001,"released P2 far from P1 is completely inaudible")
		print("LOCAL AUDIO BASELINE ",passed,"/",passed+failed);main.free();world.queue_free();await process_frame;quit(int(failed>0));return
	ck(p2.length()>.003 and near(p2,p1),"far-apart P2 source same mix as P1, not attenuated by distant P1")
	p.global_position=Vector3(480.,1.,-2.)
	var p5:=await sample(p,c)
	ck(p5.length()>.003,"fifth local seat also hears its own 3D scene")
	p.global_position=Vector3(121.,1.,-2.)
	cameras[1].rotation.y=PI
	var reverse:=await sample(p,c)
	cameras[1].rotation.y=0.
	print("P2 PANNING ",p2," reversed ",reverse)
	ck(p2.x<p2.y and reverse.x>reverse.y,"actual P2 local camera rotation reverses stereo panning")
	p.global_position=Vector3(150.,1.,-2.)
	var far:=await sample(p,c)
	ck(far.length()<.00001,"outside all listeners' hard radius remains silent")
	p.global_position=Vector3(121.,1.,-2.)
	main.players[1].remote=true;main._listen()
	var remote:=await sample(p,c)
	ck(not views[1].audio_listener_enable_3d and remote.length()<.00001,"remote host seat never acts as local listener")
	main.players[1].remote=false;main.players[1].leaving=true;main._listen()
	var leaving:=await sample(p,c)
	ck(not views[1].audio_listener_enable_3d and leaving.length()<.00001,"leaving seat cannot hold extra ear after listener refresh")
	main.players[1].leaving=false;main._listen()
	ck(views[1].audio_listener_enable_3d,"rejoining seat regains native listener")
	for i in range(1,5):cameras[i].global_transform=cameras[0].global_transform
	p.global_position=Vector3(1.,1.,-2.)
	var overlap:=await sample(p,c)
	print("P1 SOLO/5 OVERLAP ",p1," / ",overlap)
	ck(near(overlap,p1),"five identical local ears do not duplicate source or increase channel peaks")
	for i in range(1,5):cameras[i].global_position=Vector3(float(i)*120.,1.,0.)
	var voice_cap:=cap("Voice")
	var pet=load("res://scripts/pet.gd").new();pet.setup("larry","p2_");world.add_child(pet);pet.set_physics_process(false);pet.global_position=Vector3(120.,0.,-2.)
	await create_timer(.25).timeout
	voice_cap.clear_buffer()
	var before:int=sfx.next
	pet.play_sound("hey") # actual llama surprise bank; no fabricated greet
	await create_timer(.75).timeout
	var voice_mix:=levels(voice_cap)
	print("P2 REAL LARRY VOICE ",voice_mix)
	ck(sfx.next==posmod(before+1,sfx.pool.size()) and voice_mix.length()>.001,"actual P2 Larry voice plays through original shared one-shot pool and Voice bus")
	for player in sfx.pool:player.stop()
	var music_cap:=cap("Music")
	var flat:=AudioStreamPlayer.new();flat.bus="Music";flat.stream=tone();flat.volume_db=-18.;root.add_child(flat)
	main.players[1].remote=true;main.players[2].remote=true;main.players[3].remote=true;main.players[4].remote=true;main._listen()
	var music_one:=await sample(flat,music_cap)
	for row in main.players:row.remote=false
	main._listen()
	var music_five:=await sample(flat,music_cap)
	ck(music_one.length()>.001 and near(music_one,music_five),"single shared non-positional Music bus unaffected by seat count")
	var ambient_cap:=cap("Ambience")
	var kettle_parent:=Node3D.new();world.add_child(kettle_parent);kettle_parent.global_position=Vector3(120.,.28,0.)
	var kettle=sfx.kettle_at(kettle_parent)
	await create_timer(.2).timeout
	var kettle_near:=await sample(kettle,ambient_cap)
	for i in range(5):cameras[i].global_transform=cameras[1].global_transform
	var kettle_overlap:=await sample(kettle,ambient_cap)
	print("KETTLE P2 / 5 OVERLAP ",kettle_near," / ",kettle_overlap)
	ck(kettle_near.length()>.00003 and kettle_near.z<.055 and near(kettle_overlap,kettle_near,.16) and sfx.kettle_at(kettle_parent)==kettle and kettle_parent.find_children("*","AudioStreamPlayer3D",true,false).size()==1,"quiet actual kettle audible from P2 and never stacks five listeners or emitters")
	print("LOCAL AUDIO QA ",passed,"/",passed+failed)
	main.free();world.queue_free();await process_frame
	quit(int(failed>0))
