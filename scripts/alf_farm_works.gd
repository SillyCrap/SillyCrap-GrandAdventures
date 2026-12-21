extends Node3D
## Dressing for the terraced agricultural spur. No collision or plot expansion;
## the wing beds are nursery stock. The main field owns all recovery gameplay.
static var _ground_shader: Shader
static var _bank_shader: Shader
static var _stone_shader: Shader

# World-scale patches: no repeating UV sample, radial paint boundary or grid of
# freckles. Decouple broad masses, scuffed footpaths, grain and stone color.
const PATCH_NOISE := """
float farm_hash(vec2 cell) {
	vec3 v=fract(vec3(cell.xyx)*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float farm_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(farm_hash(i),farm_hash(i+vec2(1,0)),f.x),
		mix(farm_hash(i+vec2(0,1)),farm_hash(i+vec2(1,1)),f.x),f.y);
}
float noise_band(vec2 p, float footprint) {
	return mix(farm_noise(p),.5,smoothstep(.22,.91,footprint));
}
vec3 contour_bump(vec3 p, vec3 n, float h) {
	vec3 a=dFdx(p), b=dFdy(p);
	vec3 rx=cross(b,n), ry=cross(n,a);
	float det=dot(a,rx);
	vec3 d=sign(det)*(rx*dFdx(h)+ry*dFdy(h))/max(abs(det),.000001);
	return normalize(n-d*min(1.,.34/max(length(d),.001)));
}
"""
const SOIL := """
uniform int finish_kind = 0; // 0: landscape blend, 1: working plot, 2: nursery
varying vec3 world_at;
void vertex(){world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world_at.xz;
	float ps=max(length(dFdx(p)),length(dFdy(p)));
	mat2 turn=mat2(vec2(.818,.575),vec2(-.575,.818));
	vec2 drift=vec2(farm_noise(p*.172+vec2(9.1,29.7)),farm_noise(p*.147-vec2(17.2,59.2)))-.5;
	float broad=noise_band(turn*p*.33+drift*1.7+38.2,ps*.33);
	float silt=noise_band(turn*p*1.71+drift*2.7+19.7,ps*1.71);
	float grain=noise_band(turn*p*7.8+drift*4.13-63.13,ps*7.8);
	float chip=noise_band(p*2.68+drift*2.33+vec2(180.,-82.1),ps*2.68);
	float wet=smoothstep(.39,.75,broad*.75+silt*.33);
	float pebbles=smoothstep(.70,.90,chip)*smoothstep(.40,.77,silt);
	vec3 gaps=mix(vec3(.198,.146,.101),vec3(.33,.278,.171),silt*.42+broad*.51);
	vec3 leaves=mix(vec3(.175,.233,.098),vec3(.35,.40,.193),broad*.61+silt*.34);
	vec3 moss=mix(vec3(.21,.28,.105),vec3(.316,.37,.162),grain);
	leaves=mix(leaves,moss,smoothstep(.36,.72,broad+silt*.22)*.56);
	vec3 turned=mix(vec3(.159,.084,.044),vec3(.285,.172,.099),broad*.68+silt*.22+grain*.13);
	if(finish_kind==0){
		vec2 plot = abs(p-vec2(200.5,-633.55))-vec2(5.17,8.1);
		float dug=1.-smoothstep(-.68,.85,max(plot.x,plot.y)+drift.y*.54);
		float trail_x=191.18-(p.y+629.6)*.24+drift.x*.96;
		float foot=(1.-smoothstep(.73,1.98,abs(p.x-trail_x)))*smoothstep(-642.7,-636.6,p.y)*(1.-smoothstep(-626.4,-620.7,p.y));
		float wear=clamp(max(foot*(.64+broad*.30),dug*(.65+silt*.27)),0.,1.);
		ALBEDO=mix(leaves,gaps,wear);
		// Ground and sky meet on a feathered, offset boundary, never a rectangular paint chip.
		float bank=length((p-vec2(196.0,-630.0)+drift*3.6)/vec2(17.9,16.7));
		float coverage=1.-smoothstep(.64,.99,bank-.15*(broad-.5)-.11*(silt-.5));
		ALPHA=coverage*.97;
	}else if(finish_kind==1){
		float shoulder=abs(COLOR.r-.24)*11.;
		ALBEDO=mix(turned,gaps,clamp(shoulder*.60+pebbles*.31,0.,.86));
	}else{
		float crown=1.-smoothstep(.34,.98,abs(UV.x*2.-1.)+drift.y*.22);
		ALBEDO=mix(mix(gaps,leaves,broad*.34),turned,crown);
	}
	ALBEDO*=.84+grain*.22+silt*.09;
	ALBEDO=mix(ALBEDO,vec3(.38,.35,.267),pebbles*.22);
	NORMAL=contour_bump(VERTEX,normalize(NORMAL),silt*.037+grain*.019+pebbles*.051);
	ROUGHNESS=.98-wet*.12-pebbles*.10;
	SPECULAR=.21+pebbles*.10;
}
"""
const DRY_STONE := """
varying vec3 world_at;
void vertex(){world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world_at.xz+world_at.y*vec2(.57,-.73);
	float ps=max(length(dFdx(p)),length(dFdy(p)));
	float wide=noise_band(p*1.75+vec2(8.3,41.7),ps*1.75);
	float grit=noise_band(p*12.3+53.74,ps*12.3);
	float split=noise_band(vec2(p.x*4.0+p.y*2.2,p.y*6.90)+wide,ps*7.);
	float moss=smoothstep(.43,.85,wide*.76+split*.34);
	float chips=smoothstep(.63,.90,split);
	vec3 rock=COLOR.rgb*(.72+wide*.39+grit*.12)*(1.-chips*.15);
	ALBEDO=mix(rock,vec3(.24,.28,.122),moss*.34);
	NORMAL=contour_bump(VERTEX,normalize(NORMAL),wide*.022+grit*.016-chips*.015);
	ROUGHNESS=.94-chips*.13;
	SPECULAR=.19+grit*.11;
}
"""


static func soil_finish(mode: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if mode == 0:
		if not _ground_shader:
			_ground_shader = Shader.new()
			_ground_shader.code = "shader_type spatial; render_mode cull_back,blend_mix;" + PATCH_NOISE + SOIL
		material.shader = _ground_shader
	else:
		if not _bank_shader:
			_bank_shader = Shader.new()
			# Keep the crop beds in the opaque pass and shadow sorting stable.
			_bank_shader.code = "shader_type spatial; render_mode cull_disabled;" + PATCH_NOISE + SOIL.replace("ALPHA=coverage*.97;", "")
		material.shader = _bank_shader
	material.set_shader_parameter("finish_kind",mode)
	return material


static func _dry_stone() -> ShaderMaterial:
	if not _stone_shader:
		_stone_shader = Shader.new()
		_stone_shader.code = "shader_type spatial;" + PATCH_NOISE + DRY_STONE
	var material := ShaderMaterial.new()
	material.shader = _stone_shader
	return material


static func dress(parent: Node3D, ground) -> void:
	var root := Node3D.new()
	root.name = "AlfsContourNurseryAndDryingYard"
	parent.add_child(root)
	_bands(root,ground)
	_yard(root,ground)


static func _bands(root: Node3D,ground) -> void:
	const STEPS := 25
	const CROSS := 5
	const ANCHOR := Vector3(188.,115.,-637.)
	var soil := SurfaceTool.new()
	soil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var greens := MultiMesh.new()
	greens.transform_format = MultiMesh.TRANSFORM_3D
	greens.use_colors = true
	greens.mesh = WeedField.plant_mesh()
	var stone := MultiMesh.new()
	stone.transform_format = MultiMesh.TRANSFORM_3D
	stone.use_colors = true
	var rock := SphereMesh.new()
	rock.radial_segments = 6; rock.rings = 3
	stone.mesh = rock
	var xfs: Array[Transform3D] = []
	var masonry: Array[Transform3D] = []
	var bands := [
		Vector4(185.00,-640.5,10.2,1.22),
		Vector4(187.24,-640.5,10.0,1.34),
		Vector4(189.43,-640.7,9.5,1.46),
		Vector4(191.60,-640.4,8.0,1.20),
	]
	for row in bands.size():
		var band: Vector4 = bands[row]
		for i in STEPS+1:
			var t := float(i)/STEPS
			var z := band.y + band.z*t
			var x := band.x + sin(t*PI)*band.w - .74*t
			var span := pow(maxf(.07,sin(t*PI)),.32) * (0.69 + sin(i*.61)*.07)
			for j in CROSS:
				var v := float(j)/(CROSS-1)
				var xx := x + (v-.5)*span*2.
				var y: float = ground.ground_y(xx,z)
				soil.set_uv(Vector2(v,t))
				soil.add_vertex(Vector3(xx,y + .083 + sin(v*PI)*.145,z)-ANCHOR)
			if i%2==1 and i>2 and i<STEPS-1:
				var p := Vector3(x+.08*cos(i*2.),0,z)
				p.y=ground.ground_y(p.x,p.z)+.09
				var s := .51+.25*(.5+.5*sin(i*2.39+row))
				xfs.append(Transform3D(Basis(Vector3.UP,i*2.39+row).scaled(Vector3.ONE*s),p-ANCHOR))
			if i>1 and i<STEPS:
				var bx := x+span+.02*sin(i*1.74)
				var y: float = ground.ground_y(bx,z)
				masonry.append(Transform3D(Basis(Vector3.UP,i*.46).scaled(Vector3(.44,.35+.13*sin(i*1.34),.67)),Vector3(bx,y+.10,z)-ANCHOR))
		for i in STEPS:
			for j in CROSS-1:
				var a := row*(STEPS+1)*CROSS + i*CROSS+j
				for k in [a,a+1,a+CROSS,a+1,a+CROSS+1,a+CROSS]:
					soil.add_index(k)
	soil.generate_normals()
	var bed := MeshInstance3D.new()
	bed.name = "CurvedNurseryMulch"
	bed.position=ANCHOR
	bed.mesh = soil.commit()
	bed.material_override=soil_finish(2)
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed)
	greens.instance_count=xfs.size()
	for i in xfs.size():
		greens.set_instance_transform(i,xfs[i])
		greens.set_instance_color(i,Color(.80,.96,.75).lerp(Color(1.,.83,.56),.5+.5*sin(i*1.37)))
	var planted := MultiMeshInstance3D.new()
	planted.name="StaggeredNurseryCrops"
	planted.position=ANCHOR
	planted.multimesh=greens
	var leaf := StandardMaterial3D.new()
	leaf.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaf.vertex_color_use_as_albedo=true
	leaf.roughness=.86
	planted.material_override=leaf
	root.add_child(planted)
	stone.instance_count=masonry.size()
	for i in masonry.size():
		stone.set_instance_transform(i,masonry[i])
		stone.set_instance_color(i,Color(.22,.21,.15).lerp(Color(.48,.43,.30),.5+.5*cos(i*1.93)))
	var stacked := MultiMeshInstance3D.new()
	stacked.name="DryStoneContourEdges"
	stacked.position=ANCHOR
	stacked.multimesh=stone
	stacked.material_override=_dry_stone()
	root.add_child(stacked)


static func _yard(root: Node3D,ground) -> void:
	var pos := Vector3(191.0,0,-623.0)
	pos.y=ground.ground_y(pos.x,pos.z)
	var work := Node3D.new()
	work.name="WorkingDryingRack"
	work.position=pos
	work.rotation.y=.41
	root.add_child(work)
	var wood := Mats.wood()
	var dark := Mats.dark_wood()
	for x: float in [-1.17,1.17]:
		for z: float in [-.61,.61]:
			var at := work.position + Basis(Vector3.UP,work.rotation.y)*Vector3(x,0,z)
			var base: float = ground.ground_y(at.x,at.z)-pos.y
			var h := 1.82-base
			Architecture._box(work,Vector3(.15,h,.14),Vector3(x,base+h*.5,z),dark)
	Architecture._box(work,Vector3(2.61,.105,.11),Vector3(0,1.75,-.62),wood)
	Architecture._box(work,Vector3(2.61,.105,.11),Vector3(0,1.75,.62),wood)
	for i in 10:
		Architecture._box(work,Vector3(.075,.065,1.44),Vector3(-1.14+i*.25,1.75,0),wood)
		if i%3!=1:
			var drying := MeshInstance3D.new()
			drying.mesh=WeedField.plant_mesh()
			drying.position=Vector3(-1.14+i*.25,1.72,-.34+sin(i*1.8)*.12)
			drying.rotation=Vector3(PI, i*.75, sin(i*.68)*.15)
			drying.scale=Vector3.ONE*(.39+.10*cos(i*.8))
			var mat := StandardMaterial3D.new()
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.vertex_color_use_as_albedo=true
			mat.albedo_color=Color(.74,.64,.43)
			mat.roughness=.96
			drying.material_override=mat
			work.add_child(drying)
	_drying_awning(work, wood, dark)
	for p: Vector2 in [Vector2(192.1,-624.5),Vector2(190.5,-624.2),Vector2(189.8,-623.5)]:
		_vessel(root,Vector3(p.x,ground.ground_y(p.x,p.y),p.y),.28+.047*cos(p.y))
	_crate(root,ground,Vector2(191.6,-625.9),.20,1.0)
	_crate(root,ground,Vector2(190.85,-625.8),-.15,.89)
	var plank := Architecture._box(work,Vector3(1.56,.35,.082),Vector3(0,1.48,.68),dark)
	var title := Label3D.new()
	title.text="ALF’S DRYING RACK"
	title.pixel_size=.0036
	title.font_size=40
	title.outline_size=5
	title.modulate=Color(.91,.81,.51)
	title.position=Vector3(0,0,.044)
	plank.add_child(title)


static func _crate(root: Node3D,ground,p:Vector2,heading:float,s:float) -> void:
	var crate := Node3D.new()
	crate.name="HoneyweedHarvestCrate"
	crate.position=Vector3(p.x,ground.ground_y(p.x,p.y)+.01,p.y)
	crate.rotation.y=heading
	crate.scale=Vector3.ONE*s
	root.add_child(crate)
	var wood := Mats.wood()
	var dark := Mats.dark_wood()
	for k in 4:
		var y := .14+float(k)*.103
		for side:float in [-1.0,1.0]:
			Architecture._box(crate,Vector3(.69,.088,.061),Vector3(0,y,side*.24),wood if k%3>0 else dark)
			Architecture._box(crate,Vector3(.058,.088,.45),Vector3(side*.332,y,0),wood)
	for side:float in [-1.0,1.0]:
		for corner:float in [-1.0,1.0]:
			Architecture._box(crate,Vector3(.084,.54,.086),Vector3(side*.303,.27,corner*.216),dark)
	for k in 4:
		var sprig := MeshInstance3D.new()
		sprig.mesh=WeedField.plant_mesh()
		sprig.position=Vector3(-.25+k*.14,.42,.04*cos(k*1.3))
		sprig.scale=Vector3.ONE*(.23+k*.023)
		sprig.rotation=Vector3(1.10+.063*k,k*1.09,.18*k)
		var dried := StandardMaterial3D.new()
		dried.vertex_color_use_as_albedo=true
		dried.cull_mode=BaseMaterial3D.CULL_DISABLED
		dried.albedo_color=Color(.79,.83,.56)
		dried.roughness=.87
		sprig.material_override=dried
		crate.add_child(sprig)


static func _vessel(root: Node3D,at: Vector3,r: float) -> void:
	var base := MeshInstance3D.new()
	var jar := CylinderMesh.new()
	jar.top_radius=r*.89;jar.bottom_radius=r;jar.height=r*1.75
	jar.radial_segments=10
	jar.material=Mats.dark_wood()
	base.mesh=jar
	base.position=at+Vector3.UP*(r*.87)
	root.add_child(base)
	var ring := MeshInstance3D.new()
	var lip := TorusMesh.new()
	lip.inner_radius=r*.77;lip.outer_radius=r*.97
	lip.rings=12;lip.ring_segments=6
	lip.material=Mats.wood()
	ring.mesh=lip
	ring.position=at+Vector3.UP*(r*1.77)
	root.add_child(ring)
	var binding := StandardMaterial3D.new()
	binding.albedo_color=Color(.21,.17,.135)
	binding.roughness=.66
	binding.metallic=.56
	for dy:float in [.41,1.33]:
		var loop := MeshInstance3D.new()
		var rope := TorusMesh.new()
		rope.inner_radius=r*(.86 if dy>1.0 else .91)
		rope.outer_radius=r*(.945 if dy>1.0 else .996)
		rope.rings=10;rope.ring_segments=5
		rope.material=binding
		loop.mesh=rope
		loop.position=at+Vector3.UP*r*dy
		root.add_child(loop)
	var glaze := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius=r*.81;disk.bottom_radius=r*.81;disk.height=.025
	disk.material=Valley.goop_material()
	glaze.mesh=disk
	glaze.position=at+Vector3.UP*(r*1.66)
	root.add_child(glaze)

## The old plant rack now doubles as the roof frame: ends stay open to crosswind.
## No new body and no yard-space expansion; the re-used wood comes with its normal.
static func _drying_awning(work: Node3D, wood: Material, dark: Material) -> void:
	var shade := Node3D.new()
	shade.name = "ReclaimedHarvestAwning"
	work.add_child(shade)
	var frame := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rafters := SurfaceTool.new()
	rafters.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.17,1.17]:
		_roof_timber(frame, Vector3(.13,.37,.14), Vector3(x,1.93,0), Basis.IDENTITY)
		_roof_timber(frame, Vector3(.105,.50,.105), Vector3(x * .87,1.56,.58), Basis(Vector3.FORWARD,signf(x)*.62))
	_roof_timber(frame, Vector3(2.93,.135,.14), Vector3(0,2.09,0), Basis.IDENTITY)
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Hand-split boards, two offset repairs, and a softly bowed eave.
	for side: float in [-1.0, 1.0]:
		var side_rot := atan2(.34, .85) * side
		for rib: int in range(-2,3):
			_roof_timber(rafters, Vector3(.08,.085,.92), Vector3(.65*float(rib),1.91,side*.43), Basis(Vector3.RIGHT,side_rot))
		for i in 18:
			var l := -1.45 + float(i) * .162
			var r := l + .153 + sin(float(i)*3.15)*.011
			var lip := .83 + sin(float(i)*1.19+side)*.043 + sin(float(i)*.27)*.057
			var ridge := 2.14 + sin(float(i)*.33)*.025
			var eave := 1.80 + sin(float(i)*.79+side)*.046
			var color := Color(.31,.21,.106).lerp(Color(.55,.40,.24), .5+.5*sin(float(i)*1.66+side*.7))
			if (i == 5 or i == 6) and side > 0.0:
				color = Color(.45,.27,.13)
			var p := [Vector3(l,ridge,0), Vector3(l,eave,side*lip),
				Vector3(r,ridge,0), Vector3(r,eave,side*(lip-.012))]
			var uv := [Vector2(0,0), Vector2(0,1), Vector2(.18,0), Vector2(.18,1)]
			var corners := [0,2,1,1,2,3] if side > 0.0 else [0,1,2,1,3,2]
			for k: int in corners:
				roof.set_color(color)
				roof.set_uv(uv[k])
				roof.add_vertex(p[k])
	for group: Array in [[frame, dark, "ReclaimedTimberFrame"], [rafters, wood, "SplitRafters"]]:
		var timber := MeshInstance3D.new()
		timber.name = group[2]
		timber.mesh = (group[0] as SurfaceTool).commit()
		timber.material_override = group[1] as Material
		shade.add_child(timber)
	roof.generate_normals()
	roof.generate_tangents()
	var covering := MeshInstance3D.new()
	covering.name = "SplitBoardShade"
	covering.mesh = roof.commit()
	var roof_finish := StandardMaterial3D.new()
	roof_finish.vertex_color_use_as_albedo = true
	roof_finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof_finish.albedo_texture = Mats.wood_texture()
	roof_finish.normal_texture = Mats.painted("planks_n")
	roof_finish.normal_enabled = roof_finish.normal_texture != null
	roof_finish.normal_scale = .74
	roof_finish.roughness = .93
	covering.material_override = roof_finish
	shade.add_child(covering)

static func _roof_timber(batch: SurfaceTool, size: Vector3, at: Vector3, basis: Basis) -> void:
	var box := BoxMesh.new()
	box.size = size
	batch.append_from(box, 0, Transform3D(basis,at))
