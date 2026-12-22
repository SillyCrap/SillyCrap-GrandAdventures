extends Node3D
## Two local funicular-style hoisting cars, with real passenger platform
## collision, a guarded station on each level, and no position warping.
const ART:=preload("res://scripts/visual/timber_batch.gd")
var lower:float
var upper:float
var deck:AnimatableBody3D
var body:StaticBody3D
var art=ART.new(8.)
var guards:Array[CollisionShape3D]=[]
var guard_meshes:Array[MeshInstance3D]=[]
var car_guards:Array[CollisionShape3D]=[]
var car_meshes:Array[MeshInstance3D]=[]
var labels:Array[Label3D]=[]
var stone:=Mats.stone()
var wood:=Mats.wood()
var dark:=Mats.dark_wood()
var metal:=Mats.lacquer()
var dock:=0
var target:=0
var moving:=false
var elapsed:=0.
var dwell:=0.
var arrived:=false
var request:=[false,false]
var _delay:=0.
func build(spec:Vector4,exit:Vector3,ground:Node)->Node3D:
 position=Vector3(spec.x,0,spec.y)
 lower=spec.z;upper=spec.w
 process_physics_priority=-40
 body=StaticBody3D.new();add_child(body)
 for sx in [-2.35,2.35]:
  for sz in [-2.35,2.35]:
   var foot:=Vector3(sx,float(ground.land_face_y(spec.x+sx,spec.y+sz))-.45,sz)
   art.box(Vector3(sx,(foot.y+upper+4.)*.5,sz),Vector3(.45,upper+4.-foot.y,.45),dark)
 for y in range(floori(lower),ceili(upper)+3,2):
  for sign_ in [-1.,1.]:
   art.box(Vector3(0,y,sign_*2.35),Vector3(4.8,.19,.24),dark)
  # Clear east and west mouths at both landings.
  if absf(float(y)-lower)>2.5 and absf(float(y)-upper)>2.5:
   art.box(Vector3(2.35,y,0),Vector3(.24,.19,4.8),dark)
 for i in 2:
  var h:=lower if i==0 else upper
  var sg:=1. if i==0 else -1.
  var end_x:=8. if i==0 else absf(exit.x-spec.x)
  var span:=end_x-2.1
  _static_floor(Vector3(sg*(2.1+span*.5),h,0),Vector3(span,.32,4.7))
  for side in [-1.,1.]:
   _solid(body,Vector3(sg*(2.1+span*.5),h+.55,side*2.25),Vector3(span,1.10,.16),dark,true)
  var gate_at:=Vector3(sg*2.23,h+.65,0)
  guards.append(_solid(body,gate_at,Vector3(.18,1.3,4.32),metal,false))
  guard_meshes.append(_mesh(body,gate_at,Vector3(.17,1.3,4.3),metal))
  art.box(Vector3(sg*4.6,h+.02,0),Vector3(1.3,.04,1.3),Mats.gold())
  var label:=Label3D.new();label.text="CALL";label.font_size=54;label.pixel_size=.009;label.outline_size=8;label.position=Vector3(sg*4.6,h+1.65,1.8)
  label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(label);labels.append(label)
  # Covered pavilion roofs leave the bridge deck and call pad clear.
  var hood:=Architecture.roof(3.7,4.4,.85,.48,.35,Mats.roof("green"));hood.position=Vector3(sg*4.2,h+3.1,0);add_child(hood)
 var crown:=Architecture.roof(5.4,5.4,1.6,.78,.60,Mats.roof("red"));crown.position=Vector3(0,upper+4.,0);add_child(crown)
 deck=AnimatableBody3D.new();deck.name="PassengerCar";deck.position.y=lower;deck.sync_to_physics=false;add_child(deck)
 _solid(deck,Vector3(0,-.20,0),Vector3(4.42,.40,4.42),wood,true)
 for sg in [-1.,1.]:
  _solid(deck,Vector3(0,.60,sg*2.15),Vector3(4.42,1.20,.18),dark,true)
  var p:=Vector3(sg*2.14,.65,0)
  car_guards.append(_solid(deck,p,Vector3(.18,1.30,4.30),metal,false))
  car_meshes.append(_mesh(deck,p,Vector3(.17,1.3,4.28),metal))
 art.install(self,"LiftTowerTimber");_refresh();return self
func _mesh(p:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var m:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=size;m.mesh=box;m.material_override=mat;m.position=at;p.add_child(m);return m
func _solid(p:CollisionObject3D,at:Vector3,size:Vector3,mat:Material,visible_:bool)->CollisionShape3D:
 var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=size;c.shape=s;c.position=at;p.add_child(c,true)
 if visible_:_mesh(p,at,size,mat)
 return c
func _static_floor(p:Vector3,size:Vector3)->void:
 _solid(body,p-Vector3.UP*size.y*.5,size,stone,true)
func _physics_process(dt:float)->void:
 if not is_instance_valid(deck):return
 var actors:=get_tree().get_nodes_in_group("pet").filter(func(p):return p is Pet and p.controlled and not p.frozen and not p.fainted and not p.puppet)
 for p in actors:
  var q:Vector3=p.global_position-global_position
  for i in 2:
   var y:=lower if i==0 else upper
   var x:=4.6 if i==0 else -4.6
   if absf(q.y-y)<.70 and absf(q.x-x)<.9 and absf(q.z)<.9 and (dock!=i or moving):request[i]=true
 if moving:
  if _delay>0.:_delay-=dt;return
  elapsed+=dt
  var t:=clampf(elapsed/5.5,0.,1.)
  deck.position.y=lerpf(lower if dock==0 else upper,lower if target==0 else upper,smoothstep(0.,1.,t))
  if t>=1.:
   dock=target;moving=false;arrived=true;request[dock]=false;_refresh()
  return
 var h:=lower if dock==0 else upper
 var near:=false;var centered:=false
 for p in actors:
  var q:Vector3=p.global_position-global_position
  if absf(q.y-h)>.75 or absf(q.z)>2.2:continue
  if absf(absf(q.x)-2.16)<.55:dwell=0.;return
  if absf(q.x)<2.2:near=true
  if absf(q.x)<1.0 and absf(q.z)<1.:centered=true
 if not centered:arrived=false
 dwell=dwell+dt if centered and not arrived else 0.
 if dwell>1.1 or (not near and request[1-dock]):
  target=1-dock;moving=true;elapsed=0.;_delay=.35;dwell=0.;request[target]=false;_refresh()
func _refresh()->void:
 for i in 2:
  var open:=not moving and dock==i
  guards[i].set_deferred("disabled",open);guard_meshes[i].visible=not open;labels[i].text="BOARD" if open else "CALL"
  # car array ordering -X, +X: upper exit is west, lower east.
  var c:=1-i
  car_guards[c].set_deferred("disabled",open);car_meshes[c].visible=not open
