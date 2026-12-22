extends Node3D
## A fitted snow stair approach and an optional west-facing watch terrace.
## The path is a visual skin over the live HighMountain collision. Only the
## timber terrace and its edge rails add collision; the ferry stays untouched.
const ART:=preload("res://scripts/dock_harbor_art.gd")
const FINISH:=preload("res://scripts/watch_terrace_finishes.gd")
const TRAIL:=[Vector2(-17.10,-943.58),Vector2(-14.98,-941.37),Vector2(-15.26,-937.05),
	Vector2(-12.34,-934.32),Vector2(-8.93,-931.49),Vector2(-6.31,-928.61),Vector2(-3.7,-927.75)]
const DECK:=[Vector3(-17.24,191.98,-937.00),Vector3(-19.50,192.16,-936.04),
	Vector3(-21.38,192.33,-935.67),Vector3(-23.80,192.55,-936.00),
	Vector3(-26.56,192.75,-936.75),Vector3(-29.36,192.97,-937.74),
	Vector3(-31.30,193.17,-938.31),Vector3(-32.83,193.25,-938.50),
	Vector3(-33.89,193.25,-938.55),Vector3(-34.66,193.25,-938.63),
	Vector3(-35.03,193.25,-938.74)]
# The uphill edge hugs the shoulder; the open side widens into a shallow
# fan before curving around the end. Both outlines drive the mesh and rails.
const DECK_IN:=[1.36,1.32,1.48,1.22,1.34,1.57,1.91,2.00,1.79,1.27,0.56]
const DECK_OUT:=[1.36,1.57,1.72,1.65,1.72,2.05,2.37,2.46,2.16,1.52,0.58]
var high:HighMountain
var timber:Material
var stone:Material
var snow_stone:Material


func build(source:HighMountain)->Node3D:
	name="BearWharfSummitWay"
	if source==null:return self
	high=source
	timber=FINISH.braced_timber()
	stone=FINISH.slate()
	snow_stone=FINISH.slate(true)
	_flagstone()
	_watch_terrace()
	_summit_gate()
	_guide_posts()
	return self


func _point(v:Vector2,raise:=0.0)->Vector3:
	return Vector3(v.x,high.land_face_y(v.x,v.y)+raise,v.y)


func _flagstone()->void:
	# Long staggered edge seams and stones disappearing into the snow. The
	# terrain's real triangles remain in charge of walking and snow physics.
	var bed:=SurfaceTool.new();bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims:Array[PackedVector3Array]=[]
	var n:=0
	for i in TRAIL.size()-1:
		var a:Vector2=TRAIL[i];var b:Vector2=TRAIL[i+1]
		var normal:=(b-a).normalized().orthogonal()
		var steps:=ceili(a.distance_to(b)/0.62)
		for j in range(0 if i==0 else 1,steps+1):
			var t:=float(j)/steps;var mid:=a.lerp(b,t)
			var face:=normal
			if j==steps and i<TRAIL.size()-2:
				var k:Vector2=TRAIL[i+2]
				face=(face+(k-b).normalized().orthogonal()).normalized()
			var width:=1.93+0.20*sin(float(n)*0.29)
			if i==0 and j<3:width=lerpf(1.48,width,float(j)/3.0)
			var curb:=PackedVector3Array()
			for v in [-1.0,-0.53,0.0,0.53,1.0]:
				var offset:float=v*(width+0.13*sin(n*0.91+v)*absf(v))
				var p:=mid+face*offset
				curb.append(_point(p,0.041+0.017*(1.0-absf(v))))
			rims.append(curb);n+=1
	for j in range(1,rims.size()):
		var a:=rims[j-1];var b:=rims[j]
		for i in 4:
			_quad(bed,a[i],b[i],a[i+1],b[i+1])
	_mesh(bed,stone,"WeatheredFlagstoneClimb")


func _watch_terrace()->void:
	var art:=ART.new()
	art.name="CliffWatchTerrace"
	add_child(art)
	var faces:=PackedVector3Array()
	var floor_mesh:=SurfaceTool.new();floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boards:=SurfaceTool.new();boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark:=SurfaceTool.new();dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var guard:=StaticBody3D.new();guard.name="WatchTerraceSafetyRails";add_child(guard)
	var ledge:Array[Vector3]=[]
	var air:Array[Vector3]=[]
	for i in DECK.size():
		var a:Vector3=DECK[maxi(0,i-1)];var b:Vector3=DECK[mini(DECK.size()-1,i+1)]
		var side:=Vector3.UP.cross((b-a).slide(Vector3.UP).normalized())
		ledge.append(DECK[i]-side*float(DECK_IN[i]))
		air.append(DECK[i]+side*float(DECK_OUT[i]))
	var board_idx:=0
	for i in DECK.size()-1:
		var a:Vector3=DECK[i];var b:Vector3=DECK[i+1]
		var al:=ledge[i];var ar:=air[i]
		var bl:=ledge[i+1];var br:=air[i+1]
		faces.append_array([al,ar,br,al,br,bl])
		_quad(floor_mesh,al,ar,bl,br)
		var steps := ceili(a.distance_to(b)/0.39)
		for j in steps:
			var f:=float(j)/steps
			var g:=float(j+1)/steps
			var w:=minf((g-f)*0.28,0.021)
			# The outer planks follow the scallop instead of creating a
			# straight rectangular lip under a decorative rail.
			var p0:=al.lerp(bl,f+w).lerp(ar.lerp(br,f+w),0.012)+Vector3.UP*0.006
			var p1:=ar.lerp(br,f+w).lerp(al.lerp(bl,f+w),0.012)+Vector3.UP*0.006
			var p2:=al.lerp(bl,g-w).lerp(ar.lerp(br,g-w),0.012)+Vector3.UP*0.006
			var p3:=ar.lerp(br,g-w).lerp(al.lerp(bl,g-w),0.012)+Vector3.UP*0.006
			_plank(dark if board_idx%7==3 else boards,p0,p1,p2,p3,board_idx)
			board_idx+=1
		for edge in [Vector2i(0,1),Vector2i(1,0)]:
			var x:=al if edge.x==0 else ar
			var y:=bl if edge.x==0 else br
			art.strut(x-Vector3.UP*.155,y-Vector3.UP*.155,Vector2(.17,.27),timber)
			if i>0:
				_guard_segment(art,guard,x,y,i>2 or edge.x==1)
		if i in [1,3,5,7,8]:
			_terrace_corbel(art,al.lerp(bl,0.37),ar.lerp(br,0.37),(b-a).slide(Vector3.UP).normalized())
	_guard_segment(art,guard,ledge[-1],air[-1],true)
	var bench_y:float=DECK[-4].y
	var inside := ledge[-4].lerp(DECK[-4],0.16)
	art.strut(inside+Vector3(-.65,.49,0),inside+Vector3(.60,.49,.21),Vector2(.43,.099),Mats.wood())
	for i in 2:
		var foot:=Vector3(inside.x+(-.48+float(i)*.93),bench_y+.23,inside.z+float(i)*.14)
		art.box(foot,Vector3(.115,.44,.29),timber)
	art.flush("Cliff-Fitted Rim and Corbels")
	var body:=StaticBody3D.new()
	body.name="WatchTerraceContinuousFloor"
	var collider:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true;shape.set_faces(faces)
	collider.shape=shape;body.add_child(collider);add_child(body)
	var deck:=_mesh(floor_mesh,FINISH.seam_shadow(),"UnderlayBetweenPlanks")
	deck.position.y=-.026
	_mesh(boards,FINISH.planks(),"Fan-Cut Terrace Planks",true)
	_mesh(dark,FINISH.planks(true),"Replaced Weathered Boards",true)
	preload("res://scripts/bear_watch_wind.gd").attach(self,ledge[-3].lerp(DECK[-3],0.18)+Vector3.UP*0.012,DECK[-3])
	load("res://scripts/watch_terrace_scope.gd").install(self,DECK,ledge)


func _terrace_corbel(art, ledge:Vector3, rim:Vector3, along:Vector3)->void:
	var inward:=(ledge-rim).slide(Vector3.UP).normalized()
	# Seat each cross-timber into the bedrock; the outer end is carried
	# by a triangular knee to the same rock socket, not a free-hanging post.
	var ledge_tip:=ledge-Vector3.UP*.20+(rim-ledge)*.09
	var rock:=ledge+inward*.52
	rock.y=minf(ledge.y-.66,high.land_face_y(rock.x,rock.z)-.13)
	var toe:=rock+Vector3.DOWN*.58
	var nose:=rim+inward*.24-Vector3.UP*.24
	art.strut(nose,ledge_tip,Vector2(.31,.26),timber)
	art.strut(nose.lerp(ledge_tip,.12),toe,Vector2(.19,.24),timber)
	art.strut(nose.lerp(ledge_tip,.52),rock,Vector2(.15,.18),Mats.wood())
	art.strut(toe,rock+along*.28,Vector2(.38,.40),snow_stone)
	for at in [nose.lerp(ledge_tip,.12),ledge_tip]:
		art.strut(at-along*.16,at+along*.16,Vector2(.33,.045),Mats.stone())


func _guard_segment(art,body:StaticBody3D,a:Vector3,b:Vector3,solid:bool)->void:
	var d:=b-a
	var length_:=d.length()
	if length_<0.06:return
	for h: float in [.46,.92]:
		var mid:=a.lerp(b,.50)+Vector3.UP*(h-.045 if h<.50 else h)
		for ends in [[a+Vector3.UP*h,mid],[mid,b+Vector3.UP*h]]:
			art.strut(ends[0],ends[1],Vector2(.094,.090) if h>.50 else Vector2(.071,.079),timber)
	for i in maxi(1,ceili(length_/1.65)):
		var p:=a.lerp(b,float(i)/ceilf(length_/1.65))
		var lean:=Vector3(-0.043,0.0,0.034)
		art.strut(p-Vector3.UP*.06,p+lean+Vector3.UP*.98,Vector2(.137,.153),timber)
		art.box(p+lean+Vector3.UP*.96,Vector3(.166,.049,.187),snow_stone)
	if solid:
		var cs:=CollisionShape3D.new()
		var bx:=BoxShape3D.new()
		bx.size=Vector3(.14,1.03,Vector3(d.x,0,d.z).length()+.07)
		cs.shape=bx;cs.position=(a+b)*.5+Vector3.UP*.53
		cs.rotation.y=atan2(d.x,d.z)
		body.add_child(cs)


func _summit_gate()->void:
	var root:=Node3D.new()
	root.name="BearShoulderGate"
	var at:=_point(Vector2(-10.62,-933.18))
	root.position=at
	var along:=Vector3(0.72,0,0.69).normalized()
	root.rotation.y=atan2(along.x,along.z)
	add_child(root)
	var art:=ART.new();root.add_child(art)
	for side in [-1.0,1.0]:
		var x:float=2.26*side
		art.box(Vector3(x,.31,0),Vector3(.60,.62,.57),snow_stone)
		art.box(Vector3(x,1.69,0),Vector3(.24,3.37,.24),Mats.lacquer())
		art.strut(Vector3(x,2.48,0),Vector3(x-side*.85,3.27,0),Vector2(.19,.20),timber)
		art.box(Vector3(x,3.24,0),Vector3(.65,.16,.66),timber)
		art.box(Vector3(x,3.42,0),Vector3(.90,.11,.81),Mats.lacquer())
		art.cloth_panel(Vector3(x-.36,2.97,.26),Vector3(x+.32,2.97,.26),.88 if side<0 else .68,Color("#ad5b41") if side<0 else Color("#696a8a"))
	art.box(Vector3(0,3.39,0),Vector3(5.52,.232,.42),Mats.lacquer())
	art.box(Vector3(0,2.96,.14),Vector3(2.62,.43,.17),timber)
	art.flush("ShoulderGateBracketsAndWoolStrips")
	var roof:=Architecture.roof(5.42,.94,.93,.53,.49,Mats.roof("green"))
	roof.position.y=3.53;root.add_child(roof)
	_label(root,Vector3(0,2.96,-.259),"BEAR'S PEAK",true)
	_label(root,Vector3(0,2.96,.249),"BEAR WHARF",false)


func _guide_posts()->void:
	var posts:=ART.new();posts.name="SummitWayCairns";add_child(posts)
	for spec in [[Vector2(-16.1,-942.2),"↑  SUMMIT"],[Vector2(-18.55,-937.38),"WATCH TERRACE  ←"],
		[Vector2(-12.12,-932.98),"SUMMIT COURT  ›"]]:
		var p:=_point(spec[0])
		posts.box(p+Vector3.UP*.17,Vector3(.28,.34,.27),stone)
		posts.box(p+Vector3.UP*.77,Vector3(.103,1.22,.111),timber)
		posts.box(p+Vector3.UP*1.29,Vector3(.20,.25,.20),Mats.paper(.87))
		posts.box(p+Vector3.UP*1.46,Vector3(.28,.12,.27),timber)
		var text:=_label(self,p+Vector3(0,1.73,.09),spec[1],false)
		text.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		text.pixel_size=.0063
	posts.flush("BatchedWaymarkers")


func _label(parent:Node3D,at:Vector3,message:String,reverse:bool)->Label3D:
	var label:=Label3D.new();label.text=message;label.position=at
	label.font_size=47;label.outline_size=12;label.pixel_size=.0075
	label.modulate=Color("#f6d9a1")
	if reverse:label.rotation.y=PI
	parent.add_child(label);return label


func _quad(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	# Keep the upward side visible, regardless of each path's compass angle.
	var v:=[a,b,c,b,d,c] if (b-a).cross(c-a).y<0.0 else [a,c,b,b,c,d]
	for p:Vector3 in v:
		s.set_uv(Vector2(p.x*.36,p.z*.36));s.add_vertex(p)


func _plank(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,board: int) -> void:
	# Use exactly the old triangle winding. The grain points from the
	# inner shoulder out to the fan edge regardless of the deck angle.
	var verts := [a,b,c,d]
	var coords := [Vector2.ZERO,Vector2(0.,a.distance_to(b)),Vector2(1.,0.),Vector2(1.,c.distance_to(d))]
	var order := [0,1,2,1,3,2] if (b-a).cross(c-a).y<0.0 else [0,2,1,1,2,3]
	var seed_ := fposmod(float(board)*.61803398875+.267,1.0)
	for i: int in order:
		s.set_uv(coords[i])
		s.set_uv2(Vector2(seed_,0.))
		s.add_vertex(verts[i])


func _mesh(s:SurfaceTool,mat:Material,label:String,chart:=false)->MeshInstance3D:
	s.generate_normals()
	if chart:
		s.generate_tangents()
	var m:=MeshInstance3D.new();m.mesh=s.commit();m.material_override=mat;m.name=label
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m);return m
