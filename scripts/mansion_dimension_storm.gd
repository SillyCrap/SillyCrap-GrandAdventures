extends Node3D
## Exterior-only local dimensional storm. Uses the actual authored anomaly
## anchors and game rock kit; all moving shapes are render-only. No global
## wind/weather, collision, gameplay damage, screenspace filter or new light.
const PLAN:=preload("res://scripts/scary_mansion_plan.gd")
const FINISH:=preload("res://scripts/mansion_exterior_finish.gd")
const CLUSTERS:=4
const ROCKS_PER:=3
const SPARKS_PER:=16
const ARCS_PER:=18
const GUSTS_PER:=3
const PINK:=Color("#ef67cf")
const JADE:=Color("#62e6ac")
const ARC_SHADER:="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
void fragment(){
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*1.18;
}
"""
var manor:Node3D
var high:Node
var field:Node
var anchors:Array[Dictionary]=[]
var _active:Array[int]=[]
var _local_cameras:Array[Camera3D]=[]
var _lite:=false
var _scan:=0.0
var _dt:=0.0
var _clock:=0.0
var _rock_mm:MultiMesh
var _spark_mm:MultiMesh
var _arc_mm:MultiMesh
var _gust_mm:MultiMesh
var _rock_box:=AABB()
var rock_positions:Array[Vector3]=[]
var spark_positions:Array[Vector3]=[]
var gust_positions:Array[Vector3]=[]
var stats:Dictionary={}

static func install(root:Node3D,mountain:Node,anomaly:Node)->Node3D:
	if root.has_node("RiderWaiteExteriorStorm"):return root.get_node("RiderWaiteExteriorStorm")
	var n:=load("res://scripts/mansion_dimension_storm.gd").new() as Node3D
	n.name="RiderWaiteExteriorStorm";n.manor=root;n.high=mountain;n.field=anomaly
	root.add_child(n)
	n.stats=FINISH.apply(root)
	n._build()
	n._tint_local_crystals()
	return n

func _height(p:Vector2)->float:
	return high.land_face_y(p.x+PLAN.CENTER.x,p.y+PLAN.CENTER.z)-PLAN.CENTER.y

func _safe(p:Vector2)->bool:
	# This inherits the original anomaly's tested clear route envelopes;
	# reserve another half metre for the actual moving boulder radius.
	if not field._safe(p):return false
	var world:=p+Vector2(PLAN.CENTER.x,PLAN.CENTER.z)
	if PLAN.nearest(world).x<7.35 or PLAN.nearest(world,PLAN.SECOND_ROAD).x<7.35:return false
	if Rect2(-24.25,-20.25,48.5,49.5).has_point(p):return false
	return true

func _fit(at:Vector3)->Dictionary:
	var p:=Vector2(at.x,at.z)
	if not _safe(p) or p.length()>66.:return {}
	# Every fitted orbit disc sampled around the actual ridge/road. No
	# newly placed collision, no levitating terrain, no surprise doorway.
	for r:float in [4.35,3.55,2.75,2.0,.24]:
		var ok:=true;var top:=at.y
		var narrow:=r<1.0
		var padding:=.43 if narrow else 1.28
		for sample in 32:
			var q:=p+Vector2.from_angle(TAU*sample/32.)*(r+padding)
			if not _safe(q):ok=false;break
			top=maxf(top,_height(q))
		if ok:
			return {"at":at,"radius":r,"height":top+1.4,"id":anchors.size(),"narrow":narrow,"dramatic":at.z>30. and absf(at.x)<17.}
	return {}

func _tint_local_crystals()->void:
	# These three materials are private duplicates created by the original
	# anomaly field. Preserve the real jadeite texture and rooted geometry.
	var crystal:=field.get("jade") as StandardMaterial3D
	var violet:=field.get("violet") as StandardMaterial3D
	var filament:=field.get("arc_mat") as StandardMaterial3D
	if crystal!=null:
		crystal.albedo_color=Color("#5abd90");crystal.emission=Color("#49bd88")
	if violet!=null:
		violet.albedo_color=Color("#b67aca");violet.emission=Color("#da55b6")
	if filament!=null:
		filament.albedo_color=Color("#70cfa8");filament.emission=Color("#61d5a3")

func _batch(mesh:Mesh,title:String,count:int,colored:bool)->MultiMesh:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=colored;mm.mesh=mesh;mm.instance_count=count;mm.visible_instance_count=0
	var mi:=MultiMeshInstance3D.new();mi.name=title;mi.multimesh=mm
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin=6.;mi.visibility_range_end=135.;mi.visibility_range_end_margin=10.
	add_child(mi)
	return mm

func _gust_texture()->Texture2D:
	# Authentic local anomaly mist treatment (soft radial grain) extended
	# into visibly sheared, low-opacity wind wisps, no external image.
	var im:=Image.create(128,64,false,Image.FORMAT_RGBA8)
	var noise:=FastNoiseLite.new();noise.seed=777201;noise.frequency=.062;noise.fractal_octaves=3
	for y in 64:
		for x in 128:
			var u:=float(x)/127.*2.-1.;var v:=float(y)/63.*2.-1.
			var warp:=v+.34*sin(u*4.7)+.11*sin(u*12.)
			var envelope:=maxf(0.,1.-absf(u))
			var f:=maxf(0.,1.-absf(warp)/(0.52+.85*envelope))
			var grain:=.78+.49*noise.get_noise_2d(x,y)
			var a:=pow(f,0.88)*pow(envelope,.40)*clampf(grain,.12,1.)*.94*smoothstep(0.,.32,1.-absf(v))
			# Layered radial-grain treatment matching original local smoke,
			# but with a torn, curled sweep instead of a round puff.
			im.set_pixel(x,y,Color(.74,.71,.80,a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _build()->void:
	for at:Vector3 in field.anchors:
		var a:=_fit(at)
		if not a.is_empty():anchors.append(a)
	# Real supplied rocky mesh and exact source material; normalize aabb,
	# don't manufacture spheres or replace landscape boulders.
	var kit:Array=Terrain.kit_mesh("rocks_b")
	if not kit.is_empty() and kit[0] is Mesh:
		var mesh:=kit[0] as Mesh
		_rock_box=mesh.get_aabb()
		_rock_mm=_batch(mesh,"StormLiftedRealRockKit",CLUSTERS*ROCKS_PER,false)
	var shader:=Shader.new();shader.code=ARC_SHADER
	var flux:=ShaderMaterial.new();flux.shader=shader
	var streak:=SphereMesh.new();streak.radius=.5;streak.height=1.;streak.radial_segments=6;streak.rings=3;streak.material=flux
	_spark_mm=_batch(streak,"StormPinkJadeWindSparks",CLUSTERS*SPARKS_PER,true)
	var segment:=BoxMesh.new();segment.size=Vector3.ONE;segment.material=flux
	_arc_mm=_batch(segment,"StormBranchingDimensionalArcs",CLUSTERS*ARCS_PER,true)
	var gust:=StandardMaterial3D.new();gust.albedo_texture=_gust_texture()
	gust.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	gust.billboard_keep_scale=true
	gust.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gust.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	# Draw atmospheric wisps after transparent shell but retain normal
	# scene depth testing (never overdraw opaque foreground).
	gust.render_priority=2
	gust.vertex_color_use_as_albedo=true
	var plume:=QuadMesh.new();plume.size=Vector2.ONE;plume.material=gust
	_gust_mm=_batch(plume,"StormLocalizedWindDust",CLUSTERS*GUSTS_PER,true)
	set_process(true)

static func _is_exterior(p:Vector3)->bool:
	if p.y>=32.0:return true
	if absf(p.x)<21.7 and absf(p.z)<17.7:return false
	if p.y<16.0 and Rect2(8.2,18.1,13.5,8.6).has_point(Vector2(p.x,p.z)):return false
	return true

func _cluster_visible(at:Vector3,cameras:Array[Camera3D])->bool:
	if cameras.is_empty():return true
	for cam:Camera3D in cameras:
		if not is_instance_valid(cam):continue
		for offset:Vector3 in [Vector3(0,4,0),Vector3(0,11,0),Vector3(0,27,0),Vector3(0,34,0),Vector3(-4,7,0),Vector3(4,7,0),Vector3(0,7,-4),Vector3(0,7,4)]:
			if cam.is_position_in_frustum(manor.to_global(at+offset)):return true
	return false

func set_viewers(viewers:Array[Vector3],lightweight:bool,cameras:Array[Camera3D]=[])->void:
	_lite=lightweight
	var nearby:Array[Dictionary]=[]
	for i in anchors.size():
		var best:=INF
		var at:Vector3=anchors[i].at
		for world:Vector3 in viewers:
			var local:=manor.to_local(world)
			if not _is_exterior(local):continue
			best=minf(best,local.distance_squared_to(at))
		var radius:=54.0 if not lightweight else 37.0
		if _active.has(i):radius+=7.0
		# Close prewarm stays smooth while a camera turns. Distant clusters
		# animate only when at least one actual local viewport can see them.
		if best<radius*radius and (best<=18.0*18.0 or _cluster_visible(at,cameras)):
			nearby.append({"id":i,"distance":best})
	nearby.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.distance)<float(b.distance))
	_active.clear()
	for i in mini(nearby.size(),2 if lightweight else CLUSTERS):_active.append(nearby[i].id)
	if _active.is_empty():_clear()

func _viewers()->Array[Vector3]:
	var result:Array[Vector3]=[]
	_local_cameras.clear()
	var host=get_tree().get_first_node_in_group(&"stiffles_graphics_host")
	if host!=null:
		if not host.is_playing():return result
		_lite=OS.has_feature("android") or bool(host.force_mobile_budget)
		for s in host.players:
			if s==null or s.remote or s.leaving or not is_instance_valid(s.pet):continue
			result.append(s.pet.global_position)
			if is_instance_valid(s.cam) and is_instance_valid(s.cam.cam):
				_local_cameras.append(s.cam.cam)
	if result.is_empty():
		var camera:=get_viewport().get_camera_3d()
		if is_instance_valid(camera):
			result.append(camera.global_position);_local_cameras.append(camera)
	return result

func _clear()->void:
	for mm:MultiMesh in [_rock_mm,_spark_mm,_arc_mm,_gust_mm]:
		if mm!=null:mm.visible_instance_count=0
	rock_positions.clear();spark_positions.clear();gust_positions.clear()

func _process(dt:float)->void:
	_scan-=dt
	if _scan<=0.0:
		_scan=.36
		var points:=_viewers()
		set_viewers(points,_lite,_local_cameras)
	if _active.is_empty():return
	_dt+=dt
	if _dt<(.086 if _lite else .050):return
	var elapsed:=minf(_dt,.15);_dt=0.
	advance(elapsed)

func _segment(i:int,a:Vector3,b:Vector3,width:float,col:Color)->void:
	var d:=b-a
	if d.length()<.025:
		_arc_mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),a));return
	var basis:=Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(width,d.length(),width))
	_arc_mm.set_instance_transform(i,Transform3D(basis,(a+b)*.5))
	_arc_mm.set_instance_color(i,col)

func advance(dt:float)->void:
	if _active.is_empty():
		_clear();return
	_clock+=maxf(dt,0.)
	var nr:=0;var ns:=0;var na:=0;var ng:=0
	rock_positions.clear();spark_positions.clear();gust_positions.clear()
	for id:int in _active:
		var data:Dictionary=anchors[id]
		var at:Vector3=data.at
		var radius:float=data.radius
		var base_y:float=data.height
		var dramatic:bool=data.dramatic
		var narrow:bool=data.narrow
		var local_rocks:Array[Vector3]=[]
		var num:=2 if _lite else ROCKS_PER
		for i in num:
			var p0:=float(id)*2.29+i*2.09
			# Violent tug-and-release, irregular orbit, free tumble; smooth
			# deterministic trajectories rather than sudden teleport/strobe.
			var angle:=p0+_clock*(.87+.21*i)+.42*sin(_clock*1.51+p0)+.19*sin(_clock*3.1+p0*2.)
			var r:=radius*(.64+.22*sin(_clock*1.03+p0)+.10*cos(_clock*2.22+p0))
			var lift:=6.5 if dramatic else 3.8
			var spread:=2.25 if dramatic else 1.75
			# One upper-tier rock per fully active wide disc: loft into the
			# dome-side skyline without moving its tested xz footprint.
			var upper:=not _lite and i==2
			var loft:=13.5 if upper else 0.
			var y:=base_y+lift+i*spread+loft+1.38*sin(_clock*(1.3+.18*i)+p0)+.59*cos(_clock*3.2+p0)
			var q:=Vector3(at.x+cos(angle)*r,y,at.z+sin(angle)*r)
			local_rocks.append(q);rock_positions.append(q)
			if _rock_mm!=null:
				var size:=.52+.13*i if narrow else 1.78+.16*i+.23*sin(p0)
				if upper and not narrow:size=minf(2.50,size*1.23)
				var normalizer:=size/maxf(.001,maxf(_rock_box.size.x,maxf(_rock_box.size.y,_rock_box.size.z)))
				var axis:=Vector3(.53+.12*i,.47,.79-.11*i).normalized()
				var b:=Basis(axis,_clock*(1.15+.55*i)+p0)*Basis(Vector3.UP,angle*.70)
				b=b.scaled_local(Vector3.ONE*normalizer)
				_rock_mm.set_instance_transform(nr,Transform3D(b,q-b*_rock_box.get_center()));nr+=1
		# Fast rising sparks and horizontal gust tails all in the fitted
		# safe disc, deterministic birth/release with soft tapered scale.
		var spcount:=8 if _lite else SPARKS_PER
		for i in spcount:
			var seed:=id*3.113+i*1.43
			var f:=fposmod(seed*.173+_clock*(.54+.12*sin(seed)),1.)
			var an:=seed+_clock*1.42+f*TAU*.92
			var r:=radius*(.18+.65*f)
			var p:=Vector3(at.x+cos(an)*r,base_y+.65+f*(8.4+.9*sin(seed)),at.z+sin(an)*r)
			var vel:=Vector3(-sin(an)*2.5,2.0+.8*sin(seed),cos(an)*2.5).normalized()
			var fade:=smoothstep(0.,.12,f)*(1.-smoothstep(.78,1.,f))
			var width:=.048+.065*fade
			var length_:=(.38+.76*fade)*(.78+.28*sin(seed))
			var b:=Basis(Quaternion(Vector3.UP,vel)).scaled_local(Vector3(width,length_*fade,width))
			_spark_mm.set_instance_transform(ns,Transform3D(b,p))
			_spark_mm.set_instance_color(ns,JADE if i%2==0 else PINK)
			spark_positions.append(p);ns+=1
		# Two angular energy tendrils connect crystal root to moving
		# source rocks; segments and branch forks pulse, no global flash.
		for j in mini(local_rocks.size(),2):
			var a:=Vector3(at.x,base_y+.48,at.z)
			var b:=local_rocks[2] if j==1 and not _lite and not narrow else local_rocks[j]
			var phase:=_clock*2.1+id*1.77+j*3.1
			var pulse:=.27+.73*pow(.5+.5*sin(phase),2.)
			var col:=PINK if j==0 else JADE
			var prev:=a
			var forks:Array[Vector3]=[]
			for k in range(1,8):
				var t:=float(k)/7.
				var q:=a.lerp(b,t)
				if k<7:
					var tremor:=Vector3(sin(k*6.17+phase*2.2),cos(k*3.7+phase*2.9)*.38,cos(k*5.3-phase*2.4))*(.16 if narrow else (1.85 if j==1 and not _lite else 1.12))*sin(t*PI)
					q+=tremor
				_segment(na,prev,q,(.035+.062*pulse) if _lite else (.079+.126*pulse),col);na+=1;prev=q
				if k==3 or k==5:forks.append(q)
			for fi in forks.size():
				var branch:=forks[fi]
				var pa:=phase+fi*1.64
				var branch_r:=.14 if narrow else (1.66 if not _lite else .82)
				var end:=branch.lerp(a,.18)+Vector3(sin(pa)*branch_r,1.72 if not _lite else .85,cos(pa)*branch_r)
				_segment(na,branch,end,(.024+.032*pulse) if _lite else (.045+.072*pulse),col);na+=1
		var gcount:=1 if _lite else GUSTS_PER
		for i in gcount:
			var seed:=id*1.36+i*1.79
			var f:=fposmod(_clock*.24+seed*.117,1.)
			var angle:=seed+_clock*.73
			var r:=radius*.65
			var upper:=not _lite and i==2
			var rise:=8.2+6.2*f if not _lite else 4.5+3.5*f
			if upper:rise=29.5+7.8*f
			var p:=Vector3(at.x+cos(angle)*r,base_y+rise,at.z+sin(angle)*r)
			var opacity:=((.29+.42*sin(f*PI)) if upper else .68*sin(f*PI))
			var width:=12.8+5.8*f if upper else (5.5+4.6*f if not narrow else 3.3+1.8*f)
			var height:=3.7+1.7*f if upper else 1.85+1.3*f
			var b:=Basis.IDENTITY.scaled(Vector3(width,height,1.))
			var smoke_color:=Color(.12,.10,.18,opacity) if upper else Color(.24,.20,.30,opacity)
			_gust_mm.set_instance_transform(ng,Transform3D(b,p));_gust_mm.set_instance_color(ng,smoke_color);ng+=1
			gust_positions.append(p)
	if _rock_mm!=null:_rock_mm.visible_instance_count=nr
	_spark_mm.visible_instance_count=ns;_arc_mm.visible_instance_count=na;_gust_mm.visible_instance_count=ng
	stats["moving_counts"]=Vector4i(nr,ns,na,ng)
