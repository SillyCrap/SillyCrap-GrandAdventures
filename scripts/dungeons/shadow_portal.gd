extends Node3D
## Reusable render-only authoring asset. Hidden portals are mounted by a
## surveyed dungeon's authoritative runtime; this script has no
## input, teleporter, camera, player, inventory, map or save mutation.
## The hole itself is `surface`; what it drags in, strikes and shakes loose is `pull` (portal_pull.gd).
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const SHADOW_MATERIAL:=preload("res://shaders/dungeons/shadow_portal.gdshader")
const DEFAULT_APERTURE:=Vector2(1.65,2.35)
const MAX_APERTURE:=Vector2(3.5,4.8)
const MIN_APERTURE:=Vector2(.9,1.4)
const DRAW_DISTANCE:=38.0
const PULL:=preload("res://scripts/dungeons/portal_pull.gd")
const BILLOW:=preload("res://assets/textures/weather/smoke_billow.png")

var dungeon_id: String = ""
var surface: MeshInstance3D
var pull: Node3D
var aperture: Vector2=DEFAULT_APERTURE

func configure(id:String,opening:Vector2=DEFAULT_APERTURE)->bool:
	if not CATALOG.has_id(id) or not opening.is_finite(): return false
	if opening.x<MIN_APERTURE.x or opening.y<MIN_APERTURE.y or opening.x>MAX_APERTURE.x or opening.y>MAX_APERTURE.y: return false
	if is_instance_valid(surface):return false
	dungeon_id=id;aperture=opening
	name="HiddenDungeonShadowPortal"
	surface=MeshInstance3D.new()
	surface.name="ShadowMembrane"
	# Allocate a UV margin for the chromatic rim and small sparks.
	var quad:=QuadMesh.new()
	quad.size=aperture / Vector2(.69,.78)
	surface.mesh=quad
	surface.position=Vector3(0.,aperture.y*.5+.10,0.)
	var material:=ShaderMaterial.new()
	material.shader=SHADOW_MATERIAL
	# Stable visual seed, not generated dungeon content or a magic reward.
	material.set_shader_parameter("pattern_seed",float(CATALOG.IDS.find(id)+1)*1.731)
	material.set_shader_parameter("opening",aperture*.5)
	material.set_shader_parameter("billow",BILLOW)
	material.set_shader_parameter("deep",3 if preload("res://scripts/visual/how_fine.gd").lite else 6)
	surface.material_override=material
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.visibility_range_end=DRAW_DISTANCE
	surface.visibility_range_end_margin=2.
	surface.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(surface)
	pull=PULL.new();add_child(pull)
	pull.build(surface.position,aperture,CATALOG.IDS.find(id)+1,material,surface)
	set_process(false)
	set_physics_process(false)
	return true
