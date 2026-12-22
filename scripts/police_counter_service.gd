extends Node3D
## The existing Bog-side 2 Spoons counter. One paid joke at a time; the
## named town patrol stays on its original route. This is the local attendant.
const PRICE := 1
const HOLD := 2.0
const REACH := 1.65
const COUNTER := Vector2(-159.03,-41.03) # end of the verified pedestrian spur
const META := &"two_spoons_custody"
var station: Node3D
var wagon: Node3D
var draft: Node3D
var prompt: Label3D
var dialogue: Label3D
var milk: Node3D
var _origin := Vector3.ZERO
var _rider: Node3D
var _left := 0.
var _talk_left := 0.
var _cooldown := 0.
var _seen := {}
var paid_count := 0
var release_count := 0
var milk_refills := 0

static func install(site: Node3D) -> Node3D:
	var service := new()
	service.name = "LocalHoneyCounterService"
	service.station = site
	service.wagon = site.get_node("PatrolWagon")
	service.draft = site.get_node_or_null("PatrolWagon/WagonDraft")
	site.add_child(service)
	service._build()
	return service

func counter_point() -> Vector3:
	return Vector3(COUNTER.x,station.terrain.ground_y(COUNTER.x,COUNTER.y),COUNTER.y)

func _build() -> void:
	prompt = _label("HONEY MILK • 1 GOLD\nG / B — ORDER",counter_point()+Vector3.UP*1.8,.0044)
	dialogue = _label("",counter_point()+Vector3.UP*2.36,.0046)
	dialogue.hide()
	# One visibly labeled pail beside the existing draft animal, not another wagon.
	milk = Node3D.new(); milk.name = "HoneyMilkPail"; add_child(milk)
	var pail := CylinderMesh.new(); pail.top_radius=.23; pail.bottom_radius=.19; pail.height=.30
	pail.material=Mats.wood()
	var body := MeshInstance3D.new(); body.mesh=pail; body.position.y=.15; milk.add_child(body)
	var fill := CylinderMesh.new(); fill.top_radius=.216; fill.bottom_radius=.216; fill.height=.027
	var mat := StandardMaterial3D.new(); mat.albedo_color=Color("fff0bc");mat.roughness=.32;fill.material=mat
	var surface := MeshInstance3D.new();surface.mesh=fill;surface.position.y=.285;milk.add_child(surface)
	var label := Label3D.new();label.text="MILK";label.font_size=26;label.pixel_size=.004;label.position=Vector3(0,.15,.233);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;milk.add_child(label)
	_rest_milk()

func _label(text: String, world: Vector3, size: float) -> Label3D:
	var label := Label3D.new(); label.text=text; label.font_size=36; label.pixel_size=size
	label.modulate=Color("ffe4b6"); label.outline_size=7;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=12.;label.visibility_range_end_margin=2.
	add_child(label);label.global_position=world
	return label

func _rest_milk() -> void:
	if not is_instance_valid(milk) or not is_instance_valid(draft):return
	var at:=draft.global_position + wagon.global_basis.x*.65
	at.y=station.terrain.ground_y(at.x,at.z)+.025
	milk.global_position=at

func _main():
	return get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)

func _eligible(p) -> bool:
	return is_instance_valid(p) and p.controlled and not p.puppet and not p.fainted and not p.menu_input_blocked \
		and not p.frozen and p.is_on_floor() and p.can_return_to_checkpoint()

func _physics_process(dt: float) -> void:
	var main = _main()
	if main==null or main.guest or not main.is_playing():
		_release(false)
		return
	_cooldown=maxf(0.,_cooldown-dt)
	_talk_left=maxf(0.,_talk_left-dt)
	if _talk_left<=0.:dialogue.hide()
	if is_instance_valid(_rider):
		# Leaving, swapping, or fainting cancels the gag without stranding a pet.
		if not _rider.controlled or _rider.puppet or _rider.fainted or not _rider.has_meta(META) \
				or not main.players.any(func(pl):return pl.pet==_rider and not pl.leaving and not pl.remote):
			_release(false)
			return
		_left-=dt
		if _left<=0.:
			_release(true)
		else:
			_rider.global_position=_seat()
			_rider.velocity=Vector3.ZERO
			# The mule gets the actual milk: lift the pail to its muzzle.
			if is_instance_valid(draft):
				milk.global_position=draft.to_global(Vector3(0,.52,.43))
				milk.rotation.z=.28*sin((HOLD-_left)*TAU*.75)
		return
	if _cooldown>0.:return
	for pl in main.players:
		var p=pl.pet
		if pl.remote or pl.leaving or not _eligible(p):continue
		if p.global_position.distance_to(counter_point()) > REACH:continue
		if p.power_t-p.last_interact_t > .20 or _seen.get(p.get_instance_id(),-10.)==p.last_interact_t:continue
		_seen[p.get_instance_id()]=p.last_interact_t
		if Game.gold<PRICE:
			_say("One gold, please. No IOUs today.")
			_cooldown=.4
			return
		Game.add_gold(-PRICE)
		paid_count+=1;milk_refills+=1
		_rider=p;_origin=p.global_position
		p.set_meta(META,true);p.frozen=true;p.velocity=Vector3.ZERO;p.global_position=_seat()
		_left=HOLD
		_say("Bribery! That's worse than taking a balloon on free-balloon day.")
		if p.speech:p.speech.say("...I just ordered honey milk!")
		return

func _seat() -> Vector3:
	# Rear of the imported carriage, clear of the draft animal and the shop.
	var model := wagon.get_node_or_null("AuthoredHoneyPatrolWagon") as Node3D
	if model:return model.to_global(Vector3(1.06,1.04,0))
	return wagon.to_global(Vector3(0,1.04,-1.06))

func _say(line: String) -> void:
	dialogue.text=line;dialogue.show();_talk_left=2.4

func _release(completed: bool) -> void:
	if not is_instance_valid(_rider):
		_rider=null
		return
	var p:=_rider
	_rider=null
	if p.has_meta(META):
		p.remove_meta(META)
		p.frozen=false
		if not p.fainted:
			p.global_position=_origin + Vector3.UP*.08
			p.velocity=Vector3.ZERO
	if completed:
		release_count+=1
		_say("Time's up!")
	_cooldown=.6
	if is_instance_valid(milk):milk.rotation=Vector3.ZERO
	_rest_milk()

func _exit_tree() -> void:
	# Main can return to title mid-gag. Don't retain a frozen local character.
	if is_instance_valid(_rider) and _rider.has_meta(META):
		_rider.remove_meta(META)
		_rider.frozen=false
