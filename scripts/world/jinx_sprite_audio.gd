extends RefCounted
## Authentic CC0 field-recorded chirps/ chatter and tiny real collar bell.
## Each real paired landing emits one quiet snow crunch, not two. No
## per-frame voice loop, no music, no fake animal synthesizer.
const DIR:="res://assets/sfx/jinx/"
var started:=false
var chattered:=false
var startled:=false
var pair_count:=0
var _bank:Dictionary={}
var voice_count:=0
var bell_count:=0
var step_count:=0
var splat_count:=0

func _clip(key:String)->AudioStream:
 if _bank.has(key):return _bank[key]
 var path:=DIR+key+".ogg"
 var clip:AudioStream
 if ResourceLoader.exists(path):clip=load(path) as AudioStream
 elif FileAccess.file_exists(path):clip=AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
 _bank[key]=clip
 return clip

func _play(actor:Node3D,key:String,at:Vector3,db:float,pitch:float,reach:float)->bool:
 if not is_instance_valid(actor) or not actor.is_inside_tree() or not at.is_finite():return false
 var fx=actor.get_node_or_null("/root/Sfx")
 var clip:=_clip(key)
 if not is_instance_valid(fx) or not is_instance_valid(clip) or not fx.has_method("play_stream"):return false
 fx.play_stream(clip,at,db,pitch,"SFX",reach,1.3)
 return true

func emerge(actor:Node3D)->void:
 if started:return
 started=true
 if _play(actor,"chirp",actor.global_position+Vector3.UP*.37,-4.0,1.0,16.):voice_count+=1

func dash(actor:Node3D,age:float)->void:
 if age<.45 or chattered or startled:return
 chattered=true
 if _play(actor,"chatter",actor.global_position+Vector3.UP*.37,-5.0,1.02,13.):voice_count+=1

func hit(actor:Node3D)->void:
 if startled:return
 startled=true
 var point:=actor.global_position+Vector3.UP*.3
 # An actual native wet-cartoon squish only on authenticated hit.
 var fx=actor.get_node_or_null("/root/Sfx")
 if is_instance_valid(fx) and fx.has_method("play_near"):
  fx.play_near("squish",point,12.,-13.,1.13)
  splat_count+=1
 # Prefer the distinct, genuinely recorded warning squeal; if not
 # registered, preserve the previously approved actual red-squirrel call.
 if _play(actor,"screech",point,-2.5,1.0,17.) or _play(actor,"startled",point,-3.5,1.0,16.):voice_count+=1

func step(actor:Node3D,point:Vector3)->void:
 if not actor.is_inside_tree() or not point.is_finite():return
 pair_count+=1
 var fx=actor.get_node_or_null("/root/Sfx")
 if is_instance_valid(fx):
  if fx.has_method("play_contact") and fx.play_contact("snow",point,-12.0,1.08+float(pair_count%3)*.06):
   step_count+=1
 # A tiny ring only every other planted pair, and it follows the body.
 if pair_count%2==1:
  if _play(actor,"bell_01" if pair_count%4==1 else "bell_02",actor.global_position+Vector3.UP*.30,-4.,1.0,8.):bell_count+=1
