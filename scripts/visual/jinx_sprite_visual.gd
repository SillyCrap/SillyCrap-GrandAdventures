extends Node3D
## Directional anime art, never a collision owner. Frame selection runs
## at 8Hz, camera-relative row selection happens separately in each view.
const SUPPORT:=preload("res://scripts/visual/jinx_sprite_footing.gd")
const SHADOW:=preload("res://scripts/visual/jinx_ground_shadow.gdshader")
const SHADER:=preload("res://scripts/visual/jinx_directional.gdshader")
const CARD_HEIGHT:=.90
const CARD_WIDTH:=CARD_HEIGHT*480./256.
var card:MeshInstance3D
var trails:MeshInstance3D
var mat:ShaderMaterial
var line_material:StandardMaterial3D
var frame_index:=0
var footing=SUPPORT.new()
var contact_shadow:MeshInstance3D
var shadow_mat:ShaderMaterial
var running:=false

func build(texture:Texture2D)->Node3D:
 card=MeshInstance3D.new()
 var q:=QuadMesh.new()
 q.size=Vector2(CARD_WIDTH,CARD_HEIGHT)
 card.mesh=q
 card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mat=ShaderMaterial.new()
 mat.shader=SHADER
 mat.set_shader_parameter("atlas",texture)
 mat.set_shader_parameter("ground_offset",CARD_HEIGHT*(235./256.-.5))
 card.material_override=mat
 card.custom_aabb=AABB(Vector3(-CARD_WIDTH*.5,-.12,-CARD_WIDTH*.5),Vector3(CARD_WIDTH,CARD_HEIGHT+.12,CARD_WIDTH))
 add_child(card)
 contact_shadow=MeshInstance3D.new()
 var plane:=PlaneMesh.new();plane.size=Vector2(.43,.62)
 contact_shadow.mesh=plane
 shadow_mat=ShaderMaterial.new();shadow_mat.shader=SHADOW
 contact_shadow.material_override=shadow_mat
 contact_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 contact_shadow.top_level=true
 contact_shadow.hide();add_child(contact_shadow)
 # Small tapered physical-space speed accents, never a screen-wide overlay.
 trails=MeshInstance3D.new()
 var mesh:=ImmediateMesh.new()
 line_material=StandardMaterial3D.new()
 line_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 line_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 line_material.albedo_color=Color(.88,.96,1.,.66)
 line_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,line_material)
 for row in [[-.30,.36,.64],[.27,.48,.88],[.12,.22,.46]]:
  var at:=Vector3(row[0],row[1],-.34)
  var end:=at+Vector3(0,0,-row[2])
  # Two cross planes so the tapered streaks are visible from split cameras.
  for side:Vector3 in [Vector3.RIGHT*.017,Vector3.UP*.021]:
   mesh.surface_add_vertex(at-side);mesh.surface_add_vertex(at+side);mesh.surface_add_vertex(end)
 mesh.surface_end()
 trails.mesh=mesh
 trails.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 trails.hide();add_child(trails)
 return self

func set_pose(index:int,running:bool)->void:
 frame_index=posmod(index,4)
 self.running=running
 if not running or frame_index==3:footing.release()
 mat.set_shader_parameter("frame_index",frame_index if running else 1)
 trails.visible=running and index%4 in [0,2,3]
 trails.scale.z=1.10 if frame_index==3 else .75


func register_contact(at:Vector3,front:bool)->void:
 footing.plant(at,front)

func update_footing(at:Vector3,heading:Vector3,surface:Dictionary,dt:float,valid:bool)->void:
 footing.tick(at,heading,surface,dt,valid and running,frame_index)
 var shift:Vector3=footing.offset
 if footing.supported:shift.y+=footing.anchor.y-at.y
 mat.set_shader_parameter("footing_shift",shift)
 # A near, freshly sampled real surface can still support the *shadow*
 # during an airborne drawing, but only actual floor contact locks paws.
 var visible_floor:bool=running and not surface.is_empty() and surface.get("position") is Vector3 and surface.position.is_finite() and surface.get("normal") is Vector3 and surface.normal.y>=.86 and absf(surface.position.y-at.y)<=.35
 var surface_normal:Vector3=surface.normal.normalized() if visible_floor else Vector3.UP
 mat.set_shader_parameter("footing_normal",surface_normal)
 contact_shadow.visible=visible_floor
 if visible_floor:
  var forward:=heading.slide(surface_normal).normalized()
  var right:Vector3=surface_normal.cross(forward).normalized()
  if right.length_squared()>.1:
   forward=right.cross(surface_normal).normalized()
   contact_shadow.global_transform=Transform3D(Basis(right,surface_normal,forward),surface.position+footing.offset+surface_normal*.015)
  var weak:bool=not footing.supported or frame_index==3
  shadow_mat.set_shader_parameter("strength",.17 if weak else .30)
