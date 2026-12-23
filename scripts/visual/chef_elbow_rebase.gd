extends RefCounted
## Chef's source scan had extremely short generic forearms. The new GLB
## moved both elbow pivots into actual forearm bends and rebased embedded
## translation channels. The separately authored gait resources retain
## the old absolute local translations; rebase them once per library,
## leaving every rotation, key time, foot and body track unmodified.
const OLD := {
 "forearm.L":Vector3(0,.045276906,0),
 "forearm.R":Vector3(0,.040620185,0),
}
static func deltas(player: AnimationPlayer) -> Dictionary:
 if not is_instance_valid(player) or not is_instance_valid(player.get_parent()):
  return {}
 var found:=player.get_parent().find_children("*","Skeleton3D",true,false)
 if found.is_empty():return {}
 var sk:=found[0] as Skeleton3D
 if sk.find_bone("paw_digits.R")<0 or sk.find_bone("tongue")<0:return {}
 var result:={}
 for k in OLD:
  var i:=sk.find_bone(k)
  if i>=0:result[k]=sk.get_bone_rest(i).origin-OLD[k]
 return result

static func rebased(player: AnimationPlayer, source: Animation) -> Animation:
 var delta:=deltas(player)
 if delta.is_empty():return source
 var result:Animation
 for i in source.get_track_count():
  var p:=source.track_get_path(i)
  if source.track_get_type(i)!=Animation.TYPE_POSITION_3D or p.get_subname_count()!=1:
   continue
  var key:=str(p.get_subname(0))
  if not delta.has(key):continue
  if result==null:result=source.duplicate() as Animation
  for k in result.track_get_key_count(i):
   result.track_set_key_value(i,k,Vector3(source.track_get_key_value(i,k))+Vector3(delta[key]))
 return result if result!=null else source

static func matches(player: AnimationPlayer, actual: Animation, source: Animation) -> bool:
 if actual==null or source==null or actual.get_track_count()!=source.get_track_count() or not is_equal_approx(actual.length,source.length):return false
 var expected:=rebased(player,source)
 for i in expected.get_track_count():
  if actual.track_get_path(i)!=expected.track_get_path(i) or actual.track_get_type(i)!=expected.track_get_type(i) or actual.track_get_key_count(i)!=expected.track_get_key_count(i):
   return false
  for k in expected.track_get_key_count(i):
   if not is_equal_approx(actual.track_get_key_time(i,k),expected.track_get_key_time(i,k)):return false
   var a:Variant=actual.track_get_key_value(i,k)
   var b:Variant=expected.track_get_key_value(i,k)
   if a is Vector3 and b is Vector3:
    if not a.is_equal_approx(b):return false
   elif a is Quaternion and b is Quaternion:
    if not a.is_equal_approx(b):return false
   elif a!=b:return false
 return true
