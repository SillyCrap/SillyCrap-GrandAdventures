extends Node3D
## Local presentation for a thief's retrieval drop. Not a second interactive
## NPC: no AI, body or world schedule. Use the ordinary thief's actual model
## and existing clips, then release it when the reveal ends.
const CAT := "res://assets/models/folk/cat_frantic.glb"
const RELEASE := 1.15
const FINISH := 2.35
var art:Node3D
var cat:Node3D
var anim:AnimationPlayer
var elapsed:=0.0
var released:=false
var entry:=Vector3.ZERO
var landing:=Vector3.ZERO
var _target_offset:=Vector3.ZERO

func _floor(at:Vector3)->Dictionary:
	var space:=get_world_3d().direct_space_state
	var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.0,at-Vector3.UP*3.0,1)
	var h:=space.intersect_ray(q)
	if h.is_empty() or h.normal.dot(Vector3.UP)<.65:return {}
	return h

func _anim(node:Node)->AnimationPlayer:
	if node is AnimationPlayer:return node
	for c in node.get_children():
		var a:=_anim(c)
		if a:return a
	return null

func _play(want:String)->void:
	if not is_instance_valid(anim):return
	for key in [want,"walk","idle"]:
		if anim.has_animation(key):
			if anim.current_animation!=key:anim.play(key,.12)
			return

func setup(prop:Node3D, observer:Vector3, already_dropped:bool)->void:
	art=prop
	add_child(art)
	# Anchor remains stable for quest compass; use local physical support
	# for only the visible drop's landing.
	var h:=_floor(global_position)
	if not h.is_empty():_target_offset=to_local(h.position+Vector3.UP*.035)
	art.position=_target_offset
	released=already_dropped
	if already_dropped:return
	var bundle:=load(CAT) as PackedScene
	if bundle==null:
		released=true
		return
	var away:=global_position-observer
	away.y=0.0
	if away.length_squared()<.001:away=Vector3.FORWARD
	away=away.normalized()
	landing=_target_offset
	var safe_path:=false
	# Stay on the same support elevation; don't walk a visual actor over
	# the void to the Spires or block narrow walking lanes.
	for dir in [away,away.rotated(Vector3.UP,PI*.5),away.rotated(Vector3.UP,-PI*.5),-away]:
		for length_ in [2.3,1.25,.65]:
			var good:=true
			var point:=Vector3.ZERO
			for i in [1,2,3]:
				var at:Vector3=to_global(landing)+dir*length_*float(i)/3.0
				var ground:=_floor(at)
				if ground.is_empty() or absf(ground.position.y-to_global(landing).y)>.65:
					good=false
					break
				point=to_local(ground.position)
			if good:
				entry=point
				safe_path=true
				break
		if safe_path:break
	if not safe_path:
		# No safe adjacent landing: drop on the supported objective.
		# Do not draw a cat floating over, or clipping into, the cliff.
		released=true
		return
	cat=bundle.instantiate() as Node3D
	cat.name="ThiefCatDeliveryVisual"
	add_child(cat)
	cat.position=entry
	cat.scale=Vector3.ONE*.95
	Anime.toonify(cat)
	anim=_anim(cat)
	_play("walk")
	var direction:=landing-entry
	cat.rotation.y=atan2(direction.x,direction.z)
	art.position=entry+Vector3.UP*.68

# The drop is logically durable at RELEASE, but allow the visible thief
# to finish its short run-away before automatic pickup frees the prop scene.
func can_pick_up()->bool:
	return released and not is_instance_valid(cat)

func step(dt:float)->bool:
	if not is_instance_valid(cat):return released
	elapsed+=maxf(dt,0.0)
	if elapsed<.74:
		cat.position=entry.lerp(landing,smoothstep(0.0,.74,elapsed))
		art.position=cat.position+Vector3.UP*.68
	elif elapsed<RELEASE:
		cat.position=landing
		_play("act")
		var t:=smoothstep(.82,RELEASE,elapsed)
		art.position=landing+Vector3.UP*lerpf(.68,0.0,t)
		art.rotation.z=sin(t*PI)*.35
	else:
		released=true
		art.position=_target_offset
		art.rotation=Vector3.ZERO
		var dir:=entry-landing
		cat.rotation.y=atan2(dir.x,dir.z)
		_play("run")
		cat.position=landing.lerp(entry,smoothstep(RELEASE,FINISH,elapsed))
		if elapsed>=FINISH:
			cat.queue_free()
			cat=null;anim=null
	return released
