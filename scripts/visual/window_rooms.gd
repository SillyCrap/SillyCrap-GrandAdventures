extends RefCounted
## Shared opaque faux interiors for closed houses. Never put these panes
## across a window that already looks into a real playable room.
const ROOM := preload("res://shaders/jade_window_room.gdshader")
const FREIGHT := 2
const REFUGE := 3
const ROOST := 4
## Shared span in metres. Rooms with multiple front panes use the same
## floor plan and animation clock; alpha stores each aperture's origin.
const CONNECTED_SPANS := Vector3(5.66,5.28,5.72)
const ART := preload("res://assets/textures/window_room_bakes.webp")
const ACTORS := preload("res://assets/textures/window_occupant_bakes.webp")
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material==null:
		_material=ShaderMaterial.new()
		_material.resource_name="Parallax room windows"
		_material.shader=ROOM
		_material.set_shader_parameter("painted_rooms",ART)
		_material.set_shader_parameter("room_occupants",ACTORS)
		_material.set_shader_parameter("connected_spans",CONNECTED_SPANS)
	return _material


static func add_pane(stream: SurfaceTool, at: Vector3, width: float, height: float,
		turn:=Basis.IDENTITY, tea:=false, phase:=.3, honey:=false, room:=-1, across:=INF) -> void:
	var art_index := clampi(room,0,4) if room>=0 else (0 if tea else 1)
	var center:=1.
	if is_finite(across) and art_index in [FREIGHT,REFUGE,ROOST]:
		center=clampf(.5+across/CONNECTED_SPANS[art_index-FREIGHT],.01,.99)
	for uv:Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),
			Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		stream.set_uv(uv)
		stream.set_uv2(Vector2(width,height))
		stream.set_color(Color(fposmod(phase,1.0),float(art_index)/4.,1.0 if honey else 0.0,center))
		stream.set_normal(turn.z.normalized())
		stream.add_vertex(at+turn*Vector3((uv.x-.5)*width,(uv.y-.5)*height,0.0))


## Set a surround on the face of the wall, not on top of a floating
## card. The face of the glass is the datum; the opening overlaps
## its edges and the visible trim sits 7–9 cm toward the viewer.
static func surround(batch, glass:Vector3, w:float, h:float, turn:Basis, trim:Material,
		band:=.077, reach:=.086) -> void:
	for side:float in [-1.,1.]:
		batch.box(glass+turn*Vector3(side*(w*.5+band*.28),0,reach*.42),
			Vector3(band,h+band*1.18,reach*1.16),trim,turn)
		batch.box(glass+turn*Vector3(0,side*(h*.5+band*.28),reach*.42),
			Vector3(w+band*1.20,band,reach*1.16),trim,turn)


static func install(owner:Node3D,stream:SurfaceTool)->MeshInstance3D:
	var pane:=MeshInstance3D.new()
	pane.name="ParallaxRoomPanes"
	pane.mesh=stream.commit()
	pane.material_override=material()
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(pane)
	return pane
