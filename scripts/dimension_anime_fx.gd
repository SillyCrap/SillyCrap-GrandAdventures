extends Node3D
## Per-actor lightning follows the rig. The death effect shares this palette.
const Arc = preload("res://scripts/visual/jade_arc.gd")
const JADE := Color(0.33, 0.98, 0.74, 0.98)
const LIME := Color(0.66, 1.00, 0.78, 0.95)
const LAVENDER := Color(0.77, 0.42, 1.0, 0.97)
const PINK := Color(1.0, 0.49, 0.83, 0.85)
const INK := Color(0.12, 0.24, 0.25, 0.70)
const WHITE := Color(0.86, 1.0, 0.96, 0.97)
const FRAME_TIME := .085
const FRAMES := 10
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
var phase_time := 0.
var _offset := 0.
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
	# Keep the silhouette clear during defensive and retaliatory beats.
	if phase not in ["idle","attack"]:
		if shift_active: _clear_dark_shift()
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
	var level := .52 if phase=="attack" else .38
	# Only two cel-like lateral steps inside a brief hold; no rapid flashing.
	var slide := 0.0 if shift_elapsed<.095 else (1.0 if shift_elapsed<.18 else -1.0)
	shift_material.set_shader_parameter("slice_step",slide)
	shift_material.set_shader_parameter("amount",level*envelope)

func _assemble(sk: Skeleton3D, commander: bool) -> void:
	_commander = commander
	_offset = float(abs(get_instance_id()%43))*.061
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
		_attach(sk,"tail_tip",Vector3(-.39,.90,-.78),"tail_tip",1.0)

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
	var mat := Arc.material()
	line.material_override = mat
	line.visibility_range_end = 28.
	line.visibility_range_end_margin = 2.
	line.visible = false
	point.add_child(line)
	var frames := _mesh_frames(kind)
	line.mesh = frames[0]
	strokes.append({"ink":line,"mat":mat,"frames":frames,"kind":kind,"frame":0})

func set_phase(value: String) -> void:
	if value == phase or value not in ["buried","emerge","idle","attack","impact","defeat","slip","guard","guard_recoil","counter"]:
		return
	phase = value
	phase_time = 0.
	active = value not in ["buried","defeat"]
	for item in strokes:
		item.ink.visible = false
	for anchor in anchors:
		if is_instance_valid(anchor): anchor.visible = active
	if shift_active and value not in ["idle","attack"]: _clear_dark_shift()
	if value == "emerge": pulse(.48)
	elif value == "impact": pulse(.68)
	elif value == "guard_recoil": pulse(.72)
	elif not active:
		pulse_age = 1.
		pulse_strength = 0.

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

func _beat(t: float, duration: float) -> float:
	if t <= 0. or t >= duration:
		return 0.
	return smoothstep(0.,duration*.19,t)*(1.-smoothstep(duration*.33,duration,t))

func _power(kind: String, slot: int) -> float:
	var cheek := kind.begins_with("cheek")
	var main := kind.begins_with("staff") if _commander else cheek
	var delay := .036 if kind in ["cheek_r","staff_low","tail_tip"] else 0.
	var t := phase_time-delay
	var hit := pulse_strength*_beat(pulse_age-delay,.255)
	match phase:
		"idle":
			# One travelling spark with a quiet pause between passes.
			var u := fposmod(age+_offset,2.84)-slot*.39
			return maxf(.36*_beat(u,.31),hit*.55)
		"guard","slip":
			return (.63 if main else .24)*_beat(t,.34)
		"guard_recoil":
			return hit*(.80 if main else .38)
		"counter","attack":
			var contact := .68 if _commander else .48
			var charge := _beat(t,.34)
			var release := _beat(t-contact+.095,.287)
			var power := .97 if phase=="counter" else .74
			return maxf(hit,(maxf(charge*.89,release) if main else .43*_beat(t-.14,.29))*power)
		"emerge":
			return .6*_beat(fposmod(t+1.5,.85),.38)
		"impact":
			return hit if not cheek else hit*.52
	return 0.

func advance(dt: float) -> void:
	if not is_finite(dt) or dt < 0.: return
	age += dt
	pulse_age += dt
	phase_time += dt
	if not active: return
	_advance_dark_shift(dt)
	for i in strokes.size():
		var item: Dictionary = strokes[i]
		var level := _power(item.kind,i)
		item.ink.visible = level>.025
		if level<=.025: continue
		var next := int((age+_offset)/FRAME_TIME+i*2)%FRAMES
		if next != item.frame:
			item.frame = next
			item.ink.mesh = item.frames[next]
		item.mat.albedo_color = Color(1.,1.,1.,level)

func _exit_tree() -> void:
	_clear_dark_shift()
	for anchor in anchors:
		if is_instance_valid(anchor) and not anchor.is_queued_for_deletion():
			anchor.queue_free()

static func _mesh_frames(kind: String) -> Array:
	if _mesh_cache.has(kind):
		return _mesh_cache[kind]
	var out := []
	var cheek := kind.begins_with("cheek")
	var staff := kind.begins_with("staff")
	var sign_ := -1. if kind in ["cheek_r","tail","staff_low"] else 1.
	var tint := JADE if sign_>0. else LAVENDER
	for frame in FRAMES:
		var arc := Arc.new()
		var angle := TAU*frame/FRAMES
		var path: Array[Vector3] = []
		for j in 9:
			var u := float(j)/8.
			var wave := sin(PI*u)
			# Move the creases along one silhouette with both ends pinned.
			var curl := sin(angle-u*6.)*wave
			var zig: float = [.0,.34,-.75,.18,.08,-.52,.56,-.13,.0][j]
			var v := zig + .44*curl
			if cheek:
				path.append(Vector3(sign_*.335*u,.069*u+.064*v,.025*wave+.021*curl))
			elif staff:
				var a := 3.8*u+.38*sin(angle)+sign_*.92
				path.append(Vector3(.091*sin(a)*wave+.022*v,.451*u-.208,.086*cos(a)*wave+.035))
			else:
				path.append(Vector3(sign_*(.041+.11*wave+.031*v),u*.273-.115+.021*v,.049*curl))
		var width := .0085 if cheek else .010
		arc.stroke(path,tint,width)
		var twig: Array[Vector3] = [path[3],path[3]+Vector3(.041*sign_,.051,.017),
			path[3]+Vector3(.082*sign_,.047,.030),path[3]+Vector3(sign_*(.118+.014*cos(angle)),.102+.022*sin(angle),.048)]
		arc.stroke(twig,LAVENDER if sign_>0. else JADE,width*.53,true)
		for j in 2:
			var u := fposmod(float(frame)/FRAMES+j*.5,1.)
			var offset := Vector3(sign_*(.024+.059*u),.095*u-.028,.014)
			arc.fleck(path[5+j]+offset,Vector2(.019,.0055)*sin(PI*u),PINK if j==0 else tint)
		out.append(arc.finish())
	_mesh_cache[kind] = out
	return out

