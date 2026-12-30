extends RefCounted
## The city's real terrain terraces. Native highway remains a scenic bypass;
## the new curved boulevard rejoins it at both ends, plus an east gate.
const BOUNDS:=Rect2(-96.,-492.,249.,199.)
const LOWER:=Rect2(66.,-355.,56.,40.)
const MID:=Rect2(20.,-354.,42.,38.)
const HIGH:=Rect2(-44.,-378.,60.,58.)
const NORTH:=Rect2(80.,-424.,46.,27.)
const LEVELS:=[49.,54.,62.,66.]
const PLAZAS:=[LOWER,MID,HIGH,NORTH]
const ORIGIN:=Vector3(85.,49.,-335.)
const FIRE:=Vector3(87.,49.,-339.)
const THROUGH:=[Vector3(95.,52.,-372.),Vector3(93.,51.6,-366.),Vector3(87.,50.3,-358.),Vector3(76.,49.8,-350.),Vector3(66.,51.,-350.),Vector3(56.,53.2,-352.),Vector3(46.,54.5,-356.),Vector3(36.,56.3,-367.),Vector3(30.,57.5,-378.),Vector3(24.,59.,-386.),Vector3(20.,60.,-392.)]
const EAST_GATE:=[Vector3(145.,44.,-338.),Vector3(138.,45.0,-339.),Vector3(129.,47.2,-337.),Vector3(121.,49.,-335.),Vector3(109.,49.,-334.),ORIGIN,Vector3(76.,49.,-342.),Vector3(76.,49.8,-350.)]
const WEST_GATE:=[Vector3(30.,57.5,-378.),Vector3(22.,59.,-374.),Vector3(14.,61.,-367.),Vector3(4.,62.,-364.),Vector3(-8.,62.,-359.),Vector3(-23.,62.,-359.),Vector3(-31.,62.,-350.)]
const MIDDLE_LANE:=[Vector3(56.,53.2,-352.),Vector3(52.,54.,-343.),Vector3(43.,54.,-336.),Vector3(33.,54.,-334.),Vector3(24.,54.,-338.)]
const NORTH_GATE:=[Vector3(72.,54.45,-378.13),Vector3(77.,56.5,-385.),Vector3(83.,58.8,-393.),Vector3(88.,61.0,-399.),Vector3(95.,63.9,-404.),Vector3(104.,65.7,-408.),Vector3(117.,66.,-411.)]
# Four contour streets. The west shoulders stand higher than east and
# every successive row rises north; the pre-existing diagonal routes join
# these at rounded intersections rather than crossing a square grid.
const SOUTH_ROW:=[Vector3(-39.,62.,-330.),Vector3(-25.,62.,-331.),Vector3(-10.,62.,-330.),Vector3(3.,60.7,-330.),Vector3(15.,58.6,-330.),Vector3(27.,55.7,-327.),Vector3(43.,54.,-325.),Vector3(54.,54.,-322.),Vector3(63.,52.1,-320.),Vector3(72.,49.5,-318.),Vector3(85.,49.,-325.),Vector3(101.,49.,-326.),Vector3(116.,49.,-330.)]
const MARKET_ROW:=[Vector3(-39.,62.,-351.),Vector3(-29.,62.,-350.),Vector3(-14.,62.,-348.),Vector3(-1.,61.4,-348.),Vector3(12.,59.2,-349.),Vector3(25.,56.,-349.),Vector3(37.,54.8,-352.),Vector3(46.,54.5,-356.),Vector3(56.,53.2,-352.),Vector3(66.,51.,-350.),Vector3(76.,49.8,-350.),Vector3(92.,49.,-347.),Vector3(108.,49.7,-350.),Vector3(118.,49.8,-349.)]
const UPPER_ROW:=[Vector3(-40.,65.,-373.),Vector3(-28.,64.2,-374.),Vector3(-14.,63.2,-372.),Vector3(0.,62.3,-371.),Vector3(14.,61.,-367.),Vector3(30.,57.5,-378.),Vector3(44.,57.3,-374.),Vector3(58.,56.3,-371.),Vector3(70.,55.5,-370.),Vector3(82.,54.,-368.),Vector3(95.,52.,-372.),Vector3(106.,50.6,-365.),Vector3(118.,48.8,-356.)]
const HEIGHT_ROW:=[Vector3(-40.,69.,-400.),Vector3(-27.,68.5,-398.),Vector3(-13.,65.6,-398.),Vector3(0.,63.7,-395.),Vector3(12.,61.4,-397.),Vector3(24.,61.2,-400.),Vector3(37.,62.8,-400.),Vector3(52.,64.2,-402.),Vector3(67.,63.2,-400.),Vector3(76.,61.9,-400.),Vector3(83.,61.2,-400.),Vector3(88.,61.0,-399.),Vector3(95.,63.9,-404.),Vector3(104.,65.7,-408.),Vector3(117.,66.,-411.),Vector3(125.,66.,-410.)]
const WEST_ALLEY:=[Vector3(-25.,62.,-331.),Vector3(-24.,62.,-341.),Vector3(-29.,62.,-350.),Vector3(-40.,63.,-354.),Vector3(-42.,64.,-365.),Vector3(-40.,65.,-373.),Vector3(-28.,64.2,-374.),Vector3(-26.,66.2,-386.),Vector3(-27.,68.5,-398.)]
const EAST_ALLEY:=[Vector3(101.,49.,-326.),Vector3(105.,49.,-337.),Vector3(108.,49.7,-350.),Vector3(110.,50.1,-360.),Vector3(106.,50.6,-365.),Vector3(112.,53.,-375.),Vector3(114.,57.,-385.),Vector3(112.,61.0,-395.),Vector3(110.,63.3,-400.),Vector3(108.,65.5,-405.),Vector3(117.,66.,-411.)]
const PARK:=Rect2(-23.,-369.,18.,18.)
const PARK_LINK:=[Vector3(-14.,62.,-348.),Vector3(-12.,62.,-353.),Vector3(-13.,62.,-359.),Vector3(-12.,62.6,-366.),Vector3(-14.,63.2,-372.)]
const FOREST_ROUTE:=[Vector3(-40.,69.,-400.),Vector3(-44.,67.,-405.),Vector3(-48.,67.7,-411.),Vector3(-43.,70.,-418.),Vector3(-37.,72.,-424.),Vector3(-48.,72.8,-434.),Vector3(-60.,72.8,-441.),Vector3(-74.,73.5,-449.),Vector3(-76.,75.5,-458.),Vector3(-65.,77.4,-462.),Vector3(-53.,78.,-460.),Vector3(-40.,79.,-459.),Vector3(-28.,79.,-464.),Vector3(-17.,79.,-474.),Vector3(-9.,79.,-481.),Vector3(-5.,78.,-467.),Vector3(-10.,79.,-454.),Vector3(-16.,76.8,-443.),Vector3(-24.,73.,-430.),Vector3(-11.,72.5,-427.),Vector3(-7.,70.8,-418.),Vector3(-10.,67.4,-408.),Vector3(-13.,65.6,-398.)]
const FOREST_LOT_BOUNDS:=Rect2(-53.,-436.,51.,24.)
const FOREST_BOUNDS:=Rect2(-93.,-489.,91.,87.)
const FOREST_SHRINE:=Vector3(-23.,72.,-423.)
const FOREST_SHRINE_WALK:=[Vector3(-24.,73.,-430.),Vector3(-28.,72.6,-426.),Vector3(-27.,72.2,-422.),Vector3(-23.,72.,-420.)]
const FOREST_REST_WALK:=[Vector3(-53.,78.,-460.),Vector3(-57.,78.5,-457.),Vector3(-57.,79.,-453.),Vector3(-55.,79.,-450.),Vector3(-53.,79.,-450.)]
const ROWS:=[SOUTH_ROW,MARKET_ROW,UPPER_ROW,HEIGHT_ROW]
const LIFT_CONNECTOR_A:=[Vector3(85.,49.,-335.),Vector3(78.,49.,-328.)]
const LIFT_CONNECTOR_B:=[Vector3(54.,54.,-328.),Vector3(45.,54.,-333.),Vector3(35.,54.,-334.),Vector3(33.,54.,-340.)]
const LIFT_CONNECTOR_C:=[Vector3(8.7,62.,-340.),Vector3(8.,61.,-344.),Vector3(12.,59.2,-349.)]
const LIFTS:=[Vector4(69.,-328.,49.,54.),Vector4(25.,-340.,54.,62.)]
const LIFT_EXITS:=[Vector3(54.,54.,-328.),Vector3(9.,62.,-340.)]
const LIFT_LOWER:=[Vector3(77.,49.,-328.),Vector3(33.,54.,-340.)]
const DISTRICTS:=[
 [Vector3(72.,49.5,-322.),Vector3(85.,49.,-325.),Vector3(101.,49.,-326.),Vector3(116.,49.,-330.),Vector3(109.,49.,-334.),Vector3(85.,49.,-335.),Vector3(77.,49.,-328.)],
 [Vector3(25.,56.,-349.),Vector3(37.,54.8,-352.),Vector3(46.,54.5,-356.),Vector3(56.,53.2,-352.),Vector3(66.,51.,-350.),Vector3(76.,49.8,-350.),Vector3(92.,49.,-347.)],
 [Vector3(-40.,65.,-373.),Vector3(-28.,64.2,-374.),Vector3(-14.,63.2,-372.),Vector3(0.,62.3,-371.),Vector3(14.,61.,-367.),Vector3(30.,57.5,-378.),Vector3(44.,57.3,-374.)],
 [Vector3(52.,64.2,-402.),Vector3(67.,63.2,-400.),Vector3(76.,61.9,-400.),Vector3(83.,61.2,-400.),Vector3(88.,61.0,-399.),Vector3(95.,63.9,-404.),Vector3(104.,65.7,-408.),Vector3(117.,66.,-411.)]
]
static var _paths:Array[PackedVector3Array]=[]
static func routes()->Array[PackedVector3Array]:
 if _paths.is_empty():
  for line in [THROUGH,EAST_GATE,WEST_GATE,MIDDLE_LANE,NORTH_GATE,SOUTH_ROW,MARKET_ROW,UPPER_ROW,HEIGHT_ROW,WEST_ALLEY,EAST_ALLEY,PARK_LINK,FOREST_ROUTE,LIFT_CONNECTOR_A,LIFT_CONNECTOR_B,LIFT_CONNECTOR_C,FOREST_SHRINE_WALK,FOREST_REST_WALK]:
   var pts:=PackedVector3Array()
   for i in line.size()-1:
    var a:Vector3=line[maxi(0,i-1)];var b:Vector3=line[i];var c:Vector3=line[i+1];var d:Vector3=line[mini(i+2,line.size()-1)]
    var n:=ceili(b.distance_to(c))
    for j in n:
     var t:=float(j)/float(n);var p:=b.cubic_interpolate(c,a,d,t);p.y=lerpf(b.y,c.y,t);pts.append(p)
   pts.append(line[-1]);_paths.append(pts)
 return _paths
static var _lots:Array=[]
static func lots()->Array:
 if not _lots.is_empty():return _lots
 for row in 4:
  var line:PackedVector3Array=routes()[5+row]
  for side:float in [-1.,1.]:
   var cursor:=3.5+(2.8 if side>0. else 0.)
   for i in range(1,line.size()-1):
    var a:Vector3=line[i]
    if a.distance_to(line[0])<cursor:continue
    cursor+=6.8+fposmod(sin(float(i*9+row*37))*1.7,1.9)
    var tang:Vector3=(line[i+1]-line[i-1]).slide(Vector3.UP).normalized()
    var right:=Vector3(-tang.z,0,tang.x)
    var w:=5.8+fposmod(sin(float(i*11+row*21))*1.8,2.1)
    var d:=4.8+fposmod(cos(float(i*23))*1.5,1.8)
    var off:Vector3=right*side*(5.2+d*.32+fposmod(sin(float(i*17))*.8,1.1))
    var center:Vector3=a+off
    var p:=Vector2(center.x,center.z)
    if p.x<-47. or p.x>132. or p.y<-430. or p.y>-307. or FOREST_LOT_BOUNDS.grow(1.).has_point(p):continue
    var r:=sqrt(w*w+d*d)*.5
    var face:Vector3=-off.normalized()
    var yaw:=rad_to_deg(atan2(face.x,face.z))
    var poly:=_footprint(p,w,d,yaw)
    var blocked:=false
    for q in poly:
     if nearest(q).x<2.7 or _road_distance(q)<3.6 or PARK.grow(.6).has_point(q):blocked=true;break
    if blocked or nearest(p).x<5.3 or PARK.has_point(p):continue
    if p.distance_to(Vector2(103.,-382.))<r+7. or p.distance_to(Vector2(87.,-338.))<r+3.5:continue
    if p.distance_to(Vector2(-31.,-363.))<r+6.4:continue
    if p.y<-389. and p.x>11. and p.x<39.:continue # Cheeks' real approach, no new house/courtyard
    var lift_gap:=false
    for spec in LIFTS:
     if absf(p.x-spec.x)<12.+r and absf(p.y-spec.y)<2.7+r:lift_gap=true
    if lift_gap:continue
    var overlap:=false
    for lot in _lots:
     var other:Vector4=lot[0]
     if not Geometry2D.intersect_polygons(poly,_footprint(Vector2(other.x,other.y),other.z,other.w,float(lot[2]))).is_empty():overlap=true;break
    if overlap:continue
    # Street-facing +Z. Slightly vary eaves, width, window rhythms and
    # storey count, but align with the local curved market frontage.
    var kind:=1 if (_lots.size()+row*3)%4==0 else 0
    var storeys:=3 if row>0 and (_lots.size()+row)%4==0 else 2 if (_lots.size()+row)%5!=0 else 1
    _lots.append([Vector4(p.x,p.y,w,d),a.y,yaw,kind,storeys,row])
 # Infill short narrow attached townhouses in otherwise blank sections,
 # especially between the mid and upper contour roads. Smaller footprints
 # fit close to the bend without sacrificing alley clearance.
 for row in [1,2,0,3]:
  var line:PackedVector3Array=routes()[5+row]
  for side:float in [-1.,1.]:
   for i in range(5,line.size()-5,4):
    var a:Vector3=line[i]
    var tang:Vector3=(line[i+1]-line[i-1]).slide(Vector3.UP).normalized()
    var off:Vector3=Vector3(-tang.z,0,tang.x)*side*(6.5+float((i+row)%3)*.45)
    var center:Vector3=a+off
    var p:=Vector2(center.x,center.z)
    if p.x<-47. or p.x>132. or p.y<-430. or p.y>-307. or PARK.grow(2.6).has_point(p) or FOREST_LOT_BOUNDS.grow(1.).has_point(p):continue
    if p.distance_to(Vector2(103.,-382.))<10. or p.distance_to(Vector2(87.,-338.))<6.8 or p.distance_to(Vector2(-31.,-363.))<9.8:continue
    if p.y<-389. and p.x>11. and p.x<39.:continue
    var yaw:=rad_to_deg(atan2(-off.x,-off.z))
    var w:=4.7+float((i+row)%3)*.36
    var d:=4.2+float((i+row)%4)*.22
    var poly:=_footprint(p,w,d,yaw)
    var blocked:=false
    for q in poly:
     if nearest(q).x<2.7 or _road_distance(q)<3.6:blocked=true;break
     for spec in LIFTS:
      if absf(q.x-spec.x)<14. and absf(q.y-spec.y)<3.5:blocked=true;break
    if blocked or nearest(p).x<5.4:continue
    for lot in _lots:
     var other:Vector4=lot[0]
     if not Geometry2D.intersect_polygons(poly,_footprint(Vector2(other.x,other.y),other.z,other.w,float(lot[2]))).is_empty():blocked=true;break
    if blocked:continue
    var kind:=1 if _lots.size()%5==0 else 0
    _lots.append([Vector4(p.x,p.y,w,d),a.y,yaw,kind,3 if (i+row)%3==0 else 2,row])
    if _lots.size()>=76:return _lots
 return _lots

static func _footprint(p:Vector2,w:float,d:float,yaw:float)->PackedVector2Array:
 var poly:=PackedVector2Array()
 var angle:=deg_to_rad(-yaw)
 for q in [Vector2(-w*.5-.24,-d*.5-.24),Vector2(w*.5+.24,-d*.5-.24),Vector2(w*.5+.24,d*.5+.24),Vector2(-w*.5-.24,d*.5+.24)]:
  poly.append(p+q.rotated(angle))
 return poly

static var _boxes:Array[Rect2]=[]
## A street can't be nearer than its bounding box: skip it when that's already too far.
static func _off(p:Vector2,li:int)->float:
 if _boxes.is_empty():
  for line in routes():
   var r:=Rect2(line[0].x,line[0].z,0.,0.)
   for v in line:r=r.expand(Vector2(v.x,v.z))
   _boxes.append(r)
 var box:=_boxes[li]
 return p.distance_to(p.clamp(box.position,box.end))-.001

static func nearest(p:Vector2,old_only:=false)->Vector2:
 var best:=Vector2(INF,0.)
 var source:=routes()
 for li in (5 if old_only else source.size()):
  if _off(p,li)>best.x:continue
  var line:PackedVector3Array=source[li]
  for i in line.size()-1:
   var a:=Vector2(line[i].x,line[i].z);var b:=Vector2(line[i+1].x,line[i+1].z)
   var t:=clampf((p-a).dot(b-a)/a.distance_squared_to(b),0.,1.)
   var dist:=p.distance_to(a.lerp(b,t))
   if dist<best.x:best=Vector2(dist,lerpf(line[i].y,line[i+1].y,t))
 return best
static func grade(x:float,z:float,bed:float)->float:
 var p:=Vector2(x,z)
 if not BOUNDS.has_point(p) or written_reserved(p):return bed
 var h:=bed
 var shrine_distance:=p.distance_to(Vector2(FOREST_SHRINE.x,FOREST_SHRINE.z))
 h=lerpf(h,FOREST_SHRINE.y,1.-smoothstep(3.8,7.2,shrine_distance))
 var rest_distance:=p.distance_to(Vector2(-54.,-453.))
 h=lerpf(h,79.,1.-smoothstep(3.4,6.5,rest_distance))
 for i in PLAZAS.size():
  var r:Rect2=PLAZAS[i]
  var d:=p.distance_to(p.clamp(r.position,r.end))
  h=lerpf(h,LEVELS[i],1.-smoothstep(0.,7.,d))
 for lot in lots():
  var a:Vector4=lot[0]
  var dist:=p.distance_to(Vector2(a.x,a.y))
  var radius:=Vector2(a.z,a.w).length()*.5
  if dist<radius+3.2:h=lerpf(h,float(lot[1])+.05,1.-smoothstep(radius*.84,radius+3.2,dist))
 # Preserve the old highway, especially the relocated camp junction and
 # the existing scenic turnout. The branch streets meet its same datum.
 var highway:=_road_distance(p)
 var hit:=nearest(p)
 var original:=nearest(p,true)
 if original.x<7.2:
  hit.y=lerpf(hit.y,original.y,1.-smoothstep(3.6,7.2,original.x))
 if highway<6.0:
  h=lerpf(bed,h,smoothstep(3.,7.,highway))
 var deep_forest:=p.y<-416. and FOREST_BOUNDS.has_point(p)
 var width:=1.-smoothstep(6.2 if deep_forest else 4.8,11.0 if deep_forest else 9.0,hit.x)
 var out:=lerpf(h,hit.y,width)
 if p.distance_to(Vector2(103.,-382.))<7.:
  return bed
 # Exact lift landings and their shaft terrain seats stay at the proven
 # prior-ward grade even while the new along-contour routes sweep nearby.
 for spec in LIFTS:
  if absf(p.x-spec.x)<16. and absf(p.y-spec.y)<4.8:
   var old_h:=bed
   for i in PLAZAS.size():
    var rect:Rect2=PLAZAS[i]
    old_h=lerpf(old_h,LEVELS[i],1.-smoothstep(0.,7.,p.distance_to(p.clamp(rect.position,rect.end))))
   old_h=lerpf(old_h,original.y,1.-smoothstep(4.8,9.,original.x))
   var protect:float=(1.-smoothstep(12.,16.,absf(p.x-spec.x)))*(1.-smoothstep(3.,4.8,absf(p.y-spec.y)))
   out=lerpf(out,old_h,protect)
  # True recessed shaft floor stays below the lower moving car. At the
  # native 4m grid this keeps surrounding terrain from poking up through
  # the deck and lifting riders away from the physical carrier.
  var shaft:=Rect2(spec.x-3.2,spec.y-4.2,6.4,8.4)
  var d:=p.distance_to(p.clamp(shaft.position,shaft.end))
  var recess:=1.-smoothstep(0.,1.25,d)
  out=lerpf(out,minf(out,spec.z-.60),recess)
 return out
static func _road_distance(p:Vector2)->float:
 var pts:=[Vector2(130,-290),Vector2(150,-335),Vector2(95,-372),Vector2(20,-392),Vector2(-55,-405)]
 var best:=INF
 for i in pts.size()-1:best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[i],pts[i+1])))
 return best
static func clear(p:Vector2)->bool:
 if not BOUNDS.has_point(p):return false
 for r in PLAZAS:
  if r.grow(1.5).has_point(p):return true
 if FOREST_BOUNDS.has_point(p) and not forest_reserved(p) and (p.y<-435. or p.x>-53.):return true
 if nearest(p).x<6.:return true
 for lot in lots():
  var a:Vector4=lot[0]
  if p.distance_to(Vector2(a.x,a.y))<Vector2(a.z,a.w).length()*.5+1.5:return true
 return false
static func ink(p:Vector2)->float:
 if not BOUNDS.has_point(p) or forest_reserved(p):return 0.
 var all:=routes()
 var major:=INF
 var minor:=INF
 var arterial:=INF
 for li in all.size():
  if _off(p,li)>5.25:continue                                    # (too far to leave a mark)
  var line:PackedVector3Array=all[li]
  var best:=INF
  for i in line.size()-1:
   var a:=Vector2(line[i].x,line[i].z);var b:=Vector2(line[i+1].x,line[i+1].z)
   best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
  if li>=5 and li<=8:
   major=minf(major,best)
   if li==6:arterial=minf(arterial,best)
  else:minor=minf(minor,best)
 # Main stone streets dominate; the old secondary routes remain real
 # connections but read as narrow alleys, lift paths or shrine walks.
 var value:=maxf(.96*(1.-smoothstep(3.45,5.20,arterial)),maxf(.91*(1.-smoothstep(2.5,4.05,major)),.60*(1.-smoothstep(1.2,2.55,minor))))
 if FOREST_BOUNDS.has_point(p) and p.y<-414.:value=.66*(1.-smoothstep(1.3,2.9,minor))
 return value

# Flush curb openings at grade merges, alley mouths and lift approaches.
# Sidewalk gently returns to the public road tread here, rather than
# continuing into a station guard or steep shoulder.
static func sidewalk_scale(p:Vector2,row:int)->float:
 var crossings:Array=[
  [Vector2(19,-330),Vector2(56,-322),Vector2(69,-320),Vector2(101,-326)],
  [Vector2(18,-349),Vector2(-29,-350),Vector2(46,-356),Vector2(108,-350)],
  [Vector2(62,-371),Vector2(87,-368),Vector2(101,-369),Vector2(-28,-374),Vector2(30,-378)],
  [Vector2(78,-400),Vector2(24,-400),Vector2(95,-404),Vector2(117,-411)]
 ][row]
 var scale:=1.
 for q in crossings:scale=minf(scale,smoothstep(3.7,8.2,p.distance_to(q)))
 return scale

## Original Wind-Bell gate, fortress perimeter, lower/east hamlet and
## approach are independent destinations. Don't reshape or clear their land.
static func forest_reserved(p:Vector2)->bool:
 if written_reserved(p):return true
 # Three Lantern City, rebuilt: its last two houses, its West Gate and the street out
 # to it. And the stone Stiffles who sits in the forest (monk_forest_guru.gd).
 for own:Vector3 in [Vector3(-16.8,-407.3,8.),Vector3(-26.6,-409.1,7.5),Vector3(-48.4,-403.4,7.5),Vector3(-19.5,-425.,4.2)]:
  if p.distance_to(Vector2(own.x,own.y))<own.z:return true
 for line in [[Vector2(-31.,-401.6),Vector2(-42.,-402.4)],[Vector2(-42.,-402.4),Vector2(-55.,-404.4)]]:
  if p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1]))<4.8:return true
 return false

## (the ground as it's written, and baked: only the fortress's part of that)
static func written_reserved(p:Vector2)->bool:
 var q:=p-Vector2(-72.,-486.)
 if q.length()<21. or (q.x>9. and q.x<44. and absf(q.y)<19.):return true
 var approach:=[Vector2(-108.,-447.),Vector2(-93.,-449.),Vector2(-85.,-461.),Vector2(-76.,-470.),Vector2(-72.,-476.)]
 for i in approach.size()-1:
  if p.distance_to(Geometry2D.get_closest_point_to_segment(p,approach[i],approach[i+1]))<5.2:return true
 return false
