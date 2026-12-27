extends Node
## One small depth-tested badge per actually occupied seat, not per species.
## Local split-screen cameras see the same physical badges in their own world
## views; the visibility range and scene occlusion are resolved by each camera.
const PRESENCE := preload("res://scripts/online_presence.gd")
const LABEL_ROOT := "OccupiedPlayerBadge"
const UPDATE_SECONDS := .10
const HOST_NAME := "PlayerSeatMarkers"
const LAST_VISIBLE_METRES := 33.0
var _host: Node
var _clock := 0.0
var _badges: Dictionary = {}

# Pet._ready requests this only when spawned by the world host. Defer it
# since Main may still be adding its initial story pets.
static func ensure(host: Node) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree() or host.has_node(HOST_NAME):
		return
	var setup := new()
	setup.name = HOST_NAME
	setup._host = host
	host.add_child(setup)

func _process(dt: float) -> void:
	_clock -= dt
	if _clock > 0.:
		return
	_clock = UPDATE_SECONDS
	refresh()

func refresh() -> void:
	var seats: Dictionary = {}
	if is_instance_valid(_host) and _host.is_playing():
		if _host.guest:
			var network: Node = _host.net
			if is_instance_valid(network) and network.is_guest() and network.my_slot > 0:
				var party: Node = network._presence
				for candidate in _host.all_pets():
					if not is_instance_valid(candidate) or not candidate.puppet:
						continue
					var seat: int = party.seat_for_actor(candidate.char_name) if is_instance_valid(party) else 0
					# The legacy or first-packet fallback can identify only
					# this client's actual claimed character, not NPCs.
					if candidate.char_name==network.my_pet_name:
						seat=network.my_slot
					elif seat==network.my_slot:
						# _welcome is reliable and can precede the next
						# unreliable roster update on a guest character swap.
						continue
					_seat(seats,candidate,seat)
		else:
			for assignment in _host.players:
				if not assignment.leaving:
					_seat(seats,assignment.pet,assignment.slot)
	for key in _badges.keys():
		if not seats.has(key) or not is_instance_valid(_badges[key]):
			var badge = _badges[key]
			if is_instance_valid(badge):
				badge.hide()
				var anchor: Node = badge.get_parent()
				if anchor:
					anchor.remove_child(badge)
				badge.queue_free()
			_badges.erase(key)
	for key in seats:
		var pet: Node3D = seats[key][0]
		var number: int = seats[key][1]
		var tag = _badges.get(key)
		if not is_instance_valid(tag):
			tag = _create_tag()
			pet.add_child(tag)
			_badges[key] = tag
		if int(tag.get_meta("seat",0))!=number:
			tag.set_meta("seat",number)
			tag.text = "P%d" % number
			tag.modulate = PRESENCE.COLORS[number-1]
		# Fit the exact active character's native height (short Cheeks
		# and tall Casey are not placed using the same fixed offset).
		var speaking: bool = is_instance_valid(pet.speech) and pet.speech.visible
		var height: float = pet.body_h + (.92 if speaking else .30)
		if pet.has_method("injury_orbit_active") and pet.injury_orbit_active():
			height=maxf(height,pet.body_h*maxf(.4,float(pet.power_scale))+.99)
		if not is_equal_approx(tag.position.y,height):
			tag.position.y = height

static func _seat(seats: Dictionary,pet,number:int) -> void:
	if number<1 or number>PRESENCE.COLORS.size() or not is_instance_valid(pet):
		return
	if not pet.visible or pet.fainted or pet.roster_dormant or pet.dozing or pet.is_queued_for_deletion():
		return
	seats[pet.get_instance_id()] = [pet,number]

static func _create_tag() -> Label3D:
	var label := Label3D.new()
	label.name = LABEL_ROOT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.fixed_size = false
	label.shaded = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.font_size = 43
	label.outline_size = 12
	label.outline_modulate = Color("#17212b")
	label.pixel_size = .0065
	label.visibility_range_end = LAST_VISIBLE_METRES
	label.visibility_range_end_margin = 2.3
	label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return label
