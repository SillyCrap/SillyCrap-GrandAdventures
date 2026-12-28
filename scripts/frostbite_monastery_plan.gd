extends RefCounted
## Restore the historic monastery at its original map coordinates on the
## west flank, not underneath the new Great Wall's high market ridge.
const LAKE:=preload("res://scripts/high_lake_landform.gd")
const Y:=185.0
const CENTER:=Vector3(-79.,Y,-767.)
const ROAD:=[Vector3(-134.,155.3,-750.),Vector3(-128.,159.,-759.),Vector3(-122.,165.0,-772.),Vector3(-113.,170.1,-782.),Vector3(-105.,174.2,-780.),Vector3(-99.,180.0,-769.),Vector3(-93.,184.4,-765.),Vector3(-88.,Y,-765.),Vector3(-82.,Y,-765.)]
const CAMPUS:=Rect2(-100.,-783.,36.,30.)
const GRADED:=Rect2(-142.,-802.,86.,65.)
# Authored native surveyed snowy shoulder, outside the signed road, court
# bell, five-seat kettle and fixed monk routines. Faces the courtyard.
const GURU_SPOT:=Vector2(-72.,-763.)
const GURU_COURT:=Vector2(-81.,-768.)
const RESIDENTS:=[Vector2(-79.,-756.),Vector2(-83.,-769.),Vector2(-90.,-761.),Vector2(-76.,-765.),Vector2(-75.,-760.)]
static func grade(p:Vector2,h:float)->float:
 if not GRADED.has_point(p):return h
 # Keep the lower public route unchanged and protect the signed mine shoulder.
 var trail:=LAKE.sample(p,LAKE.SOUTH_PATH).x
 var rail:=LAKE.sample(p,LAKE.RAIL.TRACK).x
 var market:=LAKE.sample(p,LAKE.MARKET.SOUTH_JOIN[1]).x
 var clear:=smoothstep(6.5,10.5,minf(trail,market))*smoothstep(6.,10.,rail)
 var mine_dist:float=LAKE.sample(p,[Vector3(-40.,145.5,-743.),Vector3(-45.,144.9,-736.8),Vector3(-66.,145.5,-738.),Vector3(-80.,147.2,-737.5),Vector3(-94.,149.,-738.5),Vector3(-110.,151.2,-741.5),Vector3(-117.,152.,-747.),Vector3(-134.,155.3,-750.),Vector3(-147.,159.,-757.)]).x
 var mine_keep:=smoothstep(4.1,7.5,mine_dist)
 var side:=Vector2(maxf(maxf(CAMPUS.position.x-p.x,p.x-CAMPUS.end.x),0.),maxf(maxf(CAMPUS.position.y-p.y,p.y-CAMPUS.end.y),0.))
 var campus_weight:float=(1.-smoothstep(0.,6.0,side.length()))*clear*mine_keep
 var result:=lerpf(h,Y,campus_weight)
 var walk:=LAKE.sample(p,ROAD)
 var lane:float=(1.-smoothstep(5.4,9.0,walk.x))*smoothstep(0.,.10,walk.z)*smoothstep(5.,9.,rail)
 lane*=smoothstep(2.5,4.0,market)*mine_keep
 return lerpf(result,walk.y-.025,lane)

static func ink(p:Vector2)->float:
 if not GRADED.has_point(p):return 0.
 return 1.-smoothstep(2.1,3.25,LAKE.sample(p,ROAD).x)

static func clear(p:Vector2)->bool:
 return CAMPUS.grow(1.).has_point(p) or (GRADED.has_point(p) and LAKE.sample(p,ROAD).x<6.1)
