extends SceneTree
## Grade the live four-metre terrain triangles under the new public road.
func _initialize()->void:run.call_deferred()
func run()->void:
 var t=load("res://scripts/high_mountain.gd").new()
 var route:Array=[Vector3(-10,143,-742),Vector3(-24,144.4,-739),Vector3(-40,145.5,-743),Vector3(-45,146,-754),Vector3(-43,149,-765)]
 var worst:=0.;var count:=0;var faults:=0
 for i in route.size()-1:
  var a:Vector3=route[i];var b:Vector3=route[i+1]
  var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
  for j in ceili(a.distance_to(b)*4.)+1:
   for off:float in [-.9,-.45,0.,.45,.9]:
    var p:Vector3=a.lerp(b,float(j)/ceili(a.distance_to(b)*4.))+side*off
    var q:=Vector2(p.x,p.z)
    var lo:=Vector2(floorf(q.x/4.)*4.,floorf(q.y/4.)*4.)
    var d:Vector2=(q-lo)/4.
    var v:=Vector3(lo.x,t.height_at(lo.x,lo.y),lo.y)
    var u:=Vector3(lo.x+4.,t.height_at(lo.x+4.,lo.y),lo.y)
    var e:=Vector3(lo.x,t.height_at(lo.x,lo.y+4.),lo.y+4.)
    var f:=Vector3(lo.x+4.,t.height_at(lo.x+4.,lo.y+4.),lo.y+4.)
    var n:Vector3=(e-v).cross(u-v).normalized() if d.x+d.y<1. else (u-f).cross(e-f).normalized()
    var slope:=rad_to_deg(acos(clampf(n.y,-1.,1.)))
    worst=maxf(worst,slope);count+=1
    if slope>35.:faults+=1;print("steep ",p,slope)
 print("FORK GRADE points=",count," max_slope=",worst," faults=",faults)
 t.free();quit(0 if faults==0 else 1)
