extends SceneTree
## Production heightfield and actual raised Lantern Pass shelf footings, plus Wind-Bell courtyard.
## Samples both lanes and full shoulders, without loading the rest of Main.
const CENTER:=Vector3(-72,79,-486)
func _initialize()->void:call_deferred("run")
func run()->void:
 var h=load("res://scripts/high_mountain.gd").new()
 h.name="HighMountain";root.add_child(h)
 h.w=int((h.X1-h.X0)/h.STEP)+1;h.d=int((h.Z1-h.Z0)/h.STEP)+1
 h.heights.resize(h.w*h.d)
 # Exact grid cells all involved in the Lantern Pass / Wind-Bell corridor.
 const XMIN:=-128.;const XMAX:=-24.;const ZMIN:=-508.;const ZMAX:=-380.
 var cols:=int((XMAX-XMIN)/4.)+1
 var rows:=int((ZMAX-ZMIN)/4.)+1
 var heights:=PackedFloat32Array();heights.resize(cols*rows)
 for j in rows:
  for i in cols:
   var x:=XMIN+4.*i;var z:=ZMIN+4.*j
   var k:int=int((x-h.X0)/4.)+int((z-h.Z0)/4.)*h.w
   var y:float=h.height_at(x,z);h.heights[k]=y;heights[j*cols+i]=y
 var ground:=StaticBody3D.new();ground.name="Ground";h.add_child(ground)
 var shape:=HeightMapShape3D.new();shape.map_width=cols;shape.map_depth=rows;shape.map_data=heights
 var c:=CollisionShape3D.new();c.shape=shape;c.scale=Vector3(4,1,4);ground.add_child(c)
 ground.position=Vector3((XMIN+XMAX)*.5,0.,(ZMIN+ZMAX)*.5)
 var towns=load("res://scripts/climb_towns.gd").new()
 h.add_child(towns);towns.name="ClimbTowns"
 for row in towns.PASS_SHELVES:towns._shelf_house(row,69.,h,false)
 var fort=load("res://scripts/wind_bell_fortress.gd").new().build(h)
 h.add_child(fort)
 # Actual low checkpoint collider, on its existing surveyed floor position.
 var bowl:StaticBody3D=load("res://scripts/props/checkpoint_hitbox.gd").new()
 h.add_child(bowl);bowl.position=Vector3(-72.,h.land_face_y(-72.,-486.)+.015,-486.)
 for i in 5: await physics_frame
 var space:PhysicsDirectSpaceState3D=h.get_world_3d().direct_space_state
 var failures:=0;var samples:=0;var min_normal:=1.;var max_step:=0.
 var route:Array=fort.TRAIL.duplicate();route.append(Vector3(-74.3,-483.75,79));route.append(Vector3(-74.25,-487.35,79));route.append(Vector3(-72.4,-488.,79))
 for i in route.size()-1:
  var a:Vector3=route[i];var b:Vector3=route[i+1]
  var run:=Vector2(b.x-a.x,b.y-a.y).normalized()
  var side:=Vector2(-run.y,run.x)
  var length:=Vector2(b.x-a.x,b.y-a.y).length()
  var count:=ceili(length/.45)
  # The open hoofway has broad shoulders. Inside, the intentionally
  # narrower two-player aisle rounds the brazier beside the existing hall.
  var lanes: Array = [-.63,0.0,.63] if i>=fort.TRAIL.size()-1 else [-1.1,-.63,0.0,.63,1.1]
  for f in lanes:
   var last:=INF
   for j in count+1:
    var at:Vector2=Vector2(a.x,a.y).lerp(Vector2(b.x,b.y),float(j)/count)+side*f
    var land:float=h.land_face_y(at.x,at.y)
    var ray:=PhysicsRayQueryParameters3D.create(Vector3(at.x,land+4.,at.y),Vector3(at.x,land-2.,at.y),1)
    var hit:=space.intersect_ray(ray)
    samples+=1
    if hit.is_empty():
     print("CORRIDOR FAIL no floor ",at);failures+=1;continue
    var actual:float=hit.position.y
    min_normal=minf(min_normal,hit.normal.y)
    if is_finite(last):max_step=maxf(max_step,absf(last-actual))
    if hit.normal.y<.72 or absf(actual-land)>.42:
     print("CORRIDOR FAIL ground ",at," y=",actual," land=",land," normal=",hit.normal," collider=",hit.collider.name);failures+=1
    # Larry's actual 1.1m box. Allow terrain at uphill corners, but no
    # solid foundation, stair side, gate or decorative obstacle in headroom.
    var box:=BoxShape3D.new();box.size=Vector3(1.10,1.1,1.10)
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=box
    q.transform=Transform3D(Basis.IDENTITY,Vector3(at.x,actual+.72,at.y));q.collision_mask=1|(1<<22)
    for h_ in space.intersect_shape(q,8):
     if h_.collider==ground:continue
     print("CORRIDOR FAIL blocker ",at," ",h_.collider.name)
     failures+=1
    last=actual
 print("WINDBELL CORRIDOR samples=",samples," min_normal=",min_normal," max_step_per_45cm=",max_step," failures=",failures)
 h.queue_free();await process_frame;quit(mini(failures,1))
