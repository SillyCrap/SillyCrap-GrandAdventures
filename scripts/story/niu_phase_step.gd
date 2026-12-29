extends RefCounted
## Deliberate dimension blink, not a renamed walk/sprint or a damage box.
## Actual destination is native copied-town ground, conservative original
## source envelope and room combat radius. The anticipation rifts give
## the owner .72s to react; any changed collision/support cancels arrival.
const ART=preload("res://scripts/story/marty_disturbance_trace.gd")
const SITE=preload("res://scripts/story/niu_mirror_lantern_site.gd")
const SOURCE_RADIUS=1.912606
const TELEGRAPH:=.72
const DISSIPATE:=.40
const COOLDOWN:=2.7
var actor:Node3D
var room:Node3D
var origin_fx:Node3D
var target_fx:Node3D
var origin:Vector3=Vector3.INF
var target:Vector3=Vector3.INF
var age:float=0.
var cooldown:float=0.
var moved:bool=false
var ready_feet:Array=[]
var completed:int=0
var native_audio_events:int=0
var cancelled:int=0

func setup(body:Node3D)->bool:
	if not is_instance_valid(body) or not is_instance_valid(body.ground):return false
	var r=body.ground.get_parent()
	if not is_instance_valid(r) or r.get_script()!=SITE or body.get_parent()!=r or body.ground!=r.native_ground or not is_instance_valid(r.arena_center):return false
	var contact:Variant=JSON.parse_string(FileAccess.get_file_as_string(body.CONTACT))
	if not contact is Dictionary or not contact.get("ready_targets") is Array or contact.ready_targets.size()!=4:return false
	ready_feet=contact.ready_targets.duplicate(true)
	actor=body;room=r;return true
func busy()->bool:return target.is_finite()
func _eligible()->bool:
	return is_instance_valid(actor) and is_instance_valid(room) and actor.active and actor._authority(actor.owner_pet,actor.lease) and actor.motion.is_empty() and actor.sequence.snapshot().phase==actor.SEQUENCE.Phase.READY and not actor.owner_pet.menu_input_blocked
func _fit(p:Vector3)->Vector3:
	if not _eligible() or not p.is_finite():return Vector3.INF
	var local:Vector3=room.to_local(p)
	if Vector2(local.x,local.z).distance_to(SITE.COMBAT_CENTER)>SITE.COMBAT_RADIUS-SOURCE_RADIUS-.10:return Vector3.INF
	# The entire original source envelope and every native support sample
	# (including the original body collision margin) must be clear. Player
	# cannot be standing in destination, even if numerical body never overlaps.
	if p.distance_to(actor.owner_pet.global_position)<2.40:return Vector3.INF
	var floor:Dictionary=actor._floor(p)
	if floor.is_empty() or floor.normal.y<.98 or not actor._source_reserve_clear(floor.position):return Vector3.INF
	# Exact original four ready paw support coordinates, additionally
	# constrained to 18mm of the native contact plane for subsequent
	# authored stamp support (the broader body envelope alone is insufficient).
	for foot:Array in ready_feet:
		var offset:Vector3=actor.global_basis*Vector3(float(foot[0]),0.,float(foot[2]))
		var support:Dictionary=actor._floor(floor.position+offset.slide(Vector3.UP))
		if support.is_empty() or support.normal.y<.98 or absf(support.position.y-floor.position.y)>.018:return Vector3.INF
	if not actor._line_clear(actor.owner_pet.global_position+Vector3.UP*.8,floor.position+Vector3.UP*.8):return Vector3.INF
	return floor.position
func _pick()->Vector3:
	var best:=INF;var result=Vector3.INF
	for rad:float in [2.75,4.05]:
		for i:int in 12:
			var off:Vector2=Vector2.from_angle(TAU*float(i)/12.)*rad
			var pos:Vector2=SITE.COMBAT_CENTER+off
			var proposed:Vector3=room.to_global(Vector3(pos.x,room.ground_y(pos.x,pos.y),pos.y))
			if actor.global_position.distance_to(proposed)<1.8:continue
			var d:float=proposed.distance_to(actor.owner_pet.global_position)
			if d<2.4 or d>6.25:continue
			var fit=_fit(proposed)
			if not fit.is_finite():continue
			# Deliberate approach rather than surprise behind player. Target
			# remains visible from owner's actual current position.
			if d<best:best=d;result=fit
	return result
func _make_fx(at:Vector3)->Node3D:
	var fx=ART.new().build();room.add_child(fx);fx.global_position=at;fx.scale=Vector3.ONE*3.0
	fx.name="NiuhuPhaseAnticipation";actor._apply_private_layer(fx)
	return fx
## Existing local source SFX only; private distant realm position and
## low-volume bounded audible radius. Never unattenuated global bass.
func _sound(at:Vector3,db:float,pitch:float)->void:
	if not actor.campaign_authorized:return
	var sfx=actor.get_node_or_null("/root/Sfx")
	if not is_instance_valid(sfx) or sfx.streams.get("whoosh",[]).is_empty():return
	var next:int=sfx.next
	sfx.play_near("whoosh",at+Vector3.UP*.65,18.,db,pitch)
	if sfx.next!=next:native_audio_events+=1
func begin()->bool:
	if busy() or cooldown>0. or not _eligible():return false
	var chosen=_pick()
	if not chosen.is_finite():cooldown=.55;return false
	origin=actor.global_position;target=chosen;moved=false;age=0.
	origin_fx=_make_fx(origin);target_fx=_make_fx(target)
	_sound(origin,-13.,.72)
	return true
func cancel()->void:
	if not busy():return
	if not moved:cancelled+=1
	if is_instance_valid(origin_fx):origin_fx.queue_free()
	if is_instance_valid(target_fx):target_fx.queue_free()
	origin_fx=null;target_fx=null;origin=Vector3.INF;target=Vector3.INF;age=0.;moved=false;cooldown=COOLDOWN
func tick(dt:float)->void:
	cooldown=maxf(0.,cooldown-dt)
	if not busy():return
	if not _eligible():cancel();return
	age+=dt
	for fx in [origin_fx,target_fx]:
		if not is_instance_valid(fx):cancel();return
		fx.animate(dt)
		fx.scale=Vector3.ONE*(3.+2.*sin(PI*clampf(age/TELEGRAPH,0.,1.)))
	if not moved and age>=TELEGRAPH:
		var fit=_fit(target)
		if not fit.is_finite():cancel();return
		# Explicit supernatural relocation after visible warning. The real
		# native source/weights/physical body stays intact on its contact
		# plane. No player teleport or damage comes from this relocation.
		actor.global_position=fit;actor.reset_physics_interpolation()
		actor._pose("ready",float(actor.roles.ready.seconds))
		moved=true;completed+=1
		_sound(target,-15.,.86)
	if moved and age>=TELEGRAPH+DISSIPATE:cancel()
func state()->Dictionary:
	return {"busy":busy(),"moved":moved,"origin":origin,"target":target,"age":age,"completed":completed,"cancelled":cancelled,"cooldown":cooldown,"native_audio_events":native_audio_events}
