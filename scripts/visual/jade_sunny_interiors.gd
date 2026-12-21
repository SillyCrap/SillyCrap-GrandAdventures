extends RefCounted
## Measured apertures on the Jade outskirts' imported one- and two-storey
## houses. All furnishings share the same physical room per floor.
const ROOM := preload("res://scripts/visual/closed_room.gd")
const MASK := preload("res://shaders/jade_sunny_openings.gdshader")
const GRAIN := Color("#76604a")
const TRIM := Color("#99795d")
# Survey coordinates in a 620px ortho centered at (0,.45,0), 1.65 units wide.
# Each entry: facade pixels x/y to x/y; face, shell center depth, slope, half thickness.
const LOW := [
	[Vector4(184,316,250,382),Vector4(0,.416,0,.025)],
	[Vector4(442,316,503,382),Vector4(0,.416,0,.025)],
	[Vector4(103,319,168,383),Vector4(2,.428,0,.027)],
	[Vector4(360,318,422,383),Vector4(2,.431,0,.026)],
]
const TALL := [
	[Vector4(183,365,227,415),Vector4(0,.226,.112,.027)],
	[Vector4(375,366,416,415),Vector4(0,.180,.112,.027)],
	[Vector4(207,247,251,278),Vector4(0,.145,.19,.025)],
	[Vector4(275,247,355,278),Vector4(0,.114,.19,.027)],
	[Vector4(382,248,423,277),Vector4(0,.095,.19,.025)],
	[Vector4(179,364,225,413),Vector4(2,.241,.082,.026)],
	[Vector4(375,366,416,415),Vector4(2,.188,.082,.026)],
	[Vector4(195,252,243,280),Vector4(2,.125,.088,.025)],
	[Vector4(270,248,350,278),Vector4(2,.106,.088,.025)],
	[Vector4(364,248,412,277),Vector4(2,.090,.088,.025)],
	[Vector4(245,371,290,418),Vector4(3,.391,.062,.025)],
]


static func install(model:Node3D, tall:bool)->void:
	var found := model.find_children("*","MeshInstance3D",true,false)
	if found.size()!=1:
		return
	var shell := found[0] as MeshInstance3D
	var source := shell.get_active_material(0) as StandardMaterial3D
	if source==null or source.albedo_texture==null:
		return
	var stage := ROOM.new()
	var rects := PackedVector4Array()
	var profiles := PackedVector4Array()
	for entry:Array in (TALL if tall else LOW):
		var px:Vector4=entry[0]
		var profile:Vector4=entry[1]
		var rect := Vector4((px.x-310.)*(1.65/620.),.45+(310.-px.w)*(1.65/620.),
			(px.z-310.)*(1.65/620.),.45+(310.-px.y)*(1.65/620.))
		rects.append(rect)
		profiles.append(profile)
		var yaw:=profile.x*PI*.5
		var frame:=Basis(Vector3.UP,yaw+atan(profile.z))
		var facing:=Basis(Vector3.UP,yaw)
		var width:float=(rect.z-rect.x)*sqrt(1.+profile.z*profile.z)
		var height:float=rect.w-rect.y
		var center:=facing*Vector3((rect.x+rect.z)*.5,(rect.y+rect.w)*.5,profile.y+.004)
		stage.pane(center-frame.z*.007,width,height,false,frame)
		for x:float in [-.5,0.,.5]:
			stage.furniture.box(center+frame.x*(x*width),Vector3(.009,height+.008,.012),GRAIN,frame)
		for y:float in [-.5,.5]:
			stage.furniture.box(center+Vector3.UP*(y*height),Vector3(width+.010,.010,.012),TRIM,frame)
	rects.resize(12)
	profiles.resize(12)
	var cut:=ShaderMaterial.new()
	cut.shader=MASK
	cut.set_shader_parameter("original_color",source.albedo_texture)
	cut.set_shader_parameter("aperture_count",TALL.size() if tall else LOW.size())
	cut.set_shader_parameter("apertures",rects)
	cut.set_shader_parameter("profiles",profiles)
	shell.set_surface_override_material(0,cut)

	if tall:
		_furnish(stage, .111, .380, .333, .147, false)
		_furnish(stage, .492, .690, .330, .066, true)
		_close_door(stage,-.012,.212,.070,.190,.294)
		_close_door(stage,.012,-.194,.070,.190,.294)
	else:
		_furnish(stage, .046, .552, .445, .347, false)
		_close_door(stage,.101,.371,.058,.250,.354)
		_close_door(stage,-.110,-.380,.058,.250,.354)
	stage.install(model)


static func _close_door(stage:RefCounted,x:float,z:float,bottom:float,w:float,top:float)->void:
	var y:float=(bottom+top)*.5
	var h:float=top-bottom
	stage.furniture.box(Vector3(x,y,z),Vector3(w,h,.023),GRAIN)
	for i in 5:
		stage.furniture.box(Vector3(x+(float(i)-2.)*w*.166,y,z),Vector3(w*.147,h,.027),TRIM.darkened(.10+float(i%2)*.06))


static func _furnish(stage:RefCounted, floor_y:float, ceiling_y:float, half_x:float, half_z:float, loft:bool)->void:
	var width:=2.*half_x
	var depth:=2.*half_z
	var h:=ceiling_y-floor_y
	for y:float in [floor_y,ceiling_y]:
		stage.furniture.box(Vector3(0.,y,0.),Vector3(width,.016,depth),GRAIN)
	# Central timber display divider (space remains around the ends). It
	# catches the view through opposing windows without a fake pane backing.
	var divider_span:=width*(1.10 if half_z>.2 else .96)
	var divider:=Vector3(.053 if half_z>.2 else 0.,floor_y+h*.62,depth*.047)
	stage.furniture.box(divider,Vector3(divider_span,h*.76,.017),Color("#aa8d70"))
	for k:float in [-.42,-.21,0.,.21,.42]:
		stage.furniture.box(divider+Vector3(width*k,0.,0.),Vector3(.012,h*.78,.026),GRAIN)
	stage.furniture.box(divider + Vector3.UP*(h*.375),Vector3(divider_span,.011,.037),TRIM)
	# Inboard gable wall for the end window's long view.
	stage.furniture.box(Vector3(half_x*.94,floor_y+h*.50,0.),Vector3(.017,h,depth),GRAIN)
	# Offset shared tables and crates keep views recognizable, not mirrored.
	var tab:=Vector3(-half_x*.45,floor_y+h*.38,depth*.29)
	stage.furniture.box(tab,Vector3(width*.44,.013,depth*.52),TRIM)
	for x:float in [-.155,.155]:
		for z:float in [-.16,.16]:
			stage.furniture.box(tab+Vector3(width*x,-h*.17,depth*z),Vector3(.014,h*.34,.014),GRAIN)
	for i in 3:
		var v:=tab + Vector3((float(i)-1.)*width*.103,h*(.085+float(i%2)*.02),depth*.07*float(i%2))
		stage.furniture.box(v,Vector3(width*.075,h*.16,depth*.24),
			[Color("#d8ad69"),Color("#a37755"),Color("#a7aa8c")][i])
	if not loft:
		stage.furniture.box(Vector3(half_x*.50,floor_y+h*.286,-depth*.25),Vector3(width*.30,h*.55,depth*.56),GRAIN)
		stage.furniture.box(Vector3(half_x*.50,floor_y+h*.555,-depth*.25),Vector3(width*.33,.013,depth*.59),TRIM)
		stage.furniture.box(Vector3(half_x*.54,floor_y+h*.652,-depth*.25),Vector3(width*.13,h*.15,depth*.30),Color("#ba8560"))
