extends SceneTree
## Add only synchronized measured bird pivots to established saved gaits.
func _initialize()->void:run.call_deferred()
func run()->void:
 var src:=""
 var out:=""
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--source="):src=a.trim_prefix("--source=")
  if a.begins_with("--output="):out=a.trim_prefix("--output=")
 if src.is_empty() or out.is_empty():quit(1);return
 for row in [["carl.res",6.],["carl_playable_walk.res",6.],["carl_playable_run.res",8.]]:
  var name:String=row[0]
  var source:=load(src.path_join(name)) as Animation
  var a:=source.duplicate(true) as Animation
  var path:NodePath
  for i in a.get_track_count():
   var p:=a.track_get_path(i)
   if p.get_subname_count()==1 and p.get_subname(0)==&"head":
    path=NodePath(str(p).get_slice(":",0));break
  assert(not path.is_empty())
  for joint in ["carl_bird_chest_bob","carl_bird_neck_bob","carl_bird_head_bob","carl_bird_look","carl_bird_tail_flick"]:
   var t:int=a.add_track(Animation.TYPE_ROTATION_3D);a.track_set_path(t,NodePath(str(path)+":"+joint))
   for i in 17:
    var frac:=float(i)/16.
    var angle:=deg_to_rad(float(row[1])*.7*sin(frac*TAU*2))
    if joint=="carl_bird_look":angle=deg_to_rad(float(row[1])*.8*sin(frac*TAU*2))
    elif joint=="carl_bird_tail_flick":angle=deg_to_rad(float(row[1])*(.5-.5*cos(frac*TAU*2)))
    var axis:=Vector3(0.,.22722934616048515,-.9738412726124717) if joint=="carl_bird_look" else Vector3.RIGHT
    a.rotation_track_insert_key(t,frac*a.length,Quaternion(axis,angle))
  assert(a.get_track_count()==source.get_track_count()+5 and a.length==source.length and a.loop_mode==source.loop_mode)
  for i in source.get_track_count():
   assert(a.track_get_type(i)==source.track_get_type(i) and a.track_get_path(i)==source.track_get_path(i) and a.track_get_key_count(i)==source.track_get_key_count(i) and a.track_get_interpolation_type(i)==source.track_get_interpolation_type(i))
   for k in source.track_get_key_count(i):
    assert(a.track_get_key_time(i,k)==source.track_get_key_time(i,k) and a.track_get_key_value(i,k)==source.track_get_key_value(i,k) and a.track_get_key_transition(i,k)==source.track_get_key_transition(i,k))
  assert(ResourceSaver.save(a,out.path_join(name))==OK)
  print(name," old tracks ",source.get_track_count()," new ",a.get_track_count()," base ",path)
 quit(0)
