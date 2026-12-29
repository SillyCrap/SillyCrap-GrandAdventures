extends SceneTree
## Native audio pool regression: candidate default; -- baseline only on the pre-fix source.
const SFX = preload("res://scripts/sfx.gd")
var checks:=0
var pass_:=0
func ck(ok:bool,label:String):
 checks+=1
 if ok:pass_+=1
 print("CHECK ",ok," ",label)
func _initialize():
 call_deferred("run")
func run():
 var cand:=not OS.get_cmdline_user_args().has("baseline")
 var sfx:=SFX.new()
 root.add_child(sfx)
 var stream:=AudioStreamWAV.new()
 stream.mix_rate=8000
 stream.data=PackedByteArray([0,0,0,0,0,0,0,0,0,0])
 sfx.streams["punch"]=[stream]
 ck(sfx.pool.size()==32,"actual Sfx native pool")
 var next_:int=sfx.next
 sfx.play("punch",Vector3.ZERO,-4.,.95,0.)
 ck(is_equal_approx(sfx.pool[next_].pitch_scale,.95),"ordinary pitch unchanged")
 if not cand:
  # Reproduce old invalid-pitch behavior and native engine error.
  for force in [4.,5.]:
   var ix:int=sfx.next
   sfx.pool[ix].pitch_scale=1.17
   sfx.play("punch",Vector3.ZERO,-4.0+force*4.0,1.2-force*.3,.25*force)
   ck(is_equal_approx(sfx.pool[ix].pitch_scale,1.17),"invalid force "+str(force)+" leaves stale pooled pitch")
 else:
  for value in [0.,-.4,-10.,NAN,INF,-INF,.02,.31,1.7]:
   var ix:int=sfx.next
   sfx.pool[ix].pitch_scale=1.17
   sfx.play_stream(stream,Vector3(1,2,3),-6.,value)
   var wanted:float=maxf(.05,value) if is_finite(value) else 1.
   ck(is_equal_approx(sfx.pool[ix].pitch_scale,wanted),"finite safe native pitch "+str(value))
   ck(sfx.pool[ix].global_position.is_equal_approx(Vector3(1,2,3)) and is_equal_approx(sfx.pool[ix].volume_db,-6.),"same location & volume")
  for force in [.3,1.,3.,4.,5.,10.]:
   var ix:int=sfx.next
   var pitch:=maxf(.30,1.2-float(force)*.3)
   sfx.play("punch",Vector3.ZERO,-4.+force*4.,pitch,.25*force)
   ck(is_equal_approx(sfx.pool[ix].pitch_scale,pitch) and pitch>=.3,"heavy punch floor "+str(force))
   var jy:int=sfx.next
   # Exact NPC yelp expression evaluated at fixed low voice/variation.
   var voice_pitch:=.82
   var yelp:=maxf(.30,voice_pitch*1.1-float(force)*.1)
   sfx.play_stream(stream,Vector3.ZERO,-3.,yelp,"Voice")
   ck(is_equal_approx(sfx.pool[jy].pitch_scale,yelp) and yelp>=.3,"heavy voice floor "+str(force))
  var start:int=sfx.next
  for i in 64:sfx.play_stream(stream,Vector3.ZERO,0.,float(.44+i*.01))
  ck(sfx.next==start and sfx.pool.size()==32,"pool wraps twice, no allocation")
  for i in 32:
   var j:=posmod(start+i,32)
   ck(is_equal_approx(sfx.pool[j].pitch_scale,.44+float(32+i)*.01),"reused voice resets pitch "+str(j))
 print("SFX QA ",pass_,"/",checks," candidate=",cand)
 sfx.free()
 quit(0 if pass_==checks else 1)
