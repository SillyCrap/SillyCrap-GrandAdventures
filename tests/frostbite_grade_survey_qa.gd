extends SceneTree
func _initialize():run.call_deferred()
func h(m,x:float,z:float)->float:
 var lo:=Vector2(floorf(x/4.)*4.,floorf(z/4.)*4.)
 var u:float=(x-lo.x)/4.;var v:float=(z-lo.y)/4.
 var a:float=m.height_at(lo.x,lo.y);var b:float=m.height_at(lo.x+4.,lo.y)
 var c:float=m.height_at(lo.x,lo.y+4.);var d:float=m.height_at(lo.x+4.,lo.y+4.)
 return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)
func run():
 var m=load("res://scripts/high_mountain.gd").new()
 var lake=load("res://scripts/high_lake_landform.gd")
 var groups=[["mine",m.MINE_SPUR.map(func(p):return Vector3(p.x,p.z,p.y))],["hiking",lake.SOUTH_PATH],["market",lake.MARKET.SOUTH_JOIN[0]],["bridge",lake.MARKET.SOUTH_JOIN[1]],["rail",lake.RAIL.TRACK],["water",lake.FLOW]]
 for row:Array in groups:
  var path:Array=row[1]
  for i in path.size()-1:
   var a:Vector3=path[i];var b:Vector3=path[i+1]
   for j in range(21):
    var p:=a.lerp(b,float(j)/20.)
    if p.x< -148 or p.x> -56 or p.z< -810 or p.z> -735:continue
    var d:Vector3=(b-a).slide(Vector3.UP).normalized()
    for offset in [-.9,0.,.9]:
     var x:float=p.x-d.z*offset;var z:float=p.z+d.x*offset
     print("GRADE ",row[0]," ",i," ",j," ",offset," ",h(m,x,z))
 m.free();quit()
