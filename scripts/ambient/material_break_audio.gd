extends RefCounted
## Use recorded material-specific cues only at existing chip/fracture events.
## Old cue stays as an explicit fallback for a build missing the recordings.
static func play(sfx:Node,at:Vector3,kind:String,old_db:float,old_pitch:float,bass:=0.0,chip:=false,softer:=0.0)->void:
	if not is_instance_valid(sfx):return
	var key:=""
	var db:=-8.0
	if kind=="glass":
		key="glass" if chip else "glass_break"
		if chip:db=-13.0
	elif kind=="clay":
		key="ceramic_break"
	var pitch:=lerpf(1.0,clampf(old_pitch,.7,1.5),.25)
	if not key.is_empty() and sfx.has_method("play_contact") and sfx.play_contact(key,at,db-maxf(0.0,softer),pitch):
		# Preserve a material break's existing impact bass only when it was
		# actually requested, and keep it local rather than adding another cue.
		if bass>.01:
			if sfx.has_method("rumble_at"):sfx.rumble_at(at,bass,16.0)
			elif sfx.has_method("rumble"):sfx.rumble(bass)
		return
	sfx.play("ice_shatter",at,old_db,old_pitch,bass)
