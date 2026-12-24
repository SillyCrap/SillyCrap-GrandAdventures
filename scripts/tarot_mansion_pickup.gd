extends Area3D
## Owner-approved physical first Tarot in Rider–Waite's actual LowerCourt.
## State is per seat; the shared visual stays available to another local owner.
## This only calls the existing first-card acquisition transaction. No activate,
## encounter, next-card, cheat, boss or Honey Pot award paths.
const SOURCE := "rider_waite"
const FACE := preload("res://assets/ui/tarot/face_01.jpg")
const BACK := preload("res://assets/ui/tarot/back.jpg")
const HOME := Vector3(0,0,-10)
const HOVER := 1.13
const PICKUP_NAME := "SporeRotAlchemistTarot"
var _art: Node3D
var _glow: OmniLight3D
var _clock := 0.0
var _manor: Node3D

static func install(manor: Node3D) -> Area3D:
	if not is_instance_valid(manor) or manor.name!="ScaryMansion" or manor.get_script()==null or manor.get_script().resource_path!="res://scripts/scary_mansion.gd":
		return null
	var existing := manor.get_node_or_null(PICKUP_NAME) as Area3D
	if existing:
		return existing
	var pickup := load("res://scripts/tarot_mansion_pickup.gd").new() as Area3D
	pickup.name=PICKUP_NAME
	pickup.position=HOME + Vector3.UP*HOVER
	pickup._manor=manor
	manor.add_child(pickup)
	return pickup

func _ready() -> void:
	collision_layer=0
	collision_mask=1
	monitoring=true
	monitorable=false
	var collider:=CollisionShape3D.new()
	var sphere:=SphereShape3D.new()
	sphere.radius=.96
	collider.shape=sphere
	add_child(collider)
	_art=Node3D.new();_art.name="FloatingTarotArt";add_child(_art)
	_picture(FACE,false)
	_picture(BACK,true)
	_glow=OmniLight3D.new();_glow.name="VioletCardGlow"
	_glow.light_color=Color("#bb89ff");_glow.light_energy=.5;_glow.omni_range=2.4
	_glow.shadow_enabled=false
	_art.add_child(_glow)

func _picture(texture: Texture2D,reverse: bool)->void:
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.63,.84) # Original deck art is exactly 3:4.
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=texture
	mat.roughness=.54
	mat.emission_enabled=true
	mat.emission_texture=texture
	mat.emission=Color("#c2a4ff")
	mat.emission_energy_multiplier=.10
	mat.cull_mode=BaseMaterial3D.CULL_BACK
	mesh.material=mat
	var picture:=MeshInstance3D.new();picture.mesh=mesh
	picture.name="TarotBack" if reverse else "TarotFront"
	picture.position.z=-.006 if reverse else .006
	if reverse:picture.rotation.y=PI
	picture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_art.add_child(picture)

func _main() -> Node:
	# The actual Main is above MountainLevel and ScaryMansion. Check the
	# hierarchy rather than assuming title-loading current_scene is ready.
	var p:=get_parent()
	while is_instance_valid(p):
		if p.has_method("player") and p.has_method("is_playing"):
			return p
		p=p.get_parent()
	return null

func _valid_manor() -> bool:
	return is_instance_valid(_manor) and get_parent()==_manor 		and _manor.name=="ScaryMansion" 		and position.distance_to(HOME+Vector3.UP*HOVER)<.01

func _owner_slot(main: Node,body: Node) -> int:
	if not _valid_manor() or not is_instance_valid(main) or not main.is_playing() or main.get("guest")!=false or main.get("level")!=_manor.get_parent():
		return 0
	if not body is Pet or body.puppet or body.fainted or body.bubble_visit!=null or not body.controlled:
		return 0
	var game:=get_node_or_null("/root/Game")
	if game==null:return 0
	var slot: int=game.wallet_owner(body)
	if slot<=0:return 0
	# Main.player returns a Player wrapper, not directly a Pet.
	var owner=main.player(slot)
	if owner==null or owner.pet!=body or owner.slot!=slot or owner.remote or owner.leaving:
		return 0
	return slot

func _accept(main: Node,body: Node)->bool:
	if not is_instance_valid(body) or not body is Pet or not overlaps_body(body):return false
	# Physics overlap lists may trail a checkpoint/reset teleport by one tick.
	# Recheck the actual current transform; an old overlap cannot grant a card.
	var offset: Vector3=body.global_position-global_position
	if Vector2(offset.x,offset.z).length()>1.65 or absf(offset.y)>3.5:
		return false
	var slot:=_owner_slot(main,body)
	if slot==0:return false
	var game:=get_node_or_null("/root/Game")
	if game==null:return false
	if not game.tarot_progression.find_first(slot,SOURCE,game):
		return false
	var owner=main.player(slot)
	var message:="Found Tarot #1: Spore Rot Alchemist. Bring it to Medusa."
	if main.has_method("_show_local_notice") and owner.map_notice!=null:
		main._show_local_notice(owner,message)
	elif main.has_method("_flash"):
		main._flash("P%d: %s"%[slot,message])
	return true

func _available(main: Node)->bool:
	if not _valid_manor():return false
	if not is_instance_valid(main) or not main.is_playing() or main.get("guest")!=false:
		return true # Physical appearance exists on the route; no pickup until ready.
	var g:=get_node_or_null("/root/Game")
	if g==null:return true
	for owner in main.players:
		if is_instance_valid(owner.pet):
			var slot:=_owner_slot(main,owner.pet)
			if slot>0 and g.tarot_progression.state(slot).is_empty():
				return true
	return false

func _physics_process(_dt: float)->void:
	var main:=_main()
	# Query actual physics overlap. It also handles an existing overlap when
	# save/load, rejoining or reset changes the active seat state.
	if not is_instance_valid(main) or not main.is_playing() or main.get("guest")!=false:
		return
	for body in get_overlapping_bodies():
		if body is Pet:_accept(main,body)

func _process(delta: float)->void:
	_clock+=delta
	if not is_instance_valid(_art):return
	_art.visible=_available(_main())
	_art.position=Vector3(sin(_clock*.8)*.16,sin(_clock*2.0)*.13,cos(_clock*.7)*.10)
	_art.rotation=Vector3(sin(_clock*1.3)*.10,_clock*.68,sin(_clock*1.7)*.055)
	_glow.light_energy=.42+sin(_clock*2.3)*.12
