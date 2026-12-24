extends Node3D
## Per-actor 2D anime linework in world space. No gameplay, collision, camera
## render textures or global shader state. The bone anchor follows the original
## rig; only tapered fluorescent ink, pixel fragments and tiny slit accents.
const JADE := Color(0.33, 0.98, 0.74, 0.98)
const LIME := Color(0.66, 1.00, 0.78, 0.95)
const LAVENDER := Color(0.77, 0.42, 1.0, 0.97)
const PINK := Color(1.0, 0.49, 0.83, 0.85)
const INK := Color(0.12, 0.24, 0.25, 0.70)
const WHITE := Color(0.86, 1.0, 0.96, 0.97)
const FRAME_TIME := 0.18
const FRAMES := 6
const DARK_SHIFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D source_tex : source_color, filter_linear_mipmap;
uniform bool has_color = false;
uniform bool commander = false;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float pattern_seed = 0.0;
uniform float slice_step = 0.0;
varying vec3 ink_local;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// Three local, stepped horizontal regions, each placed on a different
// circumferential quarter. Their discontinuities read as pixel blocks,
// never a single screen-space strip or a full body mask.
float torn_mask(vec3 p) {
	float unit_y = commander ? .032 : .027;
	float unit_x = commander ? .049 : .038;
	vec3 q = floor(p / vec3(unit_x, unit_y, unit_x));
	vec3 cell = (q + vec3(.5)) * vec3(unit_x, unit_y, unit_x);
	float height = commander ? 1.90 : 1.33;
	float v = cell.y / height;
	float mask = 0.0;
	for(int i=0; i<4; i++) {
		if(commander && i==3) continue;
		float k=float(i);
		// Broad body bands at three slightly different vertical levels.
		float center = .33 + k*.19 + (grain(vec2(pattern_seed,k+11.))-.5)*.14;
		float halfwidth = .025 + .019*grain(vec2(k+6.,pattern_seed));
		float shifted = (grain(vec2(q.y,k+pattern_seed))-0.5)*.041;
		if (abs(v-center-shifted)>halfwidth) continue;
		float angle = pattern_seed*1.37+k*2.094;
		vec2 facing = vec2(cos(angle),sin(angle));
		vec2 tangent = vec2(-facing.y,facing.x);
		vec2 radial = cell.xz;
		// Preserve geographic locality; one side at a time.
		float side = dot(radial, facing);
		float width = (commander ? .20 : .17) + .065*grain(vec2(k+3.,pattern_seed));
		float step_offset = (grain(vec2(q.y,k+4.))-0.5)*unit_x*5. + slice_step*unit_x*1.7;
		float stripe = dot(radial,tangent) - step_offset;
		if(side > .025 && abs(stripe) < width) {
			// Individually clipped blocks with staggered horizontal offsets,
			// not a long black belt. Narrow gaps preserve the source detail.
			float notch = grain(vec2(floor(stripe/unit_x/1.5), q.y+pattern_seed*2.+k));
			if(notch>.25) mask=1.0;
		}
		if (side>.08 && abs(stripe)<width*1.34 && abs(stripe)>width*.80 && grain(vec2(q.x+q.z*.33,q.y+pattern_seed))>.79) mask=1.0;
	}
	return mask;
}
void vertex() {
	ink_local = VERTEX;
	// Only overlay, never source geometry or collision, shifts a fraction of
	// a pixel. The surface remains depth tested against the original.
	VERTEX += NORMAL*.0035;
	VERTEX.x += ((fract(pattern_seed*.73)-.5)*.014 + slice_step*.006)*amount;
}
void fragment() {
	vec3 p = ink_local;
	// Color guard protects the source emerald iris even while its native
	// head/eyelids move. The geometric guard also protects eye white and lid.
	vec3 tex = texture(source_tex,UV).rgb;
	bool eye_green = has_color && tex.g > tex.r*1.17 && tex.g > tex.b*1.13 && tex.g > .19;
	bool eye_region = commander
		? abs(p.x)<.24 && p.y>1.01 && p.y<1.48 && p.z>.18
		: abs(p.x)<.30 && p.y>.47 && p.y<1.03 && p.z>.42;
	bool contact_region = commander
		? p.y<.27 || (abs(p.x)>.37 && p.y>.74 && p.y<1.22 && p.z>.18)
		: p.y<.20 || (p.y<.45 && p.z>.55 && abs(p.x)<.35);
	if (eye_green || eye_region || contact_region || amount<.01) discard;
	float m = torn_mask(p);
	// RGB-split edges are narrow offset cells, not a bright full-screen flash.
	float teal = torn_mask(p+vec3(.053,.0,-.018))*(1.-m);
	float purple = torn_mask(p-vec3(.042,.014,.029))*(1.-m);
	if (m < .01 && teal < .01 && purple < .01) discard;
	vec3 black_ink = vec3(.016,.019,.029);
	vec3 carbon = vec3(.062,.040,.087);
	float shade = grain(floor(p.xy*24.));
	ALBEDO = mix(black_ink,carbon,step(.72,shade));
	ALPHA = m*amount*.93;
	if (m < .01) {
		ALBEDO = mix(vec3(.29,.13,.51),vec3(.06,.49,.36),teal);
		ALPHA = max(teal,purple)*amount*.75;
	}
}
"""

static var _mesh_cache := {}
var anchors: Array[BoneAttachment3D] = []
var strokes: Array[Dictionary] = []
var phase := "idle"
var age := 0.0
var pulse_age := 1.0
var pulse_strength := 0.0
var active := true
var _commander := false
var shift_surface: MeshInstance3D
var shift_material: ShaderMaterial
var shift_wait := 1.0
var shift_elapsed := 0.0
var shift_duration := .27
var shift_cycle := 0
var shift_active := false
var shift_rng := RandomNumberGenerator.new()

static func install(model: Node3D, commander: bool) -> Node3D:
	if not is_instance_valid(model): return null
	var existing := model.get_node_or_null("DimensionAnimeFX")
	if existing: return existing
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty(): return null
	var script: Script = load("res://scripts/dimension_anime_fx.gd")
	var fx: Node3D = script.new()
	fx.name = "DimensionAnimeFX"
	model.add_child(fx)
	fx._install_dark_shift(model, commander)
	fx._assemble(rigs[0], commander)
	return fx

## Use the original skinned surface as the overlay carrier. Never replace
## its material/mesh or duplicate a skin; the engine draws the same native
## deformed triangles. Existing unrelated overlay, if any, is left alone.
func _install_dark_shift(model: Node3D, commander: bool) -> void:
	for item in model.find_children("*","MeshInstance3D",true,false):
		var source := item as MeshInstance3D
		if source.skin == null or source.mesh == null or source.material_overlay != null: continue
		var material := source.get_active_material(0) as BaseMaterial3D
		if material == null or material.albedo_texture == null: continue
		shift_surface = source
		shift_material = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = DARK_SHIFT_SHADER
		shift_material.shader = shader
		shift_material.set_shader_parameter("source_tex",material.albedo_texture)
		shift_material.set_shader_parameter("has_color",true)
		shift_material.set_shader_parameter("commander",commander)
		shift_material.set_shader_parameter("amount",0.)
		shift_rng.seed = 41871 + int(get_instance_id()%1321)*41 + (711 if commander else 0)
		shift_wait = shift_rng.randf_range(.70,1.45)
		break

func _clear_dark_shift() -> void:
	if is_instance_valid(shift_surface) and shift_surface.material_overlay==shift_material:
		shift_surface.material_overlay=null
	if shift_material: shift_material.set_shader_parameter("amount",0.)
	shift_active=false
	shift_elapsed=0.

func _advance_dark_shift(dt: float) -> void:
	if not is_instance_valid(shift_surface) or not is_instance_valid(shift_material): return
	# Source emergence geometry and defeat must remain clear; sparse dark
	# glitches run during idle, anticipation or impact only.
	if phase in ["buried","emerge","defeat"]:
		_clear_dark_shift()
		return
	if not shift_active:
		shift_wait-=dt
		if shift_wait>0.:return
		if shift_surface.material_overlay!=null and shift_surface.material_overlay!=shift_material:
			# Respect any other temporary source overlay.
			shift_wait=.7
			return
		shift_active=true
		shift_cycle+=1
		shift_elapsed=0.
		shift_duration=shift_rng.randf_range(.23,.33) if phase=="attack" else shift_rng.randf_range(.20,.29)
		shift_material.set_shader_parameter("pattern_seed",shift_rng.randf_range(1.,48.))
		shift_surface.material_overlay=shift_material
	shift_elapsed+=dt
	if shift_elapsed>=shift_duration:
		_clear_dark_shift()
		shift_wait=shift_rng.randf_range(1.45,2.65) if phase=="attack" else shift_rng.randf_range(2.15,3.65)
		return
	var envelope:=smoothstep(0.,.047,shift_elapsed)*(1.-smoothstep(shift_duration-.062,shift_duration,shift_elapsed))
	var level:=.91 if phase=="attack" else .76
	# Only two cel-like lateral steps inside a brief hold; no rapid flashing.
	var slide := 0.0 if shift_elapsed<.095 else (1.0 if shift_elapsed<.18 else -1.0)
	shift_material.set_shader_parameter("slice_step",slide)
	shift_material.set_shader_parameter("amount",level*envelope)

func _assemble(sk: Skeleton3D, commander: bool) -> void:
	_commander = commander
	if commander:
		# Cheek origins deliberately outside the eye; staff blade and tail
		# follow their actual independently animated controls.
		_attach(sk,"head",Vector3(.25,1.17,.28),"cheek_l",.77)
		_attach(sk,"head",Vector3(-.25,1.17,.28),"cheek_r",.77)
		_attach(sk,"tail_curl",Vector3(.70,.28,-.25),"tail",.82)
		_attach(sk,"tail_tip",Vector3(.76,.54,-.19),"tail_tip",.90)
		_attach(sk,"staff",Vector3(-.66,1.53,.24),"staff",.78)
		_attach(sk,"staff",Vector3(-.64,.40,.19),"staff_low",.57)
	else:
		_attach(sk,"whisker.L",Vector3(.28,.64,.67),"cheek_l",.86)
		_attach(sk,"whisker.R",Vector3(-.28,.64,.67),"cheek_r",.86)
		_attach(sk,"tail_curl",Vector3(-.40,.43,-.67),"tail",.91)
		_attach(sk,"tail_tip",Vector3(-.37,.67,-.73),"tail_tip",1.0)

func _attach(sk: Skeleton3D, bone: String, pos: Vector3, kind: String, scale_: float) -> void:
	var idx := sk.find_bone(bone)
	if idx < 0: return
	var mount := BoneAttachment3D.new()
	mount.name = "Anime_" + kind
	mount.bone_name = bone
	sk.add_child(mount)
	anchors.append(mount)
	var point := Node3D.new()
	point.name = "AnatomicalInkPlane"
	# Match local model coordinates in rest then follow native joint pose.
	point.transform = sk.get_bone_global_rest(idx).affine_inverse() * Transform3D(Basis.IDENTITY,pos)
	mount.add_child(point)
	var line := MeshInstance3D.new()
	line.name = "TaperedInk"
	line.scale = Vector3.ONE * scale_
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color(1,1,1,.42)
	line.material_override = mat
	point.add_child(line)
	var frames := _mesh_frames(kind)
	line.mesh = frames[0]
	strokes.append({"ink":line,"mat":mat,"frames":frames,"phase_offset":float(strokes.size())*.09,"frame":0})
	# A narrow angled second sheet makes the anatomy-readable arcs remain
	# visible in profile; it never moves to screen-space or onto the iris.
	if kind.begins_with("cheek"):
		var profile := MeshInstance3D.new()
		profile.name = "ProfileInk"
		profile.rotation.y = .64 if kind=="cheek_l" else -.64
		profile.scale = Vector3.ONE * scale_*.82
		profile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var profile_mat := mat.duplicate() as StandardMaterial3D
		profile.material_override = profile_mat
		profile.mesh = frames[2]
		point.add_child(profile)
		strokes.append({"ink":profile,"mat":profile_mat,"frames":frames,"phase_offset":float(strokes.size())*.09,"frame":2,"profile":true})
	# Small billboard pixel slices, anchored to the same bone, never screen HUD.
	var pixels := MeshInstance3D.new()
	pixels.name = "AnatomicalGlitchFragments"
	pixels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pixel_mat := mat.duplicate() as StandardMaterial3D
	pixel_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_mat.billboard_keep_scale = true
	pixels.material_override = pixel_mat
	pixels.scale = Vector3.ONE * scale_*.72
	point.add_child(pixels)
	var pixel_frames := _mesh_frames("pixels")
	pixels.mesh = pixel_frames[0]
	strokes.append({"ink":pixels,"mat":pixel_mat,"frames":pixel_frames,"phase_offset":float(strokes.size())*.07,"frame":0,"pixel":true})

## Actor-owned lifecycle only. A single pulse brightens then decays, with no
## blackout/flash. Buried/dead modes hide the visual; no action authority.
func set_phase(value: String) -> void:
	if value not in ["buried","emerge","idle","attack","impact","defeat"]: return
	phase = value
	active = value not in ["buried","defeat"]
	for item in strokes:
		item.ink.visible = active
	for anchor in anchors:
		if is_instance_valid(anchor): anchor.visible = active
	if value in ["buried","emerge","defeat"]: _clear_dark_shift()
	if value == "emerge": pulse(.70)
	elif value == "impact": pulse(1.0)

## Snow actors follow actual embedded root-position emerge clips. The anchor
## plane only becomes visible when its fitted origin physically reaches snow.
## Depth testing still clips individual strokes against real opaque geometry.
func update_emergence(surface_y: float) -> void:
	if not is_finite(surface_y): return
	if phase != "emerge": set_phase("emerge")
	if not anchors.is_empty() and is_instance_valid(anchors[0]):
		var sk := anchors[0].get_parent() as Skeleton3D
		if sk: sk.force_update_all_bone_transforms()
	for anchor in anchors:
		if not is_instance_valid(anchor): continue
		var sk := anchor.get_parent() as Skeleton3D
		var idx := sk.find_bone(anchor.bone_name) if sk else -1
		if idx >= 0: anchor.transform = sk.get_bone_global_pose(idx)
		var point := anchor.get_node_or_null("AnatomicalInkPlane") as Node3D
		anchor.visible = is_instance_valid(point) and point.global_position.y >= surface_y+.035

func pulse(strength := 1.0) -> void:
	pulse_age = 0.0
	pulse_strength = clampf(strength,0.,1.)

func _process(dt: float) -> void:
	advance(dt)

func advance(dt: float) -> void:
	if not is_finite(dt) or dt < 0.: return
	age += dt
	pulse_age += dt
	if not active: return
	_advance_dark_shift(dt)
	# Continuous enveloped intensity, with cel-like geometry changes only
	# about 5.5 times/sec. Never blink the whole actor or world.
	var base := .36 if _commander else .31
	if phase == "emerge": base = .74
	elif phase == "attack": base = .88
	elif phase == "impact": base = .72*exp(-pulse_age*3.0)+.43
	var boost := pulse_strength*exp(-pulse_age*5.2)*.30
	for item in strokes:
		var offset: float = item.phase_offset
		var next := int((age+offset)/FRAME_TIME)%FRAMES
		if next != item.frame:
			item.frame = next
			item.ink.mesh = item.frames[next]
		var breathe := .93+.07*sin(age*4.1+offset*8.0)
		var alpha := clampf((base+boost)*breathe,0.,.93)
		if item.get("profile",false): alpha *= .42
		if item.get("pixel",false): alpha *= .89
		item.mat.albedo_color = Color(1.,1.,1.,alpha)

func _exit_tree() -> void:
	_clear_dark_shift()
	for anchor in anchors:
		if is_instance_valid(anchor) and not anchor.is_queued_for_deletion():
			anchor.queue_free()

static func _mesh_frames(kind: String) -> Array:
	if _mesh_cache.has(kind): return _mesh_cache[kind]
	var out: Array = []
	for index in FRAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3179+index*811+kind.hash()
		var v := PackedVector3Array()
		var colors := PackedColorArray()
		if kind == "pixels":
			for i in 8:
				var x := rng.randf_range(-.12,.18)
				var y := rng.randf_range(-.15,.17)
				_rect(v,colors,Vector2(x,y),Vector2(rng.randf_range(.012,.065),rng.randf_range(.008,.024)),JADE if i%3!=1 else LAVENDER,.012+i*.0007)
		elif kind.begins_with("cheek"):
			var sign_ := 1.0 if kind=="cheek_l" else -1.0
			var lines := [
				[Vector2(0,.015),Vector2(.085,.054),Vector2(.13,.036),Vector2(.168,.09),Vector2(.22,.012),Vector2(.31,.072),Vector2(.34,.045),Vector2(.44,.082),Vector2(.58,.035)],
				[Vector2(.012,-.05),Vector2(.09,-.10),Vector2(.13,-.065),Vector2(.19,-.16),Vector2(.23,-.125),Vector2(.32,-.17),Vector2(.37,-.13),Vector2(.49,-.235)],
				[Vector2(.035,.10),Vector2(.08,.14),Vector2(.12,.111),Vector2(.18,.205),Vector2(.22,.176),Vector2(.29,.20),Vector2(.36,.15)]
			]
			for i in lines.size():
				var points: Array[Vector2] = []
				for j in lines[i].size():
					var p: Vector2 = lines[i][j]
					p.x *= sign_
					if j>0: p += Vector2(rng.randf_range(-.021,.021),rng.randf_range(-.027,.027))
					points.append(p)
				_bolt(v,colors,points,JADE if i!=2 else LAVENDER,.018 if i!=2 else .014)
				for j in [2,3]:
					if j>=points.size()-1:continue
					var branch := [points[j],points[j]+Vector2(sign_*.065,rng.randf_range(-.07,.08)),points[j]+Vector2(sign_*.14,rng.randf_range(-.09,.12))]
					_ribbon(v,colors,branch,.007, LAVENDER if i!=2 else JADE,.008)
			for i in 5:
				var p := Vector2(sign_*rng.randf_range(.22,.56),rng.randf_range(-.24,.20))
				_rect(v,colors,p,Vector2(rng.randf_range(.023,.084),.011 if i%2 else .020),PINK if i%2 else JADE,.016)
		else:
			# Small bent angular streaks with jagged offset slices, never a
			# whole character aura. Long staff arcs are narrower than tail sparks.
			var staff := kind.begins_with("staff")
			var radius := .13 if staff else .135
			var vertical := .29 if staff else .20
			for i in 3:
				var side := -1.0 if i%2==0 else 1.0
				var pts: Array[Vector2] = []
				for j in 6:
					var t := float(j)/5.
					var x := side*(radius*(.58+sin(t*PI)*.45)+rng.randf_range(-.035,.035))
					var lo := -vertical if i!=1 else -vertical*.30
					var hi := vertical if i!=2 else vertical*.35
					var y := lerpf(lo,hi,t)+rng.randf_range(-.033,.033)
					pts.append(Vector2(x,y))
				if i==2:
					for j in pts.size():pts[j].x*=.38
				_bolt(v,colors,pts,LAVENDER if i==1 else JADE,.014 if staff else .018)
			for i in 11:
				var pixel := Vector2(rng.randf_range(-radius*1.25,radius*1.25),rng.randf_range(-vertical,vertical))
				var size_ := Vector2(rng.randf_range(.022,.075),rng.randf_range(.009,.025))
				_rect(v,colors,pixel+Vector2(.016,-.009),size_*.7,LAVENDER,.013)
				_rect(v,colors,pixel,size_,PINK if i%3==0 else LIME,.020)
		var mesh := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.append(mesh)
	_mesh_cache[kind] = out
	return out

static func _tri(v: PackedVector3Array, c: PackedColorArray, a: Vector2, b: Vector2, d: Vector2, color: Color, z: float) -> void:
	v.append(Vector3(a.x,a.y,z));v.append(Vector3(b.x,b.y,z));v.append(Vector3(d.x,d.y,z))
	c.append(color);c.append(color);c.append(color)

static func _rect(v: PackedVector3Array,c: PackedColorArray,p: Vector2,s: Vector2,color: Color,z:float) -> void:
	var a:=p-s*.5
	var b:=p+Vector2(s.x,-s.y)*.5
	var d:=p+s*.5
	var e:=p+Vector2(-s.x,s.y)*.5
	_tri(v,c,a,b,d,color,z);_tri(v,c,a,d,e,color,z)

static func _ribbon(v: PackedVector3Array,c: PackedColorArray,pts: Array, width: float,color: Color,z: float) -> void:
	for j in pts.size()-1:
		var a: Vector2 = pts[j]
		var b: Vector2 = pts[j+1]
		var normal := (b-a).normalized().orthogonal()
		var w0 := width*(.72 if j==0 else 1.0)
		var w1 := width*(.24 if j==pts.size()-2 else 1.0)
		_tri(v,c,a+normal*w0,a-normal*w0,b+normal*w1,color,z)
		_tri(v,c,a-normal*w0,b-normal*w1,b+normal*w1,color,z)

static func _bolt(v: PackedVector3Array,c: PackedColorArray,pts: Array,color: Color,width: float) -> void:
	var shifted: Array[Vector2] = []
	for p in pts: shifted.append(p+Vector2(.010,-.009))
	_ribbon(v,c,shifted,width*.78,LAVENDER if color==JADE else JADE,-.003)
	_ribbon(v,c,pts,width*1.20,INK,0.)
	_ribbon(v,c,pts,width*.70,color,.004)
	_ribbon(v,c,pts,width*.26,WHITE,.007)
