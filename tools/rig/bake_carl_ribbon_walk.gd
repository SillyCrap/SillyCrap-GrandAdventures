extends SceneTree
## Add only one rotation track to the three authored gait overrides; preserve
## all old keys, interpolation and lengths. Usage -- --output=/tmp/folder
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var out:=""
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--output="):out=a.trim_prefix("--output=")
 if out.is_empty():quit(1);return
 # Head bind is known from exact source GLB (pivot axis expressed in local basis).
 var axis:=Vector3(0,-.97384226,-.22722934).normalized()
 for row in [["carl.res",9.],["carl_playable_walk.res",9.],["carl_playable_run.res",12.]]:
  var name:String=row[0]
  var source:=load("res://animations/walk/"+name) as Animation
  var a:=source.duplicate(true) as Animation
  var path:NodePath
  for i in a.get_track_count():
   var p:=a.track_get_path(i)
   if p.get_subname_count()==1 and p.get_subname(0)==&"head":
    path=NodePath(str(p).get_slice(":",0)+":carl_ribbon_flutter");break
  assert(not path.is_empty())
  var t:int=a.add_track(Animation.TYPE_ROTATION_3D)
  a.track_set_path(t,path)
  for i in 17:
   var frac:=float(i)/16.
   var angle:=deg_to_rad(float(row[1])*(.5-.5*cos(frac*TAU*2)))
   a.rotation_track_insert_key(t,frac*a.length,Quaternion(axis,angle))
  assert(a.get_track_count()==source.get_track_count()+1 and a.length==source.length and a.loop_mode==source.loop_mode)
  for i in source.get_track_count():
   assert(a.track_get_path(i)==source.track_get_path(i) and a.track_get_key_count(i)==source.track_get_key_count(i) and a.track_get_interpolation_type(i)==source.track_get_interpolation_type(i))
   for k in source.track_get_key_count(i):
    assert(a.track_get_key_time(i,k)==source.track_get_key_time(i,k) and a.track_get_key_value(i,k)==source.track_get_key_value(i,k))
  var err:=ResourceSaver.save(a,out.path_join(name))
  assert(err==OK)
  print(name," old tracks ",source.get_track_count()," new ",a.get_track_count()," path ",path)
 quit(0)
