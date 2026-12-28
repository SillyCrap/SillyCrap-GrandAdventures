extends RefCounted
## Surveyed secluded mountain ruin on the ridge beyond the old rope crossing.
## All coordinates are world-space in the exact high mountain bake. No terrain
## moves, no shortcut teleports, no new checkpoint, no altered public roads.
const ALTAR:=Vector3(-138.5,137.65,-699.75)
const YAW:=2.0
const BRIDGE_A:=Vector3(-96.,148.65,-734.)
const BRIDGE_B:=Vector3(-124.,136.99,-701.)
const SAG:=.70
const LEGACY_HONEY:=["pot:-3220:-3170","pot:-3100:-3170","pot:-2980:-3170"]
const INBOUND:=[Vector2(-94.,-738.),Vector2(-94.,-737.),Vector2(-94.,-736.),Vector2(-95.,-735.),Vector2(-96.,-734.)]
const OUTBOUND:=[Vector2(-124.,-701.),Vector2(-124.97,-699.86),Vector2(-125.94,-698.71),Vector2(-127.25,-698.65),Vector2(-129.,-699.35),Vector2(-131.,-700.5),Vector2(-133.,-701.),Vector2(-134.,-702.)]

static func offset(p:Vector3)->Vector3:
	return ALTAR+Basis(Vector3.UP,YAW)*p

static func foot(high,p:Vector3)->Vector3:
	return Vector3(p.x,high.land_face_y(p.x,p.z),p.z)

static func build(high)->Node3D:
	var root:=Node3D.new();root.name="OldShrineCrossing"
	var bridge:=RopeBridge.new().build(BRIDGE_A,BRIDGE_B,SAG,true,false)
	bridge.name="AncientRopeBridge";root.add_child(bridge)
	var forward:Vector3=(BRIDGE_B-BRIDGE_A).slide(Vector3.UP).normalized()
	_threshold(root,high,BRIDGE_A,-forward)
	_threshold(root,high,BRIDGE_B,forward)
	# Real ground supports both ancient banks; narrow beaten-earth remnants
	# are visual-only, draped exactly onto original terrain (no hidden floor).
	_trail(root,high,INBOUND,"OldApproach")
	_trail(root,high,OUTBOUND,"RuinedTempleTrail")
	return root

static func _threshold(parent:Node3D,high,deck:Vector3,landward:Vector3)->void:
	# A short worn timber threshold bridges only the surveyed end height
	# difference. Its top is sampled above ground, and shares its exact visible
	# triangles with collision; never cover the main route or generate a ramp
	# through a solid outcrop. Stone bank posts bear directly on the terrain.
	var side:=Vector3.UP.cross(landward).normalized()
	var points:Array[PackedVector3Array]=[]
	for i in 13:
		var t:=float(i)/12.
		var mid:=deck+landward*t*2.4
		var row:=PackedVector3Array()
		for j in 5:
			var p:=mid+side*(float(j)-2.)*.46
			var ground:float=high.land_face_y(p.x,p.z)
			p.y=lerpf(deck.y+.018,ground+.045,smoothstep(0.,1.,t))
			if i>0:p.y=maxf(p.y,ground+.024)
			row.append(p)
		points.append(row)
	var mesh_tool:=SurfaceTool.new();mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size()-1:
		for j in 4:
			_quad(mesh_tool,points[i][j],points[i+1][j],points[i+1][j+1],points[i][j+1])
	mesh_tool.generate_normals()
	var mesh:=mesh_tool.commit()
	var body:=StaticBody3D.new();body.name="WeatheredBankThreshold"
	var view:=MeshInstance3D.new();view.mesh=mesh;view.material_override=Mats.dark_wood();body.add_child(view)
	var shape:=CollisionShape3D.new();shape.shape=mesh.create_trimesh_shape();body.add_child(shape);parent.add_child(body)
	# Tucked timber sills/foundations at the sides, never across the walkway.
	for k in [-1.,1.]:
		var at:Vector3=deck+side*float(k)*.98
		var floor:float=high.land_face_y(at.x,at.z)
		var height:=maxf(.15,deck.y-floor+.14)
		var pier:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(.24,height,.32);pier.mesh=box;pier.material_override=Mats.dark_wood();pier.position=Vector3(at.x,floor+height*.5-.04,at.z);parent.add_child(pier)

static func _trail(parent:Node3D,high,route:Array,label:String)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array[PackedVector3Array]=[]
	for i in route.size()-1:
		var a:Vector2=route[i];var b:Vector2=route[i+1]
		var count:=maxi(1,ceili(a.distance_to(b)/.25))
		for j in count+1:
			if i>0 and j==0:continue
			var t:=float(j)/count;var p:=a.lerp(b,t);var tangent:Vector2=(b-a).normalized()
			if j==0 and i>0:tangent=((route[i+1]-route[i-1]) as Vector2).normalized()
			if j==count and i<route.size()-2:tangent=((route[i+2]-route[i]) as Vector2).normalized()
			var right:=Vector2(-tangent.y,tangent.x)
			var row:=PackedVector3Array()
			for k in 5:
				var width:=.68+.10*sin(p.x*2.4+p.y*.75)
				var pp:=p+right*(float(k)-2.)*width*.5
				row.append(Vector3(pp.x,high.land_face_y(pp.x,pp.y)+.035,pp.y))
			rows.append(row)
	var edge_alpha:=[0.,.62,1.,.62,0.]
	for i in rows.size()-1:
		var fade0:=clampf(float(mini(i,rows.size()-1-i))/4.,0.,1.)
		var fade1:=clampf(float(mini(i+1,rows.size()-2-i))/4.,0.,1.)
		for j in 4:
			var a:Vector3=rows[i][j];var b:Vector3=rows[i+1][j];var c:Vector3=rows[i+1][j+1];var d:Vector3=rows[i][j+1]
			var av:float=edge_alpha[j]*fade0;var bv:float=edge_alpha[j]*fade1;var cv:float=edge_alpha[j+1]*fade1;var dv:float=edge_alpha[j+1]*fade0
			if (b-a).cross(c-a).y>0.:
				var swap:=b;b=d;d=swap;var val:float=bv;bv=dv;dv=val
			for entry in [[a,av],[b,bv],[c,cv],[a,av],[c,cv],[d,dv]]:
				st.set_color(Color(1.,1.,1.,entry[1]));st.add_vertex(entry[0])
	st.generate_normals()
	var mat:=ShaderMaterial.new();mat.shader=preload("res://shaders/goat_shrine_worn_trail.gdshader")
	mat.set_shader_parameter("tread_color",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	mat.set_shader_parameter("tread_normal",preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp"))
	mat.set_shader_parameter("tread_rough",preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp"))
	var view:=MeshInstance3D.new();view.name=label;view.mesh=st.commit();view.material_override=mat;view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(view)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	# Enforce Godot's clockwise winding for the upward physical face.
	if (b-a).cross(c-a).y>0.:
		var swap:=b;b=d;d=swap
	for p in [a,b,c,a,c,d]:
		st.set_uv(Vector2(p.x,p.z)*.65);st.add_vertex(p)
