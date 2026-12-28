extends CanvasLayer
## Optional per-player visual effect. Never move camera, actors, collision or HUD.
## Attach separately to each actual viewport BELOW its HUD and supply fresh,
## conservative actor projections every frame. Fails closed when missing/invalid.
const VIEW_SHADER = preload("res://shaders/dungeons/world_breath_view.gdshader")
const INHALE_SECONDS := 4.0
const HOLD_SECONDS := 2.0
const EXHALE_SECONDS := 6.0
const CYCLE_SECONDS := 12.0
const MAX_ACTORS := 5
var _rect: ColorRect
var _material: ShaderMaterial
var _enabled := false
var _seconds := 0.0
var _guard_valid := false
var _protection_frame := -100
var _mist_targets: Array[Dictionary] = []
var _environments: Array[Node] = []

static func sample_phase(seconds:float)->Vector3:
	# x: normalized inhale amount. y: signed phase direction. z: phase id.
	if not is_finite(seconds):return Vector3.ZERO
	var p:=fposmod(seconds,CYCLE_SECONDS)
	if p<INHALE_SECONDS:
		var t:=p/INHALE_SECONDS;return Vector3(t*t*(3.-2.*t),1.,0.)
	if p<INHALE_SECONDS+HOLD_SECONDS:return Vector3(1.,0.,1.)
	var t:=(p-INHALE_SECONDS-HOLD_SECONDS)/EXHALE_SECONDS
	return Vector3(1.-t*t*(3.-2.*t),-1.,2.)

func _ready()->void:
	# Explicit per-viewport caller must choose layer below HUD.
	_rect=ColorRect.new();_rect.name="WorldOnlyBreath";_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material=ShaderMaterial.new();_material.shader=VIEW_SHADER
	_rect.material=_material;_rect.visible=false
	add_child(_rect);_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func set_enabled(active:bool)->void:
	_enabled=active
	if not active:_guard_valid=false;_protection_frame=-100
	if is_instance_valid(_rect):_rect.visible=active and _guard_valid
	set_process(active)

func set_ground_heat_region(region:Rect2)->bool:
	if not _valid_rect(region):return false
	if is_instance_valid(_material):_material.set_shader_parameter("ground_heat_rect",_vec4(region))
	return true

func set_strength(amount:float)->void:
	if is_instance_valid(_material):_material.set_shader_parameter("intensity",clampf(amount,0.,1.) if is_finite(amount) else 0.)

func set_actor_protection(rects:Array[Rect2])->bool:
	# All actors rendered in THIS viewport must be represented by caller; a
	# stale camera projection or an exhausted actor list suppresses effect.
	_guard_valid=rects.size()>0 and rects.size()<=MAX_ACTORS
	_protection_frame=Engine.get_process_frames() if _guard_valid else -100
	var packed:=PackedVector4Array();packed.resize(MAX_ACTORS)
	if _guard_valid:
		for i in rects.size():
			if not _valid_rect(rects[i]):_guard_valid=false;break
			packed[i]=_vec4(rects[i])
	if is_instance_valid(_material):
		_material.set_shader_parameter("actor_count",rects.size() if _guard_valid else 0)
		_material.set_shader_parameter("actor_rects",packed)
	if is_instance_valid(_rect):_rect.visible=_enabled and _guard_valid
	return _guard_valid

static func _valid_rect(r:Rect2)->bool:
	return r.position.is_finite() and r.size.is_finite() and r.size.x>0.0 and r.size.y>0.0 and r.position.x>=0.0 and r.position.y>=0.0 and r.end.x<=1.0 and r.end.y<=1.0
static func _vec4(r:Rect2)->Vector4:return Vector4(r.position.x,r.position.y,r.end.x,r.end.y)

# Bind an instance-local duplicate of a real Claude smoke/honey material, not
# a global master shared with other areas. The parameter must actually exist.
func bind_mist_material(material:ShaderMaterial,parameter:StringName=&"breath")->bool:
	if not is_instance_valid(material) or not is_instance_valid(material.shader):return false
	for uniform in material.shader.get_shader_uniform_list():
		if uniform.name==String(parameter):
			_mist_targets.append({"material":material,"parameter":parameter});return true
	return false

# Common visual-only scene seam. A caller binds each active actual interior;
# standalone previews may use their own consistent phase until bound.
func bind_environment(target:Node)->bool:
	if not is_instance_valid(target) or not target.has_method("set_dungeon_breath"):return false
	if not _environments.has(target):_environments.append(target)
	return true

# Calculate conservative normalized viewport bounds from actual world-space
# AABBs, including cosmetics. If a known bound straddles the near plane,
# suppress the effect instead of risking an unmasked actor silhouette.
static func projected_protection(camera:Camera3D,bounds:Array[AABB])->Array[Rect2]:
	var result:Array[Rect2]=[]
	if not is_instance_valid(camera) or bounds.is_empty() or bounds.size()>MAX_ACTORS:return result
	var screen:=camera.get_viewport().get_visible_rect().size
	if screen.x<=0.0 or screen.y<=0.0:return result
	for box in bounds:
		if not box.position.is_finite() or not box.size.is_finite() or box.size.x<=0.0 or box.size.y<=0.0 or box.size.z<=0.0:return []
		var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
		for k in 8:
			var pt:=box.get_endpoint(k)
			if camera.is_position_behind(pt):return []
			var p:=camera.unproject_position(pt)/screen
			if not p.is_finite():return []
			lo=lo.min(p);hi=hi.max(p)
		lo=lo.clamp(Vector2.ZERO,Vector2.ONE);hi=hi.clamp(Vector2.ZERO,Vector2.ONE)
		if hi.x>lo.x and hi.y>lo.y:result.append(Rect2(lo,hi-lo))
	return result

func _process(delta:float)->void:
	if not _enabled:return
	_seconds=fposmod(_seconds+maxf(0.,delta),CYCLE_SECONDS)
	_apply_phase()
	if Engine.get_process_frames()-_protection_frame>1:
		_guard_valid=false;_rect.hide();_material.set_shader_parameter("actor_count",0)

func _apply_phase()->void:
	var s:=sample_phase(_seconds)
	if is_instance_valid(_material):
		_material.set_shader_parameter("breathing",s.x);_material.set_shader_parameter("cycle_seconds",_seconds);_material.set_shader_parameter("flow_direction",s.y)
	for target in _mist_targets:
		var m=target.material
		if is_instance_valid(m):m.set_shader_parameter(target.parameter,s.x)

	for target in _environments:
		if is_instance_valid(target):target.call("set_dungeon_breath",s.x,1. if s.y<0. else 0.)

# Review/replay seam: deterministic phase without changing gameplay time.
func set_visual_phase(seconds:float)->void:
	if is_finite(seconds):_seconds=fposmod(seconds,CYCLE_SECONDS);_apply_phase()
