extends Node3D
const PLAN:=preload("res://scripts/high_lake_rail_plan.gd")
const BORE:=preload("res://scripts/jade_bores.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const CART:=preload("res://scripts/jade_shuttle_cart.gd")
const TIMBER:=Color("#644630")
const DARK:=Color("#48362d")
const STRAP:=Color("#424a52")
const BRASS:=Color("#c69952")
var path:PackedVector3Array
var shuttle:Node3D
var boards:PackedVector3Array
var exterior_reveal:=Vector2(-838.,-798.)
var _solid:=StaticBody3D.new()

func build() -> Node3D:
	name="HighLakeUndercrossingRail"
	path=BORE.line(PLAN.TRACK)
	_solid.name="LakeTrestleWalkSupports"
	add_child(_solid)
	var ties:=PAINT.new()
	var steel:=PAINT.new()
	var wood:=PAINT.new()
	var lining:=PAINT.new()
	var glows:=PAINT.new()
	var deck_faces:=PackedVector3Array()
	var prev_side:=Vector3.ZERO
	var last_mask:=false
	var next_tie:=.12
	var next_brace:=3.0
	var running:=0.
	for i in path.size():
		var p:=path[i]
		var forward:=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).slide(Vector3.UP).normalized()
		if forward.length_squared()<.1:continue
		var side:=forward.cross(Vector3.UP)
		var rock:bool=(p.x> -169.8 and p.x< -73.4 and p.z< -774.) or (p.x> -41.8 and p.x< -33.7 and p.z> -795.0 and p.z< -786.9)
		if i>0:
			var prev:=path[i-1]
			var run:=p.distance_to(prev)
			var da:=prev-prev_side*1.31-Vector3.UP*.10
			var db:=prev+prev_side*1.31-Vector3.UP*.10
			var dc:=p+side*1.31-Vector3.UP*.10
			var dd:=p-side*1.31-Vector3.UP*.10
			wood.quad(da,dd,dc,db,DARK.lerp(TIMBER,.33))
			for v:Vector3 in [da,dd,dc,da,dc,db]:deck_faces.append(v)
			if rock and last_mask:
				_tunnel_strip(lining,prev,p,prev_side,side)
			for s:float in [-1.,1.]:
				steel.beam(prev+prev_side*s*.68+Vector3.UP*.048,p+side*s*.68+Vector3.UP*.048,.078,.071,STRAP)
				wood.beam(prev+prev_side*s*1.27-Vector3.UP*.21,p+side*s*1.27-Vector3.UP*.21,.16,.33,TIMBER)
			while next_tie<running+run:
				var at:=prev.lerp(p,clampf((next_tie-running)/run,0.,1.))
				ties.beam(at-side*1.13,at+side*1.13,.15,.082,TIMBER.lightened(.13))
				next_tie+=.83
			if running+run>=next_brace:
				if not rock:
					for s:float in [-1.,1.]:
						var post:=p+side*s*1.12
						wood.beam(post-Vector3.UP*.35,post-Vector3.UP*3.50,.26,.28,DARK)
						if next_brace*.25>15.:
							steel.box(post-Vector3.UP*.29,Vector3(.33,.19,.33),STRAP)
					wood.beam(p+side*1.10-Vector3.UP*.80,p-side*1.10-Vector3.UP*2.82,.18,.20,DARK)
				else:
					wood.beam(p-side*2.15,p-side*2.15+Vector3.UP*3.22,.24,.27,TIMBER)
					wood.beam(p+side*2.15,p+side*2.15+Vector3.UP*3.22,.24,.27,TIMBER)
					wood.beam(p-side*2.18+Vector3.UP*3.20,p+side*2.18+Vector3.UP*3.20,.26,.28,TIMBER)
					glows.box(p+side*2.05+Vector3.UP*2.71,Vector3(.19,.29,.19),BRASS)
				next_brace+=5.4
			running+=run
		prev_side=side
		last_mask=rock
	var floor:=ConcavePolygonShape3D.new()
	floor.backface_collision=true
	floor.set_faces(deck_faces)
	var cs:=CollisionShape3D.new();cs.shape=floor;_solid.add_child(cs)
	boards=PackedVector3Array([
		_platform(path[0],path[1],PLAN.WEST_LABEL,-1.,wood,glows),
		_platform(path[-1],path[-2],PLAN.EAST_LABEL,1.,wood,glows)])
	wood.install(self,"TresteledTimberAndHewnPortals",null,true)
	ties.install(self,"Sleepers")
	steel.install(self,"IronRailsAndBolts")
	lining.install(self,"RockTubeInsideTheWestShoulder",null,true)
	glows.install(self,"RailLanternFaces",Mats.lantern_paper())
	shuttle=CART.new().build(path,boards[0],boards[1],true)
	shuttle.name="FallsArcadeMinecart"
	shuttle.set_meta("waterfall_show",Vector3(-149.8,172.4,-838.))
	shuttle.set_meta("waterfall_section",exterior_reveal)
	add_child(shuttle)
	shuttle.enable_dispatch(boards[0],boards[1])
	return self

func _tunnel_strip(mesh,old:Vector3,p:Vector3,old_side:Vector3,side:Vector3) -> void:
	for j in 13:
		var a:=PI*float(j)/13.
		var b:=PI*float(j+1)/13.
		var x:=old+old_side*(cos(a)*2.46)+Vector3.UP*(.05+sin(a)*3.88)
		var y:=old+old_side*(cos(b)*2.46)+Vector3.UP*(.05+sin(b)*3.88)
		var z:=p+side*(cos(b)*2.46)+Vector3.UP*(.05+sin(b)*3.88)
		var w:=p+side*(cos(a)*2.46)+Vector3.UP*(.05+sin(a)*3.88)
		mesh.quad(x,y,z,w,Color("#55534e").lightened(.12*sin(old.x*.9+float(j)*1.26)))

func _platform(end:Vector3,next:Vector3,label:String,sign_:float,wood,glows) -> Vector3:
	var heading:=(next-end).slide(Vector3.UP).normalized()
	var side:=heading.cross(Vector3.UP)*sign_
	var at:=end+side*2.30+Vector3.UP*.59
	var basis:=Basis.looking_at(heading,Vector3.UP,true)
	wood.box(at-Vector3.UP*.23,Vector3(2.91,.46,5.55),DARK,basis)
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.91,.46,5.55)
	col.shape=shape;col.position=at-Vector3.UP*.23;col.basis=basis
	_solid.add_child(col)
	for i in [-1.,1.]:
		var post:=at+heading*float(i)*2.31+side*1.07
		wood.beam(post-Vector3.UP*2.5,post+Vector3.UP*2.62,.23,.23,TIMBER)
		glows.box(post+Vector3.UP*2.14,Vector3(.25,.36,.25),BRASS)
	var tag:=Label3D.new()
	tag.text=label+"\nFALLS MINECART"
	tag.font_size=44;tag.pixel_size=.0053
	tag.modulate=Color("#ffdfaa")
	tag.outline_size=9
	tag.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	tag.position=at+Vector3.UP*2.02+side*.83
	add_child(tag)
	return at
