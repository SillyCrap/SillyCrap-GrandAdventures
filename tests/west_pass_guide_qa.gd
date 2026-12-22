extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var file:=FileAccess.open("/tmp/west-pass-native-terrain.bin",FileAccess.READ)
 if file==null:quit(2);return
 var d:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=d.heights;t.w=d.w;t.d=d.d;t.floors=d.floors
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,d.vertices]
 root.add_child(t)
 var v=load("res://scripts/valley.gd")
 var guide=load("res://scripts/west_pass_guides.gd").new().build(t,v.public_trail(),Vector2(v.CAMP.x,v.CAMP.z),v.TRAIL)
 t.add_child(guide)
 var n:=0;var smallest:=INF;var root_gap:=0.
 for marker in guide.markers:
  var p:Vector3=marker.position
  var dist:float=marker.get_meta("route_distance")
  smallest=minf(smallest,dist);n+=1
  var depth:float=marker.get_meta("foot_depth")
  var bottom:=p.y-depth-.02
  for j in 12:
   var q:=Vector2(p.x,p.z)+Vector2.from_angle(j*TAU/12.)*.38
   root_gap=maxf(root_gap,bottom-t.visual_surface_y(q.x,q.y,d.vertices))
  print("GUIDE ",marker.name," ",p," min route ",dist," footing depth ",depth)
 var rocks=load("res://scripts/west_pass_rocks.gd").install(t,t,v.TRAIL,v.public_trail())
 var stone_rows:Array=rocks.get_meta("root_records",[])
 var max_rock_gap:=0.;var min_rock_clear:=INF;var probes:=0
 for record in stone_rows:
  min_rock_clear=minf(min_rock_clear,record.path_clearance)
  for point:Vector3 in record.contacts:
   var a:Vector3=record.root+record.basis*(point*record.scale)
   max_rock_gap=maxf(max_rock_gap,a.y-t.visual_surface_y(a.x,a.z,d.vertices));probes+=1
 print("WEST ROCKS ",stone_rows.size()," native contacts ",probes," max air gap ",max_rock_gap," path clear ",min_rock_clear)
 if stone_rows.size()<2 or max_rock_gap>.002 or min_rock_clear<3.15:quit(1);return
 print("WEST GUIDE QA ",n," markers, min clearance ",smallest," root gap ",root_gap)
 if n<5 or smallest<3.85 or root_gap>.002:quit(1);return
 quit(0)
