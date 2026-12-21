extends RefCounted
## Ground cover is seated on visual terrain and never adds collision. Only
## the fringes of the location are planted; the walking line stays open.
const POCKETS := [
	Vector3(68.6,-2.1,3.4),Vector3(72.25,-5.7,2.8),
	Vector3(69.4,2.0,3.7),Vector3(75.3,-6.4,2.7),
	Vector3(85.5,7.4,3.6),Vector3(85.0,1.1,3.1),
	Vector3(88.0,-6.5,3.3),Vector3(95.2,-8.9,3.7)
]
const BUDGET:=34
const WET_FLOOR:=19.57

static func install(parent: Node3D, terrain: Terrain, samples: PackedVector3Array)->void:
	# Reuse the existing opaque, five-blade wind mesh; local patches have a
	# fixed cap and clip per viewport rather than spawning per player.
	var blade:Mesh=load("res://scripts/frostbite_windgrass.gd")._blade_mesh(5)
	var tarn=load("res://scripts/glacier_tarn.gd")
	var gravel:=Terrain.kit_mesh("rocks_c")
	var cover:=Node3D.new()
	cover.name="GlacierWeatheredShoulders"
	parent.add_child(cover)
	for i in POCKETS.size():
		var spec:Vector3=POCKETS[i]
		var rng:=RandomNumberGenerator.new()
		rng.seed=93061+i*367
		var grass_at:Array[Transform3D]=[]
		var frost:Array[Color]=[]
		var stones:Array[Transform3D]=[]
		var center:=Vector3(spec.x,terrain.visual_surface_y(spec.x,spec.y,samples),spec.y)
		if not center.is_finite():continue
		for j in BUDGET*5:
			if grass_at.size()>=BUDGET:break
			var a:=rng.randf_range(-PI,PI)
			var r:=sqrt(rng.randf())
			var p:=Vector2(spec.x,spec.y)+Vector2(cos(a),sin(a)*.68).rotated(-.40)*(r*spec.z)
			if tarn.water_clear(p.x,p.y) or tarn.trail_sample(p.x,p.y).x<1.76 or Paths.weight(p.x,p.y)>.05:
				continue
			if tarn.RACE_CANOPY_CLEAR.grow(.45).has_point(Vector3(p.x,24.,p.y)):continue
			var y:=terrain.visual_surface_y(p.x,p.y,samples)
			if not is_finite(y) or y<WET_FLOOR:continue
			var dx:=terrain.visual_surface_y(p.x+.29,p.y,samples)-terrain.visual_surface_y(p.x-.29,p.y,samples)
			var dz:=terrain.visual_surface_y(p.x,p.y+.29,samples)-terrain.visual_surface_y(p.x,p.y-.29,samples)
			var normal:=Vector3(-dx,.58,-dz).normalized()
			if normal.y<.71:continue
			# Thin tufts along streaks of windblown grit, not a green carpet.
			var grouping:=sin(p.x*1.18-p.y*.88)*cos(p.y*.74+p.x*.25)
			if rng.randf()>.45+grouping*.29+(1.0-r)*.34:continue
			var local:=Vector3(p.x,y-.022,p.y)-center
			var angle:=rng.randf_range(0.,TAU)
			var hh:=rng.randf_range(.53,1.09)
			var tuft:=Basis(Vector3.UP,angle).scaled(Vector3(rng.randf_range(.56,1.21),hh,hh))
			grass_at.append(Transform3D(tuft,local))
			frost.append(Color(clampf(.43-grouping*.34+rng.randf_range(-.15,.22),.06,.82),0.,0.))
			if not gravel.is_empty() and j%4==0 and stones.size()<8:
				var m:Mesh=gravel[0]
				var dims:=m.get_aabb().size
				var g:=rng.randf_range(.10,.25)
				var b:=Basis(Vector3.UP,angle).scaled(Vector3(g/maxf(dims.x,.01),g*.26/maxf(dims.y,.01),g*.85/maxf(dims.z,.01)))
				stones.append(Transform3D(b,local-b*m.get_aabb().get_center()))
		_add_batch(cover,center,blade,grass_at,frost,"SedgePatch%d"%i)
		if not gravel.is_empty():
			_add_batch(cover,center,gravel[0],stones,[],"GritShelf%d"%i)

static func _add_batch(parent:Node3D, center:Vector3, mesh:Mesh, poses:Array[Transform3D], colors:Array, label:String)->void:
	if poses.is_empty():return
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=not colors.is_empty()
	batch.mesh=mesh
	batch.instance_count=poses.size()
	for i in poses.size():
		batch.set_instance_transform(i,poses[i])
		if not colors.is_empty():batch.set_instance_custom_data(i,colors[i])
	var n:=MultiMeshInstance3D.new()
	n.name=label
	n.position=center
	n.multimesh=batch
	n.visibility_range_end=30.
	n.visibility_range_end_margin=4.
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(n)
