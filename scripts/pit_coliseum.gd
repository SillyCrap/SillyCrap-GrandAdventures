extends Node3D
## Native carved coliseum with a broad graded walking route, a stone bowl
## tucked into the mountain, wind-rock arch, and opt-in local sparring.
const PLAN:=preload("res://scripts/pit_coliseum_plan.gd")
const SPARRER:=preload("res://scripts/pit_coliseum_sparrer.gd")
const CLOTH:=preload("res://shaders/pit_coliseum_banner.gdshader")
var terrain:Node
var batch:=preload("res://scripts/visual/timber_batch.gd").new(16.)
var masonry:Material
var cut_stone:Material
var timber:Material
var red:Material
var gold:Material
var pale:Material
var rock:Material
var paving:Material
var trim_stone:Material
var packed_floor:Material
var banner_count:=0
var arch:MeshInstance3D
var tiers:StaticBody3D
var _board:Label3D
var rivals:Array[Node3D]=[]
var contenders:Dictionary={}
var scores:Dictionary={}
var bouts_finished:=0
var returns:=0
var active_bout:=false
var clock:=0.
var _bout_time:=0.
var _last_interaction:Dictionary={}
var _poll:=0.

func build(ground:Node)->Node3D:
	name="PitColiseum";terrain=ground
	masonry=Mats.town_footing();cut_stone=Mats.stone();timber=Mats.dark_wood();red=Mats.lacquer();gold=Mats.gold();pale=Mats.world_powder_shell()
	paving=_stone_finish(Color("#9d9b92"),.66)
	trim_stone=_stone_finish(Color("#787b7a"),.78)
	packed_floor=StandardMaterial3D.new()
	packed_floor.albedo_texture=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
	packed_floor.albedo_color=Color("#9b917f")
	packed_floor.normal_enabled=true;packed_floor.normal_texture=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp");packed_floor.normal_scale=.48
	packed_floor.roughness_texture=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
	packed_floor.roughness=.97;packed_floor.uv1_triplanar=true;packed_floor.uv1_world_triplanar=true;packed_floor.uv1_scale=Vector3.ONE*.51
	rock=Mats.snowy(preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"),.43,.96,Color("#aeaaa3"),false,.94,.96).duplicate()
	rock.set_shader_parameter("organic",true)
	rock.set_shader_parameter("parallax",.018)
	rock.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	rock.set_shader_parameter("has_normal_map",true)
	_build_tiers()
	_paved_walks()
	_spiral_retaining()
	_arch_mountain()
	add_child(load("res://scripts/pit_coliseum_crystal_canopy.gd").new().build(self))
	_gate()
	_staff_and_banners()
	_rim_foliage()
	_arena_floor()
	_approach_wayfinding()
	batch.install(self,"ColiseumJoinery")
	add_child(load("res://scripts/pit_coliseum_audience.gd").new().build(self,terrain))
	set_meta("wind_banners",banner_count)
	set_meta("carved_floor_radius",17.5)
	var arrival:=Marker3D.new();arrival.name="Arrival";arrival.position=_seat(PLAN.ARRIVAL);add_child(arrival)
	return self

func _stone_finish(tint:Color,scale:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_texture=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
	m.albedo_color=tint;m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp");m.normal_scale=.7
	m.roughness=.92;m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale
	return m

func _ring(r:float,a:float,y:float)->Vector3:
	return Vector3(PLAN.CENTER.x+sin(a)*r,y,PLAN.CENTER.z+cos(a)*r)
func _seat(p:Vector3)->Vector3:
	return Vector3(p.x,terrain.land_face_y(p.x,p.z),p.z)
func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	for p in [a,b,c]:
		st.set_uv(Vector2(p.x,p.z)*.4)
		st.add_vertex(p)
func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	_tri(st,a,b,c);_tri(st,a,c,d)
func _mesh(st:SurfaceTool,mat:Material,parent:Node3D,title:String,solid:bool)->MeshInstance3D:
	st.generate_normals()
	var view:=MeshInstance3D.new();view.name=title;view.mesh=st.commit();view.material_override=mat
	parent.add_child(view)
	if solid:
		var body:=StaticBody3D.new();body.name=title+"Contact"
		var shape:=CollisionShape3D.new();var tri:=view.mesh.create_trimesh_shape();tri.backface_collision=true;shape.shape=tri
		body.add_child(shape);parent.add_child(body)
	return view
func _box(p:Vector3,size:Vector3,mat:Material,solid:=false,axes:=Basis.IDENTITY)->void:
	batch.box(p,size,mat,axes)
	if solid:
		var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;col.shape=shape;col.transform=Transform3D(axes,p)
		tiers.add_child(col)
func _beam(a:Vector3,b:Vector3,w:float,mat:Material)->void:
	batch.beam(a,b,w,mat)

func _build_tiers()->void:
	tiers=StaticBody3D.new();tiers.name="ColiseumSupports";add_child(tiers)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops:=SurfaceTool.new();tops.begin(Mesh.PRIMITIVE_TRIANGLES)
	var snow_edges:=SurfaceTool.new();snow_edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=112;var segment_count:=0
	# Six physical stone terrace rows, leaving the spiral aisle completely
	# open, not a painted fake amphitheater. Native embankment supports them.
	for row in 6:
		var inner:=18.+2.76*row
		var outer:=inner+2.76
		var level:=111.8+row*2.76
		# The 4m native grid can rise into a seating edge beside an aisle.
		# Cut those sectors cleanly at actual triangle contact rather than
		# burying a deck or leaving saw-toothed snow poking through it.
		var mask:Array[bool]=[]
		for i in n:
			var a:=TAU*float(i)/n;var b:=TAU*float(i+1)/n
			var mid:=(a+b)*.5
			var probe:=_ring((inner+outer)*.5,mid,level)
			var valid:=PLAN.seating_clear(Vector2(probe.x,probe.z))
			if valid:
				for radial:float in [inner,(inner+outer)*.5,outer]:
					for angle:float in [a,mid,b]:
						var corner:=_ring(radial,angle,level)
						if terrain.land_face_y(corner.x,corner.z)>level-.17:valid=false
			mask.append(valid)
		for i in n:
			if not mask[i]:continue
			segment_count+=1
			var a:=TAU*float(i)/n;var b:=TAU*float(i+1)/n;var mid:=(a+b)*.5
			var p:=_ring(inner,a,level);var q:=_ring(inner,b,level)
			var v:=_ring(outer,b,level);var w:=_ring(outer,a,level)
			# Walkable stone slabs and actual deep retaining faces.
			_quad(tops,p,q,v,w)
			var ground:=minf(PLAN.FLOOR_Y-.7,minf(terrain.land_face_y(p.x,p.z),terrain.land_face_y(q.x,q.z))-.6)
			_quad(st,p,Vector3(p.x,ground,p.z),Vector3(q.x,ground,q.z),q)
			# Close the visible ends of each seating section and its outer
			# bank to the actual ground, never a floating slab silhouette.
			var w_floor:=Vector3(w.x,minf(PLAN.FLOOR_Y-.7,terrain.land_face_y(w.x,w.z)-.45),w.z)
			var v_floor:=Vector3(v.x,minf(PLAN.FLOOR_Y-.7,terrain.land_face_y(v.x,v.z)-.45),v.z)
			if not mask[(i+n-1)%n]:_quad(st,p,w,w_floor,Vector3(p.x,ground,p.z))
			if not mask[(i+1)%n]:_quad(st,q,Vector3(q.x,ground,q.z),v_floor,v)
			if row==5:_quad(st,w,v,v_floor,w_floor)
			# Distinct beveled row cap and irregular masonry joint at its edge.
			var tang:Vector3=(q-p).slide(Vector3.UP).normalized()
			var cap:Vector3=(q+p)*.5
			var basis:=Basis(Vector3.UP,atan2(tang.x,tang.z))
			_box(cap+Vector3(0,.09,0),Vector3(.42,.18,maxf(.15,p.distance_to(q)-.021)),trim_stone,false,basis)
			# Three solid-looking dressed stone courses under every seat
			# lip; seam spacing changes by row so no uniform block grid.
			for layer:int in 3:
				var yy:=level-.32-float(layer)*.64
				if yy<ground+.06:continue
				var edge:=Vector3(cap.x,yy,cap.z)
				var radial:=Vector3(sin(mid),0.,cos(mid))
				var block:=edge-radial*.09+tang*(.04 if (i+layer)%2==0 else -.04)
				_box(block,Vector3(.19,.56,maxf(.13,p.distance_to(q)-.055)),masonry,false,basis)
			# Wind packs snow on the rear edge of the tier; center seats
			# and actual walking tread remain textured exposed stone.
			var sw:=.34+.23*(.5+.5*sin(float(i)*.71+float(row)*1.3))
			if (i+row*3)%11!=0:
				_quad(snow_edges,_ring(outer-sw,a,level+.028),_ring(outer-sw,b,level+.028),_ring(outer,b,level+.028),_ring(outer,a,level+.028))
			if i%3!=0:
				var seat:=_ring(inner+1.24,mid,level+.21)
				_box(seat,Vector3(.68,.42,maxf(.49,p.distance_to(q)-.12)),paving,true,basis)
				_box(seat+Vector3.UP*.22,Vector3(.74,.09,maxf(.49,p.distance_to(q)-.12)),trim_stone,false,basis)
			# Long tournament standards hang from actual masonry divisions
			# facing the arena, in addition to the free-standing rim flags.
			if row in [2,4] and i%10==(row*2)%10:
				var anchor:=_ring(inner-.36,mid,level-.17)
				_banner(anchor,mid,1.75,2.18,100+row*100+i)
				var across:=Basis(Vector3.UP,mid).x
				var inward:=Vector3(sin(mid),0.,cos(mid))
				for s:float in [-.72,.72]:_beam(anchor+across*s,anchor+across*s+inward*.37,.055,timber)
	_mesh(st,masonry,self,"TierRetainingStone",true)
	_mesh(tops,paving,self,"TierStoneSeating",true)
	_mesh(snow_edges,pale,self,"TierWindpackedSnow",false)
	set_meta("clean_tier_segments",segment_count)
	# Rail only at the exterior edge; keep the entrance, checkpoint and
	# graded spiral unobstructed. Snow rims the upper masonry.
	for i in 64:
		var a:=TAU*float(i)/64.;var b:=TAU*float(i+1)/64.
		var p:=_seat(_ring(35.6,a,0.));var q:=_seat(_ring(35.6,b,0.))
		var m:Vector3=(p+q)*.5
		if not PLAN.seating_clear(Vector2(m.x,m.z)):continue
		if absf(p.y-q.y)>.95:continue
		var tang:Vector3=(q-p).slide(Vector3.UP).normalized()
		var axis:=Basis(Vector3.UP,atan2(tang.x,tang.z))
		_box(p+Vector3.UP*.47,Vector3(.42,.94,.42),masonry,true)
		_box(p+Vector3.UP*.99,Vector3(.48,.12,.48),pale)
		var beam:=Basis.looking_at((q-p).normalized(),Vector3.UP)
		_box(m+Vector3.UP*.45,Vector3(.22,.76,p.distance_to(q)+.035),masonry,true,beam)
		_box(m+Vector3.UP*.88,Vector3(.3,.1,p.distance_to(q)+.035),pale,false,beam)

func _paved_walks()->void:
	# Stone skin follows the actual exposed heightfield triangles. It
	# never replaces the native collision or straightens the winding lane.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge:=SurfaceTool.new();edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in [PLAN.approach(),PLAN.ramp(),PLAN.side_spur()]:
		var prior:Array=[]
		for i in line.size():
			var p:Vector3=line[i]
			var tangent:Vector3=(line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]).slide(Vector3.UP).normalized()
			var side:=Vector3(-tangent.z,0.,tangent.x)
			var width:=2.6
			if line==PLAN.approach():width=lerpf(.65,2.6,smoothstep(0.,5.,float(i)))
			if line==PLAN.ramp() and p.distance_to(PLAN.CENTER)<12.2:break
			var row:Array=[]
			for j in 13:
				var f:=lerpf(-width,width,float(j)/12.)
				var q:=_seat(p+side*f)+Vector3.UP*.07
				row.append(q)
			if not prior.is_empty():
				for j in 12:
					var dest:=edge if j in [0,11] else st
					_quad(dest,prior[j],row[j],row[j+1],prior[j+1])
			prior=row
	_mesh(st,paving,self,"RoundedStoneTread",false)
	_mesh(edge,trim_stone,self,"StoneCurbInlays",false)

func _spiral_retaining()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caps:=SurfaceTool.new();caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in [PLAN.ramp(),PLAN.side_spur()]:
		for i in line.size()-1:
			var p:Vector3=line[i];var q:Vector3=line[i+1]
			if p.distance_to(PLAN.CENTER)<12.4 or q.distance_to(PLAN.CENTER)<12.4:continue
			var tangent:Vector3=(q-p).slide(Vector3.UP).normalized()
			var side:=Vector3(-tangent.z,0.,tangent.x)
			for sign_:float in [-1.,1.]:
				var at:=_seat(p+side*sign_*3.12);var to:=_seat(q+side*sign_*3.12)
				var far_a:=_seat(p+side*sign_*4.48);var far_b:=_seat(q+side*sign_*4.48)
				var rise_a:=far_a.y-at.y;var rise_b:=far_b.y-to.y
				if minf(rise_a,rise_b)<.24:continue
				var hi:=at+Vector3.UP*minf(1.38,rise_a+.12)
				var hj:=to+Vector3.UP*minf(1.38,rise_b+.12)
				if sign_==1.:
					_quad(st,at-Vector3.UP*.1,to-Vector3.UP*.1,hj,hi)
				else:
					_quad(st,to-Vector3.UP*.1,at-Vector3.UP*.1,hi,hj)
				# A narrow stone coping on the intact snow shoulder.
				var outward:=side*sign_*.29
				if sign_==1.:_quad(caps,hi,hj,hj+outward,hi+outward)
				else:_quad(caps,hj,hi,hi+outward,hj+outward)
	_mesh(st,masonry,self,"SpiralRetainingStone",false)
	_mesh(caps,trim_stone,self,"SpiralStoneCoping",false)

func _arch_mountain()->void:
	# A whole eroded arch, with continuous bedded shoulders buried in the
	# existing north escarpment. Not a few perched boulders or a 2D card.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array=[]
	var left:=_seat(Vector3(-197.,0.,-663.));var right:=_seat(Vector3(-123.,0.,-662.))
	left.y-=8.;right.y-=8.
	var noise:=FastNoiseLite.new();noise.seed=218;noise.frequency=.16;noise.fractal_octaves=4
	const N:=84;const SIDES:=54
	for j in N+1:
		var t:=float(j)/N
		var a:=t*PI
		var center:=left.lerp(right,t)+Vector3(2.8*sin(a*2.),(sin(a)**.72)*57.0,-4.0*sin(a))
		var dx:=74.+2.8*TAU*cos(a*2.)
		var dy:=57.*PI*cos(a)*pow(maxf(.035,sin(a)),-.28)*.72+(right.y-left.y)
		var tangent:=Vector3(dx,dy,-4.*PI*cos(a)).normalized()
		var side:=tangent.cross(Vector3.BACK).normalized()
		var zaxis:=side.cross(tangent).normalized()
		var radius:=lerpf(11.6,8.2,sin(a))+2.1*sin(a*3.7)**2
		var line:=PackedVector3Array()
		for i in SIDES+1:
			var u:=TAU*float(i)/SIDES
			var ray:=side*cos(u)+zaxis*sin(u)*1.10
			var base:=center+ray*radius
			var large:=noise.get_noise_3d(base.x,base.y,base.z)
			var strata:=sin(base.y*.48+base.x*.13-base.z*.17+large*1.8)
			var fracture:=pow(absf(sin(u*9.+a*21.+large*1.6)),5.)
			var wave:=large*.27+sin(u*5.+a*11.)*.085+strata*.105-fracture*.085
			var rad:=radius*(1.+wave)
			var p:=center+ray*rad
			line.append(p)
		rows.append(line)
	for j in N:
		for i in SIDES:
			_quad(st,rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i])
	# Cap both buried ends so no hollow hole appears from remote cameras.
	for i in SIDES:
		_tri(st,left,rows[0][i+1],rows[0][i])
		_tri(st,right,rows[N][i],rows[N][i+1])
	arch=_mesh(st,rock,self,"ErodedSnowCrownMountain",true)
	arch.set_meta("buried_anchors",2)

func _roof(p:Vector3,w:float,d:float,rise:float,yaw:float,finish:String)->void:
	var roof:=Architecture.roof(w,d,rise,.66,.48,Mats.roof(finish))
	roof.position=p;roof.rotation.y=yaw;add_child(roof)
func _gate()->void:
	# Wide bridge-like red timber entry, leaving >7m unobstructed tread.
	var p:=_seat(PLAN.GATE)
	var yaw:=PI*.5;var axes:=Basis(Vector3.UP,yaw)
	for sign_:float in [-1.,1.]:
		var at:=_seat(p+axes*Vector3(sign_*5.5,0.,0.))
		_box(at+Vector3.UP*.35,Vector3(1.6,.70,1.6),masonry,true)
		var top:=p.y+5.3
		_box(Vector3(at.x,(top+at.y+.65)*.5,at.z),Vector3(.54,maxf(.75,top-at.y-.65),.54),red,true)
		_box(Vector3(at.x,top+.1,at.z),Vector3(.88,.48,.88),gold)
		_box(Vector3(at.x,top-.75,at.z),Vector3(.85,.19,.85),timber)
		_lantern(Vector3(at.x,top-.35,at.z)+axes*Vector3(0,0,.78))
	_box(p+Vector3.UP*5.3,Vector3(12.0,.45,1.15),timber,false,axes)
	_box(p+Vector3.UP*5.8,Vector3(10.1,.36,1.0),red,false,axes)
	_roof(p+Vector3.UP*6.05,12.1,2.5,1.8,yaw,"red")
	_roof(p+Vector3.UP*7.62,4.6,1.5,1.05,yaw,"gold")
	for face:float in [-1.,1.]:
		var plaque:=p+axes*Vector3(0,5.60,face*.82)
		_box(plaque,Vector3(6.25,1.08,.22),timber,false,axes)
		_box(plaque+axes*Vector3(0,.55,face*.04),Vector3(6.44,.10,.27),gold,false,axes)
		_box(plaque+axes*Vector3(0,-.55,face*.04),Vector3(6.44,.10,.27),gold,false,axes)
		var sign_:=_sign(plaque+axes*Vector3(0,0,face*.14),"PIT COLISEUM",.018)
		sign_.name="ColiseumGateLabel"+("Front" if face>0. else "Back")
		sign_.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		sign_.rotation.y=yaw+(PI if face<0. else 0.)
	# Two spectators' sheltered rim pavilions on separate rocky shoulders.
	for pair in [[Vector2(-184.,-616.),.52],[Vector2(-182.,-674.),2.5]]:
		var a:=_seat(Vector3(pair[0].x,0.,pair[0].y))
		var pavilion_yaw:float=pair[1];var basis:=Basis(Vector3.UP,pavilion_yaw)
		var deck:=a.y+.55
		for x:float in [-2.,2.]:
			for z:float in [-1.4,1.4]:
				var pin:=a+basis*Vector3(x,0,z);var land:float=terrain.land_face_y(pin.x,pin.z)
				var foot:=Vector3(pin.x,(land+deck)*.5,pin.z)
				if deck>land+.10:_box(foot,Vector3(.65,deck-land,.65),masonry,true,basis)
				_box(Vector3(pin.x,deck+1.65,pin.z),Vector3(.27,3.30,.27),red,true,basis)
				_lantern(Vector3(pin.x,deck+2.65,pin.z))
		_box(Vector3(a.x,deck-.14,a.z),Vector3(4.7,.28,3.4),timber,true,basis)
		_roof(Vector3(a.x,deck+3.4,a.z),4.7,3.4,1.4,pavilion_yaw,"green")
func _sign(pos:Vector3,text:String,pixels:=.014)->Label3D:
	var l:=Label3D.new();l.text=text;l.font_size=44;l.outline_size=9;l.modulate=Color("#f6d49a");l.pixel_size=pixels
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.position=pos;add_child(l);return l
func _lantern(at:Vector3)->void:
	var n:=HangingLantern.new().build(at,.64,false)
	add_child(n)

func _banner(p:Vector3,yaw:float,w:float,h:float,index:int)->void:
	var plane:=PlaneMesh.new();plane.orientation=PlaneMesh.FACE_Z;plane.size=Vector2(w,h)
	plane.subdivide_width=11;plane.subdivide_depth=23
	var mat:=ShaderMaterial.new();mat.shader=CLOTH
	mat.set_shader_parameter("cloth_tint",[Color("#a23b29"),Color("#c29637"),Color("#417a77"),Color("#703b52")][index%4])
	mat.set_shader_parameter("phase",float(index)*1.73)
	var item:=MeshInstance3D.new();item.name="WindPennant%d"%index;item.mesh=plane;item.material_override=mat
	item.position=p+Vector3.DOWN*h*.5;item.rotation.y=yaw;item.extra_cull_margin=.6
	add_child(item)
	var side:=Basis(Vector3.UP,yaw).x
	_beam(p-side*(w*.62),p+side*(w*.62),.105,timber)
	banner_count+=1
func _staff_and_banners()->void:
	# Dozens of individual woven pennants, staggered in color, length and
	# phase, tied to actual timber crossbars rather than floating in air.
	for i in 24:
		var a:=TAU*float(i)/24.+.12
		var p:=_seat(_ring(37.2,a,0.))
		if not PLAN.seating_clear(Vector2(p.x,p.z)):continue
		if p.x<-190. and p.z<-654.:continue # don't plant poles inside arch roots
		var height:=6.1+float(i%3)*.6
		_box(p+Vector3.UP*.23,Vector3(.55,.46,.55),masonry,true)
		_beam(p,p+Vector3.UP*height,.15,timber)
		_box(p+Vector3.UP*height,Vector3(.26,.18,.26),gold)
		_banner(p+Vector3.UP*(height-.2),a,2.0+float(i%2)*.28,3.65+float(i%3)*.36,i)
	for i in 12:
		var a:=TAU*float(i)/12.+.2
		var p:=_ring(16.3,a,PLAN.FLOOR_Y)
		if not PLAN.seating_clear(Vector2(p.x,p.z)):continue
		_beam(p,p+Vector3.UP*3.2,.14,timber)
		_banner(p+Vector3.UP*3.1,a,1.1,1.96,i+24)
		if i%2==0:_lantern(p+Vector3.UP*1.62+Vector3(sin(a),0,cos(a))*.42)

func _rim_foliage()->void:
	var mesh_info:Array=Terrain.kit_mesh("pines")
	if mesh_info.is_empty():return
	var transforms:Array[Transform3D]=[]
	var mesh:Mesh=mesh_info[0]
	var rng:=RandomNumberGenerator.new();rng.seed=641
	for i in 48:
		var a:=float(i)*TAU/48.+rng.randf_range(-.045,.045)
		var r:=rng.randf_range(39.3,43.2)
		var p:=_seat(_ring(r,a,0.))
		if not PLAN.seating_clear(Vector2(p.x,p.z)):continue
		if (p.x<-190. or p.x>-130.) and p.z<-651.:continue
		var lo:=p.y;var hi:=p.y
		for offset:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var y:float=terrain.land_face_y(p.x+offset.x,p.z+offset.y)
			lo=minf(lo,y);hi=maxf(hi,y)
		if hi-lo>1.4:continue
		var size:float=float(mesh_info[1])*rng.randf_range(4.5,7.3)
		p.y-=mesh.get_aabb().position.y*size+.05
		transforms.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*size),p))
	if transforms.is_empty():return
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var mmi:=MultiMeshInstance3D.new();mmi.name="RootedColiseumPines";mmi.multimesh=mm;add_child(mmi)
	set_meta("rooted_rim_pines",transforms.size())

func _arena_floor()->void:
	# Wide flat fighting circle, weathered stone inlaid markings do not
	# add a raised collision lip or cover the native dirt/snow surface.
	var disk:=SurfaceTool.new();disk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 128:
		var a:=TAU*float(i)/128.;var b:=TAU*float(i+1)/128.
		_tri(disk,PLAN.CENTER+Vector3.UP*.075,_ring(11.75,b,PLAN.FLOOR_Y+.075),_ring(11.75,a,PLAN.FLOOR_Y+.075))
	_mesh(disk,packed_floor,self,"CompactedFightFloor",false)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r:float in [3.4,10.1,11.55]:
		for i in 94:
			if r==15.1 and i%7==0:continue
			var a:=TAU*float(i)/94.;var b:=TAU*float(i+1)/94.
			_quad(st,_ring(r,a,PLAN.FLOOR_Y+.085),_ring(r,b,PLAN.FLOOR_Y+.085),_ring(r+.13,b,PLAN.FLOOR_Y+.085),_ring(r+.13,a,PLAN.FLOOR_Y+.085))
	_mesh(st,_stone_finish(Color("#b39a6b"),.54),self,"ArenaInlaidCircles",false)
	# Honeycomb championship crest, pale amber stone set into the dirt
	# rather than a raised object that alters contact or hides pickups.
	var crest:=SurfaceTool.new();crest.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell_radius:=.93
	for cell in 7:
		var cell_center:=PLAN.CENTER+Vector3.UP*.094
		if cell>0:
			var angle:=TAU*float(cell-1)/6.+PI/6.
			cell_center+=Vector3(sin(angle),0.,cos(angle))*cell_radius*sqrt(3.)
		for edge in 6:
			var a:=TAU*float(edge)/6.;var b:=TAU*float(edge+1)/6.
			var v:=Vector3(sin(a),0.,cos(a));var w:=Vector3(sin(b),0.,cos(b))
			_quad(crest,cell_center+v*(cell_radius-.115),cell_center+w*(cell_radius-.115),cell_center+w*cell_radius,cell_center+v*cell_radius)
	var honey_inlay:=_stone_finish(Color("#d1a353"),.44)
	honey_inlay.normal_scale=.30
	_mesh(crest,honey_inlay,self,"HoneycombChampionshipCrest",false)
	# Wooden gong frame outside the scoring circle, not across the entry.
	var p:=PLAN.GONG
	for sx:float in [-1.,1.]:
		_box(p+Vector3(sx*1.04,1.45,0),Vector3(.20,2.90,.24),red,true)
	_box(p+Vector3.UP*2.97,Vector3(2.6,.28,.25),timber)
	var gong:=MeshInstance3D.new();var drum:=CylinderMesh.new();drum.height=.14;drum.top_radius=.68;drum.bottom_radius=.68;drum.radial_segments=48
	gong.mesh=drum;gong.material_override=gold;gong.position=p+Vector3.UP*1.82;gong.rotation.x=PI*.5;add_child(gong)
	_sign(p+Vector3(0,3.42,0),"RING THE GONG  •  B / INTERACT",.015)
	_board=_sign(p+Vector3(0,4.18,0),"FRIENDLY SPARRING\n6 solid hits • no stakes",.017)

func _approach_wayfinding()->void:
	var route:=PLAN.approach()
	for i in range(6,route.size()-5,12):
		var p:Vector3=route[i]
		var v:Vector3=(route[i+1]-route[i-1]).slide(Vector3.UP).normalized()
		var side:=Vector3(-v.z,0.,v.x)
		var seat:=_seat(p+side*4.9)
		_beam(seat,seat+Vector3.UP*2.5,.15,timber)
		_lantern(seat+Vector3.UP*2.38+side*.45)
		if i%3==0:_banner(seat+Vector3.UP*2.45,atan2(v.x,v.z),.9,1.3,banner_count+50)
	# Sign at existing road toe, away from the patrol office.
	var a:=_seat(PLAN.APPROACH[1]+Vector3(4.4,0,0))
	_beam(a,a+Vector3.UP*2.1,.15,timber)
	_sign(a+Vector3.UP*2.02,"PIT COLISEUM  ↗",.015)

func is_contender(p:Node3D)->bool:
	return is_instance_valid(p) and contenders.has(p.get_instance_id()) and active_bout and p.global_position.distance_to(PLAN.CENTER)<17.3
func nearest_contender(at:Vector3)->Node3D:
	var best:Node3D=null;var d:=INF
	for p:Node3D in contenders.values():
		if not is_contender(p):continue
		var dist:=p.global_position.distance_to(at)
		if dist<d:best=p;d=dist
	return best
func _begin(p:Node3D)->void:
	if not active_bout:
		active_bout=true;_bout_time=clock+100.
		scores.clear()
		for def in [[Vector3(-166,109,-647),"ram","Red Sash",Color("#9c392e"),2.25],
			[Vector3(-154,109,-647),"cat_frantic","Blue Whisker",Color("#3b8588"),2.52],
			[Vector3(-160,109,-653),"badger","Golden Bristle",Color("#c49735"),1.96]]:
			var r:=SPARRER.new().build(self,def[0],def[1],def[2],def[3],def[4]);add_child(r);rivals.append(r)
	contenders[p.get_instance_id()]=p
	if not scores.has(p.get_instance_id()):scores[p.get_instance_id()]=0
	_update_board()
func score_hit(_r:Node3D,p:Node3D)->void:
	if not is_contender(p):return
	scores[p.get_instance_id()]=int(scores.get(p.get_instance_id(),0))+1
	_update_board()
	if rivals.all(func(n):return is_instance_valid(n) and n.life<=0):
		bouts_finished+=1
		_finish("VICTORY!  •  Friendly bout finished.")
func defender_strike(_r:Node3D,_p:Node3D)->void:
	returns+=1
func _update_board()->void:
	if not active_bout:return
	var total:=0
	for item:int in scores.values():total+=item
	_board.text="FRIENDLY SPARRING\n%d / 6 solid hits  •  %d players"%[total,contenders.size()]
func _finish(reason:String)->void:
	active_bout=false;contenders.clear()
	for rival in rivals:
		if is_instance_valid(rival):rival.queue_free()
	rivals.clear()
	_board.text=reason+"\nRing gong to try again."

func _physics_process(dt:float)->void:
	clock+=dt;_poll-=dt
	if _poll>0.:return
	_poll=.075
	var host:=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if not is_instance_valid(host):return
	var peer:=multiplayer.multiplayer_peer
	if host.guest or (peer!=null and not peer is OfflineMultiplayerPeer):
		if active_bout:_finish("Local practice is available offline.")
		return
	for slot in host.players:
		if slot.remote or slot.leaving or not is_instance_valid(slot.pet):continue
		var p=slot.pet
		var id:int=p.get_instance_id()
		if p.fainted:continue
		if p.global_position.distance_to(PLAN.GONG)<2.75:
			preload("res://scripts/ui/context_interaction_offers.gd").publish(p,self,"Leave sparring bout" if is_contender(p) else "Ring gong to spar","interact",2.75,PLAN.GONG)
		if p.global_position.distance_to(PLAN.GONG)<2.75 and p.power_t-p.last_interact_t<.18 and p.last_interact_t>float(_last_interaction.get(id,-99.)):
			_last_interaction[id]=p.last_interact_t
			if not is_contender(p):_begin(p)
			else:contenders.erase(id);_update_board()
	if active_bout:
		for id in contenders.keys():
			var p:Node3D=contenders[id]
			if not is_instance_valid(p) or p.fainted or p.global_position.distance_to(PLAN.CENTER)>17.3:contenders.erase(id)
		if contenders.is_empty() or clock>=_bout_time:_finish("Bout ended.  •  No penalties.")
