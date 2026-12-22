extends RefCounted
## Four-stop passenger network terrain-side plan, shared by the dock
## foundations, walking paths and future map labels. North is world -Z.
## The terminal aprons terminate on actual mountain shoulders; the saddle
## hangs over the exposed edge, so do not flatten the cliff under the animal.

const MID_SADDLE := Vector3(-204.,84.,-500.)
const MID_LAND := Vector3(-198.,84.,-500.)
const MID_YAW := -PI*.5
const MID_APPROACH := Vector3(-183.,84.,-500.)
const BEAR_SADDLE := Vector3(65.,205.,-972.)
const BEAR_LAND := Vector3(65.,205.,-966.)
const BEAR_YAW := PI
const BEAR_APPROACH := Vector3(65.,205.,-949.)

# Existing trail toe at the low-side switchback and summit approach respectively.
# The points are an authored round trail, not the straight chord across a cliff.
const MID_TRAIL := [
 Vector3(-158.,86.,-508.),Vector3(-165.,86.,-504.),
 Vector3(-172.,85.4,-498.),Vector3(-177.,84.8,-495.),
 MID_APPROACH,
]
const BEAR_TRAIL := [
 Vector3(0.,192.,-908.),Vector3(13.,192.,-906.),
 Vector3(27.,193.8,-907.),Vector3(40.,197.0,-913.),
 Vector3(49.,200.0,-921.),Vector3(54.,201.8,-924.5),Vector3(56.,202.5,-926.),
 Vector3(62.,204.0,-926.),Vector3(63.,205.5,-932.),Vector3(63.,205.5,-935.3),
 Vector3(65.,205.5,-939.7),BEAR_APPROACH
]
const MID_BOUNDS := Rect2(-193.,-519.,49.,36.)
const BEAR_BOUNDS := Rect2(-11.,-960.,94.,67.)
const CORE := 4.65
const FEATHER := 9.2
static var _routes: Array[PackedVector3Array] = []
static var _bear_concourse := PackedVector3Array()
static var _bear_east_concourse := PackedVector3Array()
const EAST_CONCOURSE := [Vector3(67.4,205.5,-935.3),Vector3(72.,207.7,-934.7),Vector3(82.,211.39,-933.6),Vector3(93.,207.3,-932.7),Vector3(105.,205.3,-933.8),Vector3(115.,204.7,-937.83)]
const WEST_CONCOURSE := [Vector3(58.6,205.5,-935.3),Vector3(58.,205.5,-933.3),Vector3(55.,204.82,-932.3),Vector3(43.,201.71,-931.4),Vector3(32.,197.6,-932.2),Vector3(24.,195.6,-934.),Vector3(19.,195.45,-936.73)]

static func _curve(points:Array)->PackedVector3Array:
 var out:=PackedVector3Array()
 for i in points.size()-1:
  var a:Vector3=points[maxi(0,i-1)]
  var b:Vector3=points[i]
  var c:Vector3=points[i+1]
  var d:Vector3=points[mini(points.size()-1,i+2)]
  var pieces:=maxi(4,ceili(b.distance_to(c)*1.25))
  for j in pieces:
   var t:=float(j)/pieces
   var p:=b.cubic_interpolate(c,a,d,t)
   # Preserve a monotonic grade between control points; cubic geometry
   # rounds off the XZ corners without forming unintended vertical humps.
   p.y=lerpf(b.y,c.y,t)
   out.append(p)
 out.append(points[-1])
 return out

static func routes()->Array[PackedVector3Array]:
 if _routes.is_empty():
  _routes.append(_curve(MID_TRAIL))
  _routes.append(_curve(BEAR_TRAIL))
 return _routes

static func sample(p:Vector2,which:int)->Vector3:
 return _sample_line(p,routes()[which])

static func _sample_line(p:Vector2,line:PackedVector3Array)->Vector3:
 var best:=INF
 var y:=0.
 var progress:=0.
 for i in line.size()-1:
  var a:=Vector2(line[i].x,line[i].z)
  var b:=Vector2(line[i+1].x,line[i+1].z)
  var v:=b-a
  if v.length_squared()<.00001:continue
  var t:=clampf((p-a).dot(v)/v.length_squared(),0.,1.)
  var d:=p.distance_to(a+v*t)
  if d<best:
   best=d
   y=lerpf(line[i].y,line[i+1].y,t)
   progress=(float(i)+t)/float(line.size()-1)
 return Vector3(best,y,progress)

static func _which(p:Vector2)->int:
 if MID_BOUNDS.has_point(p):return 0
 if BEAR_BOUNDS.has_point(p):return 1
 return -1

static func _shore_mask(p:Vector2,which:int)->float:
 # End treatment: keep the natural cliff face beneath the dolphin.
 # The timber apron bridges the final meters beyond this rock shoulder.
 return smoothstep(-189.,-184.,p.x) if which==0 else smoothstep(-955.,-950.,p.y)

static func grade(x:float,z:float,base:float)->float:
 var p:=Vector2(x,z)
 var which:=_which(p)
 if which<0:return base
 var h:=sample(p,which)
 # Lower the rock shelf only beneath the eastern boardwalk, after its
 # entrance was eased to reduce the climb from the meeting plaza.
 if which==1 and p.x>68. and p.x<83. and p.y<-928. and p.y>-942.:
  if _bear_east_concourse.is_empty():_bear_east_concourse=_curve(EAST_CONCOURSE)
  var east:=_sample_line(p,_bear_east_concourse)
  var cut:float=(1.-smoothstep(3.4,6.0,east.x))*smoothstep(68.,71.,p.x)*(1.-smoothstep(80.,83.,p.x))
  base=lerpf(base,minf(base,east.y-.72),cut)
 if h.x>=FEATHER:
  if which==1 and p.x>42. and p.x<67. and p.y>-940. and p.y<-927.:
   if _bear_concourse.is_empty():_bear_concourse=_curve(WEST_CONCOURSE)
   var board:=_sample_line(p,_bear_concourse)
   return lerpf(base,minf(base,board.y-.70),1.-smoothstep(3.4,6.2,board.x))
  return base
 # Keep the old road on its exact authored grade at the join; let
 # the shallow side trail blend in over the first few meters.
 var start:=Vector2(MID_TRAIL[0].x,MID_TRAIL[0].z) if which==0 else Vector2(BEAR_TRAIL[0].x,BEAR_TRAIL[0].z)
 var toe:=smoothstep(2.,8.,start.distance_to(p))
 var core:=6.2 if which==1 and p.x>38. else CORE
 var mask:float=(1.-smoothstep(core,FEATHER,h.x))*_shore_mask(p,which)*toe
 var shaped:=lerpf(base,h.y,mask)
 # The deck sits above the air-side shoulder, not through it.
 var saddle:=MID_SADDLE if which==0 else BEAR_SADDLE
 var yaw:=MID_YAW if which==0 else BEAR_YAW
 var local:=Basis(Vector3.UP,yaw).inverse()*Vector3(x-saddle.x,0,z-saddle.z)
 if absf(local.x)<10.6 and local.z>-19.4 and local.z<-2.7:
  shaped=minf(shaped,saddle.y-.42)
 # Leave actual clearance under the stone tie-in ramp at coarse terrain
 # grid points. Blend back to the packed trail beyond its far end.
 if absf(local.x)<5.1 and local.z>-24.15 and local.z<-18.0:
  var blend:=smoothstep(-24.1,-22.2,local.z)*(1.-smoothstep(3.3,5.1,absf(local.x)))
  shaped=lerpf(shaped,minf(shaped,saddle.y-.78),blend)
 # The approach is native, packed stone instead of two overlapping
 # collision surfaces. A simple planar corner keeps the 4m HeightMap
 # triangles consistent where the route turns from east to north.
 if which==1 and p.x>48. and p.x<70. and p.y>-937. and p.y<-918.:
  var plane:=minf(205.48,202.65+.25*(p.x-56.)+.30*(-p.y-926.))
  var blend:=smoothstep(48.,53.,p.x)*(1.-smoothstep(66.,70.,p.x))
  blend*=(1.-smoothstep(-923.,-918.,p.y))*smoothstep(-937.,-933.,p.y)
  shaped=lerpf(shaped,plane,blend)
 if which==1 and p.y>-948.0 and p.y<-937.0 and h.x<3.6:
  var path_deck_mask:float=(1.-smoothstep(2.3,3.6,h.x))*smoothstep(-948.,-945.,p.y)
  shaped=lerpf(shaped,minf(shaped,h.y-.32),path_deck_mask)
 if which==1 and p.x>42. and p.x<67. and p.y>-940. and p.y<-927.:
  if _bear_concourse.is_empty():_bear_concourse=_curve(WEST_CONCOURSE)
  var board:=_sample_line(p,_bear_concourse)
  var clear_mask:float=(1.-smoothstep(3.4,6.2,board.x))*smoothstep(2.2,4.8,h.x)
  shaped=lerpf(shaped,minf(shaped,board.y-.70),clear_mask)
 if which==1 and p.x>=59.9 and p.x<=67.1 and p.y>=-936.0 and p.y<=-932.0:
  shaped=205.50
 return shaped

static func ink(p:Vector2)->float:
 var which:=_which(p)
 if which<0:return 0.
 var h:=sample(p,which)
 return (1.-smoothstep(1.9,3.7,h.x))*_shore_mask(p,which)

static func clear_plants(p:Vector2)->bool:
 var which:=_which(p)
 if which<0:return false
 return sample(p,which).x<5.8
