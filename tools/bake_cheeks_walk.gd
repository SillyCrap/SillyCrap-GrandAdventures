extends SceneTree
## Cheeks-only seated hip/shin stride shaping. Keep foot, pelvis, body, head and
## megaphone tracks verbatim; no rig or runtime filter. Real native 192Hz cap.
const STEPS := 52
const PEAK_CAP := 244.0
func _initialize()->void: bake.call_deferred()
func bake()->void:
	var n:Node=(load("res://assets/models/folk/cheeks.glb") as PackedScene).instantiate()
	var p:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
	var src:=p.get_animation("walk")
	var out:=src.duplicate() as Animation
	out.loop_mode=Animation.LOOP_LINEAR
	for track in src.get_track_count():
		var bone:=str(src.track_get_path(track).get_concatenated_subnames()).split(".")[0]
		if src.track_get_type(track)!=Animation.TYPE_ROTATION_3D or bone not in ["thigh","shin"]:continue
		var samples:Array[Quaternion]=[]
		for j in STEPS:
			samples.append(src.rotation_track_interpolate(track,src.length*j/STEPS).normalized())
		var anchor:=samples[0].slerp(samples[STEPS/4],0.5).slerp(samples[STEPS*3/4],1./3.).normalized()
		for iteration in 5:
			var filtered:Array[Quaternion]=[]
			for j in STEPS:
				var a:=samples[posmod(j-1,STEPS)]
				var b:=samples[j]
				var c:=samples[(j+1)%STEPS]
				filtered.append(b.slerp(a.slerp(c,0.5),0.66).normalized())
			samples=filtered
		for gain in ([1.24,1.19,1.14,1.09,1.04,1.0] if bone=="thigh" else [1.18,1.13,1.08,1.03,1.0]):
			while out.track_get_key_count(track)>0:out.track_remove_key(track,0)
			out.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
			for j in STEPS+1:
				var q:=samples[j%STEPS]
				out.rotation_track_insert_key(track,src.length*j/STEPS,anchor.slerp(q,gain).normalized())
			var peak:=angular_peak(out,track)
			if peak<=PEAK_CAP:
				print("CHEEKS_SAFE ",src.track_get_path(track)," gain=",gain," peak=",peak)
				break
		assert(angular_peak(out,track)<=PEAK_CAP)
	assert(ResourceSaver.save(out,"res://animations/walk/cheeks.res",ResourceSaver.FLAG_COMPRESS)==OK)
	n.free()
	quit()
func angular_peak(clip:Animation,track:int)->float:
	var count:=roundi(clip.length*192.)
	var dt:=clip.length/count
	var q:=clip.rotation_track_interpolate(track,0.0).normalized()
	var peak:=0.
	for i in range(1,count+1):
		var next:=clip.rotation_track_interpolate(track,minf(clip.length,dt*i)).normalized()
		peak=maxf(peak,rad_to_deg(q.angle_to(next))/dt)
		q=next
	return peak
