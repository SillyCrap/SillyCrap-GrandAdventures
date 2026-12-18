extends Node3D
## A fitted snow stair approach and an optional west-facing watch terrace.
## The path is a visual skin over the live HighMountain collision. Only the
## timber terrace and its edge rails add collision; the ferry stays untouched.
const ART:=preload("res://scripts/dock_harbor_art.gd")
const TRAIL:=[Vector2(-17.10,-943.58),Vector2(-14.98,-941.37),Vector2(-15.26,-937.05),
	Vector2(-12.34,-934.32),Vector2(-8.93,-931.49),Vector2(-6.31,-928.61),Vector2(-3.7,-927.75)]
const DECK:=[Vector3(-17.24,191.98,-937.00),Vector3(-20.42,192.27,-935.84),
	Vector3(-23.43,192.52,-935.91),Vector3(-27.81,192.81,-937.19),
	Vector3(-31.55,193.25,-938.17),Vector3(-34.36,193.25,-938.41)]
const DECK_HALF:=[1.36,1.62,1.65,1.73,2.24,2.22]
var high:HighMountain
var timber:Material
var stone:Material
var snow_stone:Material


func build(source:HighMountain)->Node3D:
	name="BearWharfSummitWay"
	if source==null:return self
	high=source
	timber=Mats.dark_wood()
	stone=Mats.snowy(Mats.stone_texture(),0.93,0.28,Color("#908984"),false,0.85,0.56)
	snow_stone=Mats.snowy(Mats.stone_texture(),0.51,0.47,Color("#b3aca4"),false,0.86,0.52)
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
	var guard:=StaticBody3D.new();guard.name="WatchTerraceSafetyRails";add_child(guard)
	var across:Array[Vector3]=[]
	for i in DECK.size():
		var a:Vector3=DECK[maxi(0,i-1)];var b:Vector3=DECK[mini(DECK.size()-1,i+1)]
		across.append(Vector3.UP.cross((b-a).slide(Vector3.UP).normalized())*float(DECK_HALF[i]))
	for i in DECK.size()-1:
		var a:Vector3=DECK[i];var b:Vector3=DECK[i+1]
		var al:=a-across[i];var ar:=a+across[i]
		var bl:=b-across[i+1];var br:=b+across[i+1]
		faces.append_array([al,ar,br,al,br,bl])
		_quad(floor_mesh,al,ar,bl,br)
		for side in [-1.0,1.0]:
			var x:Vector3=a+across[i]*side;var y:Vector3=b+across[i+1]*side
			art.strut(x-Vector3.UP*.22,y-Vector3.UP*.22,Vector2(.23,.31),timber)
			if i==0:
				continue
			_guard_segment(art,guard,x,y,i>1)
			for s in [0.21,0.78]:
				var top:Vector3=x.lerp(y,s)-Vector3.UP*.27
				var foot:Vector3=top-Vector3.UP*.30+Vector3(0.35,0.0,0.16*side)
				foot.y=minf(high.land_face_y(foot.x,foot.z)-0.42,top.y-0.64)
				art.strut(top,foot,Vector2(.25,.30),timber)
				art.strut(top.lerp(y-Vector3.UP*.29,.42),foot,Vector2(.12,.16),timber)
		# Worn board lines are fitted strips above one unbroken collider.
		for j in maxi(1,ceili(a.distance_to(b)/0.41)):
			var t:float=(float(j)+0.5)/ceilf(a.distance_to(b)/0.41)
			var p:=a.lerp(b,t)-Vector3.UP*.054
			var btm:=across[i].lerp(across[i+1],t)*.984
			art.strut(p-btm,p+btm,Vector2(.365,.128),Mats.wood() if j%5!=2 else timber)
	var far:Vector3=DECK[-1]
	_guard_segment(art,guard,far-across[-1],far+across[-1],true)
	# Lookout bench and direction marker sit on the rim, leaving the center open.
	var across_tip:=across[-1].normalized()
	var rest:=far+Vector3(0.85,0,0)+across_tip*1.14
	art.box(rest+Vector3.UP*.48,Vector3(1.52,.12,.50),Mats.wood())
	for d in [-.61,.61]:art.box(rest+Vector3(d,.23,0),Vector3(.11,.45,.33),timber)
	# Reuse the shared wind cloth, not the whole dock mast's dense
	# lantern hardware. Two simple braces hold a wool pennant.
	var mast:=far+Vector3(.39,0,0)-across_tip*1.69
	art.strut(mast,mast+Vector3.UP*2.68,Vector2(.13,.15),timber)
	art.strut(mast+Vector3.UP*2.55,mast+Vector3(-.82,2.55,0),Vector2(.08,.09),timber)
	art.strut(mast+Vector3.UP*2.10,mast+Vector3(-.53,2.52,0),Vector2(.06,.07),timber)
	art.cloth_panel(mast+Vector3(-.74,2.51,0),mast+Vector3(-.11,2.51,0),.71,Color("#a14a3b"))
	art.flush("BattenedCoverAndBracedRails")
	var body:=StaticBody3D.new()
	body.name="WatchTerraceContinuousFloor"
	var collider:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true;shape.set_faces(faces)
	collider.shape=shape;body.add_child(collider);add_child(body)
	var deck:=_mesh(floor_mesh,timber,"UnderlayBetweenPlanks")
	if deck:deck.position.y=-.021


func _guard_segment(art,body:StaticBody3D,a:Vector3,b:Vector3,solid:bool)->void:
	var d:=b-a
	var length_:=d.length()
	if length_<0.06:return
	for h in [.45,.91]:
		art.strut(a+Vector3.UP*h,b+Vector3.UP*h,Vector2(.105,.115),timber)
	for i in maxi(1,ceili(length_/1.65)):
		var p:=a.lerp(b,float(i)/ceilf(length_/1.65))
		art.box(p+Vector3.UP*.47,Vector3(.17,.99,.17),timber)
		art.box(p+Vector3.UP*.97,Vector3(.24,.07,.24),stone)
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


func _mesh(s:SurfaceTool,mat:Material,label:String)->MeshInstance3D:
	s.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=s.commit();m.material_override=mat;m.name=label
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m);return m
