extends RefCounted
class_name Crag
## Sculpted rock for the sides of a block of ground: instead of a flat box face, a craggy cliff. Layered
## like real rock (ledges where the strata stick out, cracks where they don't), bulging and slumping, with
## a soft lip that hangs out under the snow at the top. Only the look: the block keeps its box collision.
## The sides are pushed outward only (never into the block), and the corners round off so the faces meet.

const SPACING := 0.45               # metres between vertices on a face
const BAND := 12.0                  # how far down from the top it's sculpted (below that it's out of sight)

static var _noise: FastNoiseLite
## Places the rock mustn't bulge into (the lift's shaft up the cliff): AABBs, world.
static var clear: Array = []


static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 41
		_noise.frequency = 0.22
		_noise.fractal_octaves = 3
	return _noise


## How far the rock stands out at [p] (world), up to [amp]: lumps, and ledges along the strata.
static func bulge(p: Vector3, amp: float, top: float, band := BAND) -> float:
	var n := noise()
	var lump := n.get_noise_3d(p.x, p.y * 0.7, p.z) * 0.5 + 0.5                          # big slumps, 0..1
	var grain := n.get_noise_3d(p.x * 1.8, p.y * 1.8, p.z * 1.8) * 0.5 + 0.5               # knobbly detail
	var bands := p.y * 0.8 + n.get_noise_3d(p.x * 0.12, 0.0, p.z * 0.12) * 1.4              # strata, wavy
	var f := fposmod(bands, 1.0)
	var ledge := smoothstep(0.45, 0.75, f) * (1.0 - smoothstep(0.85, 1.0, f))                # a hard lip, then under it
	var crack := smoothstep(0.62, 0.85, absf(n.get_noise_3d(p.x * 1.4, p.y * 0.15, p.z * 1.4)))   # vertical joints
	var below := top - p.y
	var lip := smoothstep(0.0, 0.5, below) * (0.55 + 0.45 * smoothstep(0.5, 2.0, below))   # (soft round lip)
	var fade := 1.0 - smoothstep(band * 0.7, band, below) if band < 100.0 else 1.0                                 # (into plain rock below)
	var room := 1.0
	for box in clear:
		var bb := box as AABB
		var gap := p.distance_to(p.clamp(bb.position, bb.end))                       # (how far outside it)
		room = minf(room, clampf(gap / 1.5, 0.05, 1.0))
	var d := 0.25 + lump * 0.6 + grain * 0.15 + ledge * 0.4 - crack * 0.3
	return amp * maxf(d, 0.0) * lip * fade * room


## The four sculpted sides of the block from [a] to [b] (b.y the top), in coordinates round its centre.
static func sides(a: Vector3, b: Vector3, amp := 0.9, band := BAND, under := false) -> ArrayMesh:
	var c := (a + b) * 0.5
	var hx := (b.x - a.x) * 0.5; var hz := (b.z - a.z) * 0.5
	var y0 := maxf(a.y, b.y - band)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the four faces, each: a corner, the direction along it, its length
	var faces := [[Vector3(a.x, 0, b.z), Vector3(1, 0, 0), b.x - a.x], [Vector3(b.x, 0, b.z), Vector3(0, 0, -1), b.z - a.z],
		[Vector3(b.x, 0, a.z), Vector3(-1, 0, 0), b.x - a.x], [Vector3(a.x, 0, a.z), Vector3(0, 0, 1), b.z - a.z]]
	var nv := int(ceil((b.y - y0) / SPACING)) + 1
	var base := 0
	for f in faces:
		var nu := int(ceil(f[2] / SPACING)) + 1
		for j in nv:
			var y := lerpf(b.y, y0, float(j) / (nv - 1))
			for i in nu:
				var p: Vector3 = f[0] + f[1] * (f[2] * float(i) / (nu - 1))
				p.y = y
				var q := Vector2((p.x - c.x) / hx, (p.z - c.z) / hz)
				var out := Vector3(signf(q.x) * pow(absf(q.x), 8.0), 0, signf(q.y) * pow(absf(q.y), 8.0)).normalized()
				var d := bulge(p, amp, b.y, band) if j < nv - 1 or under else 0.0
				var v := p + out * d
				if j == 0:
					v.y -= 0.05                                                # (tucked under the snow cap)
				st.set_uv(Vector2(i * 0.25, j * 0.25))
				st.add_vertex(v - c)
		for j in nv - 1:
			for i in nu - 1:
				var k := base + j * nu + i
				st.add_index(k); st.add_index(k + 1); st.add_index(k + nu)
				st.add_index(k + 1); st.add_index(k + nu + 1); st.add_index(k + nu)
		base += nu * nv
	if under:                                                                # the underside too (an arch): lumpy, hanging
		var nx := int(ceil((b.x - a.x) / SPACING)) + 1; var nz := int(ceil((b.z - a.z) / SPACING)) + 1
		var n := noise()
		for j in nz:
			for i in nx:
				var p := Vector3(lerpf(a.x, b.x, float(i) / (nx - 1)), a.y, lerpf(a.z, b.z, float(j) / (nz - 1)))
				var q := Vector2((p.x - c.x) / hx, (p.z - c.z) / hz)
				var edge := 1.0 - maxf(pow(absf(q.x), 8.0), pow(absf(q.y), 8.0))
				# The side's bottom vertices are displaced outward too. The
				# original underside stopped on the unwarped rectangle and
				# exposed a literal strip of sky along both lower rock lips.
				# Stitch its perimeter to the identical side displacement,
				# tapering horizontally inward without lowering headroom.
				var out := Vector3(signf(q.x) * pow(absf(q.x), 8.0), 0, signf(q.y) * pow(absf(q.y), 8.0)).normalized()
				var rim := smoothstep(0.62, 1.0, maxf(absf(q.x), absf(q.y)))
				var d := bulge(p, amp, b.y, band)
				p.y -= amp * (0.4 + 0.6 * (n.get_noise_3d(p.x * 1.2, 7.0, p.z * 1.2) * 0.5 + 0.5)) * edge
				p += out * d * rim
				st.set_uv(Vector2(i * 0.25, j * 0.25))
				st.add_vertex(p - c)
		for j in nz - 1:
			for i in nx - 1:
				var k := base + j * nx + i
				st.add_index(k); st.add_index(k + nx); st.add_index(k + 1)
				st.add_index(k + 1); st.add_index(k + nx); st.add_index(k + nx + 1)
	st.generate_normals()
	return st.commit()


static var _ice: StandardMaterial3D

## Ice: pale, glassy blue.
static func ice_material() -> StandardMaterial3D:
	if _ice == null:
		_ice = StandardMaterial3D.new()
		_ice.albedo_color = Color(0.78, 0.9, 1.0, 0.82)
		_ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ice.roughness = 0.08; _ice.metallic_specular = 0.9
		_ice.rim_enabled = true; _ice.rim = 0.5
		_ice.emission_enabled = true; _ice.emission = Color(0.35, 0.5, 0.65); _ice.emission_energy_multiplier = 0.25
	return _ice


## An icicle, 1 m long, hanging down from 0.
static func icicle_mesh() -> ArrayMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08; cm.bottom_radius = 0.0; cm.height = 1.0; cm.radial_segments = 6; cm.rings = 1
	var st := SurfaceTool.new()
	st.create_from(cm, 0)
	var m := st.commit()
	return m


## Icicles hanging along a line from [p0] to [p1] (world), every so often, their lengths ragged; pushed out
## along [out] (the cliff lip's bulge) as given by [lip] (a function of the point).
static func icicles(points: Array, size := 1.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = icicle_mesh()
	mm.instance_count = points.size()
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in points.size():
		var ln := rng.randf_range(0.25, 1.1) * (1.6 if rng.randf() < 0.15 else 1.0) * size
		var w := rng.randf_range(0.6, 1.3) * sqrt(size)
		var xf := Transform3D(Basis().scaled(Vector3(w, ln, w)), points[i] + Vector3(0, -ln * 0.5, 0))
		mm.set_instance_transform(i, xf)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = ice_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Where icicles hang along the top lip of the block [a]..[b] (world points, just under the lip).
static func lip_points(a: Vector3, b: Vector3, amp: float) -> Array:
	var out: Array = []
	var c := (a + b) * 0.5
	var y := b.y - 0.55
	var rng := RandomNumberGenerator.new(); rng.seed = int(a.x * 13.0 + a.z * 7.0)
	for f in [[Vector3(a.x, y, b.z), Vector3(1, 0, 0), b.x - a.x, Vector3(0, 0, 1)], [Vector3(b.x, y, b.z), Vector3(0, 0, -1), b.z - a.z, Vector3(1, 0, 0)],
			[Vector3(b.x, y, a.z), Vector3(-1, 0, 0), b.x - a.x, Vector3(0, 0, -1)], [Vector3(a.x, y, a.z), Vector3(0, 0, 1), b.z - a.z, Vector3(-1, 0, 0)]]:
		var u := 0.4
		while u < f[2] - 0.4:
			var p: Vector3 = f[0] + f[1] * u
			var d := bulge(p, amp, b.y)
			if d > amp * 0.35 and rng.randf() < 0.55:                       # (where the lip juts out)
				out.append(p + (f[3] as Vector3) * (d + 0.02))
			u += rng.randf_range(0.25, 0.7)
	return out

## The arch has visible frost hanging off its measured stone edges.
## Roots are the very same bottom-row points used by sides(), not an
## approximate line floating beneath the boulder. Clear center headroom.
static func arch_frost(a:Vector3,b:Vector3,amp:float)->MultiMeshInstance3D:
	var center:=(a+b)*.5
	var nx:=ceili((b.x-a.x)/SPACING)+1
	var hx:float=(b.x-a.x)*.5
	var hz:float=(b.z-a.z)*.5
	var rng:=RandomNumberGenerator.new();rng.seed=2973
	var roots:=PackedVector3Array()
	var tips:=PackedVector3Array()
	var transforms:Array[Transform3D]=[]
	for side:float in [-1.,1.]:
		for i in nx:
			var x:=lerpf(a.x,b.x,float(i)/(nx-1))
			if absf(x-center.x)>3.35:continue
			# Clumps are stronger toward the fissure edges, not a perfectly
			# spaced curtain of teeth across the walking route.
			if rng.randf()<(.37 if absf(x-center.x)<1.4 else .18):continue
			var p:=Vector3(x,a.y,center.z+side*hz)
			var q:=Vector2((p.x-center.x)/hx,(p.z-center.z)/hz)
			var out:=Vector3(signf(q.x)*pow(absf(q.x),8.0),0.,signf(q.y)*pow(absf(q.y),8.0)).normalized()
			p+=out*bulge(p,amp,b.y,1000.)
			var length:=rng.randf_range(.10,.34)*(1.22 if absf(x-center.x)>2.1 else .77)
			length=minf(length,a.y-10.68)
			var radius:=rng.randf_range(.028,.064)
			roots.append(p);tips.append(p-Vector3.UP*length)
			transforms.append(Transform3D(Basis.from_scale(Vector3(radius,length,radius)),p+Vector3.UP*.025))
	var profile:=SurfaceTool.new();profile.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:=[Vector2(0.,1.),Vector2(-.15,.83),Vector2(-.47,.59),Vector2(-.78,.30),Vector2(-1.,0.)]
	for j in rings.size()-1:
		for i in 10:
			var u:=TAU*float(i)/10.;var v:=TAU*float(i+1)/10.
			var ra:Vector2=rings[j];var rb:Vector2=rings[j+1]
			var p:=Vector3(cos(u)*ra.y,ra.x,sin(u)*ra.y)
			var q:=Vector3(cos(v)*ra.y,ra.x,sin(v)*ra.y)
			var r:=Vector3(cos(u)*rb.y,rb.x,sin(u)*rb.y)
			var s:=Vector3(cos(v)*rb.y,rb.x,sin(v)*rb.y)
			for point in [p,r,q,q,r,s]:profile.add_vertex(point)
	profile.generate_normals()
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=profile.commit();mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var node:=MultiMeshInstance3D.new();node.name="IceArchAttachedFrost";node.multimesh=mm
	var mat:=ice_material().duplicate() as StandardMaterial3D
	mat.albedo_color=Color(.68,.86,.95,.87);mat.roughness=.15
	node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("native_roots",roots);node.set_meta("native_tips",tips)
	return node
