extends RefCounted
## Surveyed against the original imported cliff-house mesh in orthographic
## views. Coordinates are local to that asset, so the original placed yaw,
## scale, detailed roof, balcony, rock base, and textures are unchanged.
const ROOM:=preload("res://scripts/visual/closed_room.gd")
const MASK:=preload("res://shaders/cargo_shed_openings.gdshader")
const INTERCEPT:=Vector4(.267,.412,.189,.302)
const SLOPE:=Vector4(.267,.245,.267,.286)
const CAMERA_EXTENT:=1.5
const SENSOR_WIDTH:=620.
const WINDOWS: Array = [
	[Vector4(239,286,286,326),Vector4(302,282,395,326),Vector4(432,282,470,321)],
	[Vector4(263,281,283,324),Vector4(291,278,338,324),Vector4(350,282,386,326),Vector4(396,283,415,324)],
	[Vector4(173,282,210,333),Vector4(219,281,254,334),Vector4(262,281,296,333),Vector4(304,279,329,333),
	 Vector4(339,279,380,334),Vector4(389,280,418,334),Vector4(425,281,447,333)],
	[Vector4(279,282,300,329),Vector4(311,281,334,329),Vector4(382,281,406,329),Vector4(415,279,443,329)]
]


static func install(house:Node3D)->void:
	var envelope:=house.find_children("*","MeshInstance3D",true,false)
	if envelope.size()!=1:
		return
	var exterior:=envelope[0] as MeshInstance3D
	var source:=exterior.get_active_material(0) as StandardMaterial3D
	if source==null or source.albedo_texture==null:
		return
	var portals:=PackedVector4Array()
	var stage:=ROOM.new()
	for face in 4:
		var heading:=face*PI*.5
		var orient:=Basis(Vector3.UP,heading)
		var normal_frame:=Basis(Vector3.UP,heading+atan(SLOPE[face]))
		for pixel:Vector4 in WINDOWS[face]:
			var rect:=Vector4(
				(pixel.x-310.)*CAMERA_EXTENT/SENSOR_WIDTH,
				.5+(310.-pixel.w)*CAMERA_EXTENT/SENSOR_WIDTH,
				(pixel.z-310.)*CAMERA_EXTENT/SENSOR_WIDTH,
				.5+(310.-pixel.y)*CAMERA_EXTENT/SENSOR_WIDTH)
			portals.append(rect)
			var across:float=(rect.x+rect.z)*.5
			var center:=orient*Vector3(across,(rect.y+rect.w)*.5,INTERCEPT[face]-SLOPE[face]*across)
			stage.pane(center-normal_frame.z*.010,(rect.z-rect.x)*sqrt(1.+SLOPE[face]*SLOPE[face]),
				rect.w-rect.y,false,normal_frame)
	var cut:=ShaderMaterial.new()
	cut.shader=MASK
	cut.set_shader_parameter("original_color",source.albedo_texture)
	cut.set_shader_parameter("face_plane",INTERCEPT)
	cut.set_shader_parameter("face_slope",SLOPE)
	cut.set_shader_parameter("cut_rects",portals)
	exterior.set_surface_override_material(0,cut)
	# Single store, real crossed views. Keep fixtures in the model's
	# coordinate scale; its 4.15 gameplay scale multiplies all of them.
	var axes:=Basis(Vector3.UP,.262)
	var mid:=Vector3(.056,0.,.037)
	var wood:=Color("#806346")
	var hemp:=Color("#b28a59")
	for slab:Vector2 in [Vector2(.418,.016),Vector2(.635,.021)]:
		stage.furniture.box(axes*(mid+Vector3.UP*slab.x),Vector3(.658,slab.y,.407),wood,axes)
	# A tall central cargo shelf anchors the views and keeps the shed
	# from reading as an empty lookout you can see straight through.
	stage.furniture.box(axes*Vector3(.003,.509,.022),Vector3(.189,.177,.077),Color("#79573e"),axes)
	stage.furniture.box(axes*Vector3(.003,.597,.022),Vector3(.211,.017,.092),hemp,axes)
	for braces:float in [-1.,1.]:
		stage.furniture.box(axes*Vector3(braces*.092,.505,.060),Vector3(.019,.181,.019),wood,axes)
		stage.furniture.box(axes*Vector3(braces*.060,.540,.065),Vector3(.063,.061,.024),Color("#8f613d"),axes)
	stage.furniture.box(axes*Vector3(.18,.46,-.028),Vector3(.23,.079,.149),Color("#8d6244"),axes)
	stage.furniture.box(axes*Vector3(.18,.507,-.028),Vector3(.247,.024,.158),hemp,axes)
	stage.furniture.box(axes*Vector3(-.15,.459,.105),Vector3(.185,.076,.135),Color("#69513c"),axes)
	stage.furniture.box(axes*Vector3(-.178,.517,.110),Vector3(.093,.047,.088),Color("#ac6e3b"),axes)
	stage.furniture.box(axes*Vector3(-.15,.508,.113),Vector3(.121,.018,.104),hemp,axes)
	for x:float in [-.22,.27]:
		stage.furniture.box(axes*Vector3(x,.529,-.142),Vector3(.10,.025,.046),wood,axes)
		stage.furniture.box(axes*Vector3(x,.556,-.142),Vector3(.030,.032,.042),Color("#c48949"),axes)
	stage.install(house)
