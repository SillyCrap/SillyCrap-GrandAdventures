extends RefCounted
const SEAT:=preload("res://scripts/terrain_prop_seating.gd")
const LAYOUT:=preload("res://scripts/terrain_dressing_layout.gd")
const STONE:=preload("res://scripts/glacier_asset_banks.gd")
const SNOW:=preload("res://assets/shared/world_detail/snow_04_color.webp")
const NORMAL:=preload("res://assets/shared/world_detail/snow_04_normal.webp")
const ROUGH:=preload("res://assets/shared/world_detail/snow_04_roughness.webp")
const BATCHES:=preload("res://scripts/glacier_rough_ground.gd")
const AREA:=Rect2(65.0,-14.0,29.0,30.0)

static func install(parent:Node3D,terrain:Terrain,points:PackedVector3Array)->bool:
	var tarn=load("res://scripts/glacier_tarn.gd")
	var rocks:=Terrain.kit_mesh("rocks_d")
	var grit:=Terrain.kit_mesh("rocks_c")
	var pine:=Terrain.pine_kit()
	var bush:=Terrain.kit_mesh("bush_snow")
	if rocks.is_empty() or grit.is_empty() or pine.is_empty() or bush.is_empty():return false
	var sample:=func(p:Vector2)->Vector2:
		var y:=terrain.visual_surface_y(p.x,p.y,points)
		if not is_finite(y) or y<19.7:return Vector2(INF,INF)
		var dx:=terrain.visual_surface_y(p.x+.34,p.y,points)-terrain.visual_surface_y(p.x-.34,p.y,points)
		var dz:=terrain.visual_surface_y(p.x,p.y+.34,points)-terrain.visual_surface_y(p.x,p.y-.34,points)
		return Vector2(y,Vector3(-dx,.68,-dz).normalized().y)
	var clear:=func(p:Vector2,radius:float)->bool:
		if Paths.weight(p.x,p.y)>.04:return false
		if preload("res://scripts/glacier_lower_walk.gd").distance(p)<1.18+radius:return false
		if float(tarn.trail_sample(p.x,p.y).x)<1.7+radius:return false
		if tarn.RACE_CANOPY_CLEAR.grow(radius+.30).has_point(Vector3(p.x,24.,p.y)):return false
		for off:Vector2 in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var q:=p+off*radius
			if tarn.water_clear(q.x,q.y):return false
		return true
	var shore:=func(p:Vector2)->bool:
		for d:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(.707,.707),Vector2(-.707,.707)]:
			var q:=p+d*3.5
			if tarn.water_clear(q.x,q.y):return true
		return false
	var rows:=LAYOUT.plan(AREA,271084,sample,clear,420,shore)
	if rows.is_empty():return false
	var drift:=SphereMesh.new()
	drift.radial_segments=13
	drift.rings=5
	var powder:=StandardMaterial3D.new()
	powder.albedo_texture=SNOW
	powder.roughness_texture=ROUGH
	powder.normal_enabled=true
	powder.normal_texture=NORMAL
	powder.normal_scale=.55
	powder.uv1_triplanar=true
	powder.uv1_world_triplanar=true
	powder.uv1_scale=Vector3.ONE*.64
	drift.material=powder
	var blade:Mesh=load("res://scripts/frostbite_windgrass.gd")._blade_mesh(6)
	var meshes:Dictionary={&"grass":blade,&"gravel":grit[0],&"rock":rocks[0],&"snow":drift,&"tree":pine[0],&"snow_bush":bush[0]}
	var budget:Dictionary={&"tree":7,&"rock":29,&"snow":48,&"gravel":77,&"grass":194,&"snow_bush":20}
	var footprints:Dictionary={}
	for f:StringName in meshes:
		if f!=&"grass":
			footprints[f]=SEAT.supports(meshes[f],.17 if f in [&"tree",&"snow_bush"] else .34)
	var surface:=func(p:Vector2)->float:return terrain.visual_surface_y(p.x,p.y,points)
	var count:Dictionary={}
	var seated:=0
	var rejected:=0
	var blocks:Dictionary={}
	for row:Dictionary in rows:
		var f:StringName=row.family
		if int(count.get(f,0))>=int(budget[f]):continue
		var p:Vector3=row.at
		var s:float=row.size
		var mesh:Mesh=meshes[f]
		var extent:=mesh.get_aabb()
		var d:=extent.size
		var shape:=Vector3.ONE

		match f:
			&"grass":shape=Vector3.ONE*lerpf(.68,1.42,s)
			&"gravel":shape=Vector3(.26,.12,.21)*lerpf(.65,1.55,s)/d
			&"rock":shape=Vector3(1.34,.76,1.08)*lerpf(.58,1.28,s)/d
			&"snow":shape=Vector3(1.10,.26,.81)*lerpf(.59,1.31,s)/d
			&"tree":shape=Vector3(1.35,2.45,1.35)*lerpf(.75,1.28,s)/d
			&"snow_bush":shape=Vector3(1.10,.71,.93)*lerpf(.62,1.19,s)/d
		var b:=Basis(Vector3.UP,row.yaw).scaled(shape)
		# Broad low clumps follow the terrain tangent so they taper into
		# sloping ground instead of hanging off it like flat discs.
		if f in [&"snow",&"gravel",&"rock"]:
			var dx:=terrain.visual_surface_y(p.x+.34,p.z,points)-terrain.visual_surface_y(p.x-.34,p.z,points)
			var dz:=terrain.visual_surface_y(p.x,p.z+.34,points)-terrain.visual_surface_y(p.x,p.z-.34,points)
			var n:=Vector3(-dx,.68,-dz).normalized()
			b=Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,n),.68 if f==&"rock" else 1.0))*b
		var contact:=extent.get_center() if f!=&"grass" else Vector3.ZERO
		if f==&"tree" or f==&"snow_bush":contact.y=extent.position.y
		p-=b*contact
		if f==&"grass":
			p.y-=.008
		else:
			var rooted:=f in [&"tree",&"snow_bush"]
			var embed:=.047 if rooted else (.075 if f==&"rock" else .017)
			var limit:=.42 if f==&"rock" else (.34 if rooted else .22)
			var fit:=SEAT.fit(Transform3D(b,p),footprints[f],surface,embed,limit,rooted)
			if not is_finite(fit.x):
				rejected+=1
				continue
			p.y+=fit.x
			seated+=1
		var key:=Vector2i(floori(p.x/14.0),floori(p.z/14.0))
		if not blocks.has(key):blocks[key]={}
		var group:Dictionary=blocks[key]
		if not group.has(f):group[f]={"poses":[],"colors":[]}
		group[f].poses.append(Transform3D(b,p))
		if f==&"grass":group[f].colors.append(Color(lerpf(.76,.20,row.pocket),0.,0.))
		count[f]=int(count.get(f,0))+1
	var cover:=Node3D.new()
	cover.name="GlacierProceduralDressing"
	parent.add_child(cover)
	for key:Vector2i in blocks:
		var group:Dictionary=blocks[key]
		for f:StringName in group:
			var poses:Array[Transform3D]=[]
			poses.assign(group[f].poses)
			var center:=Vector3.ZERO
			for tr:Transform3D in poses:center+=tr.origin
			center/=float(poses.size())
			for i in poses.size():
				var tr:=poses[i]
				tr.origin-=center
				poses[i]=tr
			BATCHES._add_batch(cover,center,meshes[f],poses,group[f].colors,"%s_%d_%d"%[f,key.x,key.y])
			var inst:=cover.get_child(-1) as MultiMeshInstance3D
			if f==&"rock":inst.material_override=STONE.finish()
			if f==&"tree":inst.visibility_range_end=48.
	cover.set_meta("counts",count)
	cover.set_meta("seating",Vector2i(seated,rejected))
	return true
