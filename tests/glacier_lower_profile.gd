extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var file:=FileAccess.open("/tmp/glacier-lower-native-terrain.bin",FileAccess.READ)
 var data:Dictionary=file.get_var()
 var t=load("res://scripts/terrain.gd").new();t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var v:PackedVector3Array=data.vertices
 var walk=load("res://scripts/glacier_lower_walk.gd")
 var line:PackedVector3Array=walk.centerline()
 for i in line.size():
  var p:=line[i];var tangent:Vector3=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).slide(Vector3.UP).normalized()
  var n:=Vector3(-tangent.z,0.,tangent.x);var hi:float=-INF;var core:float=-INF
  for f:float in [-1.03,-.5,0.,.5,1.03]:
   var at:=p+n*f
   var y:=maxf(t.visual_surface_y(at.x,at.z,v),walk._terrain_contact(t,at.x,at.z))
   hi=maxf(hi,y)
   if absf(f)<.6:core=maxf(core,y)
  print("LOWER PROFILE ",i," ",p," hi ",hi," core ",core," gap ",p.y-hi)
 quit()
