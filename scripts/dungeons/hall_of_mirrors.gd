extends Node3D
## Independent interior with authored optics and host-owned visit state.
## No campaign recipe or unlock is granted; receipt is for controller review.
signal dungeon_finished(seat:int, receipt:String)
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const CLIFF=preload("res://assets/models/kit/cliff_gate.glb")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
# Exact existing Claude/route art, not duplicated or replaced.
const BOG_CAVE:Mesh=preload("res://assets/models/bog/cave_rock.res")
const OVERHANG:Mesh=preload("res://assets/models/lantern/overhang.res")
const STONE_BASE=preload("res://assets/models/kit/base_stone.glb")
const STONE_WALL=preload("res://assets/models/kit/wall_stone.glb")
const STONE_BRIDGE=preload("res://assets/models/kit/bridge_stone.glb")
const CLIFF_DIFF=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CLIFF_RELIEF=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const STONE_DIFF=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const PLANK_DIFF=preload("res://assets/textures/painted/planks.png")
const PLANK_NORMAL=preload("res://assets/textures/painted/planks_n.png")
const GEOM_MASK:=1
const OPTICS_MASK:=1<<19
const RECEIPT: String="hall_mirror_optical_tool_preview"
const HEIGHT:=2.3
const GOLD:=Color(1.0,0.67,0.22)
const VIOLET:=Color(0.74,0.30,1.0)
const MIRROR_POS: Array[Vector3]=[Vector3(0,HEIGHT,12),Vector3(0,HEIGHT,23),Vector3(8,HEIGHT,12),Vector3(8,HEIGHT,23)]
const SOURCES: Array[Vector3]=[Vector3(-11,HEIGHT,12),Vector3(15,HEIGHT,12)]
const RECEIVERS: Array[Vector3]=[Vector3(-6,HEIGHT,23),Vector3(3.5,HEIGHT,23)]
var _owner:int=0
var _finished:bool=false
var _open:bool=false
var _angles:Array[int]=[1,0,3,0]
var _mirrors:Array[Node3D]=[]
var _plates:Array[StaticBody3D]=[]
var _receivers:Array[StaticBody3D]=[]
var _beams:Array[MeshInstance3D]=[]
var _door:StaticBody3D
var _tool:Node3D
var _mat:Dictionary={}
var _trace_dirty:int=3
var _last_actor_id:int=0
var _last_interact_t:float=-INF
var _lit:Array[bool]=[false,false]
var visual_batch_stats:Dictionary={}

func _ready()->void:
	_make_materials()
	_build_cavern()
	_build_platforms()
	_build_architecture()
	_build_optics()
	_batch_static_visuals()
	set_physics_process(true)

func begin(owner_seat:int)->bool:
	if owner_seat<1 or owner_seat>5 or _owner!=0:return false
	_owner=owner_seat
	return true

func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position

func interact(seat:int,actor:Node3D)->String:
	if _owner!=seat or _owner==0 or not is_instance_valid(actor) or not actor is CharacterBody3D:return ""
	if actor.get_world_3d()!=get_world_3d() or not actor.is_inside_tree() or not actor.is_on_floor():return ""
	# Portal controller verifies fresh authenticated B, but defensively refuse
	# duplicate native timestamp whenever the production actor exposes it.
	if "last_interact_t" in actor:
		var v:=float(actor.last_interact_t)
		if not is_finite(v):return ""
		if _last_actor_id==actor.get_instance_id() and v<=_last_interact_t:return ""
		_last_actor_id=actor.get_instance_id();_last_interact_t=v
	if _finished:return ""
	var here:=to_local(actor.global_position)
	if absf(here.y)>0.8:return ""
	for i:int in range(_mirrors.size()):
		var center:=MIRROR_POS[i]
		if Vector2(here.x-center.x,here.z-center.z).length()>2.45:continue
		if not _clear_actor_to(actor,to_global(center)):continue
		_angles[i]=(_angles[i]+1)%4
		_mirrors[i].rotation.y=float(_angles[i])*PI/4.0
		_trace_dirty=3
		return "mirror_turned"
	if _open and Vector2(here.x,here.z-31.1).length()<1.85 and is_instance_valid(_tool) and _clear_actor_to(actor,_tool.global_position):
		_finished=true;_tool.hide()
		dungeon_finished.emit(seat,RECEIPT)
		return RECEIPT
	return ""

func _clear_actor_to(actor:CharacterBody3D,point:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*0.8,point,GEOM_MASK,[actor.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	# An interaction ray may end on the object itself, but never pass a wall.
	return hit.is_empty() or hit.position.distance_to(point)<0.65

func _physics_process(_delta:float)->void:
	if _trace_dirty>0:
		_trace_dirty-=1
		if _trace_dirty==0:_trace()
	if _open and is_instance_valid(_door):
		_door.position.y=move_toward(_door.position.y,5.5,_delta*3.2)

func _material(color:Color,metal:float=0.0,rough:float=0.8,emission:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=rough
	if emission>0.0:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emission
	return m

func _make_materials()->void:
	for row:Array in [["bronze",Color("#906033"),0.72,0.44],["gold",Color("#cda35b"),0.78,0.34],["dark",Color("#37261c"),0.34,0.64],["jade",Color("#438d73"),0.18,0.53],["wood",Color("#d4ad83"),0.03,0.73],["stone",Color("#827366"),0.05,0.85],["glass",Color("#b9c9d1"),0.78,0.13],["paper",Color("#c79b49"),0.0,0.9],["ink",Color("#8c372d"),0.0,0.9]]:
		_mat[row[0]]=_material(row[1],row[2],row[3])
	# Current route headwall map is packed R/G normals + B roughness,
	# never bind the roughness channel as the missing normal Z.
	var relief:=CLIFF_RELIEF.get_image()
	if relief.is_compressed():relief.decompress()
	var normals:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_RGB8)
	var roughness:=Image.create_empty(relief.get_width(),relief.get_height(),false,Image.FORMAT_L8)
	for y:int in range(relief.get_height()):
		for x:int in range(relief.get_width()):
			var c:=relief.get_pixel(x,y);var dx:=c.r*2.0-1.0;var dy:=c.g*2.0-1.0
			var nz:=sqrt(maxf(0.0,1.0-dx*dx-dy*dy))
			normals.set_pixel(x,y,Color(c.r,c.g,nz*.5+.5))
			roughness.set_pixel(x,y,Color(c.b,c.b,c.b))
	normals.generate_mipmaps();roughness.generate_mipmaps()
	var rock:=_material(Color("#77706a"));rock.albedo_texture=CLIFF_DIFF;rock.normal_enabled=true;rock.normal_texture=ImageTexture.create_from_image(normals);rock.roughness_texture=ImageTexture.create_from_image(roughness);rock.roughness=1.0
	rock.uv1_triplanar=true;rock.uv1_scale=Vector3.ONE*0.38
	_mat.rock=rock
	for name_:String in ["stone","jade","wood","bronze"]:
		var surface:StandardMaterial3D=_mat[name_]
		surface.normal_enabled=true;surface.normal_texture=ROCK_N
		surface.normal_scale=0.35 if name_=="bronze" else 0.72
		surface.uv1_triplanar=true;surface.uv1_scale=Vector3.ONE*(1.8 if name_=="bronze" else 0.95)
		if name_=="stone" or name_=="jade":
			surface.albedo_texture=STONE_DIFF;surface.normal_texture=STONE_NORMAL
		elif name_=="wood":
			surface.albedo_texture=PLANK_DIFF;surface.normal_texture=PLANK_NORMAL
			surface.uv1_triplanar=false;surface.uv1_scale=Vector3(1,1,1)
	for i:int in range(6):
		var variant:StandardMaterial3D=_mat.stone.duplicate()
		variant.albedo_color=Color("#827366").lightened(float(i-3)*0.045) if i>=3 else Color("#827366").darkened(float(3-i)*0.05)
		_mat["paver_%d"%i]=variant
	_mat.red_lantern=_material(Color("#e74e2a"),0.0,0.58,0.92)
	_mat.amber_lantern=_material(Color("#eab25b"),0.0,0.63,0.85)
	_mat.purple_lantern=_material(Color("#ba5dc1"),0.0,0.64,0.76)
	_mat.ember=_material(Color("#ff9a36"),0.0,0.66,1.3)
	_mat.lava=_material(Color("#783569"),0.0,0.68,0.65)
	_mat.gold_ray=_material(Color("#ffc55c"),0.0,0.2,1.9)
	_mat.violet_ray=_material(Color("#b34cef"),0.0,0.2,1.75)
	_mat.gold_glow=_material(GOLD,0.0,0.45,1.3)
	_mat.violet_glow=_material(VIOLET,0.0,0.45,1.3)
	for key:String in _mat:_mat[key].resource_name=key

func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,m:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.name=m.resource_name if not m.resource_name.is_empty() else "HallVisual";parent.add_child(n);n.position=pos
	return n

func _shape(parent:Node3D,shape:Shape3D,pos:Vector3,layer:int=GEOM_MASK)->StaticBody3D:
	var b:=StaticBody3D.new();b.collision_layer=layer;b.collision_mask=0
	var c:=CollisionShape3D.new();c.shape=shape;b.add_child(c);parent.add_child(b);b.position=pos
	return b

func _box(parent:Node3D,pos:Vector3,size:Vector3,m:Material,collide:bool=false)->MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=size
	var n:=_mesh(parent,mesh,pos,m)
	if collide:
		var s:=BoxShape3D.new();s.size=size;_shape(parent,s,pos)
	return n

func _cyl(parent:Node3D,pos:Vector3,rt:float,rb:float,h:float,m:Material,sides:int=24)->MeshInstance3D:
	var mesh:=CylinderMesh.new();mesh.top_radius=rt;mesh.bottom_radius=rb;mesh.height=h;mesh.radial_segments=sides;mesh.rings=1
	return _mesh(parent,mesh,pos,m)

func _sphere(parent:Node3D,pos:Vector3,scale_:Vector3,m:Material)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=20;mesh.rings=12
	var n:=_mesh(parent,mesh,pos,m);n.scale=scale_;return n

func _torus(parent:Node3D,pos:Vector3,r:float,thickness:float,m:Material)->MeshInstance3D:
	var mesh:=TorusMesh.new();mesh.inner_radius=maxf(0.02,r-thickness);mesh.outer_radius=r+thickness;mesh.rings=48;mesh.ring_segments=12
	var n:=_mesh(parent,mesh,pos,m);n.rotation.x=PI/2.0;return n

func _rail(a:Vector3,b:Vector3)->void:
	var delta:=b-a
	var n:=maxi(1,int(ceil(delta.length()/1.7)))
	for i:int in range(n+1):
		var p:=a.lerp(b,float(i)/n)
		_cyl(self,p+Vector3.UP*0.47,0.11,0.15,0.94,_mat.bronze,10)
		_sphere(self,p+Vector3.UP*0.98,Vector3.ONE*0.23,_mat.gold)
		if i<n:
			var q:=a.lerp(b,float(i+1)/n)
			for k:int in range(10):
				var t:=(k+.5)/10.0
				var pt:=p.lerp(q,t)+Vector3.UP*(.69-.15*sin(t*PI))
				# Small chain links need a separate compact native ring mesh;
				# unlike hero mirror rims, these are only 12 cm across.
				var link_mesh:=TorusMesh.new();link_mesh.inner_radius=.048;link_mesh.outer_radius=.076
				link_mesh.rings=12;link_mesh.ring_segments=6
				var chain:=_mesh(self,link_mesh,pt,_mat.dark)
				chain.rotation.x=PI/2.0
				chain.scale=Vector3(1.6,1.0,1.0)
				chain.rotation.y=atan2(q.x-p.x,q.z-p.z)+PI/2.0
				if k%2==1:chain.rotation.z=PI/2.0
	# Discrete rail collision prevents falling without blocking the bridge span.
	var hull:=BoxShape3D.new();hull.size=Vector3(0.13,0.80,delta.length())
	var rail_body:=_shape(self,hull,(a+b)/2.0+Vector3.UP*0.40);rail_body.rotation.y=atan2(delta.x,delta.z)

func _link(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->MeshInstance3D:
	var d:=b-a
	var n:=_cyl(parent,(a+b)/2.0,r,r,d.length(),m,12)
	n.basis=Basis(Quaternion(Vector3.UP,d.normalized()))
	return n

func _irregular_slab(parent:Node3D,center:Vector3,w:float,d:float,seed_:int,mat:Material)->void:
	var rng:=RandomNumberGenerator.new();rng.seed=seed_+103
	var outline: Array[Vector2]=[Vector2(-0.5,-0.31),Vector2(-0.31,-0.5),Vector2(0.31,-0.5),Vector2(0.5,-0.31),Vector2(0.5,0.31),Vector2(0.31,0.5),Vector2(-0.31,0.5),Vector2(-0.5,0.31)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top:Array[Vector3]=[];var bottom:Array[Vector3]=[]
	for q:Vector2 in outline:
		var v:=Vector3(q.x*w+rng.randf_range(-0.028,0.028),-0.004-rng.randf_range(0.0,0.012),q.y*d+rng.randf_range(-0.025,0.025))
		top.append(v*Vector3(0.96,1,0.96));bottom.append(Vector3(v.x,-0.085,v.z))
	for i:int in range(8):
		var j:=(i+1)%8
		for v:Vector3 in [Vector3(0,-0.001,0),top[i],top[j],top[i],bottom[i],bottom[j],top[i],bottom[j],top[j]]:
			st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
	st.generate_normals();var mesh:=st.commit()
	_mesh(parent,mesh,center,mat)

func _fractured_shelf(parent:Node3D,center:Vector3,size:Vector2)->void:
	var n:=36;var rng:=RandomNumberGenerator.new();rng.seed=int(absf(center.x)*53+absf(center.z)*103+123)
	var layers:Array[Array]=[]
	for l:int in range(5):
		var row:Array[Vector3]=[]
		for i:int in range(n):
			var a:=float(i)*TAU/float(n)
			# Rectangular perimeter follows the collision platform lip, tapering in
			# natural split strata lower down. No visual surface rises above floor.
			var factor:=1.0/maxf(absf(cos(a)),absf(sin(a)))
			var radius:=1.0-float(l)*0.075+rng.randf_range(-0.048,0.048)
			row.append(Vector3(cos(a)*factor*size.x*0.5*radius,-0.13-l*1.08+rng.randf_range(-0.13,0.04),sin(a)*factor*size.y*0.5*radius))
		layers.append(row)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l:int in range(4):
		for i:int in range(n):
			var j:=(i+1)%n
			for v:Vector3 in [layers[l][i],layers[l+1][j],layers[l+1][i],layers[l][i],layers[l][j],layers[l+1][j]]:
				st.set_uv(Vector2(v.x+v.z,v.y)*0.5);st.add_vertex(v)
	st.generate_normals()
	var mat:StandardMaterial3D=_mat.rock.duplicate();mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mesh(parent,st.commit(),center,mat)

func _island(center:Vector3,size:Vector2)->void:
	# Same tested native walk collision; visual bedding remains below chamfer
	# pavers instead of swallowing their real grooves at a coplanar surface.
	var support:=BoxShape3D.new();support.size=Vector3(size.x,.46,size.y)
	_shape(self,support,center+Vector3.DOWN*.23)
	_box(self,center+Vector3.DOWN*.28,Vector3(size.x,.38,size.y),_mat.rock)
	_fractured_shelf(self,center,size)
	# Irregular lip and deep layered rock strata conceal the support slab.
	for i:int in range(16):
		var angle:=float(i)*TAU/16.0
		var p:=center+Vector3(cos(angle)*size.x*0.47,-2.6,sin(angle)*size.y*0.47)
		var n:=_cyl(self,p,0.82,1.35,4.6,_mat.rock,7);n.rotation=Vector3(0.08*sin(angle*3),angle,0.12*cos(angle*5))
	for x:int in range(int(size.x)):
		for z:int in range(int(size.y)):
			var p:=center+Vector3(float(x)+0.5-size.x/2.0,0,float(z)+0.5-size.y/2.0)
			var seed_:=x*97+z*181+int(absf(center.z)*19)
			_irregular_slab(self,p,0.97,0.98,seed_,_mat["paver_%d"%(seed_%6)])
	_box(self,center+Vector3.DOWN*4.5,Vector3(size.x*0.75,8.0,size.y*0.75),_mat.rock)

func _bridge(a:Vector3,b:Vector3,width:float,wood:bool=false)->void:
	var d:=b-a;var along:=d.normalized();var side:=Vector3(-along.z,0,along.x)
	var root:=Node3D.new();add_child(root);root.position=(a+b)/2.0;root.rotation.y=atan2(d.x,d.z)
	# Preserve exactly the old physical support, lower only its visual layer.
	var bridge_support:=BoxShape3D.new();bridge_support.size=Vector3(width,.34,d.length()+.10)
	_shape(root,bridge_support,Vector3(0,-.17,0))
	_box(root,Vector3(0,-.21,0),Vector3(width,.26,d.length()+.10),_mat.wood if wood else _mat.jade)
	var n:=maxi(1,ceili(d.length()/0.7))
	for i:int in range(n):
		var z:=-d.length()/2.0+(i+0.5)*d.length()/n
		if wood:
			_box(root,Vector3(0,-0.035,z),Vector3(width,0.07,d.length()/n-0.025),_mat.wood)
			for sign:int in [-1,1]:
				_cyl(root,Vector3(sign*width*0.37,-0.002,z),0.036,0.048,0.025,_mat.dark,10)
		else:
			for j:int in range(3):
				_irregular_slab(root,Vector3((j-1)*width/3.0,0,z),width/3.0-0.02,d.length()/n-0.019,i*47+j*117,_mat.jade)
	if not wood:
		# Reuse native artist sculpted stone bridge support beneath our tested
		# flat collision path. This donor never defines or changes route floor.
		_borrow_kit(root,STONE_BRIDGE,Vector3(0,-.94,0),Vector3(width/1.6664,1.15,d.length()/1.5178),_mat.jade)
	# Deep carved support arch; wholly beneath the existing walk collision.
	if d.length()>2.7 and not wood:
		for side_:int in [-1,1]:
			for i:int in range(12):
				var a0:=float(i)*PI/12.0
				var a1:=float(i+1)*PI/12.0
				var p0:=Vector3(side_*width*0.46,-1.65+sin(a0)*1.2,cos(a0)*d.length()/2.0)
				var p1:=Vector3(side_*width*0.46,-1.65+sin(a1)*1.2,cos(a1)*d.length()/2.0)
				_link(root,p0,p1,0.19,_mat.stone)
	_rail(a+side*width*0.48,b+side*width*0.48);_rail(a-side*width*0.48,b-side*width*0.48)
	for sign:int in [-1,1]:
		_link(self,a+side*width*0.36+Vector3.DOWN*0.7,b+side*width*0.36+Vector3.DOWN*0.7,0.15,_mat.bronze)

func _edge(a:Vector3,b:Vector3,gaps:Array[Vector2]=[])->void:
	var d:=b-a;var cursor:float=0.0;var length:=d.length()
	for gap:Vector2 in gaps:
		if gap.x>cursor+0.08:_rail(a+d*(cursor/length),a+d*(gap.x/length))
		cursor=gap.y
	if cursor<length-0.08:_rail(a+d*(cursor/length),b)

func _build_platforms()->void:
	_island(Vector3(0,0,1.5),Vector2(11,9))
	_island(Vector3(0,0,12),Vector2(8,8))
	_island(Vector3(8,0,12),Vector2(6,7))
	_island(Vector3(-11,0,12),Vector2(6,7))
	_island(Vector3(15,0,12),Vector2(5,6))
	_island(Vector3(0,0,24),Vector2(22,9))
	_island(Vector3(0,0,31),Vector2(8,7))
	_bridge(Vector3(0,0,6),Vector3(0,0,8),3.2)
	_bridge(Vector3(4,0,12),Vector3(5,0,12),2.8,true)
	_bridge(Vector3(-8,0,12),Vector3(-4,0,12),2.8,true)
	_bridge(Vector3(11,0,12),Vector3(12.5,0,12),2.4,true)
	_bridge(Vector3(0,0,16),Vector3(0,0,19.5),3.0)
	_bridge(Vector3(8,0,15.5),Vector3(8,0,19.5),2.8,true)
	# Guard every exposed walkable rim, preserving all actual bridge openings.
	_edge(Vector3(-5.5,0,-3),Vector3(-5.5,0,6))
	_edge(Vector3(5.5,0,-3),Vector3(5.5,0,6))
	_edge(Vector3(-5.5,0,-3),Vector3(5.5,0,-3),[Vector2(3.5,7.5)])
	_edge(Vector3(-5.5,0,6),Vector3(5.5,0,6),[Vector2(3.9,7.1)])
	_edge(Vector3(-4,0,8),Vector3(4,0,8),[Vector2(2.4,5.6)])
	_edge(Vector3(-4,0,16),Vector3(4,0,16),[Vector2(2.5,5.5)])
	_edge(Vector3(-4,0,8),Vector3(-4,0,16),[Vector2(2.6,5.4)])
	_edge(Vector3(4,0,8),Vector3(4,0,16),[Vector2(2.6,5.4)])
	_edge(Vector3(5,0,8.5),Vector3(11,0,8.5))
	_edge(Vector3(5,0,15.5),Vector3(11,0,15.5),[Vector2(1.6,4.4)])
	_edge(Vector3(5,0,8.5),Vector3(5,0,15.5),[Vector2(2.1,4.9)])
	_edge(Vector3(11,0,8.5),Vector3(11,0,15.5),[Vector2(2.3,4.7)])
	_edge(Vector3(-14,0,8.5),Vector3(-8,0,8.5))
	_edge(Vector3(-14,0,15.5),Vector3(-8,0,15.5))
	_edge(Vector3(-14,0,8.5),Vector3(-14,0,15.5))
	_edge(Vector3(-8,0,8.5),Vector3(-8,0,15.5),[Vector2(2.1,4.9)])
	_edge(Vector3(12.5,0,9),Vector3(17.5,0,9))
	_edge(Vector3(12.5,0,15),Vector3(17.5,0,15))
	_edge(Vector3(17.5,0,9),Vector3(17.5,0,15))
	_edge(Vector3(12.5,0,9),Vector3(12.5,0,15),[Vector2(1.8,4.2)])
	_edge(Vector3(-11,0,19.5),Vector3(11,0,19.5),[Vector2(9.5,12.5),Vector2(17.6,20.4)])
	_edge(Vector3(-11,0,19.5),Vector3(-11,0,28.5))
	_edge(Vector3(11,0,19.5),Vector3(11,0,28.5))
	_edge(Vector3(-11,0,28.5),Vector3(11,0,28.5),[Vector2(7,15)])
	_edge(Vector3(-4,0,28.5),Vector3(-4,0,34.5))
	_edge(Vector3(4,0,28.5),Vector3(4,0,34.5))
	_edge(Vector3(-4,0,34.5),Vector3(4,0,34.5))

func _borrow_rock(parent:Node3D,mesh:Mesh,center:Vector3,scale_:Vector3,yaw:float)->void:
	var n:=_mesh(parent,mesh,Vector3.ZERO,_mat.rock)
	n.scale=scale_;n.rotation.y=yaw
	n.position=center-n.basis*mesh.get_aabb().get_center()

func _borrow_kit(parent:Node3D,scene:PackedScene,pos:Vector3,scale_:Vector3,mat:Material)->void:
	var n:Node3D=scene.instantiate();parent.add_child(n);n.position=pos;n.scale=scale_
	for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		m.material_override=mat

func _build_cavern()->void:
	# The cavern is true opaque 3D geometry, not a camera-facing backdrop.
	var cavern:=Node3D.new();add_child(cavern)
	for i:int in range(36):
		var a:=i*TAU/36.0
		var p:=Vector3(cos(a)*24.5,8.0,15.0+sin(a)*23.0)
		var rock:=_cyl(cavern,p,3.6,4.6,21.0,_mat.rock,8);rock.rotation.y=a
		var spike:=_cyl(cavern,p+Vector3(0,9.0,0),0.1,2.2,6.0+2.1*sin(i*3.0),_mat.rock,8);spike.rotation.z=PI
	for i:int in range(13):
		var a:=float(i)*TAU/13.0
		var p:=Vector3(cos(a)*17,-3.0,14+sin(a)*17)
		var rock:Node3D=BOULDERS.instantiate();cavern.add_child(rock);rock.position=p;rock.scale=Vector3.ONE*(3.2+0.4*sin(i));rock.rotation.y=a
	# Genuine authored cave-rock and cliff-overhang profiles: fit their
	# original terrain-space bounds to visual outer cavern walls. Placed
	# outside every walkable route, no new gameplay collision.
	for sign:int in [-1,1]:
		for i:int in range(3):
			_borrow_rock(cavern,BOG_CAVE,Vector3(sign*22.8,1.6,5.4+i*11.0),Vector3(.19,.42,.28),sign*(.22+i*.28))
			_borrow_rock(cavern,OVERHANG,Vector3(sign*18.2,9.0,5.5+i*11.8),Vector3(.36,.31,.35),sign*(.5-i*.25))
	# Continuous triangulated, irregular cave vault arches overhead with a
	# narrow upper skylight. Individual rock shafts and mineral striations.
	var vault:=SurfaceTool.new();vault.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[Array]=[]
	for ring:int in range(9):
		var row:Array=[]
		var radius:=lerpf(25.0,3.2,float(ring)/8.0)
		for j:int in range(48):
			var a:=float(j)*TAU/48.0
			var perturb:=1.0+0.035*sin(a*7.0+ring*1.9)+0.055*cos(a*13.0-ring*0.7)
			row.append(Vector3(cos(a)*radius*perturb,10+ring*1.05+1.3*sin(a*5+ring*0.8),15+sin(a)*radius*perturb))
		rings.append(row)
	for r:int in range(8):
		for j:int in range(48):
			var k:=(j+1)%48
			for v:Vector3 in [rings[r][j],rings[r+1][j],rings[r+1][k],rings[r][j],rings[r+1][k],rings[r][k]]:
				vault.set_uv(Vector2(v.x,v.z)*0.25);vault.add_vertex(v)
	vault.generate_normals();var vault_mesh:=vault.commit()
	var vault_mat:StandardMaterial3D=_mat.rock.duplicate();vault_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mesh(cavern,vault_mesh,Vector3.ZERO,vault_mat)
	for i:int in range(18):
		var a:=float(i)*TAU/18.0
		var r:=12.0+3.0*cos(i*1.8)
		var p:=Vector3(cos(a)*r,12.4+0.6*sin(i*2.0),15+sin(a)*r)
		var sp:=_cyl(cavern,p,1.15+0.22*cos(i),0.07,5.0+2.1*sin(i*2.0),_mat.rock,7)
		sp.rotation.z=0.1*cos(i);sp.rotation.x=0.15*sin(i)
	# Mineral ravine, with real glowing streaks and textured stone walls.
	var flow:=_box(cavern,Vector3(0,-5.1,15),Vector3(48,0.35,43),_mat.lava)
	var glow:=ShaderMaterial.new();glow.resource_name="mineral_ravine";flow.name="MineralRavine"
	var shader:=Shader.new();shader.code="""shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 q=UV*vec2(18.0,24.0);
	float phase=q.y*1.7+sin(q.x*1.1-TIME*.35)*2.0+sin(q.x*3.4+q.y*.7)*.55;
	float curl=sin(q.x*3.6+sin(phase+TIME*.42)*2.7+q.y*.55);
	float thin=pow(0.5+0.5*curl,12.0);
	float broad=pow(0.5+0.5*sin(phase+q.x*.8),5.0);
	vec3 indigo=vec3(0.090,0.025,0.19);vec3 violet=vec3(.35,.06,.44);vec3 gold=vec3(1.,.46,.06);
	ALBEDO=mix(indigo,violet,broad*.66);ALBEDO=mix(ALBEDO,gold,thin*.72+broad*.20);
	EMISSION=ALBEDO*1.15;
}""";glow.shader=shader;flow.material_override=glow
	_build_ravine_wisps(cavern)
	# Catch-plane recovery handled by controller or physics below. No automatic completion.
	_box(self,Vector3(0,-6.0,15),Vector3(48,0.5,43),_mat.rock,true)
	for p:Vector3 in [Vector3(-9,-2,7),Vector3(9,-2,8),Vector3(-10,-2,22),Vector3(13,-2,20)]:
		_light(self,p,Color("#e89348"),2.2,11.0)
	_light(self,Vector3(0,10,17),Color("#a3c9ee"),1.35,30.0)
	_light(self,Vector3(0,4,2),Color("#dab585"),0.5,11.0)

func _build_ravine_wisps(parent:Node3D)->void:
	var mat:=ShaderMaterial.new();mat.resource_name="gold_mineral_wisp";var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 tint : source_color=vec4(0.95,0.57,0.17,0.35);
void vertex(){VERTEX.y+=sin(UV.x*9.0+TIME*0.7)*0.12;}
void fragment(){
	float taper=sin(clamp(UV.x,0.0,1.0)*3.141592);
	float cross=pow(max(0.0,1.0-abs(UV.y-.5)*2.0),2.6);
	float sw=0.55+0.45*sin(UV.x*20.0+TIME*.55);
	ALBEDO=tint.rgb;EMISSION=tint.rgb*.55;ALPHA=taper*cross*sw*tint.a;
}"""
	mat.shader=shader
	var violet:ShaderMaterial=mat.duplicate();violet.resource_name="violet_mineral_wisp";violet.set_shader_parameter("tint",Color(0.68,0.15,0.95,0.35))
	for i:int in range(14):
		var p0:=Vector3(-16.0+float(i%7)*5.1,-3.85+0.24*sin(i),7.5+float(i/7)*14.0)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j:int in range(24):
			var u:=float(j)/24.0;var u2:=float(j+1)/24.0
			var a:=p0+Vector3((u-.5)*8.0,.44*sin(u*TAU+i),sin(u*PI+i)*1.7)
			var b:=p0+Vector3((u2-.5)*8.0,.44*sin(u2*TAU+i),sin(u2*PI+i)*1.7)
			var width:=0.44+0.17*sin(i*2.0)
			for row:Array in [[a+Vector3.UP*width,Vector2(u,0)],[a-Vector3.UP*width,Vector2(u,1)],[b-Vector3.UP*width,Vector2(u2,1)],[a+Vector3.UP*width,Vector2(u,0)],[b-Vector3.UP*width,Vector2(u2,1)],[b+Vector3.UP*width,Vector2(u2,0)]]:
				st.set_uv(row[1]);st.add_vertex(row[0])
		st.generate_normals();_mesh(parent,st.commit(),Vector3.ZERO,mat if i%2==0 else violet)

func _light(parent:Node3D,pos:Vector3,color:Color,energy:float,r:float)->void:
	var light:=OmniLight3D.new();light.light_color=color;light.light_energy=energy;light.omni_range=r;light.shadow_enabled=false;parent.add_child(light);light.position=pos

func _lantern(p:Vector3,index:int)->void:
	_link(self,p+Vector3.UP*0.4,p+Vector3.UP*1.1,0.025,_mat.dark)
	var glow:Material=[_mat.red_lantern,_mat.amber_lantern,_mat.purple_lantern][index%3]
	_sphere(self,p,Vector3(0.58,0.73,0.58),glow)
	for i:int in range(8):
		var a:=i*TAU/8.0
		_link(self,p+Vector3(cos(a)*0.1,-0.35,sin(a)*0.1),p+Vector3(cos(a)*0.29,0,sin(a)*0.29),0.018,_mat.gold)
		_link(self,p+Vector3(cos(a)*0.29,0,sin(a)*0.29),p+Vector3(cos(a)*0.1,0.35,sin(a)*0.1),0.018,_mat.gold)
	_cyl(self,p+Vector3.DOWN*0.48,0.1,0.045,0.20,_mat.gold)
	for i:int in range(3):
		_link(self,p+Vector3(0,-0.53,0),p+Vector3(0.035*sin(i*2),-0.88,0.035*cos(i*2)),0.016,_mat.ink)
	_light(self,p,[Color("#de4320"),Color("#f1a54c"),Color("#b756ea")][index%3],0.18,2.6)

func _temple_facade(pos:Vector3,w:float)->void:
	# Donor temple roof retained. Recessed masonry, coffered timber facade
	# and voussoir arch frame are authored visual details, not route collision.
	var root:=Node3D.new();add_child(root);root.position=pos+Vector3(0,0,0.18)
	var front:float=-0.72
	var masonry:Material=_mat.rock
	for sign:int in [-1,1]:
		var colx:=sign*(w*.5-.55)
		for y:int in range(5):
			_borrow_kit(root,STONE_WALL,Vector3(colx,.03+y*.50,front),Vector3(1.06,1.19,.65),_mat["paver_%d"%((y+sign+6)%6)])
		_box(root,Vector3(colx,2.72,front),Vector3(.92,.30,.61),_mat.wood)
		_box(root,Vector3(colx,0.15,front),Vector3(.97,.28,.66),masonry)
		for i:int in range(2):
			_box(root,Vector3(colx,1.0+i*.85,front-.26),Vector3(.55,.58,.08),_mat.dark)
			_torus(root,Vector3(colx,1.0+i*.85,front-.32),.22,.037,_mat.bronze)
		for row:int in range(4):
			for j:int in range(2):
				var x:=sign*(1.38+j*.58)
				_box(root,Vector3(x,.25+row*.5,front+.12),Vector3(.55,.47,.37),_mat["paver_%d"%((row*2+j)%6)])
	# Stone arch with individual wedged blocks and stepped ornamental fascia.
	for i:int in range(12):
		var a:=(float(i)+.5)*PI/12.0
		var p:=Vector3(cos(a)*1.20,1.32+sin(a)*1.22,front-.02)
		var v:=_box(root,p,Vector3(.31,.43,.54),_mat["paver_%d"%(i%6)]);v.rotation.z=a-PI/2.0
	_box(root,Vector3(0,2.93,front-.05),Vector3(w-.28,.32,.52),_mat.wood)
	_box(root,Vector3(0,3.16,front),Vector3(w+.12,.10,.40),_mat.bronze)
	for i:int in range(9):
		var x:=(float(i)-4.0)*w*.10
		_box(root,Vector3(x,3.00,front-.3),Vector3(.19,.28,.09),_mat.dark)
		_box(root,Vector3(x,3.00,front-.36),Vector3(.09,.21,.035),_mat.gold)
	# Carved cloud-shaped tablet above arch.
	_box(root,Vector3(0,3.42,front-.15),Vector3(1.55,.55,.12),_mat.dark)
	_box(root,Vector3(0,3.42,front-.24),Vector3(1.44,.45,.055),_mat.bronze)
	for i:int in range(3):
		_torus(root,Vector3((i-1)*.38,3.42,front-.29),.13,.025,_mat.gold)

func _temple(pos:Vector3,scale_:float,scene:PackedScene)->void:
	var n:Node3D=scene.instantiate();add_child(n);n.position=pos;n.scale=Vector3.ONE*scale_
	_temple_facade(pos,4.5)
	# Donor curved roof and textured timber; no donor collisions in passage.
	for sign:int in [-1,1]:
		_box(self,pos+Vector3(sign*2.3,0.4,0),Vector3(1.25,0.8,1.8),_mat.rock,true)

func _guardian(pos:Vector3)->void:
	var root:=Node3D.new();add_child(root);root.position=pos
	var patina:Material=_mat.stone
	var trim:Material=_mat.bronze
	_box(root,Vector3.UP*0.16,Vector3(1.35,0.32,0.86),_mat.rock,true)
	_borrow_kit(root,STONE_BASE,Vector3(0,0,0),Vector3(1.42,1.02,.84),_mat.stone)
	_box(root,Vector3.UP*0.36,Vector3(1.12,0.1,0.72),trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.32,0.51,-0.032),Vector3(0.34,0.27,0.52),patina)
		_sphere(root,Vector3(sign*0.26,0.88,0),Vector3(0.35,0.7,0.36),patina)
		_torus(root,Vector3(sign*0.26,0.86,-0.14),0.15,0.025,trim)
	_cyl(root,Vector3(0,1.26,0),0.44,0.62,0.60,patina,12)
	for i:int in range(9):
		var a:=PI*0.18+float(i)*TAU/9.0
		var plate:=_box(root,Vector3(cos(a)*0.47,1.24,sin(a)*0.41),Vector3(0.25,0.48,0.065),trim)
		plate.rotation.y=-a+PI/2.0
	_sphere(root,Vector3(0,1.82,0),Vector3(0.90,1.02,0.62),patina)
	_sphere(root,Vector3(0,1.88,-0.31),Vector3(0.6,0.64,0.12),trim)
	_torus(root,Vector3(0,1.87,-0.39),0.28,0.032,patina)
	_sphere(root,Vector3(0,1.86,-0.45),Vector3.ONE*0.18,trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.55,2.0,0),Vector3(0.52,0.40,0.56),trim)
		_sphere(root,Vector3(sign*0.65,1.70,-0.04),Vector3(0.34,0.59,0.36),patina)
		var fore:=_sphere(root,Vector3(sign*0.58,1.45,-0.29),Vector3(0.34,0.56,0.34),trim);fore.rotation.z=-sign*0.52
		_sphere(root,Vector3(sign*0.43,1.36,-0.43),Vector3.ONE*0.27,patina)
	_sphere(root,Vector3(0,2.48,0),Vector3(0.57,0.64,0.53),patina)
	_sphere(root,Vector3(0,2.40,-0.30),Vector3(0.4,0.22,0.28),trim)
	_sphere(root,Vector3(0,2.74,0),Vector3(0.61,0.32,0.57),trim)
	for sign:int in [-1,1]:
		_sphere(root,Vector3(sign*0.15,2.52,-0.23),Vector3(0.20,0.095,0.14),trim)
		_link(root,Vector3(sign*0.22,2.76,0),Vector3(sign*0.42,2.96,0.02),0.09,trim)
		_link(root,Vector3(sign*0.42,2.96,0.02),Vector3(sign*0.54,3.17,-0.05),0.055,patina)
	# Stone ceremonial staff with carved finial, not combat equipment.
	_link(root,Vector3(-0.70,0.38,-0.47),Vector3(-0.70,3.12,-0.47),0.057,trim)
	_torus(root,Vector3(-0.70,3.18,-0.47),0.19,0.045,trim)
	_sphere(root,Vector3(-0.70,3.18,-0.47),Vector3.ONE*0.2,patina)

func _build_architecture()->void:
	_temple(Vector3(-7.8,0,26.5),12.0,CLIFF)
	_temple(Vector3(7.8,0,26.5),12.0,CLIFF)
	_temple(Vector3(0,0,28.3),13.5,GATE)
	# Four stone guardian relief sculptures, original non-character art.
	for p:Vector3 in [Vector3(-5.2,0,27),Vector3(-10,0,26),Vector3(5.2,0,27),Vector3(10,0,26)]:
		_guardian(p)
	# Actual shrine threshold walls leave the central doorway as sole path.
	for sign:int in [-1,1]:
		_box(self,Vector3(sign*6.3,1.6,28.5),Vector3(9.4,3.2,0.5),_mat.rock,true)
	for i:int in range(13):
		var x:=-18.0+i*3.0
		var p:=Vector3(x,5.7+absf(x)*0.035,25)
		_lantern(p,i)
		if i<12:_link(self,p+Vector3.UP*1.05,p+Vector3(3,1.05,0),0.025,_mat.dark)
	# Gold paper talismans carry abstract geometric engravings, not fake Chinese text.
	for i:int in range(15):
		var x:=-15.0+2.1*i;var p:=Vector3(x,9.2+0.025*x*x,8.5)
		var plaque:=_box(self,p,Vector3(0.49,1.55,0.025),_mat.paper);plaque.rotation.z=0.08*sin(i*2.0)
		for j:int in range(5):
			_box(self,p+Vector3(0,0.55-j*0.25,-0.02),Vector3(0.30,0.025,0.015),_mat.ink)
			_box(self,p+Vector3(0.095*sin(j*1.8),0.50-j*0.25,-0.024),Vector3(0.035,0.15,0.016),_mat.ink)
		if i<14:_link(self,p+Vector3.UP*0.80,Vector3(x+2.1,10.0+0.025*(x+2.1)*(x+2.1),8.5),0.035,_mat.dark)

func _relief_tube(parent:Node3D,points:Array[Vector3],radius:float,mat:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array[Array]=[]
	for i:int in range(points.size()):
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var axis:=Vector3(-tangent.y,tangent.x,0).normalized();var depth:=tangent.cross(axis).normalized()
		var row:Array[Vector3]=[]
		var taper:=lerpf(0.35,1.0,minf(float(i)/4.0,1.0))
		for j:int in range(8):
			var a:=float(j)*TAU/8.0
			row.append(points[i]+radius*taper*(axis*cos(a)+depth*sin(a)))
		rows.append(row)
	for i:int in range(rows.size()-1):
		for j:int in range(8):
			var k:=(j+1)%8
			for v:Vector3 in [rows[i][j],rows[i+1][k],rows[i+1][j],rows[i][j],rows[i][k],rows[i+1][k]]:
				st.set_uv(Vector2(v.x,v.y));st.add_vertex(v)
	st.generate_normals();_mesh(parent,st.commit(),Vector3.ZERO,mat)

func _dragon_relief(parent:Node3D,r:float,side_:float,depth_:float)->void:
	# Mirror-surround dragon in raised hammered bronze: winding scaled body,
	# tapered tail, curled crest, articulated claw relief and whisker spirals.
	var path:Array[Vector3]=[]
	for i:int in range(48):
		var t:=float(i)/47.0
		var a:=lerpf(-1.30,1.32,t)
		var rr:=r*(1.04+0.10*sin(t*TAU*2.2))
		path.append(Vector3(side_*cos(a)*rr,sin(a)*rr,depth_))
	_relief_tube(parent,path,r*0.067,_mat.gold)
	for j:int in range(4,45,3):
		var p:=path[j]
		var n:=_sphere(parent,p+Vector3(0,0,signf(depth_)*r*.045),Vector3(r*.106,r*.071,r*.045),_mat.bronze)
		n.rotation.z=atan2(path[j+1].y-path[j-1].y,path[j+1].x-path[j-1].x)
	for i:int in [16,30]:
		var p:=path[i];var points:Array[Vector3]=[p,p+Vector3(side_*r*.08,-r*.11,depth_*.12),p+Vector3(side_*r*.16,-r*.06,depth_*.16)]
		_relief_tube(parent,points,r*.035,_mat.gold)
		for claw:int in range(3):
			_relief_tube(parent,[points[-1],points[-1]+Vector3(side_*r*.10,-r*.10+claw*r*.055,0)],r*.018,_mat.bronze)
	var head:=path[-1]
	_sphere(parent,head,Vector3(r*.23,r*.20,r*.15),_mat.gold)
	_sphere(parent,head+Vector3(-side_*r*.13,-r*.024,0),Vector3(r*.18,r*.09,r*.11),_mat.gold)
	_sphere(parent,head+Vector3(-side_*r*.054,r*.034,signf(depth_)*r*.082),Vector3.ONE*r*.045,_mat.dark)
	for j:int in range(2):
		var points:Array[Vector3]=[]
		for i:int in range(10):
			var t:=float(i)/9.0
			points.append(head+Vector3(-side_*r*(.1+t*.16),r*(.10+j*.03+t*.09+sin(t*PI)*.05),0))
		_relief_tube(parent,points,r*.023,_mat.gold)
	var whisker:Array[Vector3]=[]
	for i:int in range(18):
		var t:=float(i)/17.0
		whisker.append(head+Vector3(-side_*r*(.14+t*.21),r*(-.024-sin(t*TAU)*.045),signf(depth_)*r*.04))
	_relief_tube(parent,whisker,r*.014,_mat.bronze)

func _ornate_mirror(parent:Node3D,r:float,color:Color)->void:
	# Sculpted metal wreath, relief bosses and petals around a convex silver face.
	_torus(parent,Vector3.ZERO,r,0.115,_mat.bronze)
	_torus(parent,Vector3(0,0,0.095),r*0.91,0.045,_mat.gold)
	_torus(parent,Vector3(0,0,-0.095),r*0.91,0.045,_mat.gold)
	_torus(parent,Vector3.ZERO,r*1.13,0.045,_mat.gold)
	for i:int in range(16):
		var a:=float(i)*TAU/16.0;var radial:=Vector3(cos(a),sin(a),0)
		var petal:=_sphere(parent,radial*r*1.025,Vector3(0.19,0.36,0.22),_mat.gold)
		petal.rotation.z=a-PI/2.0
		_sphere(parent,radial*r*1.16,Vector3.ONE*0.115,_mat.bronze)
	var face:=_sphere(parent,Vector3.ZERO,Vector3(r*1.72,r*1.72,0.13),_mat.glass)
	var rim:=_material(color,0.65,0.25,0.25)
	_torus(parent,Vector3(0,0,0.13),r*0.83,0.035,rim)
	for sign:int in [-1,1]:
		var crown:=_sphere(parent,Vector3(0,sign*r*1.2,0.0),Vector3(0.28,0.48,0.18),_mat.gold)
		crown.rotation.z=sign*PI/4.0
	for face_sign:float in [-1.0,1.0]:
		# Double-sided bronze relief remains visible when the real mirror rotates.
		for side_:float in [-1.0,1.0]:
			_dragon_relief(parent,r,side_,face_sign*r*.105)
		_torus(parent,Vector3(0,0,face_sign*r*.09),r*.965,r*.025,_mat.gold)
		for i:int in range(24):
			var a:=float(i)*TAU/24.0
			var p:=Vector3(cos(a)*r*.94,sin(a)*r*.94,face_sign*r*.14)
			var rune:=_box(parent,p,Vector3(r*.045,r*.11,r*.018),_mat.dark)
			rune.rotation.z=a-PI/2.0
		# Ring medallions and cloud tracery, no invented written characters.
		for sign_:float in [-1.0,1.0]:
			var p:=Vector3(0,sign_*r*1.13,face_sign*r*.10)
			_torus(parent,p,r*.16,r*.035,_mat.gold)
			_sphere(parent,p,Vector3(r*.22,r*.22,r*.07),_mat.bronze)
			for i:int in range(3):
				_torus(parent,p+Vector3((i-1)*r*.12,sign_*r*.14,0),r*.074,r*.018,_mat.gold)
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_optics()->void:
	for i:int in range(MIRROR_POS.size()):
		var pos:=MIRROR_POS[i];var r:=1.40 if i==0 else 0.93
		var base:=Vector3(pos.x,0,pos.z)
		_cyl(self,base+Vector3.UP*0.12,1.07,1.18,0.24,_mat.rock,8)
		_cyl(self,base+Vector3.UP*0.28,0.94,1.05,0.12,_mat.bronze,8)
		_cyl(self,base+Vector3.UP*0.65,0.28,0.52,0.62,_mat.bronze,16)
		_torus(self,base+Vector3.UP*0.43,0.36,0.06,_mat.gold).rotation.x=0.0
		# Collision on pedestal only, not a hidden wall across the chamber.
		var pedestal:=CylinderShape3D.new();pedestal.radius=0.85;pedestal.height=0.48;_shape(self,pedestal,base+Vector3.UP*0.24)
		var rotor:=Node3D.new();add_child(rotor);rotor.position=pos;rotor.rotation.y=float(_angles[i])*PI/4.0
		_ornate_mirror(rotor,r,GOLD if i<2 else VIOLET)
		var plate:=BoxShape3D.new();plate.size=Vector3(r*1.62,r*1.62,0.035)
		var body:=_shape(rotor,plate,Vector3.ZERO,OPTICS_MASK)
		body.set_meta("mirror_index",i);_mirrors.append(rotor);_plates.append(body)
	for i:int in range(2):
		var p:=SOURCES[i]
		_cyl(self,Vector3(p.x,0.55,p.z),0.55,0.78,1.1,_mat.bronze,8)
		_cyl(self,Vector3(p.x,1.43,p.z),0.34,0.42,0.75,_mat.gold,16)
		_sphere(self,p,Vector3.ONE*0.57,_mat.gold_glow if i==0 else _mat.violet_glow)
		_light(self,p,GOLD if i==0 else VIOLET,1.0,5.5)
		p=RECEIVERS[i]
		var receiver:=Node3D.new();add_child(receiver);receiver.position=p;receiver.rotation.y=PI/2.0
		_ornate_mirror(receiver,0.82,GOLD if i==0 else VIOLET)
		_cyl(self,Vector3(p.x,0.68,p.z),0.42,0.65,1.36,_mat.bronze,8)
		var target:=BoxShape3D.new();target.size=Vector3(1.55,1.55,0.08)
		var body:=_shape(receiver,target,Vector3.ZERO,OPTICS_MASK)
		body.set_meta("receiver_index",i);_receivers.append(body)
		_light(receiver,Vector3(0,0,0),GOLD if i==0 else VIOLET,0.3,3.0)
	# Gold and violet seals outside the real locked portcullis.
	_door=StaticBody3D.new();_door.collision_layer=GEOM_MASK;_door.collision_mask=0;add_child(_door);_door.position=Vector3(0,0,28.5)
	var lock_shape:=BoxShape3D.new();lock_shape.size=Vector3(3.25,3.15,0.30)
	var lock_c:=CollisionShape3D.new();lock_c.shape=lock_shape;lock_c.position.y=1.575;_door.add_child(lock_c)
	for i:int in range(8):
		var x:=-1.47+float(i)*0.42
		_box(_door,Vector3(x,1.60,0),Vector3(0.13,3.2,0.17),_mat.dark)
		_cyl(_door,Vector3(x,0.16,0),0.16,0.05,0.32,_mat.bronze,8)
	for y:float in [0.50,1.70,2.75]:_box(_door,Vector3(0,y,0),Vector3(3.24,0.18,0.23),_mat.bronze)
	_sphere(_door,Vector3(-0.48,2.04,-0.18),Vector3.ONE*0.37,_mat.gold_glow)
	_sphere(_door,Vector3(0.48,2.04,-0.18),Vector3.ONE*0.37,_mat.violet_glow)
	# Real collectible is an original modeled optical tool, not an assigned Doc recipe.
	_cyl(self,Vector3(0,0.28,31.1),0.7,0.85,0.56,_mat.rock,8)
	_tool=Node3D.new();add_child(_tool);_tool.position=Vector3(0,0.99,31.1)
	_tool.rotation.x=-0.32
	_torus(_tool,Vector3.ZERO,0.34,0.055,_mat.gold)
	_sphere(_tool,Vector3.ZERO,Vector3(0.58,0.58,0.06),_mat.glass)
	_cyl(_tool,Vector3(0,-0.50,0),0.07,0.085,0.40,_mat.bronze,12)
	_sphere(_tool,Vector3(0,-0.72,0),Vector3.ONE*0.14,_mat.gold)
	_light(self,Vector3(0,1.7,31.1),GOLD,1.25,5.0)

func _draw_segment(a:Vector3,b:Vector3,index:int)->void:
	if a.distance_to(b)<0.02:return
	var m:Material=_mat.gold_ray if index==0 else _mat.violet_ray
	var n:=_link(self,to_local(a),to_local(b),0.032,m);_beams.append(n)
	# Layered transparent halo with soft falloff, actual geometric beam segment.
	var halo:=_material(GOLD if index==0 else VIOLET,0.0,0.3,1.6)
	halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;halo.albedo_color.a=0.08;halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var airy:=_link(self,to_local(a),to_local(b),0.14,halo);_beams.append(airy)

func _trace()->void:
	for beam:MeshInstance3D in _beams:beam.queue_free()
	_beams.clear()
	for idx:int in range(2):
		_lit[idx]=false
		var origin:=to_global(SOURCES[idx]);var direction:=(global_basis*Vector3.RIGHT).normalized()*(1.0 if idx==0 else -1.0)
		var visited:Array[RID]=[]
		for bounce:int in range(5):
			var end:=origin+direction*32.0
			var query:=PhysicsRayQueryParameters3D.create(origin,end,OPTICS_MASK|GEOM_MASK,visited)
			var hit:=get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty():
				_draw_segment(origin,origin+direction*7.0,idx);break
			var point:Vector3=hit.position;_draw_segment(origin,point,idx)
			var collider:=hit.collider as StaticBody3D
			if collider==null:break
			if collider.has_meta("receiver_index"):
				_lit[idx]=int(collider.get_meta("receiver_index"))==idx and bounce>=2
				break
			if not collider.has_meta("mirror_index"):break
			visited.append(collider.get_rid())
			var mirror_index:=int(collider.get_meta("mirror_index"))
			var normal:=_mirrors[mirror_index].global_basis.z.normalized()
			direction=direction.bounce(normal).normalized()
			origin=point+direction*0.07
	if _lit[0] and _lit[1] and not _open:
		_open=true

## Release ownership only on authenticated controller exit. Re-entry rebuilds
## the unsolved optics; permanent progress belongs to campaign ledger, not here.
func end(seat:int)->bool:
	if _owner!=seat or seat==0:return false
	_owner=0;_finished=false;_open=false;_last_actor_id=0;_last_interact_t=-INF
	_angles=[1,0,3,0];_lit=[false,false]
	for i:int in range(_mirrors.size()):_mirrors[i].rotation.y=float(_angles[i])*PI/4.0
	_door.position.y=0.0;_tool.show();_trace_dirty=3
	return true

## Controller may recover an authenticated, active interior owner after a
## deliberate leap over a railing: no checkpoint rewrite / receipt.
func fall_recovery_position(seat:int,actor:Node3D)->Variant:
	if _owner==0 or seat!=_owner or not is_instance_valid(actor) or not actor.is_inside_tree():return null
	if actor.get_world_3d()!=get_world_3d():return null
	var p:=to_local(actor.global_position)
	if absf(p.x)>26.0 or p.z < -10.0 or p.z>40.0 or p.y>=-2.0:return null
	return entry_position()+Vector3.UP*0.06

## Preserve exact visual triangles while reducing procedural draw calls.
## Batches are scoped by spatial tile, material/vertex layout and moving pivot.
## Collision nodes and borrowed donor masters are never changed or re-authored.
func _batch_static_visuals()->void:
	var groups:Dictionary={}
	var count_before:int=0
	var triangles_before:int=0
	for node:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		count_before+=1
		for surf:int in range(node.mesh.get_surface_count()):
			var arrays:=node.mesh.surface_get_arrays(surf)
			triangles_before+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
		if node.get_child_count()!=0 or node.mesh.get_surface_count()!=1 or node.material_override==null:continue
		if node.material_override is ShaderMaterial:continue
		var owner_:Node3D=self
		for rotor:Node3D in _mirrors:
			if rotor.is_ancestor_of(node):owner_=rotor;break
		if _door.is_ancestor_of(node):owner_=_door
		elif _tool.is_ancestor_of(node):owner_=_tool
		var layout:=node.mesh.surface_get_arrays(0)
		var bits:int=0
		for j:int in range(layout.size()):
			if layout[j]!=null and layout[j].size()>0:bits|=1<<j
		var cell:=Vector2i.ZERO
		if owner_==self:
			var p:=to_local(node.global_position)
			cell=Vector2i(floori(p.x/8.0),floori(p.z/8.0))
		var key:="%s:%s:%s:%s:%s"%[owner_.get_instance_id(),node.material_override.get_instance_id(),bits,node.cast_shadow,cell]
		if not groups.has(key):groups[key]={"owner":owner_,"mat":node.material_override,"shadow":node.cast_shadow,"nodes":[]}
		groups[key].nodes.append(node)
	for row:Dictionary in groups.values():
		var nodes:Array=row.nodes
		if nodes.size()<2:continue
		var owner_:Node3D=row.owner
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for node:MeshInstance3D in nodes:
			st.append_from(node.mesh,0,owner_.global_transform.affine_inverse()*node.global_transform)
		var mesh:=st.commit()
		if mesh==null or mesh.get_surface_count()==0:continue
		var combined:=_mesh(owner_,mesh,Vector3.ZERO,row.mat)
		combined.cast_shadow=row.shadow
		for node:MeshInstance3D in nodes:
			node.get_parent().remove_child(node);node.queue_free()
	var count_after:int=0;var triangles_after:int=0
	for node:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		count_after+=1
		for surf:int in range(node.mesh.get_surface_count()):
			var arrays:=node.mesh.surface_get_arrays(surf)
			triangles_after+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
	visual_batch_stats={"instances_before":count_before,"instances_after":count_after,"triangles_before":triangles_before,"triangles_after":triangles_after}
