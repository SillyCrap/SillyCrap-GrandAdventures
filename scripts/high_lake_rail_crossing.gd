extends Node3D
const PLAN:=preload("res://scripts/high_lake_rail_plan.gd")
const BORE:=preload("res://scripts/jade_bores.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const CART:=preload("res://scripts/jade_shuttle_cart.gd")
const STONE:=preload("res://scripts/cave_rock_finish.gd")
const TIMBER:=Color("#644630")
const DARK:=Color("#48362d")
const STRAP:=Color("#424a52")
const BRASS:=Color("#c69952")
var path:PackedVector3Array
var shuttle:Node3D
var boards:PackedVector3Array
var exterior_reveal:=PLAN.REVEAL
var tube_segments:=PackedByteArray()
var mouths:=PackedVector3Array()
var _solid:=StaticBody3D.new()
var _bank

func build(bank=null) -> Node3D:
	_bank=bank
	name="HighLakeUndercrossingRail"
	path=BORE.line(PLAN.TRACK)
	_solid.name="LakeTrestleWalkSupports"
	add_child(_solid)
	var ties:=PAINT.new()
	var steel:=PAINT.new()
	var wood:=PAINT.new()
	var glows:=PAINT.new()
	var deck_faces:=PackedVector3Array()
	var prev_side:=Vector3.ZERO
	var next_tie:=.12
	var next_brace:=3.0
	var running:=0.
	var prior_bent:=PackedVector3Array()
	var prior_floor:=PackedVector3Array()
	var braced_bays:=0
	for i in path.size():
		var p:=path[i]
		var forward:=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).slide(Vector3.UP).normalized()
		if forward.length_squared()<.1:continue
		var side:=forward.cross(Vector3.UP)
		var rock:=not _exterior(p)
		if i>0:
			var prev:=path[i-1]
			var run:=p.distance_to(prev)
			var da:=prev-prev_side*1.31-Vector3.UP*.10
			var db:=prev+prev_side*1.31-Vector3.UP*.10
			var dc:=p+side*1.31-Vector3.UP*.10
			var dd:=p-side*1.31-Vector3.UP*.10
			wood.quad(da,dd,dc,db,DARK.lerp(TIMBER,.33))
			for v:Vector3 in [da,dd,dc,da,dc,db]:deck_faces.append(v)
			for s:float in [-1.,1.]:
				steel.beam(prev+prev_side*s*.68+Vector3.UP*.048,p+side*s*.68+Vector3.UP*.048,.078,.071,STRAP)
				wood.beam(prev+prev_side*s*1.27-Vector3.UP*.21,p+side*s*1.27-Vector3.UP*.21,.16,.33,TIMBER)
			while next_tie<running+run:
				var at:=prev.lerp(p,clampf((next_tie-running)/run,0.,1.))
				ties.beam(at-side*1.13,at+side*1.13,.15,.082,TIMBER.lightened(.13))
				next_tie+=.83
			if running+run>=next_brace:
				if not rock:
					var bent:=PackedVector3Array()
					var feet:=PackedVector3Array()
					for s:float in [-1.,1.]:
						var post:=p+side*s*1.12
						var end_y:float=post.y-3.50
						if _bank and _bank.has_method("land_face_y"):
							end_y=minf(post.y-.70,_bank.land_face_y(post.x,post.z)-.32)
						var ground:=Vector3(post.x,end_y,post.z)
						bent.append(post-Vector3.UP*.38)
						feet.append(ground)
						wood.beam(post-Vector3.UP*.35,ground,.42,.45,DARK)
						wood.beam(post-Vector3.UP*3.25,ground.lerp(post,.32)-side*s*.51,.16,.18,TIMBER)
						if next_brace*.25>15.:
							steel.box(post-Vector3.UP*.29,Vector3(.33,.19,.33),STRAP)
					wood.beam(p+side*1.10-Vector3.UP*.80,p-side*1.10-Vector3.UP*2.82,.21,.24,DARK)
					# Cross-ties and diagonal bracing form actual load-bearing
					# timber bents under the open deck, never in the cart envelope.
					if prior_bent.size()==2 and bent[0].distance_to(prior_bent[0])<8.0:
						for j in 2:
							var a:=bent[j]
							var b:=prior_bent[j]
							var drop:=minf(4.25,minf(a.y-feet[j].y,b.y-prior_floor[j].y)-.24)
							if drop>1.20:
								var low_a:=a-Vector3.UP*drop
								var low_b:=b-Vector3.UP*drop
								wood.beam(a-Vector3.UP*.30,low_b,.20,.23,TIMBER)
								wood.beam(b-Vector3.UP*.30,low_a,.20,.23,TIMBER)
								wood.beam(low_a,low_b,.23,.25,DARK)
								steel.box(a-Vector3.UP*.31,Vector3(.46,.16,.46),STRAP)
						braced_bays+=1
					prior_bent=bent
					prior_floor=feet
				else:
					prior_bent=PackedVector3Array()
					prior_floor=PackedVector3Array()
					if running>6. and p.distance_to(path[-1])>6.:
						wood.beam(p-side*2.15,p-side*2.15+Vector3.UP*3.21,.23,.26,TIMBER)
						wood.beam(p+side*2.15,p+side*2.15+Vector3.UP*3.21,.23,.26,TIMBER)
						wood.beam(p-side*2.18+Vector3.UP*3.18,p+side*2.18+Vector3.UP*3.18,.23,.24,TIMBER)
				next_brace+=5.4
			running+=run
		prev_side=side
	var floor:=ConcavePolygonShape3D.new()
	floor.backface_collision=true
	floor.set_faces(deck_faces)
	var cs:=CollisionShape3D.new();cs.shape=floor;_solid.add_child(cs)
	boards=PackedVector3Array([
		_platform(path[0],path[1],PLAN.WEST_LABEL,-1.,wood,glows),
		_platform(path[-1],path[-2],PLAN.EAST_LABEL,1.,wood,glows)])
	wood.install(self,"TresteledTimberAndHewnPortals",Mats.snowy(Mats.wood_texture(),.78,.12,Color(.72,.65,.57),false,.88,.28),true)
	ties.install(self,"Sleepers",Mats.snowy(Mats.wood_texture(),1.03,.19,Color(.68,.60,.51),false,.87,.27))
	set_meta("open_trestle_braced_bays",braced_bays)
	steel.install(self,"IronRailsAndBolts")
	_build_tunnels()
	glows.install(self,"RailLanternFaces",Mats.lantern_paper())
	shuttle=CART.new().build(path,boards[0],boards[1],true)
	shuttle.name="FallsArcadeMinecart"
	shuttle.set_meta("waterfall_show",Vector3(-119.4,177.4,-839.))
	shuttle.set_meta("waterfall_section",exterior_reveal)
	add_child(shuttle)
	shuttle.enable_dispatch(boards[0],boards[1])
	return self

func _exterior(p:Vector3) -> bool:
	return PLAN.is_open_bridge(p)


func _side_at(i:int) -> Vector3:
	var a:=path[maxi(i-1,0)]
	var b:=path[mini(i+1,path.size()-1)]
	return (b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)


func _terminal(p:Vector3) -> bool:
	return minf(p.distance_to(path[0]),p.distance_to(path[-1]))<5.25


func _end_opening(i:int) -> float:
	var near:=minf(path[i].distance_to(path[0]),path[i].distance_to(path[-1]))
	return 1.-smoothstep(2.8,7.4,near)


func _ring(p:Vector3,side:Vector3,opening:float,outside:bool) -> PackedVector3Array:
	# Rough folded shoulders outside; a generous and predictable arch inside.
	var ring:=PackedVector3Array()
	for j in 13:
		var a:=PI*float(j)/12.
		var x:=cos(a)
		var y:=sin(a)
		var width:=2.58+.91*opening
		var lift:=.10+2.30*opening
		var roof:=3.96+.22*opening
		var height:=lerpf(lift,roof,y)
		if outside:
			var fault:=sin(p.x*1.14+p.z*.69+float(j)*1.91)
			var layering:=sin(p.x*.25-p.z*.42+float(j)*.87)
			width+=.69+absf(x)*.27+.13*fault
			height+=.71+.18*layering+.12*fault
			# Rock cheeks below the track hide the tunnel shell's thin edge.
			height-=3.54*pow(absf(x),14.)*(1.-opening)
		ring.append(p+side*(x*width)+Vector3.UP*height)
	return ring


func _build_tunnels()->void:
	var chunk:=Node3D.new()
	chunk.name="StoneMineTunnels"
	add_child(chunk)
	var inner:=PAINT.new()
	var outer:=PAINT.new()
	var portals:=PAINT.new()
	var lamps:=PAINT.new()
	var stone:=STONE.local_profile("jade_shell",154.)
	var face:=STONE.local_profile("jade_piers",154.)
	var painted:=StandardMaterial3D.new()
	painted.albedo_color=Color("#ffca72")
	painted.emission_enabled=true
	painted.emission=Color("#ff9747")
	painted.emission_energy_multiplier=1.7
	var collider_faces:=PackedVector3Array()
	var last_lamp:=-20.
	var last_inside:=false
	var pieces:=0
	var distance:=0.
	tube_segments.resize(path.size()-1)
	for i in range(1,path.size()):
		var p:=path[i]
		var before:=path[i-1]
		distance+=before.distance_to(p)
		var inside:=not _exterior((before+p)*.50)
		tube_segments[i-1]=1 if inside else 0
		if i>1 and last_inside!=inside:
			# Two genuine apertures around the sole exposed trestle.
			var stop:=i-1
			mouths.append(path[stop])
			if inside:
				# The south entry is a modest recessed mine opening at
				# the bottom of the track's cut, not a freestanding arch.
				_recessed_portal(portals,lamps,chunk,path[stop],
					_side_at(stop),(path[i+1]-path[stop]).slide(Vector3.UP).normalized())
			else:
				_portal(portals,lamps,chunk,path[stop],_side_at(stop))
		last_inside=inside
		if not inside: continue
		var a:=_side_at(i-1)
		var b:=_side_at(i)
		var open_a:=_end_opening(i-1)
		var open_b:=_end_opening(i)
		var i0:=_ring(before,a,open_a,false)
		var i1:=_ring(p,b,open_b,false)
		var o0:=_ring(before,a,open_a,true)
		var o1:=_ring(p,b,open_b,true)
		for j in 12:
			var tint:=Color("#646762").lightened(.10*sin(p.x*.63+float(j)*1.89))
			inner.quad(i0[j],i0[j+1],i1[j+1],i1[j],tint)
			outer.quad(o0[j+1],o0[j],o1[j],o1[j+1],tint)
			collider_faces.append_array(PackedVector3Array([i0[j],i0[j+1],i1[j+1],i0[j],i1[j+1],i1[j]]))
			collider_faces.append_array(PackedVector3Array([o0[j+1],o0[j],o1[j],o0[j+1],o1[j],o1[j+1]]))
		# The carved mountain is continuous behind the arches, and its
		# tunnel has a dark rock bed rather than a view beneath the rails.
		# This surface stays below the tie/boarding colliders.
		if not _terminal(p) and not _terminal(before):
			var floor_a:=before-Vector3.UP*.185
			var floor_b:=p-Vector3.UP*.185
			inner.quad(floor_a+a*2.57,floor_b+b*2.57,floor_b-b*2.57,
				floor_a-a*2.57,Color("#5f6360"))
		for edge:int in [0,12]:
			outer.quad(i0[edge],o0[edge],o1[edge],i1[edge],Color("#555854"))
		pieces+=1
		if pieces>=21 or i==path.size()-1:
			inner.install(chunk,"HewnRailVault",stone,true)
			outer.install(chunk,"WeatheredRockShoulder",face,true)
			inner=PAINT.new()
			outer=PAINT.new()
			pieces=0
		if distance-last_lamp>=12.:
			last_lamp=distance
			var side:=b*(1. if i%2==0 else -1.)
			_lantern(portals,lamps,chunk,p+side*1.96+Vector3.UP*2.52,side)
	var solid:=StaticBody3D.new()
	solid.name="EnclosedTunnelRock"
	chunk.add_child(solid)
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(collider_faces)
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	solid.add_child(hit)
	portals.install(chunk,"StoneVoussoirsAndLampBrackets",null,true)
	lamps.install(chunk,"WarmTunnelLamps",painted)


func _recessed_portal(mesh,lamps,root:Node3D,at:Vector3,side:Vector3,inward:Vector3)->void:
	var p:=at+inward*.72
	var curve:=_ring(p,side,0.,false)
	for i in 12:
		var a:=curve[i]
		var b:=curve[i+1]
		var aa:=p+(a-p)*1.079
		var bb:=p+(b-p)*1.079
		var tint:=Color("#655d4e").lightened(.077*sin(i*6.3))
		mesh.quad(a,b,bb,aa,tint)
		mesh.quad(aa,bb,bb+inward*.24,aa+inward*.24,tint.darkened(.17))
	for sign_:float in [-1.,1.]:
		var s:=side*sign_
		var foot:=p+s*2.56
		mesh.beam(foot-Vector3.UP*.51,foot+Vector3.UP*2.61,.23,.26,Color("#614932"))
		_lantern(mesh,lamps,root,p+s*2.18+Vector3.UP*2.30,s)

	# One low retaining wing seals the diagonal cut where the west
	# shoulder drops to the inlet. It runs beside the rails, stays below
	# the visible hillside and does not rebuild the rejected rock crown.
	var wing:=PAINT.new()
	var strata:=Color("#686f73")
	var begins:=at-inward*4.35+side*3.03
	var ends:=at+inward*2.9+side*3.04
	for row in 4:
		var low:float=-1.28+row*.93
		var high:float=low+.94
		for step in 9:
			var u0:=float(step)/9.
			var u1:=float(step+1)/9.
			# A slightly offset, tapering wing that beds back into the
			# slope, rather than a wall laid across the tunnel entrance.
			var a:=begins.lerp(ends,u0)+side*.18*(1.-u0)+Vector3.UP*(low+(1.-u0)*.21)
			var b:=begins.lerp(ends,u1)+side*.18*(1.-u1)+Vector3.UP*(low+(1.-u1)*.21)
			var c:=b+Vector3.UP*(high-low)
			var d:=a+Vector3.UP*(high-low)
			var color:=strata.lightened(.053*sin(row*3.14+step*1.71))
			wing.quad(a,b,c,d,color)
			wing.quad(b+side*1.13,a+side*1.28,d+side*1.28,c+side*1.13,color.darkened(.14))
			if row==3:
				wing.quad(d,c,c+side*1.13,d+side*1.28,color.lightened(.10))
			if step==0:wing.quad(a,d,d+side*1.28,a+side*1.28,color.darkened(.08))
			if step==8:wing.quad(b,b+side*1.13,c+side*1.13,c,color.darkened(.08))
	wing.install(root,"BeddedSouthCutRetainingWing",Mats.snowy(Mats.stone_texture(),.54,.47,Color("#9b9b93"),false,.87,.66),true)

	if _bank!=null:
		_dressed_entry_bank(root,at,inward,side)


func _dressed_entry_bank(root:Node3D,p:Vector3,inward:Vector3,side:Vector3)->void:
	# Refit the visual shoulder from the back of the existing retaining
	# stones out to the true slope. It is not a second portal or a new
	# collision surface, and none of its vertices are in the wagon envelope.
	const LONG:=18
	const CROSS:=7
	var shell:=SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin:=PackedVector3Array()
	var toes:=PackedVector3Array()
	for i in LONG+1:
		var u:=float(i)/LONG
		var t:=lerpf(-5.05,3.21,u)
		var centre:=p+inward*t
		var near:=centre+side*(4.0+.13*sin(u*5.7))
		var far:=centre+side*(7.8+.58*sin(u*PI)+.23*cos(u*9.7))
		var far_y:float=_bank.land_face_y(far.x,far.z)-.085
		var crest:=p.y+lerpf(.64,2.76,smoothstep(0.,.55,u))+.24*sin(u*5.9)
		var existing:float=_bank.land_face_y(near.x,near.z)
		if u>.76:crest=lerpf(crest,existing-.08,smoothstep(.76,1.,u))
		for j in CROSS+1:
			var v:=float(j)/CROSS
			var xz:=near.lerp(far,v)
			var terrain_y:float=_bank.land_face_y(xz.x,xz.z)
			var folded:=lerpf(crest,far_y,v)+.21*sin(PI*v)*sin(u*19.2+v*3.7)
			xz.y=maxf(minf(terrain_y-.09,far_y+.7),folded)
			if j==CROSS:xz.y=far_y
			if i==0 or i==LONG:xz.y=minf(xz.y,terrain_y-.05)
			skin.append(xz)
			toes.append(Vector3(xz.x,minf(terrain_y-.34,p.y-2.6),xz.z))
	for i in LONG:
		for j in CROSS:
			var a:=i*(CROSS+1)+j
			var b:=a+CROSS+1
			_bank_tri(shell,skin[a],skin[a+1],skin[b],true)
			_bank_tri(shell,skin[a+1],skin[b+1],skin[b],true)
		for edge:int in [0,CROSS]:
			var a:=i*(CROSS+1)+edge
			var b:=a+CROSS+1
			_bank_tri(shell,skin[a],skin[b],toes[a],false)
			_bank_tri(shell,skin[b],toes[b],toes[a],false)
	var bank:=MeshInstance3D.new()
	bank.name="SnowyHillsideTieIn"
	shell.generate_normals()
	bank.mesh=shell.commit()
	var mat:=load("res://scripts/terrain.gd").land_material() as ShaderMaterial
	bank.material_override=mat
	root.add_child(bank)
	set_meta("south_portal_terrain_tie_in",true)


func _bank_tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,up:bool)->void:
	var points:Array[Vector3]=[a,b,c]
	if up and (c-a).cross(b-a).y<0.:points=[a,c,b]
	for q:Vector3 in points:
		st.set_color(Color(0.,0.,0.,0.))
		st.add_vertex(q)


func _portal(mesh,lamps,root:Node3D,p:Vector3,side:Vector3)->void:
	var heading:=Vector3.UP.cross(side)
	var depth:=heading*.31
	var a:=_ring(p,side,0.,false)
	# Close the lining thickness at the opening; each stone is separated by
	# a shallow dark mortar gap. The interior remains entirely unobstructed.
	for j in 12:
		var x:=a[j].lerp(a[j+1],.035)
		var y:=a[j+1].lerp(a[j],.035)
		var x_outer:=p+Vector3((x-p).x*1.25,(x-p).y+.60,(x-p).z*1.25)
		var y_outer:=p+Vector3((y-p).x*1.25,(y-p).y+.60,(y-p).z*1.25)
		var tint:=Color("#777871").lightened(.08*sin(float(j)*5.2))
		mesh.quad(x+depth,y+depth,y_outer+depth,x_outer+depth,tint)
		mesh.quad(y-depth,x-depth,x_outer-depth,y_outer-depth,tint.darkened(.12))
		mesh.quad(y+depth,x+depth,x-depth,y-depth,tint.darkened(.10))
		mesh.quad(x_outer+depth,y_outer+depth,y_outer-depth,x_outer-depth,tint)
	for s:float in [-1.,1.]:
		_lantern(mesh,lamps,root,p+side*s*2.18+Vector3.UP*2.35,side*s)


func _lantern(brackets,glow,root:Node3D,at:Vector3,side:Vector3)->void:
	brackets.beam(at+Vector3.UP*.16,at+side*.25+Vector3.UP*.16,.065,.063,STRAP)
	brackets.box(at-Vector3.UP*.22,Vector3(.26,.105,.25),STRAP)
	brackets.box(at+Vector3.UP*.18,Vector3(.25,.09,.24),STRAP)
	glow.box(at,Vector3(.19,.33,.18),BRASS)
	var light:=OmniLight3D.new()
	light.position=at-side*.26
	light.omni_range=7.2
	light.omni_attenuation=1.28
	light.light_color=Color("#ffc274")
	light.light_energy=1.58
	root.add_child(light)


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
