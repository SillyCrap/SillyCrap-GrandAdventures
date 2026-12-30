extends MultiMeshInstance3D
## A bounded world-space accent, owned by the encounter service and never
## a collider/damage source. Trails are sparse; authenticated hit gets
## a larger magical poof that outlives the actor's disappearance.
const SHADER:=preload("res://scripts/visual/jinx_sparkle.gdshader")
const MAX_PARTICLES:=64
const TRAIL_INTERVAL:=.095
var particles:Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
var clock:=0.
var retired:=false
var burst_once:=false
var emitted_trail:=0
var emitted_burst:=0

func configure(incident:int)->void:
 rng.seed=7919+incident*11587

func _ready()->void:
 var q:=QuadMesh.new();q.size=Vector2.ONE
 var mat:=ShaderMaterial.new();mat.shader=SHADER;q.material=mat
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true;mm.mesh=q;mm.instance_count=MAX_PARTICLES;mm.visible_instance_count=0
 multimesh=mm
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 set_process(false)

func _add(at:Vector3,velocity_:Vector3,life:float,size_:float,poof:bool)->void:
 if particles.size()>=MAX_PARTICLES:particles.pop_front()
 particles.append({"at":to_local(at),"v":velocity_,"age":0.,"life":life,"size":size_,
  "tint":1.0 if rng.randf()<.22 else 0.0,"turn":rng.randf(),"spin":rng.randf_range(-.8,.8),"poof":poof})
 set_process(true)

func trail_step(at:Vector3,heading:Vector3,dt:float)->void:
 if retired or not is_inside_tree() or not at.is_finite() or not heading.is_finite() or dt<=0. or not is_finite(dt):return
 if dt>.25:clock=0.;return
 clock+=dt
 if clock<TRAIL_INTERVAL:return
 clock=fmod(clock,TRAIL_INTERVAL)
 var forward:=heading.slide(Vector3.UP).normalized()
 if forward.length_squared()<.5:return
 var side:=Vector3.UP.cross(forward)
 var anchor:=at-forward*.32+Vector3.UP*rng.randf_range(.16,.36)+side*rng.randf_range(-.13,.13)
 _add(anchor,-forward*rng.randf_range(.25,.65)+Vector3.UP*rng.randf_range(.12,.35),rng.randf_range(.36,.54),rng.randf_range(.045,.080),false)
 emitted_trail+=1
 if rng.randf()<.25:
  _add(anchor+side*.12,Vector3.UP*.25-forward*.19,.38,.038,false);emitted_trail+=1

func burst(at:Vector3)->bool:
 if burst_once or not is_inside_tree() or not at.is_finite():return false
 burst_once=true
 # Soft gold-white puff plus a sharper star shower. No full-screen flash.
 var center:=at+Vector3.UP*.32
 for i in 32:
  var yaw:=rng.randf_range(0.,TAU)
  var dir:=Vector3(cos(yaw),rng.randf_range(.12,1.25),sin(yaw)).normalized()
  _add(center+dir*.09,dir*rng.randf_range(1.0,2.65),rng.randf_range(.45,.80),rng.randf_range(.07,.14),false)
  emitted_burst+=1
 for i in 8:
  var angle:=float(i)*TAU/8.
  var dir:=Vector3(cos(angle),.23,sin(angle))
  _add(center+dir*.045,dir*rng.randf_range(.7,1.35),rng.randf_range(.29,.48),rng.randf_range(.30,.46),true)
  emitted_burst+=1
 retired=true
 return true

func retire()->void:
 retired=true
 if particles.is_empty():
  queue_free()
 else:set_process(true)

func _process(dt:float)->void:
 var delta:=clampf(dt,0.,.10)
 var i:=0
 var shown:=0
 var extent:=AABB()
 while i<particles.size():
  var p:Dictionary=particles[i]
  p.age+=delta
  if p.age>=p.life:
   particles.remove_at(i);continue
  var t:float=clampf(p.age/p.life,0.,1.)
  p.at+=p.v*delta
  p.v*=exp(-2.9*delta)
  var size_:float=p.size*lerpf(.75,1.85 if p.poof else 1.0,smoothstep(0.,.28,t))*(1.0-.42*smoothstep(.55,1.,t))
  var alpha:float=(1.0-smoothstep(.12,1.,t))*(.80+.20*sin(p.turn*TAU+p.age*31.))
  var tr:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size_),p.at)
  multimesh.set_instance_transform(shown,tr)
  multimesh.set_instance_custom_data(shown,Color(alpha,p.tint,fposmod(p.turn+p.spin*p.age,1.),1. if p.poof else 0.))
  var box:=AABB(p.at-Vector3.ONE*size_,Vector3.ONE*size_*2.)
  extent=box if shown==0 else extent.merge(box)
  shown+=1;i+=1
 multimesh.visible_instance_count=shown
 if shown>0:multimesh.custom_aabb=extent.grow(.06)
 elif retired:queue_free()
 else:set_process(false)
