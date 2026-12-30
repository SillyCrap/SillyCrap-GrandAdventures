extends Node3D
## Actual route-relative stone-seated lanterns at the original winding
## West Pass. Keep the existing terrain, town, camp and Medusa approach.
const OLD_HOLLOW:=preload("res://scripts/world/old_hollow.gd")
var markers:Array[Node3D]=[]
var route:Array=[]
var terrain
var surface:PackedVector3Array
var stone:Material
var wood:Material
var lacquer:Material
var brass:Material
func build(ground,trail:Array,camp:Vector2,original:Array=[])->Node3D:
 name="WestPassGuides";terrain=ground;route=trail;surface=ground.visual_surface_vertices()
 stone=Mats.town_footing();wood=Mats.dark_wood();lacquer=Mats.lacquer();brass=Mats.gold()
 var exclusions:Array=[ [camp,7.], [Vector2(-78.75,-41.4),4.5], [Vector2(-85.5,-36.3),4.5] ]
 # Existing verge boulders use this exact placement; leave their solid
 # footprints alone rather than moving rocks to fit a new guide.
 var rocks:Array=original if not original.is_empty() else route
 for i in range(2,rocks.size()-1,2):
  var prev:Vector3=rocks[i-1];var here:Vector3=rocks[i];var next:Vector3=rocks[i+1]
  var along:=Vector2(next.x-prev.x,next.y-prev.y).normalized()
  exclusions.append([Vector2(here.x,here.y)+Vector2(along.y,-along.x)*7.75,3.1])
 for i in range(1,route.size()-1):
  var prev:Vector3=route[i-1];var here:Vector3=route[i];var next:Vector3=route[i+1]
  var along:=Vector2(next.x-prev.x,next.y-prev.y).normalized()
  var normal:=Vector2(along.y,-along.x)
  var sign_:float=1. if i%2==0 else -1.
  var chosen:=_find_site(Vector2(here.x,here.y),along,normal,sign_,exclusions)
  if chosen.is_empty():continue
  var marker:=_marker(i,chosen.p,chosen.low,chosen.high,chosen.inward,chosen.distance,along)
  add_child(marker);markers.append(marker)
  exclusions.append([chosen.p,5.0])
 return self
func distance_to_route(p:Vector2)->float:
 var best:=INF
 for i in route.size()-1:
  var a:=Vector2(route[i].x,route[i].y);var b:=Vector2(route[i+1].x,route[i+1].y)
  var u:float=clampf((p-a).dot(b-a)/maxf(.001,(b-a).length_squared()),0.,1.)
  best=minf(best,p.distance_to(a.lerp(b,u)))
 return best
func _find_site(center:Vector2,along:Vector2,normal:Vector2,preferred:float,exclusions:Array)->Dictionary:
 var best:Dictionary={};var score:=INF
 for sign_:float in [preferred,-preferred]:
  for lateral:float in [4.05,4.45,4.85,5.25]:
   for shift:float in [0.,-1.4,1.4,-2.7,2.7]:
    var p:=center+normal*lateral*sign_+along*shift
    if p.x>-19.7:continue # no extra solid posts inside the market alley
    var distance:=distance_to_route(p)
    if distance<3.85 or distance>6.0:continue
    if OLD_HOLLOW.clear(p.x,p.y):continue
    var blocked:=false
    for avoid in exclusions:
     if p.distance_to(avoid[0])<avoid[1]:blocked=true;break
    if blocked:continue
    var low:float=terrain.visual_surface_y(p.x,p.y,surface)
    var high:=low
    for i in 12:
     var q:=p+Vector2.from_angle(float(i)*TAU/12.)*.38
     var sample:float=terrain.visual_surface_y(q.x,q.y,surface)
     low=minf(low,sample);high=maxf(high,sample)
    if high-low>.57:continue
    # Match visual footing and actual underlying terrain; avoid setting
    # posts on steep upper cliff toes or unseated displacement ledges.
    var raw:float=terrain.ground_y(p.x,p.y)
    if absf(raw-high)>.70:continue
    var rank:float=(high-low)*4.+absf(shift)*.11+(lateral-4.)*.12+(0. if sign_==preferred else .55)
    if rank<score:
     score=rank;best={"p":p,"low":low,"high":high,"distance":distance,"inward":-normal*sign_}
 return best
func _box(parent:Node3D,at:Vector3,size:Vector3,mat:Material,rotation_:float=0.)->MeshInstance3D:
 var n:=MeshInstance3D.new();var m:=BoxMesh.new()
 m.size=size;m.material=mat;n.mesh=m;n.position=at;n.rotation.x=rotation_;parent.add_child(n);return n
func _round(parent:Node3D,at:Vector3,radius:float,height:float,mat:Material,sides:=10)->MeshInstance3D:
 var n:=MeshInstance3D.new();var m:=CylinderMesh.new()
 m.top_radius=radius*.88;m.bottom_radius=radius;m.height=height;m.radial_segments=sides;m.material=mat;n.mesh=m;n.position=at;parent.add_child(n);return n
func _marker(index:int,p:Vector2,low:float,high:float,inward:Vector2,distance:float,downhill:Vector2)->Node3D:
 var root:=StaticBody3D.new();root.name="TrailGuide%02d"%index
 root.position=Vector3(p.x,high+.11,p.y)
 root.rotation.y=atan2(inward.x,inward.y)
 var foot_depth:=high-low+.24
 _round(root,Vector3(0,-foot_depth*.5-.02,0),.38,foot_depth,stone,12)
 _round(root,Vector3(0,.025,0),.31,.10,stone,12)
 _round(root,Vector3(0,.082,0),.28,.045,Mats.world_powder_shell(),12)
 _box(root,Vector3(0,1.35,0),Vector3(.18,2.7,.18),wood)
 for h:float in [.26,2.39,2.68]:
  _box(root,Vector3(0,h,0),Vector3(.24,.10,.24),lacquer)
 _round(root,Vector3(0,2.78,0),.14,.10,brass,8)
 _box(root,Vector3(0,2.53,.31),Vector3(.13,.14,.76),lacquer)
 # A real angled bracket supports the arm; a small metal cap ties it in.
 _box(root,Vector3(0,2.25,.26),Vector3(.11,.56,.11),wood,-PI*.26)
 _box(root,Vector3(0,2.59,.64),Vector3(.18,.08,.19),brass)
 var lantern:=HangingLantern.new().build(Vector3(0,2.55,.62),.31,index in [2,6])
 lantern.scale=Vector3.ONE*.80
 if lantern.lamp!=null:lantern.lamp.omni_range=4.8
 root.add_child(lantern)
 # Fixed solid-looking marker post; the lantern/arm have no blocking
 # collision over walking space. The root lies entirely outside the road.
 var col:=CollisionShape3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(.76,.24,.76);col.shape=box;col.position.y=-.025;root.add_child(col)
 var trunk:=CollisionShape3D.new();var shaft:=BoxShape3D.new()
 shaft.size=Vector3(.21,2.65,.21);trunk.shape=shaft;trunk.position.y=1.325;root.add_child(trunk)
 if index in [3,7,11]:_sign(root,index,downhill)
 root.set_meta("route_distance",distance);root.set_meta("foot_depth",foot_depth)
 root.set_meta("terrain_low",low);root.set_meta("terrain_high",high)
 return root
func _sign(parent:Node3D,index:int,downhill:Vector2)->void:
 var board:=_box(parent,Vector3(0,1.78,-.65),Vector3(.12,.48,1.05),wood)
 _box(parent,Vector3(0,1.78,-.12),Vector3(.15,.10,.20),brass)
 for h:float in [-.23,.23]:
  _box(board,Vector3(0,h,0),Vector3(.15,.055,1.08),lacquer)
 var x_axis:=Vector2(parent.basis.x.x,parent.basis.x.z)
 var to_jade:float=-signf(x_axis.dot(downhill))
 for face:float in [-1.,1.]:
  var l:=Label3D.new()
  l.text="JADE VALLEY\nDOWNHILL" if face==to_jade else "LANTERN TOWN\nUPHILL"
  l.font_size=40;l.pixel_size=.0032;l.outline_size=4;l.modulate=Color("#ffe0a4")
  l.position=Vector3(face*.071,0,0);l.rotation.y=face*PI*.5
  l.billboard=BaseMaterial3D.BILLBOARD_DISABLED;board.add_child(l)
 if index==7:
  var rules:=_box(parent,Vector3(0,1.26,-.52),Vector3(.09,.35,.78),wood)
  _box(parent,Vector3(0,1.26,-.12),Vector3(.14,.075,.19),brass)
  for face:float in [-1.,1.]:
   var notice:=Label3D.new();notice.text="GOATS FIRST\nLLAMAS YIELD"
   notice.font_size=35;notice.pixel_size=.0028;notice.outline_size=4;notice.modulate=Color("#eccb95")
   notice.position=Vector3(face*.055,0,0);notice.rotation.y=face*PI*.5
   notice.billboard=BaseMaterial3D.BILLBOARD_DISABLED;rules.add_child(notice)
