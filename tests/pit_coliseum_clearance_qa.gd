extends SceneTree
## Native 4m heightfield over the actual region; actual coliseum objects,
## checkpoint contact, floor and actor headroom on the approach and spiral.
const P:=preload("res://scripts/pit_coliseum_plan.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.name="HighMountain";root.add_child(high)
 high.w=int((high.X1-high.X0)/4.)+1;high.d=int((high.Z1-high.Z0)/4.)+1
 high.heights.resize(high.w*high.d)
 const X0:=-212.;const X1:=-108.;const Z0:=-696.;const Z1:=-520.
 var cols:=int((X1-X0)/4.)+1;var rows:=int((Z1-Z0)/4.)+1
 var heights:=PackedFloat32Array();heights.resize(cols*rows)
 for j in rows:
  for i in cols:
   var x:=X0+i*4.;var z:=Z0+j*4.;var y:float=high.height_at(x,z)
   high.heights[int((z-high.Z0)/4.)*high.w+int((x-high.X0)/4.)]=y
   heights[j*cols+i]=y
 var floor_:=StaticBody3D.new();floor_.name="Ground";high.add_child(floor_)
 var hm:=HeightMapShape3D.new();hm.map_width=cols;hm.map_depth=rows;hm.map_data=heights
 var cs:=CollisionShape3D.new();cs.shape=hm;cs.scale=Vector3(4.,1.,4.);floor_.add_child(cs)
 floor_.position=Vector3((X0+X1)*.5,0,(Z0+Z1)*.5)
 var arena=load("res://scripts/pit_coliseum.gd").new().build(high);high.add_child(arena)
 var bowl=load("res://scripts/props/checkpoint_hitbox.gd").new()
 high.add_child(bowl);bowl.position=Vector3(P.FIRE.x,high.land_face_y(P.FIRE.x,P.FIRE.z)+.015,P.FIRE.z)
 for i in 8:await physics_frame
 var space:PhysicsDirectSpaceState3D=high.get_world_3d().direct_space_state
 var misses:=0;var samples:=0;var min_floor:=1.;var biggest:=0.
 for path in [P.approach(),P.ramp(),P.side_spur()]:
  for i in path.size()-1:
   var a:Vector3=path[i];var b:Vector3=path[i+1];var d:Vector3=(b-a).slide(Vector3.UP).normalized()
   var across:=Vector3(-d.z,0.,d.x)
   var count:=maxi(1,ceili(a.distance_to(b)/.40))
   for side:float in [-1.1,-.63,0.,.63,1.1]:
    var last:=INF
    for k in count+1:
     var p:=a.lerp(b,float(k)/count)+across*side
     var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.1,p-Vector3.UP*2.1,1))
     samples+=1
     if hit.is_empty():print("PIT FAIL no ground at ",p);misses+=1;continue
     min_floor=minf(min_floor,hit.normal.y)
     if is_finite(last):biggest=maxf(biggest,absf(hit.position.y-last))
     if hit.normal.y<.70 or absf(hit.position.y-p.y)>1.05:
      print("PIT FAIL slope ",p," actual ",hit.position," normal ",hit.normal," ",hit.collider.name);misses+=1
     var box:=BoxShape3D.new();box.size=Vector3(1.10,1.1,1.10)
     var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.75);q.collision_mask=1|(1<<22)
     for other in space.intersect_shape(q,8):
      if other.collider==floor_:continue
      print("PIT FAIL blocker ",p," ",other.collider.name);misses+=1
     last=hit.position.y
 print("PIT CLEARANCE ",samples," samples min normal ",min_floor," max rise ",biggest," failures ",misses)
 var support:=0;var walkable:=0
 for a in 16:
  for r:float in [0.,4.,8.,12.]:
   var point:=P.CENTER+Vector3(sin(a*TAU/16.)*r,0,cos(a*TAU/16.)*r)
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.5,point-Vector3.UP*1.5,1))
   if not hit.is_empty():
    if hit.normal.y>.65 and absf(hit.position.y-P.FLOOR_Y)<.58:walkable+=1
    else:print("PIT FLOOR transition ",point," actual ",hit.position," normal ",hit.normal," ",hit.collider.name)
    if absf(hit.position.y-P.FLOOR_Y)<.20 and hit.normal.y>.95:support+=1
 print("PIT FLOOR ",support,"/64 flat fight points; ",walkable,"/64 walkable")
 print("PIT DETAILS ",arena.banner_count," flags; arch bounds ",arena.arch.get_aabb())
 print("PIT RIM ",high.land_face_y(-160.,-680.)," pit ",high.land_face_y(-160.,-644.))
 # Every visible seating vertex should be at or above the exact native
 # terrain triangle, not hidden inside an irregular snow triangle.
 var deck:MeshInstance3D=arena.get_node("TierStoneSeating")
 var vertices:PackedVector3Array=deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var clipped:=0;var min_gap:=INF
 for v in vertices:
  var delta:float=v.y-high.land_face_y(v.x,v.z)
  min_gap=minf(min_gap,delta)
  if delta<-.015:clipped+=1
 var crown:Array=arena.arch.mesh.surface_get_arrays(0)
 var apex:float=arena.arch.get_aabb().end.y
 var top_norm:=0.;var n_top:=0
 for i in crown[Mesh.ARRAY_VERTEX].size():
  if crown[Mesh.ARRAY_VERTEX][i].y>apex-3.:
   top_norm+=crown[Mesh.ARRAY_NORMAL][i].y;n_top+=1
 var avg_top:=top_norm/maxi(1,n_top)
 print("PIT ART tier vertices ",vertices.size()," clipped ",clipped," min gap ",min_gap," crown outward normal ",avg_top)
 var seats=load("res://scripts/upper_route_checkpoints.gd")._seat_pads(space,P.FIRE,{})
 print("PIT CHECKPOINT seats ",seats.size(),"/5 ",seats)
 var sweets=load("res://scripts/regional_power_ups.gd");var seated:=0
 for row in sweets.SITES:
  if not String(row[0]).begins_with("Pit"):continue
  var at:Vector3=sweets._shelf(space,row[2],row[3])
  print("PIT PICKUP ",row[0]," ",at)
  if at.is_finite():seated+=1
 print("PIT POWERUP shelves ",seated,"/12")
 # Fixed sign plaques have two independent faces, outward label planes
 # and no added collision. The crest is a thin mesh seated on the real floor.
 var sign_front:Label3D=arena.get_node("ColiseumGateLabelFront")
 var sign_back:Label3D=arena.get_node("ColiseumGateLabelBack")
 var crest:MeshInstance3D=arena.get_node("HoneycombChampionshipCrest")
 var art_ok:=sign_front.text=="PIT COLISEUM" and sign_back.text==sign_front.text
 art_ok=art_ok and sign_front.billboard==BaseMaterial3D.BILLBOARD_DISABLED and sign_back.billboard==BaseMaterial3D.BILLBOARD_DISABLED
 art_ok=art_ok and sign_front.basis.z.dot(sign_back.basis.z)<-.99 and sign_front.position.distance_to(sign_back.position)>1.8
 var crest_vertices:PackedVector3Array=crest.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var crest_max:=0.
 for v in crest_vertices:
  crest_max=maxf(crest_max,absf(v.y-high.land_face_y(v.x,v.z)))
 art_ok=art_ok and crest_vertices.size()==7*6*6 and crest_max<.18
 print("PIT ART fixed opposing signs and honeycomb crest ",art_ok," vertices ",crest_vertices.size()," max offset ",crest_max)
 var canopy=arena.get_node("CrystalCanopyAndHoneyLanterns")
 var sky:=space.intersect_ray(PhysicsRayQueryParameters3D.create(P.CENTER+Vector3.UP*2.0,P.CENTER+Vector3.UP*100.,1))
 var canopy_ok:bool=canopy.shoulders.size()==2 and canopy.anchors.size()==4 and canopy.lamps.size()>=16 and canopy.crystals>=9 and sky.is_empty()
 for a:Vector3 in canopy.anchors:
  var q=space.intersect_ray(PhysicsRayQueryParameters3D.create(a-Vector3.UP*1.3,a+Vector3.UP*.3,1))
  if q.is_empty() or q.position.distance_to(a)>.10:canopy_ok=false
 print("PIT CANOPY ",canopy_ok," ",canopy.shoulders.size()," stone overhangs ",canopy.anchors.size()," fitted rope anchors ",canopy.lamps.size()," lanterns ",canopy.crystals," embedded crystals central sky clear=",sky.is_empty())
 var failed:bool=misses!=0 or support<60 or walkable!=64 or arena.banner_count<20 or seated!=12 or seats.size()!=5 or clipped!=0 or avg_top<.3 or not art_ok or not canopy_ok
 high.queue_free();await process_frame
 quit(1 if failed else 0)
