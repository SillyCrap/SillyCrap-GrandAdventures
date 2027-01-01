extends RefCounted
## Rare travel-based opportunity, independent of headcount. World service
## only feeds consecutive, supported walking/running samples of actual actors.
## While a Jinx is live, nobody accrues a second chance.
## More first/repeat opportunities on eligible paths; keep the admitted
## encounter cooldown unchanged so this is still a rare hazard.
const MIN_DIST:=32.
const MAX_DIST:=96.
const COOLDOWN:=125.
var rng:=RandomNumberGenerator.new()
var next_distance:=0.
var distance:=0.
var cooldown:=0.
var _prior:Dictionary={}
var _ready:=false

func reset(seed_:int=-1)->void:
 if seed_<0:rng.randomize()
 else:rng.seed=seed_
 distance=0.;cooldown=0.;_prior.clear();_ready=false
 next_distance=rng.randf_range(MIN_DIST,MAX_DIST)

## Accept bounded, contiguous native motion from any eligible actor. Shared
## clock advances by the largest genuine distance, not sum of five players.
## An NPC sample only counts if it is visibly powered at that moment.
func observe(dt:float,samples:Array,actor_live:bool)->Array:
 if not is_finite(dt) or dt<=0.:return []
 cooldown=maxf(0.,cooldown-minf(dt,.5))
 var next:Dictionary={}
 var travel:=0.
 var candidates:Array=[]
 for sample in samples:
  if not sample is Dictionary or not sample.get("id") is int or int(sample.id)<=0 or not sample.get("at") is Vector3 or not sample.at.is_finite():continue
  if not sample.get("eligible",false) or not sample.get("moving",false):continue
  var id:int=sample.id
  next[id]=sample.at
  var prior:Variant=_prior.get(id)
  if not prior is Vector3:continue
  var d:Vector3=sample.at-prior
  var step:=d.slide(Vector3.UP).length()
  if not d.is_finite() or d.length()>minf(7.,dt*18.+.35) or step<.12 or absf(d.y)>.85:continue
  travel=maxf(travel,step)
  candidates.append(sample)
 _prior=next
 if actor_live or cooldown>0.:return []
 if candidates.is_empty():return []
 distance+=travel
 if distance<next_distance and not _ready:return []
 _ready=true
 return candidates

## A failed geometry preflight must not trigger another roll every frame.
func resolve(admitted:bool)->void:
 if not _ready:return
 _ready=false;distance=0.
 next_distance=rng.randf_range(MIN_DIST,MAX_DIST)
 cooldown=COOLDOWN+rng.randf_range(0.,50.) if admitted else 18.
 _prior.clear()
