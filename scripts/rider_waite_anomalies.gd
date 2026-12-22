extends Node3D
## Local, deliberately impossible mineral geology. It is atmosphere only:
## no portal, boss, world quake, global camera filter, or moving ground.
const PLAN:=preload("res://scripts/scary_mansion_plan.gd")
const ROOT_CLEAR:=7.25
var mountain:Node
var anchors:Array[Vector3]=[]
var monument_count:=0
var root_shapes:Array[Transform3D]=[]
var root_violet:Array[Transform3D]=[]
var arc_shapes:Array[Transform3D]=[]
var hover_transforms:Array[Transform3D]=[]
var suspended:Array[Dictionary]=[]
var sparks:Array[Dictionary]=[]
var mist:Array[MeshInstance3D]=[]
var mist_ids:Array[int]=[]
var lights:Array[OmniLight3D]=[]
var light_ids:Array[int]=[]
var _mist_mat:StandardMaterial3D
var spark_visual:MultiMeshInstance3D
var hover_mm:MultiMesh
var spark_mm:MultiMesh
var arc_mat:StandardMaterial3D
var jade:StandardMaterial3D
var violet:StandardMaterial3D
var _clock:=0.
var _scan:=0.
var _near:=true
var _mobile:=false
var _active_centers:Array[int]=[]
var _rng:=RandomNumberGenerator.new()
static func install(manor:Node3D,high:Node)->Node3D:
	var n:=load("res://scripts/rider_waite_anomalies.gd").new() as Node3D
	n.name="RiderWaiteAnomalyField";n.mountain=high;manor.add_child(n);n._build();return n
func _height(p:Vector2)->float:
	return mountain.land_face_y(p.x+PLAN.CENTER.x,p.y+PLAN.CENTER.z)-PLAN.CENTER.y
func _safe(p:Vector2)->bool:
	var world:=p+Vector2(PLAN.CENTER.x,PLAN.CENTER.z)
	if PLAN.nearest(world).x<ROOT_CLEAR or PLAN.nearest(world,PLAN.SECOND_ROAD).x<ROOT_CLEAR:return false
	# Never invade the mansion, wings or giant stairs. Preserve both
	# approaching routes as an open navigable corridor through anomalies.
	if Rect2(-24,-20,48,49).has_point(p):return false
	return true
func _build()->void:
	_rng.seed=771203
	jade=Mats.jadeite().duplicate() as StandardMaterial3D;jade.emission_energy_multiplier=.78
	violet=Mats.jadeite().duplicate() as StandardMaterial3D;violet.albedo_color=Color("#9ac0d3");violet.emission=Color("#6349b7");violet.emission_energy_multiplier=.85;violet.roughness=.31
	arc_mat=StandardMaterial3D.new();arc_mat.albedo_color=Color("#6cbdce");arc_mat.emission_enabled=true;arc_mat.emission=Color("#5ddedb");arc_mat.emission_energy_multiplier=1.6;arc_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Ring of tall rooted crystalline formations on the ridge, with
	# deliberate clusters of levitating fractures above the two great rifts.
	var points:Array[Vector2]=[Vector2(-12.8,34.),Vector2(12.3,35.5),Vector2(-30,13),
		Vector2(-29,-16),Vector2(-31,-2),Vector2(-28,30),
		Vector2(29,-15),Vector2(30,-2),Vector2(28,11),Vector2(22,33),
		Vector2(-17,-26),Vector2(8,-27)]
	for road:Array in [PLAN.ROAD,PLAN.SECOND_ROAD]:
		for i in range(1,mini(road.size()-2,9),2):
			var a:Vector3=road[i];var b:Vector3=road[i+1]
			var mid:Vector3=a.lerp(b,.53)-PLAN.CENTER
			var lateral:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
			var sign_:float=-1. if i%4==1 else 1.
			var p:=Vector2(mid.x,mid.z)+Vector2(lateral.x,lateral.z)*sign_*10.0
			points.append(p)
	for p:Vector2 in points:
		if not _safe(p):continue
		var duplicate:=false
		for q:Vector3 in anchors:
			if Vector2(q.x,q.z).distance_to(p)<7.:duplicate=true
		if duplicate:continue
		_cluster(Vector3(p.x,_height(p),p.y),anchors.size())
	var gem:=_gem_mesh(jade)
	_batch(root_shapes,gem,"RootedJadeiteSeams")
	_batch(root_violet,_gem_mesh(violet),"VioletFractureEdges")
	var filament:=BoxMesh.new();filament.material=arc_mat
	_batch(arc_shapes,filament,"BatchedEnergyFractures")
	hover_mm=_batch([],gem,"SuspendedJadeiteFractures",suspended.size())
	for i in suspended.size():
		hover_transforms.append(suspended[i].base);hover_mm.set_instance_transform(i,suspended[i].base)
	var streak:=SphereMesh.new();streak.radius=.10;streak.height=.20;streak.radial_segments=7;streak.rings=4;streak.material=arc_mat
	spark_mm=_batch([],streak,"LocalRealitySparks",sparks.size())
	for i in sparks.size():spark_mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),sparks[i].at))
	# One local atmospheric material and one batch of moving fragments.
	# Effects are distance-gated; static rooted geometry still visible afar.
	_active_centers.assign(range(anchors.size()))
func _gem_mesh(mat:Material)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Six-sided fractured jadeite prism, uneven tapered tip and a
	# second chamfered ring. Explicit facet normals and UV grain.
	var lower:=PackedVector3Array();var upper:=PackedVector3Array()
	for i in 6:
		var a:=TAU*i/6.
		var x:=cos(a);var z:=sin(a)
		lower.append(Vector3(x*.31,-.12,z*.31))
		upper.append(Vector3(x*.25,.94+.055*sin(i*2.4),z*.25))
	var tip:=Vector3(.045,1.48,-.065)
	for i in 6:
		var j:=(i+1)%6
		var a:=lower[i];var b:=lower[j];var c:=upper[i];var d:=upper[j]
		_tri(st,a,c,b,Vector2(0,0),Vector2(0,.74),Vector2(1,0))
		_tri(st,b,c,d,Vector2(1,0),Vector2(0,.74),Vector2(1,.74))
		_tri(st,c,tip,d,Vector2(0,.74),Vector2(.5,1.),Vector2(1,.74))
		_tri(st,a,b,Vector3(0,-.12,0),Vector2(0,0),Vector2(1,0),Vector2(.5,.5))
	var mesh:=st.commit();mesh.surface_set_material(0,mat);return mesh
func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ua:Vector2,ub:Vector2,uc:Vector2)->void:
	var n:Vector3=(c-a).cross(b-a).normalized()
	for row:Array in [[a,ua],[b,ub],[c,uc]]:
		st.set_normal(n);st.set_uv(row[1]);st.add_vertex(row[0])
func _batch(xfs:Array[Transform3D],mesh:Mesh,title:String,count:=-1)->MultiMesh:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=xfs.size() if count<0 else count
	for i in xfs.size():mm.set_instance_transform(i,xfs[i])
	var mi:=MultiMeshInstance3D.new();mi.name=title;mi.multimesh=mm
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;mi.extra_cull_margin=8.;add_child(mi)
	if title=="LocalRealitySparks":spark_visual=mi
	return mm
func _cluster(at:Vector3,id:int)->void:
	anchors.append(at)
	var strong:bool=id<8
	# Three deliberately monumental mineral spires flank the visible
	# approach and west ridge: their tallest facets rise 5–9m, with
	# conspicuous hovering fragments overhead, not little incidental gems.
	var dramatic:bool=(at.z>30. and absf(at.x)>10. and absf(at.x)<17.) or (at.x< -28. and at.z>8. and at.z<17.)
	var size:float=5.8 if dramatic else (3.40 if strong else 1.75)
	if dramatic:monument_count+=1
	# Rooted boulder with natural snow/rock textures and a jadeite seam
	# bursting through its face, intentionally not floating terrain.
	var kit:Array=Terrain.kit_mesh("rocks_b")
	if not kit.is_empty():
		var mesh:Mesh=kit[0]
		var scale:float=float(kit[1])*size*.62
		var mi:=MeshInstance3D.new();mi.mesh=mesh;mi.scale=Vector3.ONE*scale
		var lo:=mesh.get_aabb().position.y*scale
		# Match the actual local cliff face instead of perching upright
		# boulders on one sampled point. Sinking the base into the slope
		# keeps it mineral geology, while only glowing shards float.
		var gx:=(_height(Vector2(at.x+1.,at.z))-_height(Vector2(at.x-1.,at.z)))*.5
		var gz:=(_height(Vector2(at.x,at.z+1.))-_height(Vector2(at.x,at.z-1.)))*.5
		var normal:=Vector3(-gx,1.,-gz).normalized()
		var depth:float=.34+minf(.68,Vector2(gx,gz).length()*.24)
		mi.basis=(Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,_rng.randf_range(0.,TAU))).scaled_local(Vector3.ONE*scale)
		mi.position=at+normal*(-lo-depth)
		add_child(mi)
		# Solid embedded base stays away from both road shoulders.
		var b:=StaticBody3D.new();b.name="JadeiteRoot"
		b.position=at+normal*(size*.27-depth*.58)
		var sh:=SphereShape3D.new();sh.radius=size*.43
		var c:=CollisionShape3D.new();c.shape=sh;b.add_child(c);add_child(b)
	for i in (6 if strong else 4):
		var ang:=TAU*i/6.+id*.87
		var p:=at+Vector3(cos(ang),0,sin(ang))*_rng.randf_range(.08,size*.31)
		# Every crystal's foot is independently sampled and sunk into its
		# true local ridge; tall angled tips are deliberate geology.
		p.y=_height(Vector2(p.x,p.z))-.19
		var dir:=Vector3(cos(ang)*.46,1.,sin(ang)*.46).normalized()
		var sc:=size*_rng.randf_range(.61,1.10)
		var xf:=Transform3D(Basis(Quaternion(Vector3.UP,dir)).scaled(Vector3.ONE*sc),p)
		if i%4==3:root_violet.append(xf)
		else:root_shapes.append(xf)
	# Floating splinters clearly belong to the fracture field. Their
	# deliberate orbital spacing, glow and arcs distinguish magic from bugs.
	for i in (4 if strong else 2):
		var ang:=TAU*i/4.+id*.72
		var q:=at+Vector3(cos(ang)*size*.78,size*(1.4+.17*i),sin(ang)*size*.78)
		var axis:=Vector3(cos(ang)*.6,1.,sin(ang)*.65).normalized()
		var sc:=size*_rng.randf_range(.26,.45)
		var xf:=Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled(Vector3.ONE*sc),q)
		suspended.append({"base":xf,"id":id,"phase":ang,"size":sc})
	for i in 3:
		sparks.append({"at":at,"id":id,"phase":_rng.randf(),"angle":_rng.randf_range(0.,TAU),"size":size})
	# Local glowing cracks trace the actual snow shape. Thin, branching
	# jade/violet veins never extend into a walking corridor.
	for i in 3:
		var angle:=id*1.31+i*2.08
		var p:=at
		for j in 5:
			var next:=p+Vector3(cos(angle+.2*sin(j*3.7)),0,sin(angle+.2*sin(j*3.7)))*size*.25
			if not _safe(Vector2(next.x,next.z)):break
			p.y=_height(Vector2(p.x,p.z))+.048
			next.y=_height(Vector2(next.x,next.z))+.048
			_arc_segment(p,next,.052 if strong else .038)
			p=next
	# Power arcs suspended above a few large crystal roots. They are
	# spatially local luminous motifs, nothing touches players.
	if strong:
		var a:=at+Vector3.UP*size*.9
		for j in 5:
			var next:=at+Vector3(sin(j*2.22+id)*size*.38,size*(1.0+j*.19),cos(j*1.8+id)*size*.35)
			_arc_segment(a,next,.041);a=next
		var m:=_mist(at+Vector3.UP*.69,size*2.3);mist.append(m);mist_ids.append(id)
		if dramatic or id%2==0:
			var l:=OmniLight3D.new();l.position=at+Vector3.UP*(size*.48)
			l.light_color=Color("#67d7c2") if id%4==0 else Color("#ae8ef1")
			l.light_energy=1.05;l.omni_range=12.0 if dramatic else 8.5;l.shadow_enabled=false
			l.distance_fade_enabled=true;l.distance_fade_begin=29.;l.distance_fade_length=10.
			add_child(l);lights.append(l);light_ids.append(id)
func _arc_segment(a:Vector3,b:Vector3,w:float)->void:
	var d:=b-a
	if d.length()<.03:return
	arc_shapes.append(Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(w,d.length(),w)),(a+b)*.5))
func _mist(p:Vector3,size:float)->MeshInstance3D:
	if _mist_mat==null:
		var tex:=Image.create(48,48,false,Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var r:=Vector2(x-23.5,y-23.5).length()/23.5
				tex.set_pixel(x,y,Color(.29,.67,.74,.10*pow(maxf(0.,1.-r),2.4)))
		_mist_mat=StandardMaterial3D.new();_mist_mat.albedo_texture=ImageTexture.create_from_image(tex)
		_mist_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;_mist_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_mist_mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;_mist_mat.no_depth_test=false
	var quad:=QuadMesh.new();quad.size=Vector2(size,size*.8);quad.material=_mist_mat
	var mi:=MeshInstance3D.new();mi.mesh=quad;mi.position=p;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mi);return mi
func _process(dt:float)->void:
	_scan-=dt
	if _scan<=0.:
		_scan=.40
		var host=get_tree().get_first_node_in_group(&"stiffles_graphics_host")
		_active_centers.clear()
		if host==null:
			# Scoped preview: show the native effect, but no fake gameplay.
			_active_centers.assign(range(anchors.size()))
		else:
			_mobile=OS.has_feature("android") or bool(host.force_mobile_budget)
			var seats:Array=host.players if host.is_playing() else []
			var r:float=31. if _mobile else 46.
			for i in anchors.size():
				for s in seats:
					if s==null or s.remote or s.leaving or not is_instance_valid(s.pet):continue
					if s.pet.global_position.distance_to(to_global(anchors[i]))<r:
						_active_centers.append(i);break
		_near=not _active_centers.is_empty()
		if is_instance_valid(spark_visual):spark_visual.visible=_near
		for i in mist.size():mist[i].visible=_active_centers.has(mist_ids[i]) and (not _mobile or i<4)
		for i in lights.size():lights[i].visible=_active_centers.has(light_ids[i]) and (not _mobile or i<2)
	if not _near:return
	_clock+=dt
	arc_mat.emission_energy_multiplier=1.18+.50*sin(_clock*2.45)+.18*sin(_clock*7.1)
	jade.emission_energy_multiplier=.78+.17*sin(_clock*1.85)
	for i in lights.size():
		if lights[i].visible:lights[i].light_energy=1.0+.24*sin(_clock*1.9+i*.64)+.09*sin(_clock*6.1+i)
	for i in suspended.size():
		var d:Dictionary=suspended[i]
		if not _active_centers.has(d.id):continue
		var base:Transform3D=d.base
		var pulse:=sin(_clock*.77+float(d.phase))*.29
		var shift:=Vector3(sin(_clock*.49+float(d.phase))*.23,pulse,cos(_clock*.51+float(d.phase))*.23)
		var moved:=Transform3D(base.basis.rotated(Vector3.UP,_clock*.15+float(d.phase)*.12),base.origin+shift)
		hover_transforms[i]=moved
		hover_mm.set_instance_transform(i,moved)
	for i in sparks.size():
		var d:Dictionary=sparks[i]
		if not _active_centers.has(d.id) or (_mobile and i%3==2):
			spark_mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),d.at));continue
		var phase:float=fposmod(float(d.phase)+_clock*.48,1.)
		var angle:float=float(d.angle)+phase*TAU*1.6
		var r:float=float(d.size)*(.19+.36*phase)
		var p:Vector3=d.at+Vector3(cos(angle)*r,.3+phase*float(d.size)*1.9,sin(angle)*r)
		var scale:float=(.31+.17*sin(phase*PI))*(1.-smoothstep(.82,1.,phase))
		var b:=Basis(Vector3.UP,angle).scaled_local(Vector3(scale,scale*2.6,scale))
		spark_mm.set_instance_transform(i,Transform3D(b,p))
