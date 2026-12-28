extends Node3D
## Isolated dungeon; controller owns visit, seat identity and eventual reward.
signal dungeon_finished(seat:int, receipt:String)
const RECEIPT:="cauldron_reincarnation_bell_preview"
const BELL=preload("res://assets/models/kit/bell_post.glb")
const BRIDGE=preload("res://assets/models/kit/bridge_stone.glb")
const LANTERN=preload("res://assets/models/kit/lantern_post.glb")
const ROCK=preload("res://assets/textures/painted/rock.png")
const ROCK_N=preload("res://assets/textures/painted/rock_n.png")
const STONE=preload("res://assets/textures/painted/cobbles.png")
const STONE_N=preload("res://assets/textures/painted/cobbles_n.png")
const GATE=preload("res://assets/models/kit/dock_gate.glb")
const BOULDERS=preload("res://assets/models/kit/boulders.glb")
const ROCKS:Array[PackedScene]=[
	preload("res://assets/models/kit/rocks_a.glb"),
	preload("res://assets/models/kit/rocks_b.glb"),
	preload("res://assets/models/kit/rocks_c.glb"),
	preload("res://assets/models/kit/rocks_d.glb")]
const PATH=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
const PATH_N=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
const PATH_R=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
const VESSEL=preload("res://assets/models/dungeons/reincarnation_cauldron.glb")
const TRIAL_BELL=preload("res://assets/models/dungeons/reincarnation_trial_bell.glb")
const DRAGON_RELIEF=preload("res://assets/models/dungeons/reincarnation_dragon_relief.glb")
const BOG_CAVE:Mesh=preload("res://assets/models/bog/cave_rock.res")
const OVERHANG:Mesh=preload("res://assets/models/lantern/overhang.res")
const STONE_BASE=preload("res://assets/models/kit/base_stone.glb")
const STONE_WALL=preload("res://assets/models/kit/wall_stone.glb")
const CLIFF_DIFF=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CLIFF_RELIEF=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const STONE_DIFF=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const CHIME=preload("res://assets/audio/bees/great_bell.ogg")
const FLOW=preload("res://assets/audio/bog/honey_pour_loop.ogg")
const BELL_POS:Array[Vector3]=[Vector3(-10.5,0,13),Vector3(10.5,0,13),Vector3(0,0,7)]
# Lowest bell is the largest; ring upward in physical pitch: large, medium, small.
const SEQUENCE:Array[int]=[1,2,0]
const PITCH:Array[float]=[1.38,0.73,1.0]
const SIZES:Array[float]=[2.6,4.0,3.3]
const MASK:=1
var _owner:int=0
var _step:int=0
var _opened:=false
var _finished:=false
var _gate:StaticBody3D
var _tool:Node3D
var _bells:Array[Node3D]=[]
var _tones:Array[AudioStreamPlayer3D]=[]
var _bell_tweens:Array[Tween]=[]
var _channels:Array[MeshInstance3D]=[]
var _indicators:Array[MeshInstance3D]=[]
var _last_actor:int=0
var _last_t:float=-INF
var _rock:StandardMaterial3D
var _stone:StandardMaterial3D
var _basin_rock:StandardMaterial3D
var _rock_dressing:Array[Node3D]=[]
var _bronze:StandardMaterial3D
var _gold:StandardMaterial3D
var _lit:StandardMaterial3D
var _dull:StandardMaterial3D
var _flow:ShaderMaterial
var _cliff:StandardMaterial3D
var _masonry:StandardMaterial3D
var _mist:ShaderMaterial
var _borrowed_rocks:Array[MeshInstance3D]=[]

func _ready()->void:
	_rock=_material(Color("#756b61"),0.0,0.92)
	_rock.albedo_texture=ROCK;_rock.normal_enabled=true;_rock.normal_texture=ROCK_N;_rock.uv1_triplanar=true;_rock.uv1_scale=Vector3.ONE*0.4
	_stone=_material(Color("#b4a28d"),0.0,0.9)
	_stone.albedo_texture=STONE;_stone.normal_enabled=true;_stone.normal_texture=STONE_N;_stone.uv1_triplanar=true;_stone.uv1_scale=Vector3.ONE*0.65
	_basin_rock=_material(Color("#5a4b39"),0.0,0.83)
	_basin_rock.albedo_texture=PATH;_basin_rock.normal_enabled=true;_basin_rock.normal_texture=PATH_N;_basin_rock.roughness_texture=PATH_R;_basin_rock.uv1_triplanar=true;_basin_rock.uv1_scale=Vector3.ONE*0.48
	_bronze=_material(Color("#7b5330"),0.8,0.53)
	_gold=_material(Color("#bd8d38"),0.83,0.38)
	_lit=_material(Color("#ffbb46"),0.15,0.32,2.0)
	_dull=_material(Color("#51402d"),0.42,0.8)
	_make_stone_donors()
	_make_flow()
	_build()

func begin(seat:int)->bool:
	if _owner!=0 or seat<1 or seat>5:return false
	_owner=seat
	return true

func entry_position()->Vector3:return $EntryMarker.global_position
func exit_position()->Vector3:return $ExitGate.global_position

func interact(seat:int, actor:Node3D)->String:
	if _owner!=seat or not is_instance_valid(actor) or not actor is CharacterBody3D or not actor.is_inside_tree() or not actor.is_on_floor() or actor.get_world_3d()!=get_world_3d() or _finished:return ""
	if "last_interact_t" in actor:
		var t:=float(actor.last_interact_t)
		if not is_finite(t) or (_last_actor==actor.get_instance_id() and t<=_last_t):return ""
		_last_actor=actor.get_instance_id();_last_t=t
	var p:=to_local(actor.global_position)
	if absf(p.y)>0.75:return ""
	if _opened:
		if _gate.position.y>=4.1 and Vector2(p.x,p.z-27.0).length()<1.9 and _visible(actor,to_global(Vector3(0,1.4,27))):
			_finished=true;_tool.hide();dungeon_finished.emit(seat,RECEIPT);return RECEIPT
		return ""
	for i:int in range(BELL_POS.size()):
		var q:=BELL_POS[i]
		if Vector2(p.x-q.x,p.z-q.z).length()>2.15 or not _visible(actor,to_global(q+Vector3.UP*1.0)):continue
		_ring(i)
		return "bell_rung"
	return ""

func _visible(actor:CharacterBody3D, dest:Vector3)->bool:
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*0.7,dest,MASK,[actor.get_rid()]))
	return hit.is_empty() or hit.position.distance_to(dest)<0.55

func _ring(index:int)->void:
	if DisplayServer.get_name()!="headless":_tones[index].play()
	var bell:=_bells[index]
	if is_instance_valid(_bell_tweens[index]):_bell_tweens[index].kill()
	var tween:=create_tween();_bell_tweens[index]=tween;tween.tween_property(bell,"rotation:z",0.09,0.13);tween.tween_property(bell,"rotation:z",-0.055,0.2);tween.tween_property(bell,"rotation:z",0.0,0.3)
	if index==SEQUENCE[_step]:_step+=1
	else:_step=1 if index==SEQUENCE[0] else 0
	for i:int in range(3):
		_channels[i].visible=i<_step
		_indicators[i].material_override=_lit if i<_step else _dull
	if _step==3:_opened=true

func _physics_process(delta:float)->void:
	if _opened and is_instance_valid(_gate):_gate.position.y=move_toward(_gate.position.y,4.5,delta*2.1)

func _material(c:Color,metal:float,rough:float,emission:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough
	if emission>0:m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=emission
	return m

func _mesh(m:Mesh,p:Vector3,mat:Material,parent:Node3D=self)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=m;n.material_override=mat;parent.add_child(n);n.position=p
	if mat==_flow:n.name="GoldenFlow"
	return n

func _solid(shape:Shape3D,p:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new();b.collision_layer=MASK;b.collision_mask=0
	var c:=CollisionShape3D.new();c.shape=shape;b.add_child(c);add_child(b);b.position=p;return b

func _box(p:Vector3,s:Vector3,mat:Material,collide:bool=true)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=s;var n:=_mesh(m,p,mat)
	if collide:
		var sh:=BoxShape3D.new();sh.size=s;_solid(sh,p)
	return n

func _disk(p:Vector3,r:float,h:float,mat:Material,collide:bool=true)->MeshInstance3D:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=h;m.radial_segments=80
	var n:=_mesh(m,p,mat)
	if collide:
		var sh:=CylinderShape3D.new();sh.radius=r;sh.height=h;_solid(sh,p)
	return n

func _asset(scene:PackedScene,p:Vector3,s:Vector3,ry:float=0.0)->Node3D:
	var n:=scene.instantiate() as Node3D;add_child(n);n.position=p;n.scale=s;n.rotation.y=ry;return n

func _rock_fit(scene:PackedScene,p:Vector3,dimensions:Vector3,ry:float)->Node3D:
	var n:=scene.instantiate() as Node3D;add_child(n)
	var bounds:=AABB();var first:=true
	for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var a:=n.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		bounds=a if first else bounds.merge(a);first=false
	n.scale=dimensions/bounds.size.max(Vector3.ONE*0.001);n.position=p;n.rotation.y=ry
	return n

func _point(p:Vector3,c:Color,energy:float,r:float)->void:
	var l:=OmniLight3D.new();l.light_color=c;l.light_energy=energy;l.omni_range=r;l.shadow_enabled=false;add_child(l);l.position=p

func _make_stone_donors()->void:
	var image:=CLIFF_RELIEF.get_image()
	if image.is_compressed():image.decompress()
	var normal:=Image.create_empty(image.get_width(),image.get_height(),false,Image.FORMAT_RGB8)
	var rough:=Image.create_empty(image.get_width(),image.get_height(),false,Image.FORMAT_L8)
	for y:int in range(image.get_height()):
		for x:int in range(image.get_width()):
			var c:=image.get_pixel(x,y);var nx:=c.r*2.-1.;var ny:=c.g*2.-1.
			normal.set_pixel(x,y,Color(c.r,c.g,sqrt(maxf(0.0,1.-nx*nx-ny*ny))*0.5+0.5))
			rough.set_pixel(x,y,Color(c.b,c.b,c.b))
	normal.generate_mipmaps();rough.generate_mipmaps()
	_cliff=_material(Color("#484344"),0.0,0.96);_cliff.albedo_texture=CLIFF_DIFF;_cliff.normal_enabled=true;_cliff.normal_texture=ImageTexture.create_from_image(normal);_cliff.roughness_texture=ImageTexture.create_from_image(rough);_cliff.uv1_triplanar=true;_cliff.uv1_scale=Vector3.ONE*0.38;_cliff.cull_mode=BaseMaterial3D.CULL_DISABLED
	_masonry=_material(Color("#84725b"),0.0,0.83);_masonry.albedo_texture=STONE_DIFF;_masonry.normal_enabled=true;_masonry.normal_texture=STONE_NORMAL;_masonry.uv1_triplanar=true;_masonry.uv1_scale=Vector3.ONE*0.72
	_mist=ShaderMaterial.new()
	var m:=Shader.new();m.code="""shader_type spatial;
	render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
	void fragment(){
	vec2 q=UV*2.-1.;
	float f=max(0.,1.-dot(q,q));
	float wisps=sin(UV.y*13.+UV.x*5.-TIME*1.4)*.22+.78;
	ALBEDO=vec3(1.,.65,.24);ALPHA=pow(f,2.7)*wisps*.13;
	}"""
	_mist.shader=m

func _make_flow()->void:
	var sh:=Shader.new();sh.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform float speed=0.85;
	varying vec3 world_pos;
	void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
	void fragment(){
	vec2 q=(world_pos.xz+vec2(0.,world_pos.y*.48))*.54;
	float t=TIME*speed;
	q+=vec2(sin(q.y*1.7-t*.54),cos(q.x*1.4+t*.63))*.65;
	float w=sin(q.x*5.+sin(q.y*4.2+t)*1.7-t*2.0);
	float v=sin(q.y*6.1+sin(q.x*4.5-t)*2.4);
	float ridges=pow(clamp((w+v)*.25+.5,0.,1.),5.);
	float thin=pow(clamp(sin((q.x+q.y)*16.+t*.7)*.5+.5,0.,1.),7.)*.16;
	float grain=sin(q.x*37.+q.y*21.)*sin(q.y*31.-q.x*17.);
	float f=clamp(ridges*.75+thin+grain*.025,0.,1.);
	ALBEDO=mix(vec3(.31,.079,.004),vec3(1.,.63,.13),f);
	EMISSION=ALBEDO*(.55+f*2.7);ROUGHNESS=.30+f*.13;METALLIC=.22;
	}"""
	_flow=ShaderMaterial.new();_flow.shader=sh

func _liquid_ribbon(points:Array[Vector3],widths:Array[float])->MeshInstance3D:
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in range(points.size()-1):
		var a:=points[i];var b:=points[i+1]
		var axis:=Vector3.UP.cross(b-a).normalized()
		if axis.length()<0.05:axis=Vector3.RIGHT
		var q:Array[Vector3]=[a-axis*widths[i]*.5,a+axis*widths[i]*.5,b+axis*widths[i+1]*.5,b-axis*widths[i+1]*.5]
		for k:int in [0,2,1,0,3,2]:
			surf.set_uv(Vector2(float(k==1 or k==2),float(i)/float(points.size()-1)+(.04 if k>=2 else 0.0)));surf.add_vertex(q[k])
	surf.generate_normals();return _mesh(surf.commit(),Vector3.ZERO,_flow)

func _gold_basin()->void:
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Irregular elliptical outline; submerged physical floor remains unchanged.
	for i:int in range(96):
		var a:=float(i)*TAU/96.;var b:=float(i+1)*TAU/96.
		var ra:=1.+.025*sin(a*7.)+.018*cos(a*13.)
		var rb:=1.+.025*sin(b*7.)+.018*cos(b*13.)
		for v:Vector3 in [Vector3(0,-2.02,13.),Vector3(cos(b)*16.0*rb,-2.02,13.+sin(b)*17.0*rb),Vector3(cos(a)*16.0*ra,-2.02,13.+sin(a)*17.0*ra)]:
			surf.set_uv(Vector2(v.x,v.z)*.03);surf.add_vertex(v)
	surf.generate_normals();_mesh(surf.commit(),Vector3.ZERO,_flow)

func _borrow_rock(mesh:Mesh,center:Vector3,dimensions:Vector3,angle:float)->void:
	var n:=_mesh(mesh,Vector3.ZERO,_cliff);n.scale=dimensions/mesh.get_aabb().size;n.rotation.y=angle
	n.position=center-n.basis*mesh.get_aabb().get_center();_borrowed_rocks.append(n)

func _cave_vault()->void:
	# Continuous irregular sculpted retaining rock shell BEHIND the original
	# authored rock donors. Keep its lowest radius outside the gold basin and
	# tallest wall join overlapping the existing vault. No new collisions.
	var shell:=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seams:Array[Array]=[]
	for row:int in range(7):
		var ring:Array[Vector3]=[];var y:=lerpf(-3.0,14.0,float(row)/6.0);var radius:=lerpf(18.5,25.4,float(row)/6.)
		for j:int in range(96):
			var a:=float(j)*TAU/96.
			var f:=1.+.028*sin(a*7.0+row*.78)+.022*cos(a*13.0-row*1.05)
			ring.append(Vector3(cos(a)*radius*f,y+.52*sin(a*9.+row*.9),14.+sin(a)*radius*f))
		seams.append(ring)
	for row:int in range(6):
		for j:int in range(96):
			var k:=(j+1)%96
			for v:Vector3 in [seams[row][j],seams[row][k],seams[row+1][k],seams[row][j],seams[row+1][k],seams[row+1][j]]:
				shell.set_uv(Vector2(v.x+v.z,v.y)*.2);shell.add_vertex(v)
	shell.generate_normals()
	var skirt:=_mesh(shell.commit(),Vector3.ZERO,_cliff)
	skirt.name="ContinuousRockBank"
	# Real native terrain-form cave strips and overhangs, with all playable
	# floor geometry/zone constraints unchanged.
	for side:float in [-1.,1.]:
		for i:int in range(4):
			_borrow_rock(BOG_CAVE,Vector3(side*22.0,3.8,1.+9.5*i),Vector3(9.3,14.,13.),side*.17+float(i)*.24)
			_borrow_rock(OVERHANG,Vector3(side*21.,12.5,1.+9.5*i),Vector3(10.,8.,12.),side*.22+float(i)*.19)
	for i:int in range(5):
		_borrow_rock(BOG_CAVE,Vector3(-18.+9.*i,4.,38.8),Vector3(12.,17.,9.),float(i)*.31)
	var vault:=SurfaceTool.new();vault.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[Array]=[]
	for row:int in range(8):
		var ring:Array[Vector3]=[];var r:=lerpf(25.,4.8,float(row)/7.)
		for j:int in range(64):
			var a:=float(j)*TAU/64.;var wave:=1.+.045*sin(a*7.+row*.8)+.035*cos(a*13.-row*.7)
			ring.append(Vector3(cos(a)*r*wave,12.4+row*1.1+1.1*sin(a*5.+row),14.+sin(a)*r*wave))
		rings.append(ring)
	for row:int in range(7):
		for j:int in range(64):
			var k:=(j+1)%64
			for v:Vector3 in [rings[row][j],rings[row+1][j],rings[row+1][k],rings[row][j],rings[row+1][k],rings[row][k]]:
				vault.set_uv(Vector2(v.x,v.z)*.2);vault.add_vertex(v)
	vault.generate_normals()
	var mat:=_cliff.duplicate() as StandardMaterial3D;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mesh(vault.commit(),Vector3.ZERO,mat)

func _vapor(pos:Vector3,scale_:float)->void:
	for i:int in range(5):
		var quad:=QuadMesh.new();quad.size=Vector2(1.7,2.5)*scale_
		var p:=pos+Vector3(cos(i*2.1)*.8,float(i)*.32,sin(i*1.8)*.7)*scale_
		var n:=_mesh(quad,p,_mist);n.rotation.y=float(i)*.71;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build()->void:
	var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#191718");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#aaa0a3");e.ambient_light_energy=0.42;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.environment=e;add_child(env)
	var sun:=DirectionalLight3D.new();sun.light_color=Color("#c2b6aa");sun.light_energy=0.86;sun.shadow_enabled=true;sun.rotation_degrees=Vector3(-51,-25,0);add_child(sun)
	# Full collision floor beneath gold basin; safe dry paths are at y=0.
	_box(Vector3(0,-2.65,13),Vector3(34,1,37),_basin_rock)
	_gold_basin()
	_cave_vault()
	_box(Vector3(0,-0.5,3.8),Vector3(6,1,8.6),_stone)
	_disk(Vector3(0,-0.55,14),6.2,1.1,_stone)
	_disk(Vector3(0,-0.21,14),4.1,0.48,_stone,false)
	_annulus_tiles()
	# Two side islands, accessible authored crossings with safe stone deck and railings.
	for side:float in [-1.0,1.0]:
		_disk(Vector3(side*10.5,-0.5,13),3.1,1.0,_stone)
		_box(Vector3(side*7.0,-0.38,13),Vector3(3.7,0.7,2.8),_stone)
		_asset(BRIDGE,Vector3(side*7.0,-0.80,13),Vector3(2.4,1.4,1.85),PI/2)
		# Raised carved stone rails outside the collision-supported walk line.
		for z:float in [11.65,14.35]:
			for j:int in range(5):
				var x:float=side*(5.55+0.75*j)
				var h:float=0.65+0.18*sin(float(j)*PI/4.0)
				_box(Vector3(x,h*0.5,z),Vector3(0.20,h,0.20),_stone)
				_box(Vector3(x,h,z),Vector3(0.32,0.14,0.32),_stone,false)
				if j<4:
					var h2:float=0.65+0.18*sin(float(j+1)*PI/4.0)
					var a:=Vector3(x,h-0.17,z);var b:=Vector3(x+0.75*side,h2-0.17,z)
					var rail:=_box((a+b)*0.5,Vector3(0.16,0.18,a.distance_to(b)),_stone,false);rail.look_at(to_global(b))
		_asset(GATE,Vector3(side*12.4,0,13),Vector3.ONE*5.6,PI/2)
		_asset(LANTERN,Vector3(side*10.2,0,15.4),Vector3.ONE*2.8)
		_point(Vector3(side*10.2,2.8,15.4),Color("#ffad54"),2.5,10)
	_box(Vector3(0,-0.53,22),Vector3(5,1,10),_stone)
	_box(Vector3(0,-0.48,27.2),Vector3(7,1,5),_stone)
	for side:float in [-1.,1.]:
		_box(Vector3(side*3.9,2,23),Vector3(2.8,4,5),_masonry)
		_rock_fit(STONE_WALL,Vector3(side*3.9,0,20.45),Vector3(2.7,3.8,.45),0.)
		_asset(GATE,Vector3(side*6.6,1.6,24),Vector3.ONE*6.5)
	# Physical door seals the one dry rear passage; animate body and collision together.
	var sh:=BoxShape3D.new();sh.size=Vector3(5,3.6,0.6)
	_gate=_solid(sh,Vector3(0,1.8,23))
	var gate_mesh:=BoxMesh.new();gate_mesh.size=sh.size
	_mesh(gate_mesh,Vector3.ZERO,_stone,_gate)
	for i:int in range(7):
		var rib:=BoxMesh.new();rib.size=Vector3(0.13,3.45,0.1);_mesh(rib,Vector3(-2.15+0.7*i,0,0.34),_gold,_gate)
	_asset(GATE,Vector3(0,0,23),Vector3(9.2,8.5,8.5))
	# Giant original bronze cauldron, solid vessel base, molten liquid surface.
	_asset(VESSEL,Vector3(0,0,14),Vector3.ONE*1.55)
	_asset(DRAGON_RELIEF,Vector3(0,0,14),Vector3.ONE*1.55)
	_vapor(Vector3(0,5.25,14),1.8)
	# Honey spill follows actual side profile and stays away from the three
	# sculpted mask centers, narrow neck to spreading pool.
	for side:float in [-1.,1.]:
		var stream:Array[Vector3]=[Vector3(side*1.42,4.77,11.),Vector3(side*1.50,4.25,10.82),Vector3(side*1.61,3.5,10.85),Vector3(side*1.69,2.75,10.75),Vector3(side*1.75,1.8,11.0),Vector3(side*1.78,.65,11.42),Vector3(side*1.83,.08,11.1),Vector3(side*2.05,.08,10.65)]
		_liquid_ribbon(stream,[.16,.19,.18,.22,.23,.25,.39,.51])
	var core:=CylinderShape3D.new();core.radius=3.7;core.height=5.5;_solid(core,Vector3(0,2.75,14))
	_disk(Vector3(0,4.72,14),3.2,0.12,_flow,false)
	_point(Vector3(0,5.1,14),Color("#ffb62b"),8,17)
	var pour:=AudioStreamPlayer3D.new();pour.stream=FLOW;pour.volume_db=-23;pour.max_distance=20;add_child(pour);pour.position=Vector3(0,4,14)
	if DisplayServer.get_name()!="headless":pour.play()
	for i:int in range(3):
		# Gold sluice strips are visibly fed after the matching sequence stage.
		var end:=BELL_POS[SEQUENCE[i]]
		var a:=Vector3(end.x,0.045,end.z);var b:=Vector3(0,0.045,14)
		var points:Array[Vector3]=[];var widths:Array[float]=[]
		for j:int in range(13):
			var t:=float(j)/12.;var q:=a.lerp(b,t);q.y=.085
			if absf(end.x)>1.:q.z+=sin(t*PI)*.27
			else:q.x+=sin(t*PI*2.)*.16
			points.append(q);widths.append(.24+.30*sin(t*PI))
		var strip:=_liquid_ribbon(points,widths);strip.hide();_channels.append(strip)
		var lamp:=_disk(Vector3(-1.2+1.2*i,0.08,9.9),0.36-0.075*i,0.14,_dull,false);_indicators.append(lamp)
		_disk(Vector3(-1.2+1.2*i,0.03,9.9),0.43-0.075*i,0.07,_gold,false)
	for i:int in range(3):
		var pos:=BELL_POS[i]
		_asset(BELL,pos+Vector3(0,0,0.7),Vector3.ONE*SIZES[i])
		# Secondary tuned handbell is a separate rigid visual from the authentic
		# rack; swing its suspension pivot, never the whole post.
		var pivot:=Node3D.new();add_child(pivot);pivot.position=pos+Vector3(0,1.25*SIZES[i]/3.3,-0.35)
		var n:=TRIAL_BELL.instantiate() as Node3D;pivot.add_child(n);n.scale=Vector3.ONE*(SIZES[i]/3.3);n.position.y=-0.97*SIZES[i]/3.3
		_bells.append(pivot);_bell_tweens.append(null)
		var tone:=AudioStreamPlayer3D.new();tone.stream=CHIME;tone.pitch_scale=PITCH[i];tone.volume_db=-13;tone.max_distance=27;add_child(tone);tone.position=BELL_POS[i]+Vector3.UP;_tones.append(tone)
		_disk(BELL_POS[i]+Vector3.DOWN*0.12,1.35,0.22,_bronze,false)
	# Exit token physically displayed behind the lock. No campaign inventory is touched.
	_disk(Vector3(0,0.32,27),0.92,0.64,_stone)
	_tool=_asset(TRIAL_BELL,Vector3(0,0.78,27),Vector3.ONE*1.2)
	_point(Vector3(0,1.8,27),Color("#ffbd49"),3.8,7)
	# Four authentic sculpted rock donors mixed with boulder geometry, keeping
	# real visual mesh bounds outside the playable platforms and camera runway.
	for side:float in [-1.0,1.0]:
		for i:int in range(5):
			var p:=Vector3(side*21.0,-2,1.0+7.0*i)
			var a:=_rock_fit(ROCKS[(i+(2 if side>0 else 0))%4],p,Vector3(8.5,13.0,8.0),float(i)*0.38)
			_rock_dressing.append(a)
			var top:=_rock_fit(BOULDERS,p+Vector3.UP*11.6,Vector3(8.5,-6.5,8),float(i)*0.52)
			_rock_dressing.append(top)
			var c:=BoxShape3D.new();c.size=Vector3(4.6,12,6.4);_solid(c,p+Vector3.UP*6)
	for i:int in range(5):
		var p:=Vector3(-17.4+8.7*i,-2,39.0)
		_rock_dressing.append(_rock_fit(ROCKS[(i+1)%4],p,Vector3(8.6,14.0,8.0),float(i)*0.48))
		_rock_dressing.append(_rock_fit(BOULDERS,p+Vector3.UP*13.0,Vector3(8.5,-7.0,7.5),float(i)*0.56))
	for i:int in range(5):
		_asset(GATE,Vector3(-12+6*i,1.4,31),Vector3.ONE*8.3)
	# Brick voussoir arches around the cavern, each built as a radial cut stone wedge.
	for x:float in [-10.0,0.0,10.0]:
		_arch(Vector3(x,0,29.8),3.5,4.5)
	for side:float in [-1.0,1.0]:
		var fall_points:Array[Vector3]=[Vector3(side*13.,9.2,28.4),Vector3(side*12.8,8.1,27.9),Vector3(side*12.3,6.6,27.5),Vector3(side*12.0,4.8,26.9),Vector3(side*11.7,2.9,26.4),Vector3(side*11.4,.6,25.8),Vector3(side*11.0,-1.4,25.2),Vector3(side*10.1,-1.98,24.3)]
		_liquid_ribbon(fall_points,[.65,.78,.8,1.,1.1,1.35,1.7,2.65])
		_vapor(Vector3(side*11.,-.9,25.0),1.2)
		var edge_points:Array[Vector3]=[]
		for v:Vector3 in fall_points:edge_points.append(v+Vector3(side*.4,.05,-.1))
		_liquid_ribbon(edge_points,[.05,.10,.11,.14,.16,.20,.35,.45])
		_point(Vector3(side*12,3.2,25),Color("#ffad36"),3.3,10)
	for j:int in range(9):
		var x:float=-12.4+3.1*j
		var y:float=6.8+0.014*x*x
		var lamp:=SphereMesh.new();lamp.radius=0.38;lamp.height=0.87;lamp.radial_segments=24;lamp.rings=12
		var c:=Color("#e64b24") if j%3==0 else Color("#eab543") if j%3==1 else Color("#a850d3")
		_mesh(lamp,Vector3(x,y,9.8),_material(c,0.0,0.57,0.28))
		var frames:=SurfaceTool.new();frames.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Fine vertical paper ribs, one batch for each lantern, actual geometry.
		for rib:int in range(9):
			var phi:=float(rib)*TAU/9.;var ring:Array[Vector3]=[]
			for k:int in range(10):
				var theta:float=float(k)*PI/9.;var radius:float=.386*sin(theta)
				ring.append(Vector3(cos(phi)*radius,cos(theta)*.442,sin(phi)*radius))
			for k:int in range(9):
				var a:=ring[k];var b:=ring[k+1];var offset:=Vector3(-sin(phi),0,cos(phi))*.012
				for q:Vector3 in [a-offset,b-offset,b+offset,a-offset,b+offset,a+offset]:frames.add_vertex(q)
		frames.generate_normals();_mesh(frames.commit(),Vector3(x,y,9.8),_bronze)
		var tassel:=CylinderMesh.new();tassel.top_radius=.035;tassel.bottom_radius=.045;tassel.height=.32
		_mesh(tassel,Vector3(x,y-.61,9.8),_gold)
		_disk(Vector3(x,y+0.45,9.8),0.17,0.12,_bronze,false)
		_disk(Vector3(x,y-0.45,9.8),0.13,0.10,_bronze,false)
		_point(Vector3(x,y-0.25,9.8),c,1.2,6.0)
		if j<8:
			var nx:=x+3.1;var ny:=6.8+.014*nx*nx
			var a:=Vector3(x,y+.51,9.8);var b:=Vector3(nx,ny+.51,9.8)
			var chain:=_box((a+b)*.5,Vector3(.045,.045,a.distance_to(b)),_bronze,false);chain.look_at(to_global(b))
	for i:int in range(4):
		var a:=Vector3(-11+7.3*i,0,5)
		_asset(LANTERN,a,Vector3.ONE*2.4);_point(a+Vector3.UP*2,Color("#ed9345"),2.0,8)

func _annulus_tiles()->void:
	# One batch of wedge-cut, bevelled flagstones over the actual solid
	# annulus, with narrow visible seams; not an oversized flat color disc.
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring:int in range(2):
		var a_r:=4.05+float(ring)*1.03
		var b_r:=a_r+0.99
		for i:int in range(36):
			var a:float=(float(i)+0.045+float(ring)*0.5)*TAU/36.0
			var b:float=(float(i)+0.955+float(ring)*0.5)*TAU/36.0
			var corners:Array[Vector3]=[
				Vector3(cos(a)*a_r,0.045,sin(a)*a_r),
				Vector3(cos(a)*b_r,0.045,sin(a)*b_r),
				Vector3(cos(b)*b_r,0.045,sin(b)*b_r),
				Vector3(cos(b)*a_r,0.045,sin(b)*a_r)]
			var center:Vector3=(corners[0]+corners[1]+corners[2]+corners[3])/4.0
			var top:Array[Vector3]=[]
			for corner:Vector3 in corners:top.append(corner.lerp(center,0.055)+Vector3.UP*0.025)
			for k:int in [0,2,1,0,3,2]:surf.add_vertex(top[k])
			for k:int in range(4):
				var j:int=(k+1)%4
				for v:Vector3 in [corners[k],top[k],top[j],corners[k],top[j],corners[j]]:surf.add_vertex(v)
	surf.generate_normals();_mesh(surf.commit(),Vector3(0,0,14),_stone)

func _arch(p:Vector3,r:float,spring:float)->void:
	for side:float in [-1.,1.]:
		for course:int in range(8):
			_box(p+Vector3(side*(r+0.38),float(course)*spring/8.0+spring/16.0,0),Vector3(0.92,spring/8.0-0.025,0.94),_stone,false)
			if course%3==0:_box(p+Vector3(side*(r+0.38),float(course)*spring/8.0+0.1,0),Vector3(1.04,0.15,1.04),_bronze,false)
	for i:int in range(15):
		var a:float=(float(i)+0.5)*PI/15
		var stone:=_box(p+Vector3(cos(a)*(r+0.44),spring+sin(a)*(r+0.44),0),Vector3(0.78,0.86,0.98),_stone,false)
		stone.rotation.z=a-PI/2

func needs_recovery(actor:Node3D)->bool:
	return is_instance_valid(actor) and to_local(actor.global_position).y< -1.0

func end(seat:int)->bool:
	if seat==0 or seat!=_owner:return false
	_owner=0;_step=0;_opened=false;_finished=false;_last_actor=0;_last_t=-INF
	_gate.position.y=1.8;_tool.show()
	for i:int in range(3):
		_channels[i].hide();_indicators[i].material_override=_dull
		if is_instance_valid(_bell_tweens[i]):_bell_tweens[i].kill()
		_bells[i].rotation.z=0.0;_tones[i].stop()
	return true

func fall_recovery_position(seat:int,actor:Node3D)->Variant:
	if _owner==0 or seat!=_owner or not is_instance_valid(actor) or not actor.is_inside_tree():return null
	if actor.get_world_3d()!=get_world_3d():return null
	var p:=to_local(actor.global_position)
	if absf(p.x)>18.0 or p.z< -7.0 or p.z>34.0 or p.y>=-1.0:return null
	return entry_position()+Vector3.UP*0.06
