extends RefCounted
## Authored horizontal flight neighborhoods; their vertical routes are
## derived offline from actual shipped terrain geometry and structures.
## No runtime terrain ResourceLoader, physics ray or player position.
const SAMPLES:=96
const ROUTES:=[
 ["valley_terraces",Vector2(0,150),Vector2(110,60),.05,9,22.],
 ["lantern_lookout",Vector2(0,18),Vector2(46,50),-.045,7,19.],
 ["jade_bog",Vector2(-100,-56),Vector2(49,53),.06,5,22.],
 ["spires_highland",Vector2(-14,-530),Vector2(110,77),-.035,9,29.],
 ["summit_ridge",Vector2(-20,-868),Vector2(95,69),.05,6,32.]
]
# Extra authored vista paths, using world coordinates for the terrain bake.
const SUMMIT_ORIGIN:=Vector3(0.,192.,-927.5)
const GLOOM_CENTER:=Vector3(-287.,213.,-828.5)
const GLOOM_RADIUS:=Vector2(35.,38.)
const PROFILE_FILE:="res://scripts/world/walter_air_route_profiles.gd"
static func xz(route:int,a:float)->Vector2:
 if route==5:
  var lateral:=sin(a)
  var west:=smoothstep(.17,.94,-lateral)
  return Vector2(SUMMIT_ORIGIN.x+181.*lateral-105.*west,SUMMIT_ORIGIN.z-220.-43.*cos(a)+101.*west)
 if route==6:return Vector2(GLOOM_CENTER.x+cos(a)*GLOOM_RADIUS.x,GLOOM_CENTER.z+sin(a)*GLOOM_RADIUS.y)
 var r:Array=ROUTES[route]
 return r[1]+Vector2(cos(a)*r[2].x,sin(a)*r[2].y)
static func sample(profile:Array,a:float)->float:
 var u:=fposmod(a,TAU)*float(SAMPLES)/TAU
 var i:=int(u)
 return lerpf(float(profile[i]),float(profile[(i+1)%SAMPLES]),smoothstep(0.,1.,u-float(i)))
static var _profiles:Script
static func point(route:int,a:float)->Vector3:
 if _profiles==null:_profiles=load(PROFILE_FILE)
 var uv:=xz(route,a)
 return Vector3(uv.x,sample(_profiles.HEIGHTS[route],a),uv.y)

# Authored no-Walter neighborhoods: original StumpWood box and mouth,
# Grand Bee-latis island and keeper passage, upper hidden cottage clearing.
# Applies to ambient flyers and their intentional dives, never playable Walter.
const SANCTUARIES:=[
 Rect2(-430.,-122.,245.,226.),
 Rect2(-385.,-540.,224.,230.),
 Rect2(-270.,-392.,95.,176.),
 Rect2(116.,-921.,42.,44.)
]
static func allowed(at:Vector3,buffer:=12.)->bool:
 var uv:=Vector2(at.x,at.z)
 for zone in SANCTUARIES:
  if zone.grow(buffer).has_point(uv):return false
 return true
static func allowed_segment(a:Vector3,b:Vector3,buffer:=12.)->bool:
 # Only used when selecting a rare crash/dive. 4m steps cannot skip the
 # 24m protected buffer on either side of any authored rectangle.
 var count:=maxi(1,ceili(a.distance_to(b)/4.))
 for i in count+1:
  if not allowed(a.lerp(b,float(i)/count),buffer):return false
 return true
