extends RefCounted
## Cheeks's own half-beat to call the original squad. Hold idle's lower
## body so this never changes hoof contact, travel, or split-screen input.
const DURATION:=.78
const TIMES:=[0.,.11,.25,.42,.57,.78]
# A quick inhale, a beak-forward call and two settling beats. The original
# scan still has a welded large horn, so only the head/torso carry the beat.
const HEAD:=[0.,10.,-13.,-6.,4.,0.]
const CHEST:=[0.,-4.,7.,3.,-2.,0.]

static func make(idle:Animation)->Animation:
	if idle==null:return null
	var clip:=Animation.new()
	clip.length=DURATION
	clip.loop_mode=Animation.LOOP_NONE
	var acted:=0
	for i in idle.get_track_count():
		var kind:=idle.track_get_type(i)
		if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]:
			continue
		var keys:=idle.track_get_key_count(i)
		if keys==0:continue
		var p:=idle.track_get_path(i)
		var t:=clip.add_track(kind)
		clip.track_set_path(t,p)
		clip.track_set_interpolation_type(t,Animation.INTERPOLATION_CUBIC_ANGLE if kind==Animation.TYPE_ROTATION_3D else Animation.INTERPOLATION_LINEAR)
		var rest:Variant=idle.track_get_key_value(i,0)
		clip.track_insert_key(t,0.0,rest)
		var tail:=String(p.get_subname(p.get_subname_count()-1)) if p.get_subname_count()>0 else ""
		if kind!=Animation.TYPE_ROTATION_3D or tail not in ["head","chest"]:
			clip.track_insert_key(t,DURATION,rest)
			continue
		var beats:Array=HEAD if tail=="head" else CHEST
		for k in range(1,TIMES.size()):
			var q:=((rest as Quaternion)*Quaternion(Vector3.RIGHT,deg_to_rad(beats[k]))).normalized()
			clip.rotation_track_insert_key(t,TIMES[k],q)
		acted+=1
	return clip if acted==2 else null
