extends SceneTree
## Native mix of actual imported kettle and its directly overlapping regional source.
class Hero extends Node3D:
 var roster_dormant:=false
 var bubble_visit:=false
class Host extends Node3D:
 var players:Array=[]
 var in_cutscene:=false
 var level:Node3D
 func is_playing()->bool:return true
 func menu_for(_slot:int):return null
var good:=0
var bad:=0
var out:String
var baseline:bool
var capture:AudioEffectCapture
func ck(ok:bool,msg:String)->void:
 if ok:good+=1;print("PASS ",msg)
 else:bad+=1;printerr("FAIL ",msg)
func _initialize()->void:_run.call_deferred()
func _sample(label:String,cam:Camera3D,at:Vector3,source:Vector3,voices:Array)->Vector2:
 cam.global_position=at;cam.look_at(source)
 for p in voices:p.stop()
 await create_timer(.15).timeout
 capture.clear_buffer()
 for p in voices:
  if p.has_meta("sample"):p.play(4.0)
 await create_timer(3.0).timeout
 var frames:=capture.get_buffer(capture.get_frames_available())
 var sum:=0.0;var peak:=0.0
 var raw:=PackedByteArray();raw.resize(frames.size()*4)
 for i in frames.size():
  var f:=frames[i];sum+=f.x*f.x+f.y*f.y;peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
  raw.encode_s16(i*4,int(clampf(f.x,-1.0,1.0)*32767.0));raw.encode_s16(i*4+2,int(clampf(f.y,-1.0,1.0)*32767.0))
 var wav:=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.mix_rate=int(AudioServer.get_mix_rate());wav.stereo=true;wav.data=raw
 if not out.is_empty():wav.save_to_wav(out.path_join(label+".wav"))
 var value:=Vector2(sqrt(sum/maxi(1,frames.size()*2)),peak)
 print("MIX ",label," rms/peak=",value)
 return value
func _run()->void:
 out=OS.get_environment("MIX_CAPTURE_DIR");baseline=OS.get_environment("MIX_BASELINE")=="1"
 var sfx=root.get_node("Sfx");sfx.wind.stop();sfx.storm.stop();sfx.set_process(false)
 var h:=Host.new();root.add_child(h);current_scene=h
 root.audio_listener_enable_3d=true
 var cam:=Camera3D.new();h.add_child(cam);cam.make_current()
 var home=load("res://scripts/world/stump_home.gd")
 var camp=load("res://scripts/props/campfire.gd").new().build(home.FIRE,2.4)
 h.add_child(camp);await process_frame;camp.light_up()
 var kettle:=camp.get_node("KettleSimmer") as AudioStreamPlayer3D
 var hero:=Hero.new();h.add_child(hero);hero.global_position=home.FIRE
 h.players=[{"slot":1,"remote":false,"leaving":false,"pet":hero,"cam":null,"vp":null}]
 var r=load("res://scripts/ambient/regional_ambience.gd").new().setup(h);h.add_child(r);r.set_process(false)
 for c in r.get_children():c.set_process(false)
 r._process(2.0);await process_frame
 var row:Dictionary=r.leases["hut:0"]
 var bed:=row.bed as AudioStreamPlayer3D;var detail:=row.detail as AudioStreamPlayer3D
 ck(kettle.stream.loop and r.leases.size()==1 and bed.stream.loop,"actual kettle and home regional producer active")
 print("SOURCES kettle=",kettle.global_position," hut=",bed.global_position," db=",bed.volume_db," reach=",bed.max_distance," unit=",bed.unit_size)
 var bus:=AudioServer.get_bus_index("Ambience");AudioServer.set_bus_volume_db(bus,0.0) # actual default apply_settings(100% SFX)
 capture=AudioEffectCapture.new();capture.buffer_length=4.0;AudioServer.add_bus_effect(bus,capture)
 var near:=kettle.global_position+Vector3(0,0,.3)
 kettle.set_meta("sample",true)
 var simmer:=await _sample("kettle_only",cam,near,kettle.global_position,[kettle,bed,detail])
 kettle.remove_meta("sample");bed.set_meta("sample",true)
 var forest:=await _sample("forest_at_kettle",cam,near,kettle.global_position,[kettle,bed,detail])
 kettle.set_meta("sample",true)
 var combined:=await _sample("combined_at_kettle",cam,near,kettle.global_position,[kettle,bed,detail])
 kettle.remove_meta("sample")
 var forest_angle:=await _sample("forest_at_kettle_reverse",cam,kettle.global_position+Vector3(0,0,-.30),kettle.global_position,[kettle,bed,detail])
 var forest_game_cam:=await _sample("forest_at_game_camera",cam,kettle.global_position+Vector3(0,2.0,4.0),kettle.global_position,[kettle,bed,detail])
 var forest_near:=await _sample("forest_near_trees",cam,bed.global_position+Vector3(0,0,.3),bed.global_position,[kettle,bed,detail])
 ck(simmer.x>.001 and simmer.x<.02,"recorded kettle remains independently subtle")
 if baseline:
  ck(Vector2(bed.position.x,bed.position.z).is_equal_approx(Vector2(home.FIRE.x,home.FIRE.z)) and forest.x>simmer.x,"old forest emitter at kettle dominates actual mixer")
 else:
  ck(bed.global_position.distance_to(kettle.global_position)>24.0 and bed.max_distance==26 and bed.unit_size==4 and bed.volume_db==-22.0,"forest moved away and independently attenuated")
  ck(forest.x<simmer.x*.5 and combined.x<simmer.x*1.15,"forest no longer masks kettle in actual combined mix")
  ck(forest_angle.x<simmer.x*.5 and forest_game_cam.x<simmer.x*.5,"both opposite angle and off-body camera remain quiet")
  ck(forest_near.x>.001 and forest_near.x<.02,"forest still audible and low near trees")
  ck(detail.volume_db==-60 and detail.max_db==-21.0 and detail.max_distance==26,"details capped too")
  r.leases["hut:0"].next=0.0;r._process(.05)
  ck(detail.playing and detail.volume_db==-21.0,"actual branch detail obeys quieter hut-only gain")
  hero.global_position=Vector3(-181,-31,-96);r._process(2.0);await process_frame
  var bog:Dictionary=r.leases["bog:1"]
  ck(bog.bed.volume_db==-13 and bog.bed.max_distance==44 and bog.bed.unit_size==13,"unrelated bog bed retains exact original tunings")
 AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
 h.queue_free();await process_frame;await create_timer(.35).timeout
 print("CHECKPOINT REGIONAL MIX ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
