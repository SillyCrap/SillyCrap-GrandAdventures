extends RefCounted
## Region-stable placement. Cell seeds and fixed candidate lanes mean
## another region never reshuffles a previously accepted encounter.
const SIZE:=4.4
const FAMILIES:=[&"grass",&"gravel",&"rock",&"snow",&"tree",&"snow_bush"]
const FOOTPRINT:=[.48,.35,1.10,.88,2.20,.82]
const MIN_UP:=[.70,.58,.48,.78,.89,.76]

static func pocket(p:Vector2)->float:
	var a:=sin(p.x*.54-p.y*.39)*cos(p.y*.44+p.x*.27)
	var b:=sin(p.x*.22+p.y*.38)*cos(p.y*.15-p.x*.36)
	return clampf(.5+a*.27+b*.20,0.,1.)

static func plan(area:Rect2, seed_:int, sample:Callable, clear:Callable, maximum:int=300, shore:Callable=Callable())->Array[Dictionary]:
	var list:Array[Dictionary]=[]
	var trees:=PackedVector2Array()
	var rng:=RandomNumberGenerator.new()
	var lower:Vector2i=Vector2i((area.position/SIZE).floor())
	var upper:Vector2i=Vector2i((area.end/SIZE).ceil())
	for v in range(lower.y,upper.y):
		for u in range(lower.x,upper.x):
			var cell:=Vector2(u,v)*SIZE
			var patch:=pocket(cell+Vector2.ONE*SIZE*.5)
			rng.seed=absi(seed_+u*92837111+v*689287499)
			# Fixed, stateless cells and a smooth cross-cell mix. The first
			# two lanes are the rare large forms; later lanes fill between.
			for lane in 15:
				var p:=cell+Vector2(rng.randf(),rng.randf())*SIZE
				var q:=rng.randf()
				var yaw:=rng.randf()*TAU
				var vary:=rng.randf()
				var bias:=pocket(p)
				if not area.has_point(p):continue
				var wet_edge:=bool(shore.call(p)) if shore.is_valid() else false
				if lane>=10 and not wet_edge:continue
				var surface: Vector2=sample.call(p)
				if not surface.is_finite():continue
				var kind:=0
				if lane==0:
					kind=4 if q<.32 and patch<.66 else 2
				elif lane==1:
					kind=3 if bias<.49 else 2
				elif lane==2 and (wet_edge or q<.35):
					kind=5
				elif bias<.42:
					kind=3 if q<.22 else 0
				else:
					kind=1 if q<.40 else 0
				if kind==0 and q>.74+.19*patch+(.09 if wet_edge else .0):continue
				if kind==2 and surface.y>.91 and q>.56:continue
				if kind==3 and q>.54:continue
				if surface.y<MIN_UP[kind] or not bool(clear.call(p,FOOTPRINT[kind])):continue
				if kind==4:
					var close:=false
					for other:Vector2 in trees:
						if p.distance_squared_to(other)<21.:close=true;break
					if close:continue
					trees.append(p)
				list.append({"family":FAMILIES[kind],"at":Vector3(p.x,surface.x,p.y),
					"yaw":yaw,"size":vary,"pocket":bias})
				if list.size()>=maximum:return list
	return list
