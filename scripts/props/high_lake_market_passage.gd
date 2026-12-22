extends Node3D
## Public lantern passage cut into the end of the cliffside market shelf.
## Native terrain uses the same bore centerline as this stone lining and floor.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const BORE:=preload("res://scripts/jade_bores.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const MATS:=preload("res://scripts/mats.gd")
const WIDTH:=1.66
const OVERHEAD:=2.96
const SIDES:=12

func build(terrain) -> Node3D:
	name="HighLakeMarketPedestrianPassage"
	var line:PackedVector3Array=BORE.line(PLAN.PASSAGE)
	var traveller:=PAINT.new()
	var lining:=PAINT.new()
	var lamps:=PAINT.new()
	var solids:=PackedVector3Array()
	var road:=PackedVector3Array()
	var before:=PackedVector3Array()
	var before_center:=Vector3.ZERO
	var old_side:=Vector3.ZERO
	var jacket_before:=PackedVector3Array()
	var geology:=PAINT.new()
	for i in line.size():
		var p:Vector3=line[i]
		var front:Vector3=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).slide(Vector3.UP).normalized()
		var side:=front.cross(Vector3.UP)
		var ring:=_arch(p,side)
		var step_floor:=p
		# Bury the high stone lip through the threshold. A capsule can hit
		# the edge of a 5 cm coplanar strip if the surrounding tread is lower.
		step_floor.y-=.105*(1.-smoothstep(.0,1.9,p.distance_to(line[-1])))
		# The low adit takes its outer roof and jambs into the real slope.
		# This is a visual geology skin behind the fit stone, not more collision.
		if p.distance_to(line[0])<8.0:
			var coat:=_approach_skin(terrain,p,side,p.distance_to(line[0]))
			if not jacket_before.is_empty():
				for j in range(coat.size()-1):
					var hue:=Color("#8f8c83").lightened(.04*sin(i*1.7+j*.63))
					geology.quad(jacket_before[j],coat[j],coat[j+1],jacket_before[j+1],hue)
					geology.quad(jacket_before[j+1],coat[j+1],coat[j],jacket_before[j],hue)
			jacket_before=coat
		if i>0:
			var lo:=before_center-old_side*WIDTH
			var hi:=before_center+old_side*WIDTH
			var next_lo:=step_floor-side*WIDTH
			var next_hi:=step_floor+side*WIDTH
			if (next_lo-lo).cross(hi-lo).y<0.:
				lo=before_center+old_side*WIDTH;hi=before_center-old_side*WIDTH
				next_lo=step_floor+side*WIDTH;next_hi=step_floor-side*WIDTH
			road.append_array([lo,hi,next_lo,hi,next_hi,next_lo])
			traveller.quad(lo,hi,next_hi,next_lo,Color("#827b6a").lightened(.036*sin(i*1.27)))
			for j in SIDES:
				var shade:=Color("#6d6557").lightened(.045*sin(i*1.61+j*.82))
				lining.quad(before[j],ring[j],ring[j+1],before[j+1],shade)
				solids.append_array([before[j],ring[j],ring[j+1],before[j],ring[j+1],before[j+1]])
		if i==0 or i==line.size()-1:
			var outward:Vector3=front*(-1. if i==0 else 1.)
			for j in SIDES:
				var a:=ring[j]
				var b:=ring[j+1]
				var a2:=p+(a-p)*1.126+outward*.10
				var b2:=p+(b-p)*1.126+outward*.10
				lining.quad(a,b,b2,a2,Color("#8b7f69").lightened(sin(j*3.4)*.10))
			# Small proud capstones and inset warm paper, facing the path.
			for wall:float in [-1.,1.]:
				var pier:=p+side*wall*1.76+Vector3.UP*.72
				lining.box(pier,Vector3(.37,1.42,.45),Color("#81755f"),Basis.looking_at(front))
		if i==2 or i%7==0 or i==line.size()-2:
			var side_sign:float=1. if floori(float(i)/7.)%2==0 else -1.
			var pos:=p+side*(1.37*side_sign)+Vector3.UP*1.47
			lining.box(pos,Vector3(.16,.32,.24),Color("#4d3827"))
			lamps.box(pos-side*(side_sign*.08),Vector3(.12,.20,.16),Color("#f1b25d"))
		if i in [floori(line.size()*.27),floori(line.size()*.53),floori(line.size()*.75)]:
			var spill:=OmniLight3D.new()
			spill.name="QuietLanternSpill"
			spill.position=p+Vector3.UP*1.95
			spill.light_color=Color("#ffc78a")
			spill.light_energy=.70
			spill.omni_range=5.1
			spill.omni_attenuation=1.48
			spill.shadow_enabled=false
			add_child(spill)
		before=ring
		before_center=step_floor
		old_side=side
	geology.install(self,"BeddedMarketAditShoulders",
		MATS.snowy(MATS.stone_texture(),.52,.34,Color("#a8a396"),false,.93,1.06),true)
	traveller.install(self,"LanternPassagePaving",MATS.snowy(MATS.stone_texture(),.68,.30,Color("#b2a58d"),true,.86,1.1),true)
	lining.install(self,"HewnMarketPassageLining",MATS.snowy(MATS.stone_texture(),.58,.30,Color("#9c8e79"),true,.89,1.0),true)
	lamps.install(self,"MarketPassageLanterns",MATS.lantern_paper(),false)
	_collision("WalkableMarketPassageFloor",road,false)
	_collision("MarketPassageVault",solids,true)
	_surface_link(terrain)
	set_meta("market_passage_samples",line.size())
	return self

func _surface_link(terrain)->void:
	# Carry the public path around the upper mouth with real masonry
	# where the steep mountain triangles cannot retain a level tread.
	var line:PackedVector3Array=BORE.line(LAND.NORTH_PATH.slice(3,8))
	var paint:=PAINT.new()
	var slope:=PackedVector3Array()
	var prev:=PackedVector3Array()
	var feet:=PackedVector3Array()
	for i in line.size():
		var p:=line[i]
		var length:=float(line.size()-1)
		var axis:=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).slide(Vector3.UP).normalized()
		var side:=axis.cross(Vector3.UP)
		var top:=PackedVector3Array()
		var toe:=PackedVector3Array()
		for sign_:float in [-1.,1.]:
			var q:=p+side*sign_*1.68
			var h:float=terrain.land_face_y(q.x,q.z)
			var feather:=smoothstep(0.,4.,float(i))*(1.-smoothstep(length-4.,length,float(i)))
			q.y=lerpf(h+.018,p.y+.026,feather)
			top.append(q)
			toe.append(Vector3(q.x,minf(h-.16,q.y-.23),q.z))
		if i>0:
			# Leave the upper adit's actual ground-level mouth free of any
			# overlapping facade tread. Otherwise its back wall catches
			# characters returning downhill into the passage.
			var portal:Vector3=PLAN.PASSAGE[-1]
			var position_mid:Vector3=(prev[0]+prev[1]+top[0]+top[1])*.25
			var doorway:=position_mid.slide(Vector3.UP).distance_to(portal.slide(Vector3.UP))<3.25
			if doorway:
				prev=top
				feet=toe
				continue
			paint.quad(prev[0],prev[1],top[1],top[0],Color("#aaa394"))
			if (top[0]-prev[0]).cross(prev[1]-prev[0]).y>0.:
				slope.append_array([prev[0],prev[1],top[0],prev[1],top[1],top[0]])
			else:
				slope.append_array([prev[1],prev[0],top[1],prev[0],top[0],top[1]])
			for j in 2:
				paint.quad(prev[j],top[j],toe[j],feet[j],Color("#8d8a83"))
		prev=top
		feet=toe
	paint.install(self,"BeddedStoneUpperRoad",MATS.snowy(MATS.stone_texture(),.49,.39,Color("#9c978a"),true,.89,1.18),true)
	_collision("UpperRoadTread",slope,false)

func _approach_skin(terrain,p:Vector3,side:Vector3,distance:float)->PackedVector3Array:
	var shape:=PackedVector3Array()
	# Flare the outer skirt into actual soil, but preserve the arch opening
	# and leave every part of this surface outside the walkable envelope.
	var width:=lerpf(3.1,4.35,smoothstep(0.,5.2,distance))
	var embed:=smoothstep(5.9,7.75,distance)
	for j in 15:
		var u:float=float(j)/14.
		var theta:=PI*u
		var s:float=cos(theta)
		var x:float=signf(s)*pow(absf(s),.52)*width
		var arched:float=pow(sin(theta),.74)*(3.38+.18*sin(distance*.83))
		var v:=p+side*x
		var earth:float=terrain.land_face_y(v.x,v.z)
		var bedding:float=smoothstep(.60,1.0,absf(s))
		var base:=p.y+arched-.09
		v.y=lerpf(lerpf(base,earth-.06,bedding),earth-.09,embed)
		if j==0 or j==14:v.y=minf(v.y,earth-.075)
		shape.append(v)
	return shape

func _arch(center:Vector3,side:Vector3)->PackedVector3Array:
	var ring:=PackedVector3Array()
	for j in SIDES+1:
		var a:=float(j)*PI/SIDES
		# Nearly vertical lower jambs leave room beside the uphill stone ramp.
		var y:=pow(sin(a),.65)*OVERHEAD
		var x:=signf(cos(a))*pow(absf(cos(a)),.62)*WIDTH
		ring.append(center+side*x+Vector3.UP*y)
	return ring

func _collision(label:String,faces:PackedVector3Array,two_sided:bool)->void:
	var body:=StaticBody3D.new()
	body.name=label
	var hit:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=two_sided
	shape.set_faces(faces)
	hit.shape=shape
	body.add_child(hit)
	add_child(body)
