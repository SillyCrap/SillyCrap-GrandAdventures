extends RefCounted
## Startup construction interest uses selected actual seat positions,
## not the title camera. Horizontal and vertical bounds are independent.
## Unknown save/mode is refused rather than guessing a physical return.
const FLAG:="--experimental-spawn-local-harbors" # legacy source QA only
const REFERENCE_FLAG:="--full-world-startup-reference"
const QA_FLAG:="--spawn-local-production-qa"
const PORT_SITES:=["west_switchback_dock","bear_wharf","bear_watch_terrace"]
const DEFERRED_SITES:=["west_switchback_dock","bear_wharf","bear_watch_terrace","three_lantern_city","cloud_dock","medusa_shrine","east_terraces","glacier_overlook"]

static func production_enabled(args:PackedStringArray,exported:bool,interactive:bool)->bool:
 if "--no-thread" in args or REFERENCE_FLAG in args:return false
 return exported or interactive or QA_FLAG in args or FLAG in args

# A compiled package must identify each deferred group by exact original
# native registry key. The old complete-world certificate remains intact.
static func certified_site_keys(registry:Dictionary)->Dictionary:
 var sites=registry.get("deferred_harbor_site_keys",{})
 if not sites is Dictionary or sites.size()!=DEFERRED_SITES.size():return {}
 var keys:=[]
 for site in DEFERRED_SITES:
  var key=sites.get(site)
  if not key is Vector3i or key in keys or not registry.get("pads",{}).has(key):return {}
  keys.append(key)
 return sites
const HORIZONTAL_LEAD:=105.
const VERTICAL_LEAD:=48.
const PORT_ANCHORS:=[
 [Vector3(55.,32.,-58.),Vector3(147.10,33.333,-72.12),Vector3(297.,37.31,-102.4)],
 [Vector3(-198.,84.,-500.),Vector3(-204.,84.,-500.)],
 [Vector3(-168.5,172.84,-908.6),Vector3(-157.,225.,-911.45)],
 [Vector3(0.,192.,-925.),Vector3(65.,205.,-966.),Vector3(-47.475,192.67,-945.237)]
]
static func select(decision:Dictionary,request:Dictionary,enabled:bool)->Dictionary:
 if not enabled:return {}
 var points:=PackedVector3Array()
 if decision.get("stream",false):
  for row in decision.get("positions",[]):
   if not row is Dictionary or not row.get("at") is Vector3 or not row.at.is_finite():return {}
   points.append(row.at)
  var companion:Dictionary=decision.get("companion",{})
  if not companion.is_empty():
   if not companion.get("at") is Vector3 or not companion.at.is_finite():return {}
   points.append(companion.at)
 elif request.get("kind","")=="adventure" and request.get("data",{}).get("fresh",false) and not request.get("data",{}).get("host",false):
  # Authentic fresh-game home source, not a guessed player save location.
  points.append(load("res://scripts/world/stump_home.gd").FIRE)
 if points.is_empty():return {}
 return {"schema":1,"points":points}

static func required(points:PackedVector3Array)->Array[int]:
 var result:Array[int]=[]
 for port in PORT_ANCHORS.size():
  for pos in points:
   if not pos.is_finite():continue
   var near:=false
   for anchor:Vector3 in PORT_ANCHORS[port]:
    if absf(pos.y-anchor.y)<=VERTICAL_LEAD and Vector2(pos.x-anchor.x,pos.z-anchor.z).length()<=HORIZONTAL_LEAD:
     near=true;break
   if near:
    result.append(port)
    break
 return result
