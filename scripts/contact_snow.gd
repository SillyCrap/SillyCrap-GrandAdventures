extends RefCounted
## Low, discontinuous wind-packed drifts at real foundations and boulders.
## These are terrain-seated skirts, not extra collision or interaction layers.
var _terrain: Terrain
var _surface := PackedVector3Array()
var _batch: SurfaceTool
var _faces := 0


func start(field: Terrain) -> RefCounted:
	_terrain = field
	_surface = field.visual_surface_vertices()
	_batch = SurfaceTool.new()
	_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	return self


func against_house(transform_: Transform3D, w: float, d: float, plot: int) -> void:
	# Keep the central front bay (doors) clear. The same wind deposits
	# uneven amounts on the sheltered side of successive house lots.
	var wash := sin(float(plot)*3.41)*.50+.50
	var sx := 1.0 if plot%3 != 1 else -1.0
	var depth := d*.50+.26
	var face := (w*.50+.25)*sx
	_run(transform_,Vector2(face,-depth*.79),Vector2(face,depth*.88),Vector2(sx,0),
		.62+.24*wash,.17+.105*wash,plot+.8)
	var back: float = -depth
	_run(transform_,Vector2(-w*.45,back),Vector2(w*.42,back),Vector2(0,-1),
		.55+.19*(1.0-wash),.15+.095*(1.0-wash),plot+5.9)
	# Snow tongues at two front corners follow the foundation; no
	# continuous ridge crosses the threshold.
	if plot%3 != 2:
		var a := Vector2(-w*.51,d*.50+.24)
		var b := Vector2(-w*.29,d*.50+.24)
		_run(transform_,a,b,Vector2(0,1),.60,.19,plot+11.5)


func against_rock(at: Vector3, scale_: float, variation: int) -> void:
	# Only the downhill lee foot of larger rocks collects a crescent.
	var n := float(variation)
	var transform_ := Transform3D(Basis(Vector3.UP,.43*n+.66),at)
	_run(transform_,Vector2(-scale_*.35,-scale_*.13),Vector2(scale_*.31,-scale_*.11),
		Vector2(0,-1),scale_*.31,minf(.27,scale_*.095),n+22.1)


func _run(xf: Transform3D,a: Vector2,b: Vector2,outward: Vector2,max_width: float,head: float,seed_: float)->void:
	if _surface.is_empty(): return
	const ACROSS := [-.18,.12,.38,.69,1.0]
	var rows:Array[PackedVector3Array]=[]
	var course_count := maxi(5,ceili(a.distance_to(b)*2.7))
	for row in course_count+1:
		var f:=float(row)/course_count
		var tip := pow(maxf(0.0,sin(PI*f)),.55)
		var width := max_width*(.36+.64*tip)*(.84+.15*cos(f*12+seed_)+.16*sin(f*5.8+seed_*.65))
		var lump := head*tip*(.64+.33*sin(f*7.0+seed_*.81)+.19*cos(f*15.0+seed_*1.8))
		var parts:=PackedVector3Array()
		for j in ACROSS.size():
			var u:float=ACROSS[j]
			var p:=a.lerp(b,f)+outward*(u*width+.08*sin(f*7.74+seed_))
			var map:Vector3=xf*Vector3(p.x,0,p.y)
			var land:=_terrain.visual_surface_y(map.x,map.z,_surface)
			var mound:float=[.70,1.0,.69,.30,-.15][j]
			map.y=land+lump*mound-.022+(1.0-u)*.017*sin(j+row*.71+seed_*.7)
			parts.append(map)
		rows.append(parts)
	for i in course_count:
		for j in ACROSS.size()-1:
			_tri(rows[i][j],rows[i+1][j],rows[i][j+1])
			_tri(rows[i][j+1],rows[i+1][j],rows[i+1][j+1])


func _tri(a:Vector3,b:Vector3,c:Vector3)->void:
	if (c-a).cross(b-a).y<0.0:
		_batch.add_vertex(a);_batch.add_vertex(c);_batch.add_vertex(b)
	else:
		_batch.add_vertex(a);_batch.add_vertex(b);_batch.add_vertex(c)
	_faces+=1


func install(parent:Node3D,label:String)->void:
	if _faces==0:return
	_batch.generate_normals()
	var buildup := MeshInstance3D.new()
	buildup.name=label
	buildup.mesh=_batch.commit()
	buildup.material_override=Terrain.material()
	buildup.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(buildup)
