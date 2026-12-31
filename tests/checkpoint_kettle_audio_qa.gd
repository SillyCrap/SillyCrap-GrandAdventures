extends SceneTree
## Scoped authentic StumpHome checkpoint light_up and actual spatial mix.
var passed:=0
var failed:=0
func _initialize()->void:_run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func level_samples(capture:AudioEffectCapture)->Vector2:
 var frames:=capture.get_buffer(capture.get_frames_available())
 var sum:=0.0;var peak:=0.0
 for f in frames:
  sum+=f.x*f.x+f.y*f.y;peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
 return Vector2(sqrt(sum/maxi(1,frames.size()*2)),peak)
func sample(cam:Camera3D,p:AudioStreamPlayer3D,offset:Vector3,capture:AudioEffectCapture)->Vector2:
 p.stop()
 cam.position=p.global_position+offset
 cam.look_at(p.global_position)
 await create_timer(.20).timeout
 capture.clear_buffer()
 p.play(.5)
 await create_timer(.9).timeout
 return level_samples(capture)
func _run()->void:
 var sfx=root.get_node("Sfx")
 var world:=Node3D.new();root.add_child(world);current_scene=world
 root.audio_listener_enable_3d=true
 var cam:=Camera3D.new();world.add_child(cam);cam.make_current()
 sfx.wind.stop();sfx.storm.stop();sfx.set_process(false)
 var script=load("res://scripts/props/campfire.gd")
 var home=load("res://scripts/world/stump_home.gd")
 var camp=script.new().build(home.FIRE+Vector3.UP*.015,2.4)
 camp.name="StumpHomeFire";camp.set_meta("checkpoint_site","stump_home");world.add_child(camp)
 await process_frame
 check(camp.get_node_or_null("KettleSimmer")==null and not camp.lit,"authored unlit checkpoint stays quiet")
 camp.light_up()
 var p:=camp.get_node_or_null("KettleSimmer") as AudioStreamPlayer3D
 if p==null:
  check(false,"actual Campfire produced dedicated simmer");quit(1);return
 var clip=sfx._pick("kettle_simmer_loop") as AudioStreamOggVorbis
 check(clip!=null and p.stream is AudioStreamOggVorbis and absf(p.stream.get_length()-10.5)<.05,"actual imported ten-second recorded simmer")
 check(p.stream!=clip and p.stream.loop and not clip.loop,"loop flag only on per-emitter stream")
 check(p.get_parent()==camp and p.position==Vector3(0,.72,0),"source originates at kettle bowl")
 check(p.volume_db==-18.0 and p.max_db==-18.0 and p.unit_size==1.25 and p.max_distance==8.0,"quiet capped local range")
 check(p.doppler_tracking==AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED and p.pitch_scale==1.0,"no camera-motion pitch changes")
 check(p.bus==&"Ambience" and p.attenuation_model==AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE,"native directional ambience")
 for i in 5:camp.light_up()
 check(sfx.kettle_at(camp)==p and camp.find_children("*","AudioStreamPlayer3D",true,false).size()==1,"repeat checkpoint and helper cannot stack loops")
 check(p.playing and camp.lit,"real ignition resumes visual and audio")
 var bus:=AudioServer.get_bus_index("Ambience");var capture:=AudioEffectCapture.new();capture.buffer_length=2.0;AudioServer.add_bus_effect(bus,capture)
 var close:=await sample(cam,p,Vector3(0,0,.30),capture)
 var mid:=await sample(cam,p,Vector3(0,0,3.0),capture)
 var far:=await sample(cam,p,Vector3(0,0,8.8),capture)
 var rear:=await sample(cam,p,Vector3(0,0,-.30),capture)
 print("SPATIAL RMS/peak close=",close," mid=",mid," far=",far," rear=",rear)
 check(close.x>0.0001 and close.x<.02 and close.y<.055,"actual close mixed simmer is audible, low and peak-controlled")
 check(mid.x<close.x*.85 and mid.x>0.00001,"quiet rolloff still audible nearby")
 check(far.x<.00001,"beyond eight metres silent")
 check(absf(rear.x-close.x)<close.x*.12,"camera opposite side same close loudness")
 p.stop()
 var barrel:=Node3D.new();world.add_child(barrel);barrel.position=camp.position+Vector3(20,0,0)
 var old=sfx.loop_at("fire_loop",barrel,-14.0)
 check(old.stream!=null and old.stream.get_length()<5.0 and old.stream.loop,"genuine Gomez fire still uses original crackle")
 check(old.volume_db==-14.0 and old.unit_size==4.0 and old.max_distance==40.0,"existing fire helper settings untouched")
 var prior:=await sample(cam,old,Vector3(0,0,.3),capture)
 print("ORIGINAL BARREL RMS/peak ",prior," compared kettle ",close)
 check(prior.x>close.x and prior.y>close.y,"kettle softer than even quiet genuine fire near listener")
 old.stop()
 var before:int=sfx.next;camp._say_so("checkpoint_lit",1.0)
 check(sfx.next==posmod(before+1,sfx.pool.size()) and sfx.played.back()=="checkpoint_lit","original checkpoint pickup cue still uses SFX pool")
 check(camp.find_children("*","AudioStreamPlayer3D",true,false).size()==1,"pickup cue never stacks kettle loop")
 # Real StumpMorning repeatedly seeds the same home registry on opening.
 var actual_home=home.new()
 var morning=load("res://scripts/world/stump_morning.gd").new()
 morning.home=actual_home;morning.main={"level":{"campfires":[camp]},"players":[{"slot":1},{"slot":2}]}
 morning._save_here();morning._save_here()
 check(camp.get_node("KettleSimmer")==p and camp.find_children("*","AudioStreamPlayer3D",true,false).size()==1,"actual StumpMorning repeated home checkpoint seeding reuses emitter")
 morning.free();actual_home.free()
 # Registry (ordinary checkpoint class) and a real non-home activation
 # after restoring the existing seat checkpoint records.
 var registry=load("res://scripts/upper_route_checkpoints.gd")
 var sites:Array=registry.SITES
 print("AUTHORED REGISTRY ",sites.size()," route + ",registry.LEGACY.size()," legacy candidates")
 var jade_row:Array=sites.filter(func(row):return row[3]=="jade_valley")[0]
 var jade=script.new().build(jade_row[1]+Vector3.UP*.015,jade_row[2]);jade.name=jade_row[0];jade.set_meta("checkpoint_site",jade_row[3]);world.add_child(jade)
 var game=root.get_node("Game")
 var home_pos:Vector3=camp.checkpoint_position();var jade_pos:Vector3=jade.checkpoint_position()
 game.restore_checkpoints([home_pos.x,home_pos.y,home_pos.z],{"2":[jade_pos.x,jade_pos.y,jade_pos.z]})
 var pet=load("res://scripts/pet.gd").new();pet.roster_dormant=true;pet.prefix="p2_"
 check(not jade.lit and game.checkpoint_for(2).is_equal_approx(jade_pos),"actual save-restored seat checkpoint initially cold")
 jade.commit_bear_checkpoint(pet)
 var other=jade.get_node_or_null("KettleSimmer")
 check(is_instance_valid(other) and other.stream.loop and other.volume_db==p.volume_db and other.max_distance==p.max_distance,"actual Jade checkpoint commit uses identical quiet simmer")
 jade.commit_bear_checkpoint(pet);pet.prefix="p3_";jade.commit_bear_checkpoint(pet)
 check(jade.get_node("KettleSimmer")==other and jade.find_children("*","AudioStreamPlayer3D",true,false).size()==1,"restored repeat and different joining seat cannot stack non-home sound")
 pet.free();jade.free()

 var detached:=Node3D.new()
 var waiting=sfx.kettle_at(detached)
 check(waiting!=null and waiting.autoplay and not waiting.playing,"pre-tree source waits for tree")
 world.add_child(detached);await process_frame
 check(waiting.playing,"stream starts when source joins tree")
 detached.free()
 camp.free()
 check(not is_instance_valid(p),"unload frees its sound")
 AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
 print("KETTLE AUDIO QA ",passed,"/",passed+failed)
 world.queue_free();await process_frame
 quit(0 if failed==0 else 1)
