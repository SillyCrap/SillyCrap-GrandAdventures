extends RefCounted
## Small rock shoulders anchored to the actual Tarn height field. The
## channel, pools and overlook path retain their present centerlines.
const BANKS := preload("res://scripts/glacier_asset_banks.gd")
const STEPS := 9
const ACROSS := 7

static func build(parent:Node3D,terrain:Terrain,samples:PackedVector3Array,route:Array)->int:
	var rng:=RandomNumberGenerator.new()
	rng.seed=62113
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var used:=0
	# segment, position, side, length, width, height. Rock belongs in a
	# handful of places, not a curb the whole way down the water.
	for spec:Array in [[3,.63,-1.,2.9,1.95,.48],[4,.36,1.,2.0,1.74,.58],
			[5,.31,-1.,2.5,1.65,.49],[5,.78,1.,1.95,2.2,.53],[6,.59,-1.,2.0,1.70,.37]]:
		var a:Vector3=route[spec[0]]
		var b:Vector3=route[spec[0]+1]
		var v:=Vector2(b.x-a.x,b.z-a.z).normalized()
		var n:=Vector2(-v.y,v.x)*float(spec[2])
		var on:=Vector2(a.x,a.z).lerp(Vector2(b.x,b.z),spec[1])
		var verts:=PackedVector3Array()
		var long:float=spec[3]
		var wide:float=spec[4]
		var high:float=spec[5]
		var base:=on+n*(1.93+wide*.50)
		for i in STEPS:
			var u:=float(i)/float(STEPS-1)*2.-1.
			for j in ACROSS:
				var w:=float(j)/float(ACROSS-1)*2.-1.
				var slope_width:float=maxf(.52,1.-.26*u*u)
				var q:=base+v*(u*long*.5)+n*(w*wide*.5*slope_width)
				if i>0 and i<STEPS-1 and j>0 and j<ACROSS-1:
					q+=v*rng.randf_range(-.075,.075)+n*rng.randf_range(-.079,.079)
				var y:=terrain.visual_surface_y(q.x,q.y,samples)
				if not is_finite(y):return 0
				var border:=1.-smoothstep(.53,1.,maxf(absf(u),absf(w)))
				var terrace:=1.-smoothstep(.52,.93,absf(w+.13))
				var broken:=.75+.25*sin(2.4+float(spec[0])*3.4+u*5.3+w*2.8)
				var raised:=high*terrace*broken*border-.13
				verts.append(Vector3(q.x,y+raised,q.y))
		for i in STEPS-1:
			for j in ACROSS-1:
				var k:=i*ACROSS+j
				var q:=verts[k]
				var r:=verts[k+ACROSS]
				var s:=verts[k+1]
				var t:=verts[k+ACROSS+1]
				_up_face(strip,q,r,s)
				_up_face(strip,r,t,s)
		used+=1
	strip.generate_normals()
	var m:=MeshInstance3D.new()
	m.name="FittedSpillwayBedrockLedges"
	m.mesh=strip.commit()
	m.material_override=BANKS.finish()
	parent.add_child(m)
	m.set_meta("shelves",used)
	return used

static func _up_face(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	# Godot uses clockwise front faces.
	var second:=b
	var third:=c
	if (b-a).cross(c-a).y>0.0:
		second=c
		third=b
	for v:Vector3 in [a,second,third]:
		tool.set_uv(Vector2(v.x,v.z)*.40)
		tool.add_vertex(v)
