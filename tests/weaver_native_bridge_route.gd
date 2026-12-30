extends RefCounted
## Test-only surveyed ordinary bridge centerline; uses actual authored
## native Weaver bridge endpoints. No collision, geometry or gameplay
## movement behavior changes. Broad Larry needs a centered lane.
static func crossing(room:Node3D,index:int)->Array[Vector3]:
 var a:Vector3=room.START[index];var b:Vector3=room.FINISH[index]
 var flat:Vector3=(b-a).slide(Vector3.UP).normalized()
 var out:Array[Vector3]=[a-flat*.68,a]
 for t:float in [.20,.40,.60,.80,1.]:out.append(a.lerp(b,t))
 out.append(b+flat*.68)
 return out
static func forward(room:Node3D)->Array[Vector3]:
 var out:Array[Vector3]=[Vector3(-2.,0.,16.3)]
 out.append_array(crossing(room,0))
 out.append(Vector3(-11.7,0.,6.2))
 out.append_array(crossing(room,1))
 out.append_array([Vector3(-4.15,1.,-2.05),Vector3(-4.25,1.,1.9),Vector3(3.8,1.,1.9),Vector3(3.8,1.,-.2)])
 out.append_array(crossing(room,2))
 out.append_array([Vector3(12.55,2.,-3.),Vector3(12.55,2.,-4.5),Vector3(12.12,2.,-4.8),Vector3(11.95,2.,-5.7)])
 out.append_array(crossing(room,3))
 out.append(Vector3(0.,3.,-15.65))
 return out
static func reverse(room:Node3D)->Array[Vector3]:
 var out:=forward(room)
 out.reverse();return out
