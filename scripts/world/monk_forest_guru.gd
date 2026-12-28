extends RefCounted
## Sole existing meditation statue, relocated beside the authentic forest shrine.
## Native surveyed shrine shoulder. Does not alter terrain, routes, trees or NPCs.
const KEEPER_SITE:=Vector2(-19.5,-425.)
const VIEW_SITE:=Vector2(-19.27563,-428.3193)
static func build(mountain:Node)->StaticBody3D:
	var at:=KEEPER_SITE
	var lo:float=mountain.land_face_y(at.x,at.y);var hi:=lo
	for i in 8:
		var q:=at+Vector2.from_angle(TAU*float(i)/8.)*1.15
		var y:float=mountain.land_face_y(q.x,q.y)
		lo=minf(lo,y);hi=maxf(hi,y)
	if hi-lo>.12:return null
	var path:="res://assets/models/props/stiffles_guru.glb"
	if not ResourceLoader.exists(path):return null
	var packed:=load(path) as PackedScene
	if packed==null:return null
	var model:=packed.instantiate() as Node3D
	if model==null:return null
	# Preserve the authentic art and its original toon material: proportional
	# 2.4m scale fits the forest shrine shoulder, with no reshaped mesh.
	model.scale=Vector3.ONE*2.4
	model.position.y=.55
	Anime.toonify(model)
	var native_hulls:Array[ConvexPolygonShape3D]=[]
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if part.mesh==null:continue
		var shape:=part.mesh.create_convex_shape(true,true)
		if shape==null or shape.points.size()<4:continue
		# Transform real native convex points into the body-local coordinates.
		var xf:=Transform3D.IDENTITY
		var node:Node3D=part
		while node!=model:
			xf=node.transform*xf
			node=node.get_parent() as Node3D
		xf=model.transform*xf
		var pts:=PackedVector3Array()
		for p in shape.points:pts.append(xf*p)
		var hull:=ConvexPolygonShape3D.new();hull.points=pts;native_hulls.append(hull)
	if native_hulls.is_empty():
		model.free();return null
	var root:=StaticBody3D.new();root.name="MeditatingStiffles"
	root.position=Vector3(at.x,lo,at.y)
	var look:=VIEW_SITE-at
	root.rotation.y=atan2(look.x,look.y)
	# The two stone/gold tiers are actual visible plinth geometry. Convex
	# collisions follow the taper instead of extending where there is no art.
	for spec in [[1.17,1.09,.32,.16,Mats.town_footing()],
			[1.09,1.04,.23,.435,Mats.gold()]]:
		var mesh:=CylinderMesh.new();mesh.bottom_radius=spec[0];mesh.top_radius=spec[1];mesh.height=spec[2];mesh.material=spec[4]
		var mi:=MeshInstance3D.new();mi.mesh=mesh;mi.position.y=spec[3];root.add_child(mi)
		var cs:=CollisionShape3D.new();cs.shape=mesh.create_convex_shape(true,true);cs.position.y=mi.position.y;root.add_child(cs)
	root.add_child(model)
	for hull in native_hulls:
		var cs:=CollisionShape3D.new();cs.shape=hull;root.add_child(cs)
	return root


