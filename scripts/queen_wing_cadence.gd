extends RefCounted
## The actual wing-only Idle clip loops whenever the Queen leaves her seat.
## Rest uses one short randomly spaced flick, never a continuous flutter.

var rng := RandomNumberGenerator.new()
var seated := false
var next_flick := 0.0
var age := 0.0
var duration := 0.0
var strength := 0.0
var paired := false

func _init() -> void:
	rng.randomize()

func tick(anim: AnimationPlayer, on_seat: bool, delta: float) -> void:
	if anim.current_animation != &"idle":
		return
	var length := anim.current_animation_length
	if length <= .0:
		return
	if not on_seat:
		seated=false
		anim.speed_scale=1.0
		return
	anim.speed_scale=0.0
	if not seated:
		next_flick=rng.randf_range(.74,1.40)
		age=0.0
		duration=0.0
		seated=true
		anim.seek(.0,true)
	if duration<=.0:
		next_flick-=delta
		if next_flick>.0: return
		duration=rng.randf_range(.135,.204)
		age=0.0
		strength=rng.randf_range(.23,.40)
		paired=rng.randf()<.29
	age+=delta
	var t:=clampf(age/duration,0.0,1.0)
	# A fast rise, brief peak, and the wing comes back to its exact rest
	# key. Some twitches make a smaller follow-up before falling still.
	var pulse:=smoothstep(0.0,.20,t)*(1.0-smoothstep(.28,1.0,t))
	if paired:
		pulse=maxf(pulse*(1.0-smoothstep(.50,.65,t)),.48*smoothstep(.62,.77,t)*(1.0-smoothstep(.81,1.0,t)))
	anim.seek(length*strength*pulse,true)
	if t>=1.0:
		duration=0.0
		next_flick=rng.randf_range(1.30,3.10)
