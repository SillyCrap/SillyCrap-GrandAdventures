extends RefCounted
## Reusable closed-building shell openings and single physical stage.
## The original physics envelope still prevents entering these buildings.
const Paint:=preload("res://scripts/visual/painted_mesh.gd")
const FINISH:=preload("res://shaders/closed_room_interior.gdshader")
const GLASS:=preload("res://shaders/closed_room_glass.gdshader")
static var _finish:ShaderMaterial
static var _glass:ShaderMaterial
var furniture:=Paint.new()
var panes:=SurfaceTool.new()

func _init()->void:
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)


static func aperture(at:Vector3,w:float,h:float)->Rect2:
	return Rect2(Vector2(at.x-w*.5,at.y-h*.5),Vector2(w,h))


## An opaque exterior shell with rectangular apertures cut from the front.
## Return boxes in the same coordinate frame as the original wall.
static func shell(mid:Vector3,size:Vector3,holes:Array[Rect2])->Array[AABB]:
	var boxes:Array[AABB]=[]
	var a:=mid-size*.5
	var b:=mid+size*.5
	const THICK:=.115
	boxes.append(AABB(a,Vector3(size.x,size.y,THICK)))
	boxes.append(AABB(a+Vector3(0.,0.,THICK),Vector3(THICK,size.y,size.z-THICK)))
	boxes.append(AABB(Vector3(b.x-THICK,a.y,a.z+THICK),Vector3(THICK,size.y,size.z-THICK)))
	for part:Rect2 in wall_panels(Rect2(Vector2(a.x,a.y),Vector2(size.x,size.y)),holes):
		boxes.append(AABB(Vector3(part.position.x,part.position.y,b.z-THICK),Vector3(part.size.x,part.size.y,THICK)))
	return boxes


static func wall_panels(area:Rect2,holes:Array[Rect2])->Array[Rect2]:
	var boxes:Array[Rect2]=[]
	var a:=area.position
	var b:=area.end
	var rows:Array[float]=[a.y,b.y]
	for hole:Rect2 in holes:
		rows.append(clampf(hole.position.y,a.y,b.y))
		rows.append(clampf(hole.end.y,a.y,b.y))
	rows.sort()
	for i in rows.size()-1:
		var h:=rows[i+1]-rows[i]
		if h<.001:
			continue
		var cy:=rows[i]+h*.5
		var cuts:Array[Vector2]=[]
		for hole:Rect2 in holes:
			if hole.position.y<cy and cy<hole.end.y:
				cuts.append(Vector2(clampf(hole.position.x,a.x,b.x),clampf(hole.end.x,a.x,b.x)))
		cuts.sort_custom(func(u:Vector2,v:Vector2)->bool: return u.x<v.x)
		var edge:=a.x
		for cut:Vector2 in cuts:
			if cut.x>edge+.001:
				boxes.append(Rect2(edge,rows[i],cut.x-edge,h))
			edge=maxf(edge,cut.y)
		if b.x>edge+.001:
			boxes.append(Rect2(edge,rows[i],b.x-edge,h))
	return boxes


func pane(at:Vector3,w:float,h:float,honey:=false,turn:=Basis.IDENTITY)->void:
	for uv:Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		panes.set_color(Color(1. if honey else 0.,0.,0.,1.))
		panes.set_normal(turn.z)
		panes.set_uv(uv)
		panes.add_vertex(at+turn*Vector3((uv.x-.5)*w,(uv.y-.5)*h,0.))


## Tall casements use the same header, frame radius and seven segments
## as their masonry jambs. The containing wall has a rectangular cut,
## then opaque corner spandrels fitted around this rounded head.
func arch(at:Vector3,radius:float,height:float,honey:=false)->void:
	var shaft:=height-radius
	var center:=at+Vector3.UP*shaft
	var verts:Array[Vector3]=[
		at-Vector3.RIGHT*radius,center-Vector3.RIGHT*radius,at+Vector3.RIGHT*radius,
		at+Vector3.RIGHT*radius,center-Vector3.RIGHT*radius,center+Vector3.RIGHT*radius,
	]
	for j in 7:
		var t0:=PI*float(j)/7.
		var t1:=PI*float(j+1)/7.
		verts.append_array([center,center+radius*Vector3(cos(t0),sin(t0),0.),
			center+radius*Vector3(cos(t1),sin(t1),0.)])
	for pt in verts:
		panes.set_color(Color(1. if honey else 0.,0.,0.,1.))
		panes.set_normal(Vector3.BACK)
		panes.set_uv(Vector2(.5+(pt.x-at.x)/(radius*2.),(pt.y-at.y)/height))
		panes.add_vertex(pt)


func furnish(mid:Vector3,size:Vector3,kind:int,side_windows:=false)->void:
	var floor_y:=mid.y-size.y*.5+.055
	var boards:=Color("#9f8064")
	var wood:=Color("#80614e")
	var target:=Vector3(mid.x,floor_y,mid.z)
	furniture.box(target,Vector3(size.x-.17,.092,size.z-.17),boards)
	furniture.box(target+Vector3.UP*(size.y-.125),Vector3(size.x-.16,.071,size.z-.16),wood)
	# Inward-facing textured lining, not a rectangle pasted on each window.
	furniture.box(target+Vector3(0.,size.y*.47,-size.z*.5+.14),Vector3(size.x-.16,size.y-.16,.035),Color("#a89579"))
	for side:float in [-1.,1.]:
		if side_windows:
			break
		furniture.box(target+Vector3(side*(size.x*.5-.147),size.y*.47,.0),Vector3(.036,size.y-.16,size.z-.16),Color("#9a7857"))
	# One long rail and cabinet run anchor the room across different sightlines.
	var back:=target+Vector3(-size.x*.11,.0,-size.z*.31)
	var wide:=size.x*(.64 if kind==2 else .50)
	var shelf_y:=minf(1.15,size.y*.45)
	furniture.box(back+Vector3.UP*shelf_y,Vector3(wide,.081,.44),boards)
	furniture.box(back+Vector3.UP*(shelf_y*.47),Vector3(wide*.91,shelf_y*.86,.34),wood)
	for j in 4:
		var dx:=wide*(-.34+float(j)*.223)
		furniture.box(back+Vector3(dx,shelf_y+.19+float(j%2)*.06,0.),Vector3(wide*.118,.34+float(j%2)*.11,.31),
			[Color("#94684a"),Color("#af9b78"),Color("#815844"),Color("#9d7355")][j])
	var counter:=target+Vector3(size.x*.23,.0,size.z*(.20 if kind!=1 else -.01))
	var high:=minf(.73,size.y*.37)
	var tw:=minf(size.x*.39,1.42)
	furniture.box(counter+Vector3.UP*high,Vector3(tw,.087,minf(size.z*.28,.78)),boards)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			furniture.box(counter+Vector3(x*tw*.40,high*.5,z*minf(size.z*.093,.29)),Vector3(.075,high,.075),wood)
	furniture.box(counter+Vector3(-tw*.17,high+.083,.02),Vector3(tw*.34,.083,.22),Color("#c1a781"))
	furniture.box(counter+Vector3(tw*.28,high+.22,-.035),Vector3(.15,.38,.15),Color("#d8ad69"))
	if kind==0:
		var bench:=target+Vector3(-size.x*.24,.33,size.z*.28)
		furniture.box(bench,Vector3(size.x*.31,.31,.50),Color("#796d55"))
	elif kind==2:
		var chest:=target+Vector3(-size.x*.27,.21,size.z*.25)
		furniture.box(chest,Vector3(size.x*.26,.42,.55),Color("#8d6548"))


func install(owner:Node3D)->void:
	if _finish==null:
		_finish=ShaderMaterial.new()
		_finish.shader=FINISH
		_finish.set_shader_parameter("timber",Mats.wood_texture())
	if _glass==null:
		_glass=ShaderMaterial.new()
		_glass.shader=GLASS
	furniture.install(owner,"SharedClosedInterior",_finish)
	var window:=MeshInstance3D.new()
	window.name="RecessedClosedGlass"
	window.mesh=panes.commit()
	window.material_override=_glass
	window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(window)
