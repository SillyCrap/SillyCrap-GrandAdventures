extends RefCounted
## Actual authored source blend shapes layered after AnimationMixer applies.
## Never modifies a source clip/library, body pose, blink mesh or lip timing.
const ALLOWED := ["expression_smile","expression_alert","expression_quip"]
var model:Node3D
var mixer:AnimationPlayer
var mesh:MeshInstance3D
var index:=-1
var shape:=""
var elapsed:=0.
var duration:=0.
var strength:=0.
var source_value:=0.
var written:=0.
var active:=false

func setup(m:Node3D,a:AnimationPlayer)->void:
	model=m;mixer=a
	mixer.mixer_applied.connect(_after_mix)

static func canonical(raw:String)->String:
	var name_:String=raw if raw.begins_with("expression_") else "expression_"+raw
	return name_ if ALLOWED.has(name_) else ""

func shape_slot(raw:String)->Dictionary:
	var name_:=canonical(raw)
	if name_.is_empty() or not is_instance_valid(model):return {}
	var found:Dictionary={}
	for n in model.find_children("*","MeshInstance3D",true,false):
		var g:=n as MeshInstance3D
		var i:=g.find_blend_shape_by_name(name_)
		if i<0:continue
		if not found.is_empty():return {} # Source shape identity must be unambiguous.
		found={"mesh":g,"index":i,"name":name_}
	return found

func begin(raw:String,value:float,seconds:float)->bool:
	if not is_finite(value) or not is_finite(seconds) or value<=0. or seconds<=0.:return false
	var slot:=shape_slot(raw)
	if slot.is_empty():return false
	clear()
	mesh=slot.mesh;index=slot.index;shape=slot.name
	elapsed=0.;duration=clampf(seconds,.35,3.)
	# Full independent quip was audited with the authored timeline; keep
	# the other source expressions conservatively bounded until their full
	# independent combined shape sweep is verified.
	strength=clampf(value,0.,1. if shape=="expression_quip" else .65)
	source_value=mesh.get_blend_shape_value(index);written=source_value
	active=true
	return true

func tick(dt:float)->void:
	if not active:return
	if not is_instance_valid(mesh):clear();return
	elapsed+=maxf(dt,0.)
	if elapsed>=duration:clear();return
	_apply()

func clear()->void:
	if active and is_instance_valid(mesh) and index>=0:mesh.set_blend_shape_value(index,source_value)
	active=false;mesh=null;index=-1;shape="";elapsed=0.;duration=0.;strength=0.

## AnimationMixer.mixer_applied runs after the source has written its values.
## Trackless shapes remain at the captured source baseline instead of accumulating
## our last applied value; animated source channels contribute freshly each frame.
func _after_mix()->void:
	if not active or not is_instance_valid(mesh):return
	var native_value:=mesh.get_blend_shape_value(index)
	if _active_clip_writes_shape() or not is_equal_approx(native_value,written):
		source_value=native_value
	_apply()

func _active_clip_writes_shape()->bool:
	if not is_instance_valid(mixer) or mixer.current_animation.is_empty() or not mixer.has_animation(mixer.current_animation):return false
	var a:=mixer.get_animation(mixer.current_animation)
	for i in a.get_track_count():
		if not a.track_is_enabled(i):continue
		var kind:=a.track_get_type(i)
		if kind in [Animation.TYPE_BLEND_SHAPE,Animation.TYPE_VALUE] and String(a.track_get_path(i)).ends_with(shape):return true
	return false

func _apply()->void:
	var ramp:=minf(.26,duration*.32)
	var envelope:=smoothstep(0.,ramp,elapsed)*(1.-smoothstep(duration-ramp,duration,elapsed))
	# Preserve the source motion's own expression as a baseline and add only
	# remaining headroom. Never drive another source facial or blink channel.
	written=clampf(source_value+(1.-source_value)*strength*envelope,0.,1.)
	mesh.set_blend_shape_value(index,written)
