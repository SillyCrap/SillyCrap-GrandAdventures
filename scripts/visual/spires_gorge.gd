extends RefCounted
## The survey runs from the honey market east along the two original ropes.
## Depth is positive towards the open, southern end of the valley.
const SPAN := 65.521
const AXIS := Vector2(.96152,-.27472)
const SIDE := Vector2(.27472,.96152)
const WEST := Vector2(-8,-576)
const DECK := -3.5
const APRON := 13.50
const TOP := 13.25
const FOOT := 27.75
const END := 38.50

static func grade(x:float,z:float,old:float) -> float:
	if x < -31.0 or x > 159.0 or z < -689.0 or z > -501.0:
		return old
	var p := Vector2(x,z)-WEST
	var u := p.dot(AXIS)
	var v := p.dot(SIDE)
	if v < -71.0 or v > 65.0 or u < -20.0 or u > 2.0*SPAN+20.0:
		return old
	var pad := clampi(roundi(u/SPAN),0,2)
	var lateral := u-SPAN*pad
	var d := absf(lateral)
	var y := 104.0+pad
	# Seat the original walk-in rooms on both sides of each spire.
	# Keep the through trail and the rope heads at their exact old grade.
	var room_weight := smoothstep(4.0,6.4,absf(v))*(1.0-smoothstep(15.7,19.0,absf(v)))
	room_weight *= 1.0-smoothstep(14.,18.,d)
	var h := lerpf(old,minf(old,y-1.1),room_weight)
	if u < 0.0 or u > 2.0*SPAN:
		return h
	if v < -5.0:
		# A receding notch behind each crossing leaves the two side walls
		# visible in profile. The channel narrows into the head of the gorge.
		var shore := smoothstep(10.0,35.0,-v)
		var slot := 15.4+shore*6.0+2.0*sin(v*.17+pad)
		var cut := smoothstep(slot,slot+7.3,d)*smoothstep(5.,12.,-v)
		cut *= 1.0-smoothstep(40.,70.,-v)
		return lerpf(h,minf(h,y-47.+shore*15.),cut)
	if v <= 5.0:
		return h
	# Real heightfield cut, shared by visible terrain, planting and collision.
	# The old trough closed against a near-vertical south wall at +16 m.
	var lip := 13.3 + 1.18*sin(v*.28+pad*1.72)+.64*cos(u*.89-v*.22)
	var edge := smoothstep(lip,lip+6.2,d)
	var heel := smoothstep(1.4,4.0,d)
	var depth := 47.0+.086*v+1.3*sin(u*.21+v*.11)
	var shelf := lerpf(-1.55,DECK-1.18,smoothstep(11.0,21.0,v))
	var target := y+lerpf(shelf,-depth,edge)
	var blend := smoothstep(5.0,11.5,v)*(1.0-smoothstep(43.0,65.0,v))
	return lerpf(h,minf(h,target),blend*heel)


const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const STRATA := preload("res://scripts/visual/strata.gd")
const SNOW := Color("#e1eef3")
const FACIES := [Color("#486964"),Color("#375751"),Color("#688078"),Color("#526d65"),Color("#305551")]
static var _stone: ShaderMaterial
static var _masonry: ShaderMaterial

## One culled, textured outcrop mesh per district. Use the same underlying
## headwall texture as the mountain. The snow caps stay on upward shelves.
static func install(district: StaticBody3D,index: int) -> void:
	var wall = PAINT.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 815+index
	for wing: float in [-1.,1.]:
		if (index==0 and wing<0.) or (index==2 and wing>0.):
			continue
		# Shingled beds wrap the spire below the galleries, with overhangs
		# that taper away from both flight lips and both rope entries.
		for column in 12:
			var z := -12.0+column*4.62
			var x := 8.25+smoothstep(4.,20.,z)*4.4
			var top := -1.0 if z<10.0 else -5.05
			for j in 6:
				var size := rng.randf_range(2.8,4.05)
				var center := Vector3(wing*(x+rng.randf_range(-1.24,.5)),top-9.2*(j+1),z)
				_bed(wall,center,Vector3(size,9.2,3.94),rng,j%3==0)
		# Broad, elevated ribs rise behind the houses. Leave a full-height
		# slot beside the upper rear galleries for the east bridge.
		for j in 5:
			var at := Vector3(wing*(9.6+j*1.36),0,-22.0-j*4.60)
			var height := rng.randf_range(19.,34.)
			for k in 5:
				var p := at+Vector3(wing*(4-k)*.63,height-12.0*(k+1),0)
				_bed(wall,p,Vector3(5.1,12.,4.9),rng,k%2==0)
	# Spine above the new lower street. The closest facade is 8.1 m
	# from center. Set the maximum ridge radius inside that setback.
	for column in 6:
		var height := rng.randf_range(18.0,32.0)
		var z := 20.8+column*4.9
		for j in 4:
			var at := Vector3(rng.randf_range(-.3,.3),height-10.*(j+1),z)
			_bed(wall,at,Vector3(4.82,10.,4.48),rng,j%2==0)
	var visible_wall: MeshInstance3D = wall.install(district,"Greenstone",stone_finish())
	# Shared render triangles give the projecting ledges real collision.
	# No physics nodes per slab or duplicated per-camera shell.
	var shape := CollisionShape3D.new()
	shape.name="RockFace"
	shape.shape=visible_wall.mesh.create_trimesh_shape()
	district.add_child(shape)


## The tall piers need broad stone courses visible from both streets.
## Share a mipmapped texture and shader with the outcrops, and keep the
## pier variant independent of the global snow coverage material.
static func stone_finish(cut := false) -> ShaderMaterial:
	if not _stone:
		var sh := Shader.new()
		sh.code = ROCK
		_stone = ShaderMaterial.new()
		_stone.shader = sh
		_stone.set_shader_parameter("grain",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		_stone.set_shader_parameter("grain_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
		_stone.set_shader_parameter("snow_grain",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		_stone.set_shader_parameter("snow_normal",preload("res://assets/shared/world_detail/snow_02_normal.webp"))
		_stone.set_shader_parameter("relief",.88)
	if not cut:
		return _stone
	if not _masonry:
		_masonry = _stone.duplicate() as ShaderMaterial
		_masonry.set_shader_parameter("cut_stone",true)
		_masonry.set_shader_parameter("relief",.54)
	return _masonry


static func _bed(wall,base:Vector3,size:Vector3,rng:RandomNumberGenerator,snow:bool) -> void:
	var n := rng.randi_range(1,4058)
	var tint: Color = FACIES[n%FACIES.size()]
	STRATA.ledge(wall,Transform3D(Basis.IDENTITY,base),size.x,size.y,size.z,n,tint,SNOW if snow else tint.lightened(.14),false)


const ROCK := """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float relief : hint_range(0.0,1.0) = .88;
uniform bool cut_stone = false;
varying vec2 stone_uv;
varying vec2 course;
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=MODEL_NORMAL_MATRIX*NORMAL;
	vec2 face=abs(n.x)>abs(n.z) ? p.zy : p.xy;
	course=vec2(face.x*.52,p.y*1.03);
	stone_uv=abs(n.y)>.74 ? p.xz*.16 : vec2(face.x,-face.y+.19*face.x)*.108;
}
void fragment() {
	vec3 grain_rgb=texture(grain,stone_uv).rgb;
	float snow=smoothstep(.64,.87,COLOR.r);
	vec3 tint=COLOR.rgb;
	float luma=dot(grain_rgb,vec3(.30,.56,.14));
	if (cut_stone) {
		vec2 cell=course;
		cell.x+=.5*mod(floor(cell.y),2.0);
		vec2 seam=abs(fract(cell)-.5);
		float weather=fract(dot(floor(cell),vec2(.403,.641)));
		float joint=smoothstep(.435,.497,max(seam.x,seam.y));
		float fade=1.-smoothstep(.075,.285,length(fwidth(course)));
		tint=mix(vec3(.265,.31,.324),vec3(.439,.49,.475),weather);
		tint*=1.-.34*joint*fade;
		snow=0.;
	} else {
		tint*=mix(vec3(.73,.72,.69),vec3(1.),snow);
	}
	if(!OUTPUT_IS_SRGB) {tint=pow(tint,vec3(2.2));}
	float stone=clamp(.48+(OUTPUT_IS_SRGB ? 1.20 : 2.30)*luma,.54,1.26);
	// Keep source vertex facies and snow mask, replacing the solid blue-white
	// cap fill with the same photographed powder used by the roofs. The
	// cap lookup is only evaluated on existing snowy faces.
	vec3 powder=vec3(1.);
	if (snow>.01) {
		powder=mix(vec3(1.),texture(snow_grain,stone_uv*3.8).rgb,.83);
	}
	ALBEDO=tint*mix(vec3(stone),powder,snow);
	ROUGHNESS=.86;
	// The faceted original rock and cut-stone batches have no UV tangents.
	// Reconstruct a local view-space frame from the actual projected color
	// coordinates and position derivatives, not a mesh rewrite or seams.
	vec3 n=normalize(NORMAL);
	vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
	vec2 du1=dFdx(stone_uv),du2=dFdy(stone_uv);
	vec3 p2perp=cross(dp2,n),p1perp=cross(n,dp1);
	vec3 t=p2perp*du1.x+p1perp*du2.x;
	vec3 b=p2perp*du1.y+p1perp*du2.y;
	float denom=max(dot(t,t),dot(b,b));
	if (denom>0.00000001) {
		vec3 sampled=texture(grain_normal,stone_uv).xyz*2.0-1.0;
		float visibility=1.0-smoothstep(.10,.30,length(fwidth(stone_uv)));
		if (snow>.01) {
			vec3 frost=texture(snow_normal,stone_uv*3.8).xyz*2.0-1.0;
			sampled=mix(sampled,frost,snow);
		}
		float amount=relief*mix(1.0,.52,snow)*visibility;
		// Normalize both original surface and tangent contribution for
		// stable grazing light; retain the original snow cap silhouette.
		NORMAL=normalize(n+((t*sampled.x+b*sampled.y)*inversesqrt(denom))*amount);
	}
}
"""


## Crest over the seam where the flat heightfield drops onto a curved
## bridge. Both outer ends tuck below the old walking surfaces.
static func thresholds(bridge) -> void:
	var boards = preload("res://scripts/visual/timber_batch.gd").new(128.)
	var wood := Mats.dark_wood()
	var oak := Mats.wood()
	var dir: Vector3 = (bridge.b-bridge.a).slide(Vector3.UP).normalized()
	for end in [0.,1.]:
		var p: Vector3 = bridge.point(end)
		var away := dir if end==0. else -dir
		var peak := p+Vector3.UP*.23
		var low: Vector3 = bridge.point(.069 if end==0. else .931)-Vector3.UP*.18
		for stop: Vector3 in [p-away*2.8-Vector3.UP*.15,low]:
			var forward := (stop-peak).normalized()
			var right := Vector3.UP.cross(forward).normalized()
			var axes := Basis(right,forward.cross(right),forward)
			var length:=peak.distance_to(stop)
			var solid := BoxShape3D.new()
			solid.size=Vector3(1.84,.21,length+.03)
			var hit:=CollisionShape3D.new()
			hit.shape=solid
			hit.transform=Transform3D(axes,(stop+peak)*.5-axes.y*.105)
			bridge.body.add_child(hit)
			for j in 9:
				boards.box(peak.lerp(stop,(j+.5)/9.)-axes.y*.053,Vector3(1.84,.106,length/9.-.008),wood if j%3==0 else oak,axes)
	boards.install(bridge,"Thresholds")
