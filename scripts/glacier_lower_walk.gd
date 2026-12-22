extends RefCounted
## A narrow maintenance boardwalk on the dry west side of the catchpool.
## It spans the existing cliff (no water/terrain deformation) and joins the
## southern bank. Smooth collision under individually textured timber seams.
const FINISH:=preload("res://scripts/glacier_finishes.gd")
const CENTER: Array[Vector3]=[
 Vector3(65.45,21.94,-.40),Vector3(65.80,22.34,.35),Vector3(66.2,22.76,1.0),Vector3(67.0,23.19,2.43),Vector3(68.10,23.42,3.90),
 Vector3(69.80,23.02,4.18),Vector3(71.30,22.57,4.45),Vector3(72.04,22.12,5.35),
 Vector3(71.78,21.17,7.58),Vector3(72.25,20.46,9.65),
 Vector3(73.75,20.15,11.90),Vector3(76.0,20.35,12.55),Vector3(77.6,20.60,12.85)]
const HALF:=1.03
static var _deck_mat:StandardMaterial3D
static var _wood_mat:StandardMaterial3D
static var _dark_mat:StandardMaterial3D

static func centerline()->PackedVector3Array:
 var result:=PackedVector3Array()
 for i in CENTER.size()-1:
  var a:Vector3=CENTER[maxi(i-1,0)]
  var b:Vector3=CENTER[i];var c:Vector3=CENTER[i+1]
  var d:Vector3=CENTER[mini(i+2,CENTER.size()-1)]
  var count:=maxi(2,ceili(b.distance_to(c)/.34))
  for j in count:
   var t:=float(j)/count
   result.append(.5*((2.*b)+(-a+c)*t+(2.*a-5.*b+4.*c-d)*t*t+(-a+3.*b-3.*c+d)*t*t*t))
 result.append(CENTER[-1])
 return result

static func distance(p:Vector2)->float:
 if p.x<63.8 or p.x>80.0 or p.y<-2.0 or p.y>15.0:return INF
 var best:=INF
 for i in CENTER.size()-1:
  var a:=Vector2(CENTER[i].x,CENTER[i].z);var b:=Vector2(CENTER[i+1].x,CENTER[i+1].z)
  best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
 return best

static func deck_material()->StandardMaterial3D:
 if _deck_mat==null:
  _deck_mat=StandardMaterial3D.new()
  _deck_mat.albedo_texture=Mats.painted("timber")
  _deck_mat.normal_enabled=true;_deck_mat.normal_texture=Mats.painted("timber_n");_deck_mat.normal_scale=.86
  _deck_mat.roughness=.92;_deck_mat.vertex_color_use_as_albedo=true
 return _deck_mat

static func timber_finish(stained:bool)->StandardMaterial3D:
 if _wood_mat==null:
  _wood_mat=StandardMaterial3D.new()
  _wood_mat.albedo_texture=Mats.painted("timber")
  _wood_mat.normal_enabled=true;_wood_mat.normal_texture=Mats.painted("timber_n");_wood_mat.normal_scale=.72
  _wood_mat.roughness=.91;_wood_mat.uv1_triplanar=true;_wood_mat.uv1_world_triplanar=true
  _wood_mat.uv1_scale=Vector3(.77,.31,.77)
  _wood_mat.albedo_color=Color("#a99479")
  _dark_mat=_wood_mat.duplicate() as StandardMaterial3D;_dark_mat.albedo_color=Color("#826d54")
 return _dark_mat if stained else _wood_mat

static func install(site:Node3D,terrain:Terrain,samples:PackedVector3Array)->Node3D:
 var root:=StaticBody3D.new();root.name="LowerCatchpoolWalk";site.add_child(root)
 var points:=centerline()
 var normals:=PackedVector3Array()
 for i in points.size():
  var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).slide(Vector3.UP).normalized()
  normals.append(Vector3(-tangent.z,0.,tangent.x))
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side_st:=SurfaceTool.new();side_st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var solid:=PackedVector3Array()
 var rng:=RandomNumberGenerator.new();rng.seed=113532
 var feet:Array[Vector3]=[]
 for i in points.size()-1:
  var a:=points[i];var b:=points[i+1]
  var l:=a-normals[i]*HALF;var r:=a+normals[i]*HALF
  var ln:=b-normals[i+1]*HALF;var rn:=b+normals[i+1]*HALF
  # Deck is a seamless physical strip even where a plank joint is visible.
  solid.append_array(PackedVector3Array([l,ln,r,r,ln,rn]))
  var shade:=rng.randf_range(.69,.93)
  var p0:=l.lerp(ln,.018);var p1:=r.lerp(rn,.018)
  var p2:=ln.lerp(l,.018);var p3:=rn.lerp(r,.018)
  _quad(st,p0,p1,p2,p3,Color(shade,shade*.95,shade*.88),true)
  # Recessed dark seam covers the .012m visual gaps and remains flush.
  _quad(side_st,l,r,ln,rn,Color.WHITE,true,Vector3.DOWN*.022)
  for face:int in [0,1]:
   var left:=l if face==0 else r
   var right:=ln if face==0 else rn
   var deep:=Vector3.DOWN*.16
   if face==0:_quad(side_st,left+deep,left,right+deep,right,Color.WHITE,false)
   else:_quad(side_st,left,left+deep,right,right+deep,Color.WHITE,false)
 var deck:=MeshInstance3D.new();deck.name="WeatheredTimberTreads";deck.mesh=st.commit();deck.material_override=deck_material();root.add_child(deck)
 var fascia:=MeshInstance3D.new();fascia.name="DarkPlankJointsAndStringers";fascia.mesh=side_st.commit()
 fascia.material_override=timber_finish(true);root.add_child(fascia)
 var collision:=CollisionShape3D.new();collision.name="ContinuousDeckContact"
 _smooth_collision(collision,points);root.add_child(collision)
 # Bents at ~1.7m spacing. Actual lowest support is used to bury feet
 # safely even where relief render and collision differ by over a metre.
 for i in range(4,points.size()-3,5):
  var p:=points[i];var n:=normals[i]
  for sign_:float in [-1.,1.]:
   var at:=p+n*sign_*.77
   var low:=INF;var high:=-INF
   for off:Vector2 in [Vector2.ZERO,Vector2(-.23,-.23),Vector2(-.23,.23),Vector2(.23,-.23),Vector2(.23,.23)]:
    var x:=at.x+off.x;var z:=at.z+off.y
    var visible:=terrain.visual_surface_y(x,z,samples)
    var contact:=_terrain_contact(terrain,x,z)
    low=minf(low,minf(visible,contact));high=maxf(high,maxf(visible,contact))
   var bottom:=low-.16
   var head:=p.y-.15
   if not is_finite(bottom) or head-bottom<.36:continue
   var foot_top:=high+.13
   var base_end:=minf(head-.07,foot_top)
   if base_end-bottom>.1:
    var dims:=Vector3(.46,base_end-bottom,.46)
    Architecture._box(root,dims,Vector3(at.x,(bottom+base_end)*.5,at.z),FINISH.shore_stone())
   if head-base_end>.12:
    var dims:=Vector3(.19,head-base_end,.22)
    Architecture._box(root,dims,Vector3(at.x,(head+base_end)*.5,at.z),timber_finish(true))
   feet.append(Vector3(at.x,bottom,at.z))
  var beam_a:=p-n*.94+Vector3.DOWN*.17
  var beam_b:=p+n*.94+Vector3.DOWN*.17
  _beam(root,beam_a,beam_b,.16,.19,false)
 # Two low rails on the suspended section; keep the first and final
 # connections open. Segment boxes prevent stepping through the outer edge.
 for i in range(3,points.size()-3,4):
  var j:=mini(i+4,points.size()-4)
  if j<=i:continue
  for sign_:float in [-1.,1.]:
   var a:=points[i]+normals[i]*sign_*(HALF-.015)
   var b:=points[j]+normals[j]*sign_*(HALF-.015)
   var dims:=Vector3(.12,.88,.12)
   Architecture._box(root,dims,a+Vector3.UP*.42,timber_finish(true))
   _beam(root,a+Vector3.UP*.83,b+Vector3.UP*.83,.10,.10,false)
   _beam(root,a+Vector3.UP*.32,b+Vector3.UP*.32,.067,.08,false)
   var col:=CollisionShape3D.new();var box:=BoxShape3D.new()
   var delta:=b-a
   box.size=Vector3(.11,.87,delta.length()+.09);col.shape=box
   col.position=(a+b)*.5+Vector3.UP*.42
   col.basis=Basis.looking_at(delta.normalized(),Vector3.UP)
   root.add_child(col)
 var end_i:=points.size()-4
 for sign_:float in [-1.,1.]:
  var at:=points[end_i]+normals[end_i]*sign_*(HALF-.015)
  var size:=Vector3(.12,.88,.12)
  Architecture._box(root,size,at+Vector3.UP*.42,timber_finish(true))
 # A small sign and lantern at the dry entrance. No collision in the lane.
 var p:=points[2]-normals[2]*1.04
 Architecture._box(root,Vector3(.13,2.52,.13),p+Vector3.UP*1.14,timber_finish(true))
 var sign_board:=Architecture._box(root,Vector3(1.09,.48,.09),p+Vector3.UP*1.26,timber_finish(true))
 var forward:=Vector3(points[0].x-p.x,0.,points[0].z-p.z).normalized()
 sign_board.basis=Basis.looking_at(-forward,Vector3.UP)
 sign_board.position+=forward*.145
 var label:=Label3D.new();label.text="LOWER POOL\nNO LLAMA DIVING";label.font_size=27;label.pixel_size=.0033;label.outline_size=4
 label.modulate=Color("#f8e0ab");label.position=Vector3(0,0,.05);sign_board.add_child(label)
 var hook:=p+Vector3.UP*2.33+forward*.34
 _beam(root,p+Vector3.UP*2.33,hook,.095,.10,true)
 var lamp:=HangingLantern.new().build(hook,.22,false);lamp.scale=Vector3.ONE*.62;root.add_child(lamp)
 _merge_static_boxwork(root)
 root.set_meta("deck_points",points);root.set_meta("support_feet",feet);root.set_meta("deck_faces",solid.size()/3)
 return root

# HeightMapShape3D matches the engine terrain's smooth uphill contact,
# unlike a collection of separate curved plank triangles. Hole cells leave
# everything outside the narrow strip, both water and checkpoint, untouched.
static func _smooth_collision(node:CollisionShape3D,points:PackedVector3Array)->void:
 const STEP:=.20
 var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
 for p in points:
  var q:=Vector2(p.x,p.z);lo=lo.min(q);hi=hi.max(q)
 lo=(lo-Vector2.ONE*(HALF+.4)).snapped(Vector2.ONE*STEP)
 hi=(hi+Vector2.ONE*(HALF+.4)).snapped(Vector2.ONE*STEP)
 var w:=roundi((hi.x-lo.x)/STEP)+1;var d:=roundi((hi.y-lo.y)/STEP)+1
 var map:=PackedFloat32Array();map.resize(w*d);map.fill(NAN)
 var first:=Vector2(points[0].x,points[0].z);var last:=Vector2(points[-1].x,points[-1].z)
 var d0:=(Vector2(points[1].x,points[1].z)-first).normalized()
 var d1:=(last-Vector2(points[-2].x,points[-2].z)).normalized()
 for j in d:
  for i in w:
   var p:=lo+Vector2(i,j)*STEP
   if (p-first).dot(d0)<-.12 or (p-last).dot(d1)>.12:continue
   var best:=INF;var elevation:=0.
   for k in points.size()-1:
    var a:=Vector2(points[k].x,points[k].z);var b:=Vector2(points[k+1].x,points[k+1].z)
    var axis:=b-a;var f:=clampf((p-a).dot(axis)/axis.length_squared(),0.,1.)
    var distance:=p.distance_squared_to(a+axis*f)
    if distance<best:best=distance;elevation=lerpf(points[k].y,points[k+1].y,f)
   if best<=(HALF+.10)*(HALF+.10):map[j*w+i]=elevation
 var hm:=HeightMapShape3D.new();hm.map_width=w;hm.map_depth=d;hm.map_data=map
 node.shape=hm;node.position=Vector3((lo.x+hi.x)*.5,0.,(lo.y+hi.y)*.5)
 node.scale=Vector3(STEP,1.,STEP)

static func _terrain_contact(t:Terrain,x:float,z:float)->float:
 var fx:float=(x-t.X0)/t.STEP;var fz:float=(z-t.Z0)/t.STEP
 var i:=floori(fx);var j:=floori(fz);var u:=fx-i;var v:=fz-j
 var a:float=t.heights[j*t.w+i];var b:float=t.heights[j*t.w+i+1]
 var c:float=t.heights[(j+1)*t.w+i];var d:float=t.heights[(j+1)*t.w+i+1]
 return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)

static func _merge_static_boxwork(root:Node3D)->void:
 var groups:Dictionary={}
 for child in root.get_children():
  if not (child is MeshInstance3D and child.mesh is BoxMesh) or child.get_child_count()>0:continue
  var mat:Material=child.mesh.material
  if not groups.has(mat):groups[mat]=[]
  groups[mat].append(child)
 var batches:=0
 for mat:Material in groups:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for child:MeshInstance3D in groups[mat]:
   st.append_from(child.mesh,0,child.transform)
   root.remove_child(child);child.queue_free()
  var mesh:=MeshInstance3D.new();mesh.name="BatchedWalkTimberOrStone";mesh.mesh=st.commit()
  mesh.material_override=mat;root.add_child(mesh);batches+=1
 root.set_meta("boxwork_batches",batches)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color,top:bool,offset:=Vector3.ZERO)->void:
 var verts:=[a,b,c,d];var uv:=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]
 var n:Vector3=(c-a).cross(b-a).normalized()*-1.
 if top:n=Vector3.UP
 for i in [0,2,1,1,2,3]:
  st.set_normal(n);st.set_color(tone);st.set_uv(uv[i]);st.add_vertex(verts[i]+offset)

static func _beam(root:Node3D,a:Vector3,b:Vector3,width:float,height:float,stained:bool)->void:
 var delta:=b-a;var dims:=Vector3(width,height,delta.length()+.055)
 var beam:=Architecture._box(root,dims,(a+b)*.5,timber_finish(stained))
 beam.basis=Basis.looking_at(delta.normalized(),Vector3.UP)
