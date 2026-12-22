extends Node3D
## Roofed mountain wall crossing. Three extruded, open arch barrels
## carry one continuous walk deck, independent from the water mesh.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const HALF := 3.68
const WIDTH := 7.36
const STRETCH := 40.0/22.0
const SPRING := -4.45
const VAULT := 3.14
const STONE_FACE := 3.02
var _bins: Dictionary={}
var _bridge_ground: Node3D
var _deck_tracks:SnowGround
var _weather_tracks:SnowGround
var _stone: ShaderMaterial
var _trim: ShaderMaterial
var _wet: Material
var _wood: Material
var _warm: Material
var _snow: Material
var _rng:=RandomNumberGenerator.new()

func build(south:Vector3,north:Vector3,terrain) -> Node3D:
	name="LakeInletBridge"
	position=(south+north)*.5
	_rng.seed=67211
	_bridge_ground=terrain
	_stone=Mats.town_footing().duplicate() as ShaderMaterial
	_trim=Mats.town_footing().duplicate() as ShaderMaterial
	_stone.set_shader_parameter("tint",Color("#a49a87"))
	_trim.set_shader_parameter("tint",Color("#c6b8a1"))
	_trim.set_shader_parameter("snow",.42)
	_wet=Mats.jade_watergate_stone("wet")
	for grade:ShaderMaterial in [_stone,_trim]:
		grade.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/footing_normal.webp"))
		grade.set_shader_parameter("has_normal_map",true)
		grade.set_shader_parameter("snow_tex",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		grade.set_shader_parameter("has_snow_tex",true)
	_wood=Mats.dark_wood()
	_warm=Mats.lantern_paper()
	_snow=Mats.world_powder_shell()
	_box(Vector3(0,-.46,0),Vector3(WIDTH,.91,22.00),_stone)
	_solid("ContinuousStoneDeck",Vector3(0,-.34,0),Vector3(WIDTH,.68,22.0))
	for i in 3:
		var z:float=(i-1)*6.9
		_arc(z)
	for z:float in [-10.68,-3.45,3.45,10.68]:
		var span:=1.28 if absf(z)<4. else 1.48
		_box(Vector3(0,-6.66,z),Vector3(WIDTH,4.70,span),_wet)
		_box(Vector3(0,-4.25,z),Vector3(WIDTH,.38,span+.21),_trim)
		_box(Vector3(0,-7.93,z),Vector3(WIDTH+.29,.79,span+.45),_wet)
		_solid("ArchPier",Vector3(0,-6.19,z),Vector3(WIDTH,4.97,span))
		var foot_world:=position+_warp(Vector3(0.,0.,z))
		var foot_y: float=_bridge_ground.land_face_y(foot_world.x,foot_world.z)-.4
		var bottom:=minf(-8.56,foot_y-position.y)
		var height:=(-7.77-bottom)
		_box(Vector3(0.,bottom+height*.5,z),Vector3(WIDTH+.18,height,span+.16),_wet)
		_box(Vector3(0.,bottom+.25,z),Vector3(WIDTH+.45,.6,span+.52),_wet)
		_solid("DeepArchPier",Vector3(0.,bottom+height*.5,z),Vector3(WIDTH+.18,height,span+.16))
		# Cutwaters are flush to the piers, never across the open channel.
		for s:float in [-1.,1.]:
			_box(Vector3(s*(HALF+.10),-6.41,z),Vector3(.68,3.99,span*.65),_wet)
	_pave()
	_deck_powder()
	_walls()
	_gate(-9.24,true)
	_gate(9.24,false)
	_approach(LAND.SOUTH_STONE_APPROACH,terrain)
	_approach(LAND.NORTH_STONE_APPROACH,terrain)
	for material: Material in _bins:
		var part:=MeshInstance3D.new()
		part.mesh=_curve_mesh((_bins[material] as SurfaceTool).commit())
		part.material_override=material
		add_child(part)
	set_meta("open_water_arches",3)
	set_meta("solid_masonry_barrels",3)
	set_meta("walkway_width",4.74)
	set_meta("stone_span_m",40.0)
	set_meta("horizontal_bend_m",7.0)
	add_child(load("res://scripts/props/high_lake_bridge_ornament.gd").new().build(self))
	add_child(load("res://scripts/props/high_lake_gate_detail.gd").new().build(self))
	return self

func _pave() -> void:
	for j in 24:
		for i in 7:
			var z:=float(j)*.915-10.55
			var x:=(i-3)*.92+.16*float(j%2)
			_box(Vector3(x,-.081,z),Vector3(.897,.158,.893),_trim if _rng.randf()<.31 else _stone)
	for side:float in [-1.,1.]:
		_box(Vector3(side*3.67,-.67,0),Vector3(.25,.67,22.),_stone)
		_box(Vector3(side*3.81,-.41,0),Vector3(.26,.25,22.),_trim)
		for j in range(-11,12):
			_box(Vector3(side*3.71,-.60,j*.931),Vector3(.25,.29,.56),_stone)

func _deck_powder()->void:
	_deck_tracks=SnowGround.new(Rect2(-77.,-838.,18.,42.),true)
	add_child(_deck_tracks)
	_deck_tracks.material.set_shader_parameter("depth",.062)
	var st:=_batch(_deck_tracks.material)
	for side:float in [-1.,1.]:
		for i in 108:
			var a:float=-10.97+21.94*float(i)/108.
			var b:float=-10.97+21.94*float(i+1)/108.
			for band in 8:
				var q:=PackedVector3Array()
				for uv:Vector2 in [Vector2(band,a),Vector2(band+1,a),Vector2(band+1,b),Vector2(band,b)]:
					var z:=uv.y
					var t:=uv.x/8.
					# Wind banks powder against the parapet and leaves a
					# broken toe across the paving. The unchanged track
					# shader still packs/pushes the same snow under feet.
					var drift:float=.054+.045*pow(.5+.5*sin(z*1.86+side*.7),1.5)
					drift+=.017*sin(z*6.3+side*2.1)*sin(t*PI)
					var mound:=drift*pow(1.-t,1.64)+.016*sin(t*PI)*(.65+.35*cos(z*4.5))
					q.append(Vector3(side*(3.17-_bank_width(z,side)*t),.006+mound-.029*pow(t,4.),z))
				_quad(st,q[0],q[1],q[2],q[3],Vector3.UP)
	set_meta("deck_edge_snow",true)

func _bank_width(local_z:float,side:float)->float:
	return .79+.36*sin(local_z*.91+side)+.16*sin(local_z*3.8+side*1.4)+.07*sin(local_z*7.4+side*.6)

func _ready()->void:
	if not is_instance_valid(_deck_tracks):return
	add_to_group("regional_powder_patches")
	_weather_tracks=get_tree().get_first_node_in_group("snowground") as SnowGround

func _process(_dt:float)->void:
	if is_instance_valid(_weather_tracks) and is_instance_valid(_deck_tracks):
		_deck_tracks.fill=_weather_tracks.fill

func stamp_if_snow(at:Vector3,radius:float,strength:float,heap:float)->void:
	if not is_instance_valid(_deck_tracks) or absf(at.y-LAND.BRIDGE_SOUTH.y)>.29:return
	if at.z<LAND.BRIDGE_NORTH.z or at.z>LAND.BRIDGE_SOUTH.z:return
	var x:=at.x-LAND.bridge_center_x(at.z)
	var z:float=(at.z-position.z)/STRETCH
	if absf(x)>3.34 or absf(x)<3.17-_bank_width(z,signf(x))-.12:return
	_deck_tracks.stamp(at,radius,strength,heap)

func _walls() -> void:
	for side:float in [-1.,1.]:
		_box(Vector3(side*3.33,.30,0),Vector3(.67,.60,21.95),_stone)
		_box(Vector3(side*3.33,.63,0),Vector3(.77,.15,21.95),_trim)
		_solid("StoneParapet",Vector3(side*3.33,.55,0),Vector3(.67,1.10,22.0))
		for i in range(-10,11):
			var z:=i*.99
			_box(Vector3(side*3.33,.89,z),Vector3(.69,.46,.58),_stone)
			_box(Vector3(side*3.33,1.146,z),Vector3(.75,.065,.65),_snow)
	for z:float in [-5.9,1.2,6.3]:
		var side:=1.0 if z>0. else -1.0
		_box(Vector3(side*2.96,1.48,z),Vector3(.11,2.91,.11),_wood)
		_box(Vector3(side*2.72,2.79,z),Vector3(.66,.10,.10),_wood)
		_lamp(Vector3(side*2.53,2.49,z),false)

func _gate(z:float,tall:bool) -> void:
	var platform_y:=4.00
	# Side blocks only, leaving a genuine 4.74m portal on the deck.
	for side:float in [-1.,1.]:
		_box(Vector3(side*3.10,1.38,z),Vector3(1.45,2.76,3.47),_stone)
		_solid("TowerPortalSide",Vector3(side*3.10,1.38,z),Vector3(1.45,2.76,3.47))
		_box(Vector3(side*3.18,.12,z),Vector3(1.65,.23,3.77),_trim)
		_box(Vector3(side*3.36,1.73,z),Vector3(.80,.13,2.8),_trim)
		for direction:float in [-1.,1.]:
			_lamp(Vector3(side*2.98,2.56,z+direction*1.99),true)
	_box(Vector3(0,3.44,z),Vector3(7.95,1.18,3.47),_stone)
	_box(Vector3(0,4.03,z),Vector3(8.25,.22,3.77),_trim)
	_solid("TowerPortalLintel",Vector3(0,3.47,z),Vector3(7.95,1.13,3.47))
	# Lower facade is a shallow true rounded reveal, above the door.
	for direction:float in [-1.,1.]:
		var tool:=_batch(_trim)
		for i in 13:
			var a:=PI*float(i)/13.;var b:=PI*float(i+1)/13.
			var zz:=z+direction*1.80
			var p:=Vector3(cos(a)*2.34,1.80+sin(a)*1.30,zz)
			var q:=Vector3(cos(b)*2.34,1.80+sin(b)*1.30,zz)
			var r:=Vector3(cos(b)*2.56,1.80+sin(b)*1.53,zz)
			var s:=Vector3(cos(a)*2.56,1.80+sin(a)*1.53,zz)
			_quad(tool,p,q,r,s,Vector3(0,0,direction))
	for side:float in [-1.,1.]:
		for j in range(-3,4):
			_box(Vector3(float(j)*1.08,platform_y+.22,z+side*1.64),Vector3(.59,.65,.42),_stone)
	for j in range(-2,3):
		for side:float in [-1.,1.]:
			var x:=j*1.13
			_box(Vector3(x,4.96,z+side*1.12),Vector3(.16,1.69,.16),Mats.lacquer())
			if j>-2:
				_box(Vector3(x-.56,4.96,z+side*1.14),Vector3(.97,.81,.08),Mats.plaster())
			_box(Vector3(x,4.36,z+side*1.21),Vector3(.98,.15,.12),_wood)
	_box(Vector3(0,5.75,z),Vector3(6.05,.26,2.75),_wood)
	_roof(Vector3(0,5.89,z),6.11,2.95,1.34,.62)
	if tall:
		_box(Vector3(0,6.66,z),Vector3(3.21,1.40,1.71),Mats.plaster())
		_box(Vector3(0,6.04,z),Vector3(3.48,.19,2.0),_wood)
		for x:float in [-1.48,0.,1.48]:
			for side:float in [-1.,1.]:
				_box(Vector3(x,6.77,z+side*.84),Vector3(.14,1.27,.14),Mats.lacquer())
		_roof(Vector3(0,7.36,z),3.74,2.09,1.02,.46)

func _roof(at:Vector3,width:float,depth:float,rise:float,over:float) -> void:
	var roof:=Architecture.roof(width,depth,rise,over,.43)
	roof.position=_warp(at)
	roof.scale.z=1.46
	add_child(roof)

func _lamp(at:Vector3,hang:bool) -> void:
	_box(at+Vector3.UP*.21,Vector3(.25,.10,.25),_wood)
	_box(at,Vector3(.25,.34,.25),_warm)
	_box(at-Vector3.UP*.21,Vector3(.24,.10,.24),_wood)
	if hang:
		_box(at+Vector3.UP*.38,Vector3(.035,.35,.035),_wood)

func _arc(z:float) -> void:
	# A full solid section from edge to edge, with only the water opening
	# cut out. Every spin of the vault has a closed convex stone volume.
	var field:=_batch(_stone)
	var barrel:=_batch(_wet)
	var bond:=Mats.jade_watergate_stone("arch")
	var body:=StaticBody3D.new()
	body.name="FullDepthStoneVault"
	add_child(body)
	var profile:=PackedVector2Array([Vector2(z+3.48,-4.67)])
	for j in range(21):
		var a:=PI*float(j)/20.
		profile.append(Vector2(z+cos(a)*2.60,SPRING+sin(a)*VAULT))
	profile.append(Vector2(z-3.48,-4.67))
	var upper:= -.24
	for j in profile.size()-1:
		var a:=profile[j];var b:=profile[j+1]
		var za:=a.x;var zb:=b.x;var ya:=a.y;var yb:=b.y
		_quad(barrel,Vector3(-HALF,ya,za),Vector3(HALF,ya,za),Vector3(HALF,yb,zb),Vector3(-HALF,yb,zb),Vector3.DOWN)
		for dir:float in [-1.,1.]:
			var x:=dir*HALF
			_quad(field,Vector3(x,ya,za),Vector3(x,yb,zb),Vector3(x,upper,zb),Vector3(x,upper,za),Vector3(dir,0,0))
		var corners:=PackedVector3Array()
		for x:float in [-HALF,HALF]:
			for p:Vector2 in [Vector2(ya,za),Vector2(yb,zb),Vector2(upper,za),Vector2(upper,zb)]:
				corners.append(_warp(Vector3(x,p.x,p.y)))
		var block:=ConvexPolygonShape3D.new()
		block.points=corners
		var col:=CollisionShape3D.new()
		col.shape=block
		body.add_child(col)
	for dir:float in [-1.,1.]:
		var ze:=z+dir*3.48
		_quad(field,Vector3(-HALF,-4.67,ze),Vector3(HALF,-4.67,ze),Vector3(HALF,upper,ze),Vector3(-HALF,upper,ze),Vector3(0,0,dir))
		var ring:=_batch(bond)
		for i in 19:
			var theta:=PI*(float(i)+.5)/19.
			var center:=Vector3(dir*(HALF+.115),SPRING+sin(theta)*(VAULT+.22),z+cos(theta)*2.77)
			var tangent:=Vector3(0.,cos(theta)*VAULT,-sin(theta)*2.77).normalized()
			var radial:=tangent.cross(Vector3.RIGHT).normalized()
			var basis:=Basis(Vector3.RIGHT,radial,tangent)
			var brick:=BoxMesh.new()
			brick.size=Vector3(.25,.43,.49+(1.0-absf(cos(theta)))*.027)
			ring.append_from(brick,0,Transform3D(basis,center))

func _approach_quad(route:Array,terrain) -> PackedVector3Array:
	var a: Vector3=route[0]
	var b: Vector3=route.back()
	var direction:=(b-a).slide(Vector3.UP).normalized()
	var q0:=a
	var q1:=b+direction*(3.65 if a.z==LAND.BRIDGE_SOUTH.z else .48)
	var left:=q1-Vector3.RIGHT*HALF
	var right:=q1+Vector3.RIGHT*HALF
	# Both outside vertices follow the finished road grade at the toe.
	# Share this exact strip with collision; no collision lip at the snow.
	var end_grade:float=terrain.land_face_y(q1.x,q1.z)
	left.y=clampf(terrain.land_face_y(left.x,left.z),end_grade-.17,end_grade+.17)+.055
	right.y=clampf(terrain.land_face_y(right.x,right.z),end_grade-.17,end_grade+.17)+.055
	return PackedVector3Array([q0+Vector3.RIGHT*HALF-position,
		q0-Vector3.RIGHT*HALF-position,left-position,right-position])

func _approach(route:Array,terrain) -> void:
	var points:=_approach_quad(route,terrain)
	var top:=SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stone courses conform to the physical ground for this landing.
	for row in 24:
		var t0:=float(row)/24.
		var t1:=float(row+1)/24.
		for col in 10:
			var u0:=float(col)/10.
			var u1:=float(col+1)/10.
			var quad:=PackedVector3Array()
			for uv:Vector2 in [Vector2(u0,t0),Vector2(u1,t0),Vector2(u1,t1),Vector2(u0,t1)]:
				var q:=points[0].lerp(points[3],uv.y).lerp(points[1].lerp(points[2],uv.y),uv.x)
				q.y=terrain.land_face_y(q.x+position.x,q.z+position.z)-position.y+.045
				quad.append(q)
			_quad(top,quad[0],quad[1],quad[2],quad[3],Vector3.UP)
	var view:=MeshInstance3D.new()
	view.mesh=top.commit()
	view.material_override=_trim
	add_child(view)

func _warp(p:Vector3) -> Vector3:
	var t:=clampf((11.-p.z)/22.,0.,1.)
	return Vector3(p.x+LAND.bridge_offset(t),p.y,p.z*STRETCH)

func _curve_mesh(in_mesh:ArrayMesh) -> ArrayMesh:
	var curved:=ArrayMesh.new()
	for i in in_mesh.get_surface_count():
		var data:=in_mesh.surface_get_arrays(i)
		var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV] if data[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		for j in verts.size():
			var p:=verts[j]
			var jac:float=(_warp(p+Vector3.BACK*.015).x-_warp(p-Vector3.BACK*.015).x)/.03
			verts[j]=_warp(p)
			if j<normals.size():
				var n:=normals[j]
				normals[j]=Vector3(n.x,n.y,(n.z-n.x*jac)/STRETCH).normalized()
			if j<uv.size():uv[j].x*=1.18
		data[Mesh.ARRAY_VERTEX]=verts
		data[Mesh.ARRAY_NORMAL]=normals
		if not uv.is_empty():data[Mesh.ARRAY_TEX_UV]=uv
		curved.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return curved

func _solid(label:String,at:Vector3,size:Vector3) -> void:
	var node:=StaticBody3D.new()
	node.name=label
	if label=="ContinuousStoneDeck":
		var faces:=PackedVector3Array()
		var top:=at.y+size.y*.5
		for i in 22:
			var a:=at.z-size.z*.5+size.z*float(i)/22.
			var b:=at.z-size.z*.5+size.z*float(i+1)/22.
			var lo:=at.x-size.x*.5;var hi:=at.x+size.x*.5
			var p:=_warp(Vector3(lo,top,a))
			var q:=_warp(Vector3(hi,top,a))
			var r:=_warp(Vector3(hi,top,b))
			var s:=_warp(Vector3(lo,top,b))
			_floor_triangle(faces,p,q,r)
			_floor_triangle(faces,p,r,s)
		var deck:=ConcavePolygonShape3D.new()
		deck.backface_collision=false
		deck.set_faces(faces)
		var col:=CollisionShape3D.new();col.shape=deck;node.add_child(col)
	else:
		var pieces:=ceili(size.z/1.1) if label=="StoneParapet" else 1
		for i in pieces:
			var z0:=at.z-size.z*.5+size.z*float(i)/pieces
			var z1:=at.z-size.z*.5+size.z*float(i+1)/pieces
			var corners:=PackedVector3Array()
			for x:float in [at.x-size.x*.5,at.x+size.x*.5]:
				for y:float in [at.y-size.y*.5,at.y+size.y*.5]:
					for z:float in [z0,z1]:corners.append(_warp(Vector3(x,y,z)))
			var shape:=ConvexPolygonShape3D.new()
			shape.points=corners
			var col:=CollisionShape3D.new();col.shape=shape;node.add_child(col)
	add_child(node)

func _floor_triangle(faces:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3) -> void:
	# Godot uses clockwise front faces. Make collisions one-sided so a
	# back face cannot wrench a capsule into a seam when walking uphill.
	faces.append(a)
	if (c-a).cross(b-a).y>0.:
		faces.append(b)
		faces.append(c)
	else:
		faces.append(c)
		faces.append(b)

func _batch(mat:Material) -> SurfaceTool:
	if not _bins.has(mat):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_bins[mat]=tool
	return _bins[mat]

func _box(at:Vector3,size:Vector3,mat:Material) -> void:
	var b:=BoxMesh.new()
	b.size=size
	# A straight primitive spanning the entire bridge only has vertices
	# at its ends. Subdivide its long faces before bending them, so the
	# continuous stonework stays attached to every pier and parapet.
	b.subdivide_depth=maxi(0,ceili(size.z/.65)-1)
	_batch(mat).append_from(b,0,Transform3D(Basis.IDENTITY,at))

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3) -> void:
	var n:=(c-a).cross(b-a).normalized()
	if n.dot(normal)<0.:
		var t:=b;b=d;d=t
		n=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c,a,c,d]:
		st.set_normal(n)
		st.set_uv(Vector2(p.z if absf(n.x)>.6 else p.x,p.y if absf(n.y)<.67 else p.z)*.55)
		st.add_vertex(p)
