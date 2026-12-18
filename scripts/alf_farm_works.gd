extends Node3D
## Dressing for the terraced agricultural spur. No collision or plot expansion;
## the wing beds are nursery stock. The main field owns all recovery gameplay.
const FINISH := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
float h(vec2 v){return fract(sin(dot(v,vec2(53.23,117.1)))*40391.71);}
float n(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.-2.*f);
return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float bank=1.-smoothstep(.38,.98,abs(UV.x*2.-1.));
	float mulch=n(vec2(p.x*9.+p.z*2.,p.z*5.4));
	float chunk=n(vec2(p.x*2.3,p.z*2.8));
	float streak=sin(p.z*3.3+chunk*5.9)*.5+.5;
	vec3 damp=mix(vec3(.11,.063,.029),vec3(.25,.145,.078),chunk);
	vec3 edge=mix(vec3(.28,.25,.105),vec3(.22,.36,.087),mulch);
	ALBEDO=mix(edge,damp,bank)*(.88+mulch*.21+streak*.11);
	ROUGHNESS=.98-mulch*.12;
}
"""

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
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code=FINISH
	mat.shader=sh
	bed.material_override=mat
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
	var stone_color := StandardMaterial3D.new()
	stone_color.vertex_color_use_as_albedo=true
	stone_color.roughness=.93
	stacked.material_override=stone_color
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
	disk.material=Mats.honey()
	glaze.mesh=disk
	glaze.position=at+Vector3.UP*(r*1.66)
	root.add_child(glaze)
