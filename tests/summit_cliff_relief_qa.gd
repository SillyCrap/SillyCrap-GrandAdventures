extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var f:=FileAccess.open("/tmp/summit-camp-native-terrain.bin",FileAccess.READ)
 if f==null:quit(2);return
 var d:Dictionary=f.get_var()
 var script=load("res://scripts/terrain.gd");var t=script.new()
 t.heights=d.heights;t.w=d.w;t.d=d.d;t.floors=d.floors
 var base:PackedVector3Array=d.vertices
 script._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,base]
 root.add_child(t)
 var start_ms:=Time.get_ticks_msec()
 var relief=load("res://scripts/summit_cliff_relief.gd").install(t,t)
 print("SUMMIT CLIFF BUILD MS ",Time.get_ticks_msec()-start_ms)
 var v:PackedVector3Array=relief.get_meta("vertices",PackedVector3Array())
 var h:PackedFloat32Array=relief.get_meta("base_heights",PackedFloat32Array())
 var nx:int=relief.get_meta("cols",0);var nz:int=relief.get_meta("rows",0)
 var edge_gap:=0.;var min_x:=INF;var max_rise:=0.;var min_rise:=INF
 for i in v.size():
  var p:=v[i]
  var rise:float=p.y-t.visual_surface_y(p.x,p.z,base)
  min_x=minf(min_x,p.x);max_rise=maxf(max_rise,rise);min_rise=minf(min_rise,rise)
  if i%nx==0 or i%nx==nx-1 or i/nx==0 or i/nx==nz-1:
   edge_gap=maxf(edge_gap,absf(rise))
 var art=relief.get_node_or_null("ContinuousStratifiedCliffSkin")
 var faces:int=art.mesh.surface_get_array_index_len(0)/3 if art else 0
 print("SUMMIT CLIFF ",v.size()," support samples, ",faces," connected triangles, min x ",min_x," edge gap ",edge_gap," relief ",max_rise," min rise ",min_rise," raised ",relief.get_meta("raised",0)," physics bodies ",relief.find_children("*","StaticBody3D",true,false).size())
 quit(0 if v.size()>3000 and edge_gap<.001 and min_x>=13.19 and min_rise>-.001 and max_rise>1.0 and max_rise<=3.001 and faces<10000 and relief.find_children("*","StaticBody3D",true,false).is_empty() else 1)
