extends Node3D
## Independent interior with authored optics and host-owned visit state.
## No campaign recipe or unlock is granted; receipt is for controller review.
signal dungeon_finished(seat:int, receipt:String)
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const CLIFF=preload("res://assets/models/kit/cliff_gate.glb")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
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

func _ready()->void:
	_make_materials()
	_build_cavern()
	_build_platforms()
	_build_architecture()
	_build_optics()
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
	for row:Array in [["bronze",Color("#806044"),0.78,0.37],["gold",Color("#d4a451"),0.82,0.3],["dark",Color("#322819"),0.28,0.66],["jade",Color("#34524b"),0.12,0.81],["wood",Color("#49382b"),0.03,0.8],["stone",Color("#59525a"),0.05,0.87],["glass",Color("#b9c9d1"),0.78,0.13],["paper",Color("#c79b49"),0.0,0.9],["ink",Color("#8c372d"),0.0,0.9]]:
		_mat[row[0]]=_material(row[1],row[2],row[3])
	var rock:=_material(Color("#6c6667"));rock.albedo_texture=ROCK;rock.normal_enabled=true;rock.normal_texture=ROCK_N;rock.uv1_triplanar=true;rock.uv1_scale=Vector3.ONE*0.38
	_mat.rock=rock
	for name_:String in ["stone","jade","wood","bronze"]:
		var surface:StandardMaterial3D=_mat[name_]
		surface.normal_enabled=true;surface.normal_texture=ROCK_N
		surface.normal_scale=0.35 if name_=="bronze" else 0.72
		surface.uv1_triplanar=true;surface.uv1_scale=Vector3.ONE*(1.8 if name_=="bronze" else 0.95)
		if name_=="stone" or name_=="jade":surface.albedo_texture=ROCK
	_mat.ember=_material(Color("#ff9a36"),0.0,0.66,1.6)
	_mat.lava=_material(Color("#783569"),0.0,0.68,0.65)
	_mat.gold_ray=_material(GOLD,0.0,0.2,3.5)
	_mat.violet_ray=_material(VIOLET,0.0,0.2,3.5)
	_mat.gold_glow=_material(GOLD,0.0,0.45,1.3)
	_mat.violet_glow=_material(VIOLET,0.0,0.45,1.3)

func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,m:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;parent.add_child(n);n.position=pos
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
			_link(self,p+Vector3.UP*0.69,(p+q)/2.0+Vector3.UP*0.54,0.035,_mat.dark)
			_link(self,(p+q)/2.0+Vector3.UP*0.54,q+Vector3.UP*0.69,0.035,_mat.dark)
	# Discrete rail collision prevents falling without blocking the bridge span.
	var hull:=BoxShape3D.new();hull.size=Vector3(0.13,0.80,delta.length())
	var rail_body:=_shape(self,hull,(a+b)/2.0+Vector3.UP*0.40);rail_body.rotation.y=atan2(delta.x,delta.z)

func _link(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->MeshInstance3D:
	var d:=b-a
	var n:=_cyl(parent,(a+b)/2.0,r,r,d.length(),m,12)
	n.basis=Basis(Quaternion(Vector3.UP,d.normalized()))
	return n

func _island(center:Vector3,size:Vector2)->void:
	_box(self,center+Vector3.DOWN*0.23,Vector3(size.x,0.46,size.y),_mat.rock,true)
	# Irregular lip and deep layered rock strata conceal the support slab.
	for i:int in range(16):
		var angle:=float(i)*TAU/16.0
		var p:=center+Vector3(cos(angle)*size.x*0.47,-2.6,sin(angle)*size.y*0.47)
		var n:=_cyl(self,p,0.82,1.35,4.6,_mat.rock,7);n.rotation=Vector3(0.08*sin(angle*3),angle,0.12*cos(angle*5))
	for x:int in range(int(size.x)):
		for z:int in range(int(size.y)):
			var p:=center+Vector3(float(x)+0.5-size.x/2.0,-0.034,float(z)+0.5-size.y/2.0)
			_box(self,p,Vector3(0.975,0.065,0.975),_mat.stone)
	_box(self,center+Vector3.DOWN*4.5,Vector3(size.x*0.75,8.0,size.y*0.75),_mat.rock)

func _bridge(a:Vector3,b:Vector3,width:float,wood:bool=false)->void:
	var d:=b-a;var along:=d.normalized();var side:=Vector3(-along.z,0,along.x)
	var root:=Node3D.new();add_child(root);root.position=(a+b)/2.0;root.rotation.y=atan2(d.x,d.z)
	_box(root,Vector3(0,-0.17,0),Vector3(width,0.34,d.length()+0.10),_mat.wood if wood else _mat.jade,true)
	var n:=maxi(1,ceili(d.length()/0.7))
	for i:int in range(n):
		var z:=-d.length()/2.0+(i+0.5)*d.length()/n
		_box(root,Vector3(0,-0.035,z),Vector3(width,0.07,d.length()/n-0.025),_mat.wood if wood else _mat.stone)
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
	var glow:=ShaderMaterial.new()
	var shader:=Shader.new();shader.code="""shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 q=UV*vec2(12.0,18.0);float s=sin(q.x*2.8+sin(q.y*1.2+TIME*0.32)*1.8+sin(q.y*0.9-TIME*0.45));
	float v=pow(0.5+0.5*s,6.0);
	ALBEDO=mix(vec3(0.26,0.08,0.35),vec3(1.0,0.58,0.18),v);
	EMISSION=ALBEDO*0.8;
}""";glow.shader=shader;flow.material_override=glow
	# Catch-plane recovery handled by controller or physics below. No automatic completion.
	_box(self,Vector3(0,-6.0,15),Vector3(48,0.5,43),_mat.rock,true)
	for p:Vector3 in [Vector3(-9,-2,7),Vector3(9,-2,8),Vector3(-10,-2,22),Vector3(13,-2,20)]:
		_light(self,p,Color("#e89348"),2.2,11.0)
	_light(self,Vector3(0,10,17),Color("#8eabd5"),2.6,32.0)
	_light(self,Vector3(0,4,2),Color("#c9a470"),0.9,11.0)

func _light(parent:Node3D,pos:Vector3,color:Color,energy:float,r:float)->void:
	var light:=OmniLight3D.new();light.light_color=color;light.light_energy=energy;light.omni_range=r;light.shadow_enabled=false;parent.add_child(light);light.position=pos

func _lantern(p:Vector3,index:int)->void:
	_link(self,p+Vector3.UP*0.4,p+Vector3.UP*1.1,0.025,_mat.dark)
	var glow:Material=_mat.ember if index%3!=0 else _mat.violet_glow
	_sphere(self,p,Vector3(0.58,0.73,0.58),glow)
	for i:int in range(8):
		var a:=i*TAU/8.0
		_link(self,p+Vector3(cos(a)*0.1,-0.35,sin(a)*0.1),p+Vector3(cos(a)*0.29,0,sin(a)*0.29),0.018,_mat.gold)
		_link(self,p+Vector3(cos(a)*0.29,0,sin(a)*0.29),p+Vector3(cos(a)*0.1,0.35,sin(a)*0.1),0.018,_mat.gold)
	_cyl(self,p+Vector3.DOWN*0.48,0.1,0.045,0.20,_mat.gold)

func _temple(pos:Vector3,scale_:float,scene:PackedScene)->void:
	var n:Node3D=scene.instantiate();add_child(n);n.position=pos;n.scale=Vector3.ONE*scale_
	# Donor curved roof and textured timber; no donor collisions in passage.
	for sign:int in [-1,1]:
		_box(self,pos+Vector3(sign*2.3,0.4,0),Vector3(1.25,0.8,1.8),_mat.rock,true)

func _guardian(pos:Vector3)->void:
	var root:=Node3D.new();add_child(root);root.position=pos
	var patina:Material=_mat.stone
	var trim:Material=_mat.bronze
	_box(root,Vector3.UP*0.16,Vector3(1.35,0.32,0.86),_mat.rock,true)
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
