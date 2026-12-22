extends SceneTree
## Production fortress, terrain and native Carl-species residents, without Main.
## Observe complete work rounds on actual world colliders.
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

 var host:=FakeHost.new();root.add_child(host)
 host.folk=FakeFolk.new();host.add_child(host.folk)
 fort._populate(host)
 for i in 30:await physics_frame
 var metrics:={}
 for n in fort.casts:metrics[n.char_name]=[n.global_position,0.,0,0]
 for i in 2400:
  await physics_frame
  if i%12!=0:continue
  for n in fort.casts:
   var m:Array=metrics[n.char_name]
   m[1]=maxf(m[1],n.global_position.distance_to(m[0]))
   if n.is_on_floor():m[2]+=1
   if n.cur_anim in ["walk","run"] and Vector2(n.velocity.x,n.velocity.z).length()>.18:m[3]+=1
 var failed:bool=fort.casts.size()!=10
 for n in fort.casts:
  var m:Array=metrics[n.char_name]
  var ok:bool=m[1]>.65 and m[2]>=184 and m[3]>0
  failed=failed or not ok
  print("COW ROUTINE ", "PASS " if ok else "FAIL ",n.char_name," ",m[1],"m, ",m[2],"/200 grounded, ",m[3]," animated walk")
 quit(1 if failed else 0)
class FakeHost extends Node:
 var folk:Node
class FakeFolk extends Node:
 var by_name:Dictionary={}
 func _add(d:Dictionary):
  var n=load("res://scripts/npc.gd").new().setup(d,null)
  add_child(n);by_name[d.name]=n
  return n
