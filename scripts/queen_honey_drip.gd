extends Node3D
## Three short, visual-only drips draw from the Queen's existing honey seat.
## A detached bead falls in world space; it cannot hit or grant anything.
const OUTLETS := [Vector3(-.235,.080,.074),Vector3(.231,.070,.096),Vector3(.051,.055,-.271)]
const SPANS := [1.83,2.27,2.41]
const STAGGER := [.24,1.66,.91]
const DETACH_AT := .66
const FALL_TIME := .32
const CLOSE := 7.0
var _drops: Array[Dictionary] = []
var _scan_left := 0.0
var _near := false
var _t := 0.0

static func add_to(model: Node3D) -> void:
	var fx: Node3D = (load("res://scripts/queen_honey_drip.gd") as GDScript).new()
	fx.name = "QueenHoneyDrip"
	model.add_child(fx)

func _ready() -> void:
	var surface := SphereMesh.new()
	surface.radial_segments = 10
	surface.rings = 5
	surface.radius = 1.0
	surface.height = 2.0
	var honey := StandardMaterial3D.new()
	honey.albedo_color = Color("#c67819")
	honey.roughness = .21
	honey.metallic_specular = .49
	for anchor: Vector3 in OUTLETS:
		var strand := _make_drop(surface,honey)
		var bead := _make_drop(surface,honey)
		bead.top_level = true
		_drops.append({"anchor":anchor,"strand":strand,"bead":bead,"born":Vector3.INF})

func _make_drop(surface: SphereMesh, honey: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = surface
	instance.material_override = honey
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	instance.visibility_range_end = CLOSE+.8
	instance.visible=false
	add_child(instance)
	return instance

func _process(dt: float) -> void:
	_scan_left -= dt
	if _scan_left<=0.0:
		_scan_left=.24
		_near=false
		if is_visible_in_tree():
			for p in get_tree().get_nodes_in_group("pet"):
				if p.get("controlled") and p.visible and p.global_position.distance_squared_to(global_position)<CLOSE*CLOSE:
					_near=true
					break
	_t+=dt
	var size:=maxf(.01,global_basis.y.length())
	for i in _drops.size():
		var trail:=_drops[i]
		var strand:=trail.strand as MeshInstance3D
		var bead:=trail.bead as MeshInstance3D
		var anchor: Vector3=trail.anchor
		var phase:=fposmod(_t+STAGGER[i],SPANS[i])
		var grow:=smoothstep(.08,DETACH_AT,phase)
		var length:=lerpf(.012,.178,grow)
		strand.visible = _near and phase>.08 and phase<DETACH_AT
		bead.visible = _near and phase>=DETACH_AT and phase<DETACH_AT+FALL_TIME
		if not bead.visible:
			trail.born=Vector3.INF
		if strand.visible:
			var mid:=anchor+Vector3.DOWN*length*.50
			strand.position=mid
			strand.scale=Vector3(.017-.008*grow,length*.50,.017-.008*grow)
		if bead.visible:
			if not trail.born.is_finite():
				trail.born=to_global(anchor+Vector3.DOWN*.168)
			var fall:=phase-DETACH_AT
			bead.global_position=trail.born+Vector3.DOWN*(fall*.20+fall*fall*2.2)*size
			bead.scale=Vector3(.022,.034+.022*fall/FALL_TIME,.022)*size
