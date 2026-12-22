extends Node3D
## The blue meltwater tarn to the east of the cliff town. Follow the flow:
## high snow gully -> tarn -> bedrock spillway -> lower chasm catchpool.
## The walkable ledge, shrine, bridge and dock terrain lie outside its bounds.
const TARN := Vector3(103.0, 32.35, -19.0)
const RECEIVER := Vector3(78.0, 19.35, 8.0)
const FEEDER := [
	Vector3(113.0, 50.4, -33.4), Vector3(111.3, 49.65, -30.0), Vector3(109.1, 43.9, -28.3),
	Vector3(107.0, 34.8, -26.4), Vector3(105.1, 32.35, -24.0), Vector3(104.4, 32.30, -21.8)]
const OVERFLOW := [
	Vector3(97.0, 32.31, -15.6), Vector3(94.2, 32.35, -14.0), Vector3(91.0, 32.30, -11.6),
	Vector3(88.0, 31.8, -9.8), Vector3(85.7, 31.25, -7.8), Vector3(84.1, 26.80, -5.4),
	Vector3(81.6, 21.45, -0.6), Vector3(80.1, 19.35, 4.8), Vector3(79.6, 19.30, 7.6)]
const FINISH := preload("res://scripts/glacier_finishes.gd")
const LANDFORM := preload("res://scripts/glacier_spillway_landform.gd")
const LOWER_WALK := preload("res://scripts/glacier_lower_walk.gd")
const FALL_COLUMNS := 9
const UPPER_SIZE := Vector2(12.6, 9.2)
const LOWER_SIZE := Vector2(5.65, 4.9)
const LOOKOUT := Vector3(75.6, 25.1, -2.7)
const VIEW_TRAIL := [
	Vector3(55.2,16.17,-2.2), Vector3(57.3,16.62,-4.0), Vector3(59.8,17.6,-6.1),
	Vector3(62.6,19.05,-7.7), Vector3(65.5,20.58,-7.55), Vector3(68.4,21.98,-5.9),
	Vector3(71.0,23.48,-4.1), Vector3(73.6,24.65,-3.0), LOOKOUT]


# In its own small route envelope; the bridge and shrine remain untouched.
static func trail_sample(x: float, z: float) -> Vector2:
	if x < 53.6 or x > 82.0 or z > 2.6 or z < -13.2:
		return Vector2(INF,0)
	var p := Vector2(x,z)
	var best := INF
	var grade := 0.0
	for i in VIEW_TRAIL.size()-1:
		var from: Vector3=VIEW_TRAIL[i]
		var to: Vector3=VIEW_TRAIL[i+1]
		var a := Vector2(from.x,from.z)
		var axis := Vector2(to.x,to.z)-a
		var t := clampf((p-a).dot(axis)/axis.length_squared(),0.0,1.0)
		var d := p.distance_to(a+axis*t)
		if d < best:
			best = d
			grade = lerpf(from.y,to.y,t)
	return Vector2(best,grade)


static func trail_grade(x: float, z: float, h: float) -> float:
	var route := trail_sample(x,z)
	var core := 1.0-smoothstep(1.28,3.4,route.x)
	core *= smoothstep(54.25,57.4,x)
	var mouth := smoothstep(54.6,57.5,x)*(1.0-smoothstep(-1.0,0.7,z))
	return lerpf(h,route.y,maxf(core*mouth,core*0.48*smoothstep(56.0,58.0,x)))


static func trail_ink(x: float,z: float) -> float:
	var d := trail_sample(x,z).x
	return (1.0-smoothstep(0.87,1.76,d))*smoothstep(55.0,57.5,x)*0.84


static func _distance(p: Vector2, center: Vector3, scale_: Vector2) -> float:
	var v := (p - Vector2(center.x, center.z)) / scale_
	var angle := atan2(v.y, v.x)
	return v.length() / (1.0 + sin(angle * 3.0 + 0.62) * 0.105 + cos(angle * 5.0 - 1.1) * 0.043)


static func shape(x: float, z: float, base: float) -> float:
	if x < 70.0 or x > 124.0 or z < -40.5 or z > 16.0:
		return base
	var p := Vector2(x,z)
	var h := base
	for entry: Array in [[TARN, UPPER_SIZE, 4.8, 3.2], [RECEIVER, LOWER_SIZE, 2.3, 1.75]]:
		var center: Vector3 = entry[0]
		var d := _distance(p, center, entry[1])
		var bank := center.y - float(entry[2]) + smoothstep(0.12, 1.18, d) * (float(entry[2]) + float(entry[3]))
		h = lerpf(h, bank, 1.0 - smoothstep(0.88, 1.46, d))
	for run in [FEEDER, OVERFLOW]:
		for i in run.size() - 1:
			var from: Vector3 = run[i]
			var to: Vector3 = run[i+1]
			var a := Vector2(from.x,from.z)
			var ray := Vector2(to.x,to.z) - a
			var t := clampf((p-a).dot(ray) / ray.length_squared(), 0.0, 1.0)
			var d := p.distance_to(a + ray * t)
			# Tuck the flowing mesh into an actual channel instead of laying it
			# across a cliff gap. A steeper cheek hides the artificial trench.
			var channel := lerpf(from.y, to.y, t) - 0.72 + smoothstep(1.45, 3.45, d) * 2.0
			h = lerpf(h, minf(h,channel), 1.0-smoothstep(1.55, 5.0,d))
	# Cut an irregular bedrock shoulder beside the fall. Work only
	# outside the visible water and well east of the dry overlook.
	h=spill_shoulders(p,h)
	return lerpf(base, h, smoothstep(70.0,75.0,x)*(1.0-smoothstep(13.0,16.0,z)))


static func spill_shoulders(p:Vector2,height:float)->float:
	if p.x<78.8 or p.x>97.2 or p.y < -16.8 or p.y>6.2:
		return height
	var best:=INF
	var signed_side:=0.0
	var grade:=0.0
	var step_:float=0.0
	for i in range(2,OVERFLOW.size()-1):
		var v:Vector3=OVERFLOW[i]
		var w:Vector3=OVERFLOW[i+1]
		var a:=Vector2(v.x,v.z)
		var axis:=Vector2(w.x-v.x,w.z-v.z)
		var t:=clampf((p-a).dot(axis)/axis.length_squared(),0.,1.)
		var off:=p-a-axis*t
		var d:=off.length()
		if d<best:
			best=d
			signed_side=signf(axis.cross(off))
			grade=lerpf(v.y,w.y,t)
			step_=float(i)+t
	# The water occupies up to 1.66 m either side; leave its bed and the
	# measured rim alone. Rounded fans soften out well inside this valley.
	var band:=smoothstep(1.70,2.35,best)*(1.0-smoothstep(4.25,6.1,best))
	var along:=smoothstep(2.0,2.9,step_)*(1.0-smoothstep(6.65,7.6,step_))
	var taper:=smoothstep(78.8,81.1,p.x)*(1.0-smoothstep(5.1,6.2,p.y))
	var bedding:=sin(step_*4.65+best*.80+signed_side*.93)
	var fractured:=sin(p.x*1.04+p.y*.81)*sin(p.y*.98+step_*.35)
	var benches:=smoothstep(.02,.73,bedding*.73+fractured*.27)
	var offset:=(benches*.82-.27)*band*along*taper
	var toe:=smoothstep(6.23,6.85,step_)*band*taper
	# At the bottom, a shallow apron grades into the existing catchpool
	# bank rather than making the same tall ledge all the way down.
	var toe_height:=lerpf(grade+.40,grade+.89,smoothstep(1.8,5.4,best))
	return height+offset+clampf(toe_height-height,-.42,.63)*toe*.43


static func bank_cover(x: float, z: float) -> float:
	if x < 73.0 or x > 119.0 or z < -31.0 or z > 15.0:
		return 0.0
	var p := Vector2(x,z)
	var upper := _distance(p, TARN, UPPER_SIZE)
	var lower := _distance(p, RECEIVER, LOWER_SIZE)
	var ring := maxf(
		smoothstep(0.67,0.90,upper)*(1.0-smoothstep(1.23,1.51,upper)),
		smoothstep(0.66,0.90,lower)*(1.0-smoothstep(1.14,1.40,lower))*0.67)
	# Uneven pockets of sheltered grass follow the two sheltered shoulders,
	# not just a uniform circle around the water. Leave the high rock bare.
	var east := (p - Vector2(112.0,-11.0))/Vector2(16.0,22.8)
	var south := (p - Vector2(89.5,1.0))/Vector2(18.5,14.7)
	var rill := sin(x*.28+z*.38)*cos(z*.41-x*.11)
	var drift := (1.0-smoothstep(0.32,1.04,minf(east.length()+rill*.10,south.length()-rill*.13))) * 0.77
	var verge := smoothstep(-35.0,-27.0,z)*(1.0-smoothstep(10.5,15.0,z))
	return maxf(ring*.92,drift*verge) * (0.84 + sin(x*0.47+z*0.73)*cos(z*0.58)*0.16)


static func water_clear(x: float, z: float) -> bool:
	if x < 72.0 or x > 118.0 or z < -36.0 or z > 15.0:
		return false
	var p := Vector2(x,z)
	if _distance(p,TARN,UPPER_SIZE) < 1.04 or _distance(p,RECEIVER,LOWER_SIZE) < 1.0:
		return true
	for line in [FEEDER, OVERFLOW]:
		for i in line.size()-1:
			var a: Vector3 = line[i]
			var b: Vector3 = line[i+1]
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.z),Vector2(b.x,b.z))) < 2.15:
				return true
	return false


# Low branches cannot hang through the gate, race or immediate trail-side controls.
# This is a foliage clearance, not a terrain or collision cut.
const RACE_CANOPY_CLEAR := AABB(Vector3(72.15,22.52,-1.72),Vector3(7.16,4.77,5.97))

static var _finish: ShaderMaterial
func build(terrain: Terrain) -> Node3D:
	name = "EastGlacierTarn"
	var samples := terrain.visual_surface_vertices()
	_lake(TARN, UPPER_SIZE, "GlacierTarn", terrain, samples)
	_lake(RECEIVER, LOWER_SIZE, "ChasmCatchpool", terrain, samples)
	_run(FEEDER, 1.04, "MeltwaterInlet", terrain, samples)
	_run(OVERFLOW, 1.47, "TarnOverflow", terrain, samples)
	# The frozen gully has a physical lip. On the opposite end water
	# disappears into a shadowed fissure on the far bank, not at a hard edge.
	var boulder := Kit.place(self,"boulders", FEEDER[0] + Vector3(0.9,-0.25,-0.92), 0.3, 4.3)
	if boulder:
		boulder.name = "SnowpackSourceRock"
	var outlet := Vector3(74.45, RECEIVER.y - 0.015, 10.15)
	River.CULVERT.place(self, outlet, Vector3(1,0,-0.15), 0.92, "TarnCatchpoolDrain")
	# The original giant decorative rocks overlapped the new dry walk.
	# Fit two smaller shoulders on the water side; the actual drain stays put.
	for row:Array in [[75.10,8.98,1.55],[75.48,10.63,1.22]]:
		var p:=Vector2(row[0],row[1])
		var y:=terrain.visual_surface_y(p.x,p.y,samples)
		Kit.place(self,"rocks_b",Vector3(p.x,y-.12,p.y),.48+row[2],row[2])
	var shore_pines:=Terrain.pine_kit()
	var shore_poses:Array[Transform3D]=[]
	for row: Array in [[Vector2(100,-31),4.3], [Vector2(92,-25),4.7], [Vector2(97,-30),5.3],
			[Vector2(92,-17),4.1], [Vector2(115,-14),5.6], [Vector2(112,-10),4.1],
			[Vector2(106,-8),3.2], [Vector2(86,4),4.6], [Vector2(77,12),3.7]]:
		var p: Vector2 = row[0]
		var h := terrain.visual_surface_y(p.x,p.y,samples)
		if not shore_pines.is_empty() and LOWER_WALK.distance(p)>2.25 and h>(TARN.y if p.y<0.0 else RECEIVER.y)+.42:
			var size:float=shore_pines[1]*row[1]
			var basis:=Basis(Vector3.UP,p.x*.49).scaled(Vector3.ONE*size)
			var mesh:Mesh=shore_pines[0]
			var seated:=terrain.glacier_pine_seat(Transform3D(basis,Vector3(p.x,h,p.y)),mesh.get_aabb().size.y,samples)
			if seated.origin.is_finite():shore_poses.append(seated)
	if not shore_poses.is_empty():
		preload("res://scripts/pine_render_chunks.gd").add_to(self,shore_pines[0],shore_poses,"GroundedTarnShorePines")
	_shore_geology(terrain,samples)
	LANDFORM.build(self,terrain,samples,OVERFLOW)
	preload("res://scripts/glacier_asset_banks.gd").cliff(self,terrain,samples)
	if not load("res://scripts/glacier_procedural_dressing.gd").install(self,terrain,samples):
		load("res://scripts/glacier_rough_ground.gd").install(self,terrain,samples)
	_lee_pines(terrain,samples)
	_lookout(terrain,samples)
	LOWER_WALK.install(self,terrain,samples)
	_waypost(terrain,samples)
	_fall_contact(FEEDER[-2] + Vector3.UP*0.02,1.10)
	_fall_contact(OVERFLOW[-2] + Vector3.UP*0.02,1.50)
	preload("res://scripts/tarn_shore_life.gd").add_to(self, terrain, samples, RECEIVER, LOWER_SIZE, LOOKOUT)
	# An optional race below the dry overlook path. Stock tarn, overflow,
	# lower pool and paths retain their own separate terrain and water.
	var side_sluice=preload("res://scripts/meltwater/world_sluice.gd").new()
	add_child(side_sluice.configure(Vector3(73.20,22.60,.75),
		Vector3(cos(deg_to_rad(12.0)),0,sin(deg_to_rad(12.0))),.40,1.00,-1.0,terrain))
	return self


func _fall_contact(at: Vector3, width_: float) -> void:
	var downstream := Vector3(-1,0,1).normalized()
	var contact := WaterFx.splash(self,at,width_,"water",downstream,false)
	# The shared translucent water beads ring dark in Compatibility at
	# this contact. Keep the soft mist and foam but use the small opaque
	# current beads here, with fewer particles as a side benefit.
	var drops := contact.get_node_or_null("Droplets")
	if drops:
		contact.remove_child(drops)
		drops.queue_free()
	var mist := contact.get_node_or_null("Mist") as CPUParticles3D
	if mist:
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mist.amount=18
		mist.preprocess=1.4
	var spray := WaterFx.current_spray(self,at+Vector3.UP*.12,width_,downstream,2.52)
	spray.preprocess=0.49


func _shore_geology(terrain: Terrain, samples: PackedVector3Array) -> void:
	# Broken shelves partly buried into the shaped banks. These scale cues
	# make the tarn read above the valley rather than as a round puddle.
	var kit := Terrain.kit_mesh("rocks_d")
	if kit.is_empty():
		return
	var xfs: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8044
	for row: Array in [[TARN,UPPER_SIZE,27],[RECEIVER,LOWER_SIZE,12]]:
		var center:Vector3=row[0]
		var scale_:Vector2=row[1]
		for n in int(row[2]):
			var a:=TAU*float(n)/float(row[2])+rng.randf_range(-0.17,0.17)
			var drift:=rng.randf_range(.82,1.10)
			var p:=Vector2(center.x,center.z)+Vector2(cos(a)*scale_.x,sin(a)*scale_.y)*drift
			var stream_distance := INF
			for current in [FEEDER,OVERFLOW]:
				for nseg in current.size()-1:
					var q: Vector3=current[nseg]
					var w: Vector3=current[nseg+1]
					var hit := Geometry2D.get_closest_point_to_segment(p,Vector2(q.x,q.z),Vector2(w.x,w.z))
					stream_distance=minf(stream_distance,p.distance_to(hit))
			if stream_distance<2.05 or (center==RECEIVER and LOWER_WALK.distance(p)<1.55):
				continue
			var y:=terrain.visual_surface_y(p.x,p.y,samples)
			if y<center.y-.36 or y>center.y+2.9:
				continue
			var s:=rng.randf_range(.45,1.62)*float(kit[1])
			var b:=Basis(Vector3.UP,a+.25).rotated(Vector3.FORWARD,rng.randf_range(-.26,.26))
			xfs.append(Transform3D(b.scaled(Vector3(s*1.28,s*.68,s)),Vector3(p.x,y-.23,p.y)))
	if xfs.is_empty():
		return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=kit[0]
	mm.instance_count=xfs.size()
	for n in xfs.size():
		mm.set_instance_transform(n,xfs[n])
	var blocks:=MultiMeshInstance3D.new()
	blocks.name="BrokenWetShore"
	blocks.multimesh=mm
	blocks.material_override=FINISH.shore_stone()
	add_child(blocks)


func _lee_pines(terrain: Terrain, samples: PackedVector3Array) -> void:
	var kit := Terrain.pine_kit()
	if kit.is_empty():
		return
	var transforms: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed=6157
	# Place small evergreen groups on stable terraces above the wet bank,
	# not in the water, approach, on cliff faces or under footsteps.
	for spot: Vector2 in [Vector2(101,-26),Vector2(108,-30),Vector2(113,-27),Vector2(116,-20),
		Vector2(120,-16),Vector2(116,-6),Vector2(110,-4),Vector2(104,-4),Vector2(98,-6),
		Vector2(93,-5),Vector2(88,-3),Vector2(87,1),Vector2(84,9),Vector2(87,12)]:
		if water_clear(spot.x,spot.y) or trail_sample(spot.x,spot.y).x<3.0 or LOWER_WALK.distance(spot)<2.25:
			continue
		var y:=terrain.visual_surface_y(spot.x,spot.y,samples)
		if not is_finite(y):
			continue
		var slope := 0.0
		for off: Vector2 in [Vector2(.9,0),Vector2(-.9,0),Vector2(0,.9),Vector2(0,-.9)]:
			slope=maxf(slope,absf(y-terrain.visual_surface_y(spot.x+off.x,spot.y+off.y,samples)))
		if slope>0.65:
			continue
		var scale_: float=kit[1]*rng.randf_range(2.5,4.1)
		var turn:=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(scale_*.89,scale_,scale_*.89))
		var tree: Mesh=kit[0]
		var seated:=terrain.glacier_pine_seat(Transform3D(turn,Vector3(spot.x,y,spot.y)),tree.get_aabb().size.y,samples)
		if seated.origin.is_finite():transforms.append(seated)
	if transforms.is_empty():
		return
	preload("res://scripts/pine_render_chunks.gd").add_to(self,kit[0],transforms,"TarnLeePineGrove")


func _lookout(terrain: Terrain, samples: PackedVector3Array) -> void:
	var deck := Node3D.new()
	deck.name = "GlacierOverlookRail"
	add_child(deck)
	var skirt := []
	for xy in [Vector2(75.48,-4.62),Vector2(76.81,-3.85),Vector2(77.12,-1.94)]:
		var p := Vector3(xy.x,terrain.visual_surface_y(xy.x,xy.y,samples),xy.y)
		skirt.append(p)
		Architecture._box(deck, Vector3(.17,1.0,.17),p+Vector3.UP*.38,FINISH.timber(Vector3(.17,1.0,.17),true))
		Architecture._box(deck, Vector3(.28,.21,.28),p+Vector3.UP*.01,FINISH.shore_stone())
	for i in skirt.size()-1:
		var a:Vector3=skirt[i]+Vector3.UP*.70
		var b:Vector3=skirt[i+1]+Vector3.UP*.70
		var dims:=Vector3(.12,(b-a).length()+.14,.11)
		var beam:=Architecture._box(deck,dims,(a+b)*.5,FINISH.timber(dims))
		beam.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))


func _waypost(terrain: Terrain, samples: PackedVector3Array) -> void:
	var at := Vector2(55.55,-4.25)
	var h := terrain.visual_surface_y(at.x,at.y,samples)
	var post := Node3D.new()
	post.name="OverlookWaypost"
	post.position=Vector3(at.x,h-.07,at.y)
	post.rotation.y=-1.08
	add_child(post)
	Architecture._box(post,Vector3(.29,.23,.29),Vector3(0,.09,0),FINISH.shore_stone())
	Architecture._box(post,Vector3(.12,1.71,.15),Vector3(0,.80,0),FINISH.timber(Vector3(.12,1.71,.15),true))
	Architecture._box(post,Vector3(1.29,.27,.14),Vector3(.15,1.42,0),FINISH.timber(Vector3(1.29,.27,.14)))
	var legend:=Label3D.new()
	legend.text="GLACIER  ›"
	legend.modulate=Color(.96,.87,.67)
	legend.outline_size=8
	legend.font_size=40
	legend.pixel_size=.0043
	legend.position=Vector3(.15,1.422,.083)
	post.add_child(legend)


func _lake(center: Vector3, radii: Vector2, label: String, terrain: Terrain, samples: PackedVector3Array) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 56
	const RINGS := 10
	for k in range(RINGS+1):
		for i in SIDES:
			var a := TAU * float(i) / SIDES
			var f := float(k)/RINGS
			var true_r := 1.0 + sin(a*3.0+0.62)*0.105 + cos(a*5.0-1.1)*0.043
			var at := center + Vector3(cos(a)*radii.x,0,sin(a)*radii.y) * (f * true_r * 1.10)
			var depth := center.y - terrain.visual_surface_y(at.x,at.z,samples)
			# Upper tarn shore should read as shallow water over rock, not a
			# solid turquoise slab at grazing angles. The lake level stays flat.
			var contact := smoothstep(-.025,.25,depth) if label=="GlacierTarn" else smoothstep(-.14,.14,depth)
			st.set_uv(Vector2(at.x,at.z))
			st.set_uv2(Vector2(0.0,0.0))
			st.set_color(Color(clampf(depth/3.4,0.0,1.0),0.0,.35 if label=="GlacierTarn" else 0.0,contact))
			st.set_normal(Vector3.UP)
			st.add_vertex(at)
	for k in RINGS:
		for i in SIDES:
			var a := k*SIDES+i
			var b := k*SIDES+(i+1)%SIDES
			for q in [a,a+SIDES,b,b,a+SIDES,b+SIDES]:
				st.add_index(q)
	_water(st,label)


func _run(knots: Array, half: float, label: String, terrain: Terrain, samples: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := []
	var columns:=FALL_COLUMNS if label=="TarnOverflow" else 5
	for i in knots.size()-1:
		var a: Vector3 = knots[i]
		var b: Vector3 = knots[i+1]
		var rows := maxi(3, ceili(a.distance_to(b)/0.44))
		for r in rows:
			points.append(a.lerp(b,float(r)/rows))
	points.append(knots[-1])
	var metres := 0.0
	for i in points.size():
		var a: Vector3 = points[i]
		var before: Vector3 = points[maxi(0,i-1)]
		var after: Vector3 = points[mini(i+1,points.size()-1)]
		var flow := (after-before).normalized()
		var side := flow.cross(Vector3.UP).normalized()
		var steep := smoothstep(0.16,0.80,-flow.y)
		metres += a.distance_to(before)
		for c in columns:
			var u := float(c) * 2.0 / float(columns-1) - 1.0
			var p := a + side*u*half*(1.0+sin(metres*1.45)*0.12)
			# Terrain intersection at the margins, not raised floating borders.
			var real := terrain.visual_surface_y(p.x,p.z,samples)
			# Preserve the flow centerline and drape the sheet's visible
			# shoulders into rendered rock. The far edge ends below the
			# bank instead of hovering over the cut.
			var overflow:=label=="TarnOverflow"
			if overflow:
				var shoulder:=smoothstep(.64,1.0,absf(u))
				p.y=lerpf(p.y,minf(p.y,real-.055),shoulder)
			var width_alpha := 1.0-smoothstep(0.57,1.0,absf(u))
			var progress := float(i)/float(points.size()-1)
			var flow_alpha := (1.0-smoothstep(0.89,1.0,progress))
			# The outlet starts below the lake's swelling contact band; blend
			# the moving current in before it crosses the scalloped bank.
			if label=="TarnOverflow":
				flow_alpha *= smoothstep(0.0,0.12,progress)
			var met := smoothstep(0.014,0.20,p.y-real) if overflow else smoothstep(0.02,0.27,p.y-real)
			st.set_uv(Vector2(p.x,p.z))
			st.set_uv2(Vector2(u,metres))
			st.set_color(Color(0.22,1.0,steep,width_alpha*flow_alpha*met))
			st.add_vertex(p)
	for i in points.size()-1:
		for c in columns-1:
			var n := i*columns+c
			for q in [n,n+columns,n+1,n+1,n+columns,n+columns+1]:
				st.add_index(q)
	st.generate_normals()
	_water(st,label)


func _water(st: SurfaceTool, label: String) -> void:
	if _finish == null:
		_finish = ShaderMaterial.new()
		_finish.shader = Shader.new()
		_finish.shader.code = WATER
		preload("res://scripts/surface_optics.gd").track_river(_finish,
			int(SaveGame.get_setting("fluid_refraction"))==1)
	var draw := MeshInstance3D.new()
	draw.name = label
	draw.mesh = st.commit()
	draw.material_override = _finish
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(draw)


const WATER := """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
// OPTICS_UNIFORM
float hash_flow(highp vec2 p) {
	highp vec3 q=fract(vec3(p.xyx)*vec3(0.1031,0.0973,0.1099));
	q+=dot(q,q.yzx+23.33);
	return fract((q.x+q.y)*q.z);
}
float flow_noise(vec2 q) {
	vec2 c=floor(q);
	vec2 t=fract(q);
	t=t*t*(3.0-2.0*t);
	return mix(mix(hash_flow(c),hash_flow(c+vec2(1.0,0.0)),t.x),
		mix(hash_flow(c+vec2(0.0,1.0)),hash_flow(c+vec2(1.0,1.0)),t.x),t.y);
}
void fragment() {
	float creek=COLOR.g;
	float rapid=COLOR.b;
	float ph_a=UV.x*1.7+UV.y*0.88+TIME*1.02+sin(UV.y*0.74-TIME*0.35);
	float ph_b=UV.y*2.08-UV.x*1.36-TIME*0.81;
	float ripple=sin(ph_a);
	float shimmer=sin(ph_b);
	float foam=0.0;
	if (creek > 0.5) {
		float across=UV2.x+0.042*sin(UV2.y*0.68);
		float travel=UV2.y-TIME*(2.35+rapid*2.65);
		float ribbons=flow_noise(vec2(across*8.55,travel*0.43));
		float wisps=flow_noise(vec2(across*22.4+4.7,travel*0.81-3.7));
		float churn=flow_noise(vec2(across*4.2,travel*0.19));
		foam=smoothstep(0.42,0.86,mix(ribbons,wisps,0.39)+rapid*0.22+churn*0.11)
			* creek * (0.30+rapid*0.60)*smoothstep(0.15,0.76,rapid + 0.25);
	}
	float sheen=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),4.0);
	float inset=1.0-smoothstep(0.02,1.0,COLOR.r);
	float inlet=length((UV-vec2(105.1,-24.0))*vec2(1.0,0.92));
	float lower=length((UV-vec2(80.1,4.8))*vec2(1.0,1.0));
	float rings=sin(min(inlet,lower)*5.0-TIME*3.2+shimmer*0.35)
		* (1.0-smoothstep(0.2,3.1,min(inlet,lower))) * (1.0-creek);
	float calm=1.0-creek;
	float shelf=(1.0-smoothstep(.035,.42,COLOR.r))*calm;
	vec3 bed=mix(vec3(0.12,0.43,0.35),vec3(0.034,0.245,0.31),COLOR.r);
	bed=mix(bed,mix(vec3(.094,.247,.222),vec3(.027,.167,.223),COLOR.r),calm);
	// Keep the visible rock at the lake edge without flattening the tarn
	// into a uniform blue sheet. Creeks keep their earlier opacity.
	float shallow=1.0-smoothstep(.015,.19,COLOR.r);
	float wet_glass=1.0-shallow*calm*mix(.51,.72,step(.2,rapid));
	vec3 water=mix(bed,vec3(0.18,0.40,0.46),sheen*0.58*wet_glass);
	water=mix(water,vec3(0.29,0.50,0.55),rapid*creek*0.68);
	ALBEDO=mix(water*(1.0+ripple*0.052+shimmer*0.041),vec3(0.64,0.78,0.83),foam*0.80);
	EMISSION=vec3(0.027,0.066,0.071)*(1.0-creek)*(0.37+sheen*0.58+inset*0.22+rings*0.19);
	ALBEDO+=vec3(0.032,0.063,0.070)*rings;
	// Aerated water opens into a torn foam apron at each fall's contact
	// with the lake. The patches dissolve as the current pulls them out.
	vec2 upper_foam=(UV-vec2(105.16,-23.62))*vec2(0.83,0.72);
	vec2 lower_foam=(UV-vec2(80.33,5.06))*vec2(0.66,0.82);
	float hits=min(length(upper_foam),length(lower_foam));
	float froth=flow_noise(UV*2.5+vec2(TIME*0.22,-TIME*0.34));
	float lace=flow_noise(UV*6.3+vec2(-TIME*0.28,TIME*0.54));
	float veil=(1.0-smoothstep(0.35,1.97,hits+(froth-0.45)*0.56));
	float churn=veil*smoothstep(0.29,0.76,froth*0.71+lace*0.29)*(1.0-creek);
	ALBEDO=mix(ALBEDO,vec3(0.63,0.77,0.79),churn*0.57);
	float lip=(1.0-smoothstep(0.022,0.092,COLOR.r))*smoothstep(0.50,0.89,COLOR.a)
		*(0.61+shimmer*0.39)*(1.0-creek);
	ALBEDO=mix(ALBEDO,vec3(0.39,0.60,0.60),lip*0.23);
	vec2 tilt=vec2(cos(ph_a),cos(ph_b))*0.035*(1.0-creek);
	vec3 perturbed=vec3(tilt.x-tilt.y*0.54,0.0,tilt.y+tilt.x*0.42);
	vec3 wave_view=normalize(NORMAL+(VIEW_MATRIX*vec4(perturbed,0.0)).xyz);
	float reflection=sheen;
	float edge=COLOR.a*calm;
	vec3 color=water;
	// Broken caustics sit on the shallow side, not on aerated curtains.
	// World-aligned phase and derivative fade keep them stable in motion.
	vec2 p=UV*vec2(5.5,6.1);
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	float a=sin(p.x+sin(p.y*.94)+TIME*.58);
	float b=sin(p.y+cos(p.x*.79)-TIME*.47);
	float glint=pow(max(1.0-abs(a+b*.79)*3.0,0.0),2.6)*shelf
		*smoothstep(.028,.11,COLOR.r)*COLOR.a*(1.0-sheen)*(1.0-churn)
		*(1.0-smoothstep(.42,1.35,pixel));
	EMISSION+=vec3(.06,.13,.115)*glint;
	ROUGHNESS=mix(0.22,0.63,foam)+lip*0.065;
	SPECULAR=0.31;
	ALPHA=COLOR.a*(0.95+creek*0.02)*mix(.48,1.0,wet_glass);
	// OPTICS_LAYER
	NORMAL=wave_view;
}
"""
