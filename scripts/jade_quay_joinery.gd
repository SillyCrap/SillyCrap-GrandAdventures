extends RefCounted
## Jade's older river merchants: closed limewashed storehouses around tea
## galleries and half-depth counters, rather than stacked pagoda houses.
## Dimensions and collision match each lot's previous Architecture.house.

static var _materials: Dictionary = {}

static func _pale() -> Material:
	if not _materials.has("pale"):
		var pixels:=Image.create(64,64,false,Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var a:=TAU*float(x)/64.0; var b:=TAU*float(y)/64.0
				var mottled:=.91+.025*sin(a*2.0+b)*cos(b*3.0)+.018*sin(a*7.0-b*3.0)+.010*sin(a*19.0+b*21.0)
				pixels.set_pixel(x,y,Color(mottled,mottled,mottled))
		pixels.generate_mipmaps()
		_materials.pale = Mats.snowy(ImageTexture.create_from_image(pixels),0.44,0.07,Color("#e8dec5"),false,0.96,0.21)
	return _materials.pale

static func _slate() -> Material:
	if not _materials.has("slate"):
		var tex := Mats.painted("tiles")
		_materials.slate = Mats.snowy(tex,0.87,0.24,Color("#667d87"),true,0.81,0.68) if tex else Mats.roof("grey")
	return _materials.slate

static func house(w:float, d:float, levels:int, kind:int, bank_lift:float) -> Node3D:
	var root := Node3D.new()
	root.name = "JadeTeaGallery" if kind == 1 else ("JadeDryGoodsHouse" if kind == 2 else "JadeRiverGuildHouse")
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w+0.4,3.2*levels+0.4,d+0.4)
	collider.shape=shape; collider.position.y=shape.size.y*0.5
	body.add_child(collider); root.add_child(body)
	var pale := _pale()
	var slate := _slate()
	var timber := Mats.dark_wood()
	var green := Mats.snowy(Mats.wood_texture(),0.80,0.03,Color("#547d67"),false,0.88,0.38)
	var y := 0.42
	_footing(root,w,d,bank_lift)
	for level in levels:
		var h := 2.72 if level == 0 else 2.3
		var width := w if level == 0 else w*0.87
		var depth := d if level == 0 else d*0.86
		var inset := 0.28 if kind==1 and level==0 else 0.04
		Architecture._box(root,Vector3(width-0.20,h,depth-inset*2.0),Vector3(0,y+h*0.5,-inset*0.58),pale)
		Architecture._box(root,Vector3(width+0.05,0.18,depth+0.04),Vector3(0,y+0.13,0),timber)
		var front := depth*0.5+0.045
		for side in [-1.0,1.0]:
			var px:float=side*width*0.42
			Architecture._box(root,Vector3(0.20,h,0.22),Vector3(px,y+h*0.5,front-0.06),green if kind!=2 else timber)
			Architecture._box(root,Vector3(0.29,0.17,0.32),Vector3(px,y+h-0.15,front),timber)
		# Side/rear lattice and diagonal timber returns stop corners reading
		# like stacked unbroken cubes when seen from the water.
		for side in [-1.0,1.0]:
			var wall_face:=Node3D.new()
			wall_face.rotation.y=side*PI*0.5
			root.add_child(wall_face)
			Architecture._window(wall_face,Vector3(depth*0.11,y+h*0.58,width*0.5-0.072),
				minf(depth*0.35,1.19),0.69 if level>0 else 0.82,0.64)
		if level==0 and kind==0:
			Architecture._box(root,Vector3(1.11,2.0,0.12),Vector3(0,y+1.0,front),timber)
			for side in [-1.0,1.0]:
				Architecture._window(root,Vector3(side*width*0.26,y+1.42,front+0.02),0.83,0.91,0.85)
		elif level==0 and kind==1:
			Architecture._box(root,Vector3(width*0.80,1.74,0.18),Vector3(0,y+1.21,front-0.18),timber)
			for side in [-1.0,1.0]:
				Architecture._window(root,Vector3(side*width*0.22,y+1.46,front-0.05),1.14,0.69,1.16)
			Architecture._box(root,Vector3(width*0.85,0.18,0.39),Vector3(0,y+0.84,front+0.11),green)
		elif level==0:
			Architecture._box(root,Vector3(width*0.55,1.90,0.12),Vector3(0,y+1.0,front),timber)
			for side in [-1.0,1.0]:
				Architecture._box(root,Vector3(0.105,1.86,0.08),Vector3(side*width*0.16,y+1.02,front+0.07),green)
		else:
			Architecture._window(root,Vector3(0,y+1.31,front+0.03),width*0.52,0.82,0.99)
		y+=h
		if level==0 and levels==2 and kind==1:
			var canopy:=Architecture.roof(width,depth,0.42,0.49,0.28,slate)
			canopy.position.y=y
			root.add_child(canopy)
		y+=0.18
	var top_width:=w if levels==1 else w*0.87
	var top_depth:=d if levels==1 else d*0.86
	var roof_rise:=1.02 if kind==1 else (1.58 if kind==2 else 1.25)
	var roof:=_gable_roof(top_width+0.60,top_depth+0.74,roof_rise,slate)
	roof.position.y=y; root.add_child(roof)
	if kind==0:
		# Stepped horse-head end walls carry their own slate caps above the
		# ridgeline; the profile reads clearly against the river and gorge.
		for side in [-1.0,1.0]:
			var sx:float=side*(top_width*0.5+0.19)
			for seg in 5:
				var top:float=[0.46,0.86,1.43,0.86,0.46][seg]
				var span:=top_depth/5.0+0.09
				var at_z:float=(seg-2)*top_depth/5.0
				Architecture._box(root,Vector3(0.28,top+0.23,span),Vector3(sx,y+top*0.5-0.115,at_z),pale)
				Architecture._box(root,Vector3(0.40,0.13,span+0.09),Vector3(sx,y+top,at_z),slate)
	return root


static func _footing(root:Node3D,w:float,d:float,bank_lift:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=PackedVector3Array()
	# Three unequal courses; chamfer the ends instead of a thick platform.
	for y in [-bank_lift-0.15,0.02,0.29,0.42]:
		var push:float=0.16 if y>0.4 else (0.34 if y>0.20 else 0.30)
		var x:=w*0.5+push;var z:=d*0.5+push
		for q in [Vector2(-x+0.21,-z),Vector2(x-0.22,-z),Vector2(x,-z+0.24),Vector2(x,z-0.22),
			Vector2(x-0.24,z),Vector2(-x+0.22,z),Vector2(-x,z-0.24),Vector2(-x,-z+0.25)]:
			ring.append(Vector3(q.x,y,q.y))
	for row in 3:
		for i in 8:
			var j:=row*8+i;var k:=row*8+(i+1)%8
			for index in [j,k,k+8,j,k+8,j+8]:
				var v:=ring[index];st.set_uv(Vector2(v.x+v.z, v.y)*0.75);st.add_vertex(v)
	for i in 8:
		for index in [24+i,24+(i+1)%8,24]:
			var v:=ring[index];st.set_uv(Vector2(v.x,v.z)*0.75);st.add_vertex(v)
	st.generate_normals()
	if not _materials.has("footing"):
		_materials.footing=Mats.snowy(Mats.stone_texture(),1.49,0.18,Color("#8d8177"),false,0.92,0.37)
	var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=_materials.footing
	root.add_child(mesh)


static func _pitch(w:float,d:float,rise:float,side:float,t:float,u:float)->Vector3:
	var lip:=0.33*pow(absf(2.0*u-1.0),5.0)*(1.0-0.85*t)
	return Vector3(w*(u-0.5),rise*pow(t,1.70)+lip,d*0.5*(1.0-t)*side)

static func _gable_roof(w:float,d:float,rise:float,tiles:Material)->Node3D:
	var root:=Node3D.new()
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var side:float=1.0 if k==0 else -1.0
		for j in 6:
			var t0:=float(j)/6.0
			var t1:=float(j+1)/6.0
			for i in 10:
				var u:=float(i)/10.0;var v:=float(i+1)/10.0
				var a:=_pitch(w,d,rise,side,t0,u);var b:=_pitch(w,d,rise,side,t0,v)
				var c:=_pitch(w,d,rise,side,t1,v);var e:=_pitch(w,d,rise,side,t1,u)
				var order:=[a,e,c,a,c,b] if side>0.0 else [a,c,e,a,b,c]
				for p:Vector3 in order:
					st.set_uv(Vector2(p.x/w+0.5,absf(p.z)/d*2.0));st.add_vertex(p)
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.material_override=tiles;root.add_child(m)
	var skirt:=Architecture._box(root,Vector3(w+0.10,0.13,d+0.04),Vector3(0,0.04,0),Mats.dark_wood())
	skirt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Architecture._box(root,Vector3(w+0.08,0.18,0.22),Vector3(0,rise+0.02,0),tiles)
	for side in [-1.0,1.0]:
		var wall:=SurfaceTool.new();wall.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 5:
			var x:float=side*(w*0.5-0.12)
			var t0:=float(j)/5.0; var t1:=float(j+1)/5.0
			var zz0:=d*0.5*(1.0-t0); var zz1:=d*0.5*(1.0-t1)
			var yy0:=rise*pow(t0,1.70)+0.32*(1.0-0.85*t0); var yy1:=rise*pow(t1,1.70)+0.32*(1.0-0.85*t1)
			for f in [-1.0,1.0]:
				var a:=Vector3(x,0,zz0*f);var b:=Vector3(x,0,zz1*f)
				var c:=Vector3(x,yy1,zz1*f);var e:=Vector3(x,yy0,zz0*f)
				for v:Vector3 in ([a,b,c,a,c,e] if side*f>0.0 else [a,c,b,a,e,c]):wall.add_vertex(v)
		wall.generate_normals()
		var mesh:=MeshInstance3D.new();mesh.mesh=wall.commit();mesh.material_override=_pale();root.add_child(mesh)
	return root


## Fabric is submitted as one two-sided opaque mesh for the whole waterfront.
## Vertex colour alpha is an internal weave code, not transparency.
static func hang(parent:Node3D) -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# first top pin, second top pin, drop, dye, weave (cotton, silk, wool), awning depth
	for desc in [
		[Vector3(-126.8,-28.12,-42.05),Vector3(-124.4,-28.12,-42.05),0.88,Color("#9f4935"),2,0.00],
		[Vector3(-130.7,-28.37,-42.42),Vector3(-127.4,-28.37,-42.42),0.58,Color("#577d6c"),1,0.00],
		[Vector3(-110.4,-28.8,-46.20),Vector3(-107.6,-28.8,-46.20),0.94,Color("#a85d4a"),0,0.00],
		[Vector3(-113.08,-28.0,-51.4),Vector3(-109.6,-28.0,-51.4),0.69,Color("#536f88"),2,0.74],
		[Vector3(-132.1,-28.9,-60.6),Vector3(-130.8,-28.9,-60.6),1.25,Color("#8c3334"),1,0.00],
		[Vector3(-133.29,-28.0,-60.6),Vector3(-132.34,-28.0,-60.6),0.76,Color("#a18156"),2,0.00],
		[Vector3(-115.99,-28.76,-66.9),Vector3(-114.5,-28.76,-66.9),0.83,Color("#cf9262"),0,0.00],
		[Vector3(-130.75,-28.25,-79.4),Vector3(-128.26,-28.25,-79.4),0.81,Color("#a45649"),2,0.00],
	]:
		var a:Vector3=desc[0]; var b:Vector3=desc[1]
		var drop:float=desc[2]; var c:Color=desc[3]; var weave:int=desc[4]; var depth:float=desc[5]
		# A narrow black dowel gives every piece a visible attachment.
		var bar:=Architecture._box(parent,Vector3(a.distance_to(b)+0.21,0.065,0.069),(a+b)*0.5,Mats.dark_wood())
		bar.rotation.y=-Vector2(b.x-a.x,b.z-a.z).angle()
		var end:=b if weave==1 else a
		var base:=Vector3(end.x,-32.34,end.z-0.12)
		var support:=Architecture._box(parent,Vector3(0.09,end.y-base.y+0.16,0.10),base.lerp(end,0.5),Mats.dark_wood())
		support.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Architecture._box(parent,Vector3(0.21,0.12,0.23),base+Vector3.UP*0.42,Mats.stone())
		_cloth(st,a,b,drop,c,weave,depth)
	st.generate_normals()
	var mi:=MeshInstance3D.new();mi.name="QuayWoolCottonSilk";mi.mesh=st.commit()
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
	render_mode cull_disabled;
	varying vec4 dye;
	void vertex(){
		dye=COLOR;
		float wool=step(0.72,COLOR.a);
		float silk=1.0-step(0.55,abs(COLOR.a-0.47)*2.0);
		float pin=pow(UV.y,1.42);
		float phi=TIME*mix(2.20,1.08,wool)+VERTEX.x*1.29+VERTEX.z*0.28;
		VERTEX.z+=pin*(0.067+0.040*silk-0.036*wool)*sin(phi+UV.x*5.4);
		VERTEX.y+=pin*0.032*sin(phi*1.47+UV.x*4.1);
	}
	void fragment(){
		float wool=step(.72,dye.a);
		float silk=step(.31,dye.a)*(1.0-wool);
		float freq=mix(112.0,58.0,wool);
		float keep=1.0-smoothstep(.8,2.9,max(length(dFdx(UV)),length(dFdy(UV)))*freq);
		float interlace=sin(UV.x*freq)*sin(UV.y*(freq+15.0));
		float fold=.93+.07*sin(UV.x*33.0+UV.y*1.1);
		float hem=(1.0-smoothstep(.024,.045,min(UV.y,1.0-UV.y)))*.22;
		float stripe=step(.84,UV.x)*step(UV.x,.89)*.14;
		ALBEDO=dye.rgb*(fold+interlace*keep*mix(.045,.095,wool)-hem+stripe);
		ROUGHNESS=mix(.96,.47,silk);
		SPECULAR=mix(.23,.47,silk);
	}"""
	var material:=ShaderMaterial.new();material.shader=sh;mi.material_override=material
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin=0.25
	parent.add_child(mi)

static func _cloth(st:SurfaceTool,a:Vector3,b:Vector3,drop:float,dye:Color,weave:int,depth:float)->void:
	dye.a=[0.1,0.46,0.92][weave]
	var rows:=PackedVector3Array()
	const W:=12
	const D:=5
	for j in D+1:
		var v:=float(j)/D
		for i in W+1:
			var u:=float(i)/W
			var p:=a.lerp(b,u)
			p.y-=v*drop+0.10*sin(PI*u)*(0.88+0.12*v)
			p.z+=v*depth+sin(u*26.0)*v*(0.075 if weave==2 else 0.12)
			rows.append(p)
	for j in D:
		for i in W:
			var k:=j*(W+1)+i
			for index in [k,k+W+1,k+1,k+1,k+W+1,k+W+2]:
				st.set_uv(Vector2(float(index%(W+1))/W,float(index / (W+1))/D))
				st.set_color(dye);st.add_vertex(rows[index])
