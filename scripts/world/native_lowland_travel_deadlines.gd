extends RefCounted
## Reference timings from original Pet fixed-physics runs and actual native
## source packs. Not a claim about Android or physical render performance.
## Leave extra time before visibility; a real faster velocity wins over the
## measured character burst (wind, launch or transport).
const MAX_CHARACTER_BURST_MPS:=15.0
const FAR_READ_REFERENCE_SECONDS:={"bog":0.873331,"jade":0.269791}
const FAR_VISIBLE_MARGIN_SECONDS:=3.5
const OWNER_REFERENCE_SECONDS:={"bog":9.556,"jade":22.073}
const OWNER_MARGIN_SECONDS:=1.0

static func seconds_to_arrival(distance:float,velocity:Vector2)->float:
 return maxf(0.,distance)/maxf(MAX_CHARACTER_BURST_MPS,velocity.length())

## Nearest point on the actual authored path, plus remaining routed distance.
## A player deliberately travelling away has no deadline on that route.
static func path_eta(q:Vector2,v:Vector2,line:Array,toward_end:bool,corridor:=5.0)->float:
 if v.length()<=.15 or line.size()<2:return INF
 var nearest:=INF;var travel:=INF;var head:=Vector2.ZERO
 for i in range(line.size()-1):
  var a:Vector2=line[i];var b:Vector2=line[i+1]
  var p:=Geometry2D.get_closest_point_to_segment(q,a,b);var d:=q.distance_to(p)
  if d>=nearest:continue
  nearest=d;head=(b-a).normalized() if toward_end else (a-b).normalized()
  travel=d+p.distance_to(b if toward_end else a)
  if toward_end:
   for j in range(i+1,line.size()-1):travel+=line[j].distance_to(line[j+1])
  else:
   for j in range(i):travel+=line[j].distance_to(line[j+1])
 if nearest>corridor or v.normalized().dot(head)<=.65:return INF
 return seconds_to_arrival(travel,v)

static func visibility_due(region:String,seconds:float)->bool:
 return FAR_READ_REFERENCE_SECONDS.has(region) and seconds<=float(FAR_READ_REFERENCE_SECONDS[region])+FAR_VISIBLE_MARGIN_SECONDS
static func owner_due(region:String,seconds:float)->bool:
 return OWNER_REFERENCE_SECONDS.has(region) and seconds<=float(OWNER_REFERENCE_SECONDS[region])+OWNER_MARGIN_SECONDS
