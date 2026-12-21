extends RefCounted
## Shared opaque faux interiors for closed houses. Never put these panes
## across a window that already looks into a real playable room.
const ROOM := preload("res://shaders/jade_window_room.gdshader")
const FREIGHT := 2
const REFUGE := 3
const ART := preload("res://assets/textures/jade_window_rooms.svg")
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material==null:
		_material=ShaderMaterial.new()
		_material.resource_name="Parallax room windows"
		_material.shader=ROOM
		_material.set_shader_parameter("painted_rooms",ART)
	return _material


static func add_pane(stream: SurfaceTool, at: Vector3, width: float, height: float,
		turn:=Basis.IDENTITY, tea:=false, phase:=.3, honey:=false, room:=-1) -> void:
	var art_index := clampi(room,0,3) if room>=0 else (0 if tea else 1)
	for uv:Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),
			Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		stream.set_uv(uv)
		stream.set_uv2(Vector2(width,height))
		stream.set_color(Color(fposmod(phase,1.0),float(art_index)/3.,1.0 if honey else 0.0,1.0))
		stream.set_normal(turn.z.normalized())
		stream.add_vertex(at+turn*Vector3((uv.x-.5)*width,(uv.y-.5)*height,0.0))


static func install(owner:Node3D,stream:SurfaceTool)->MeshInstance3D:
	var pane:=MeshInstance3D.new()
	pane.name="ParallaxRoomPanes"
	pane.mesh=stream.commit()
	pane.material_override=material()
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(pane)
	return pane
