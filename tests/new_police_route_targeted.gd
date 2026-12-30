extends SceneTree
var space:PhysicsDirectSpaceState3D
func _initialize()->void:run.call_deferred()
const SADDLE = preload("res://scripts/world/saddle_land.gd")
const CITY = preload("res://scripts/world/city_land.gd")

func capsule(line:Array, radius:float)->PackedVector3Array:
	var pts:=PackedVector3Array()
	for i in line.size():
		var p:Vector3=line[i]
		var t:Vector3=line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		t.y=0; t=t.normalized()
		pts.append(p+Vector3.UP.cross(t)*radius)
	var end:Vector3=line.back(); var d:Vector3=end-line[-2]; d.y=0;d=d.normalized()
	for j in range(1,13):
		var a:=PI*float(j)/12.;pts.append(end+radius*(Vector3.UP.cross(d)*cos(a)+d*sin(a)))
	for i in range(line.size()-2,-1,-1):
		var p:Vector3=line[i];var t:Vector3=line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		t.y=0;t=t.normalized();pts.append(p-Vector3.UP.cross(t)*radius)
	var start:Vector3=line[0];d=line[1]-start;d.y=0;d=d.normalized()
	for j in range(1,12):
		var a:=PI*float(j)/12.;pts.append(start-radius*(Vector3.UP.cross(d)*cos(a)+d*sin(a)))
	var dense:=PackedVector3Array()
	for i in pts.size():
		var a:Vector3=pts[i];var b:Vector3=pts[(i+1)%pts.size()];var n:=maxi(1,ceili(a.distance_to(b)/.4))
		for j in n:dense.append(a.lerp(b,float(j)/n))
	return dense

func ground(p:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.15,p-Vector3.UP*1.55,1);q.collide_with_bodies=true;q.collide_with_areas=false
	return space.intersect_ray(q)

func survey(line:Array,r:float)->Dictionary:
	var pts:=capsule(line,r);var grades:=0.;var bads:=0;var first:Dictionary={}
	for i in pts.size():
		var p:=pts[i];var dir:Vector3=pts[(i+1)%pts.size()]-pts[posmod(i-1,pts.size())];dir.y=0;dir=dir.normalized()
		var side:=Vector3.UP.cross(dir);var mid:=ground(p);var why:=""
		if mid.is_empty():why="no floor"
		elif mid.normal.y<.94:why="steep middle"
		else:
			var base:Vector3=mid.position
			for d in [dir*1.12+side*.63,dir*1.12-side*.63,-dir*1.12+side*.63,-dir*1.12-side*.63,dir*.72,-dir*.72]:
				var h:=ground(p+d)
				if h.is_empty():why="no wheel/hoof";break
				var dy:float=absf(h.position.y-base.y)
				grades=maxf(grades,dy/d.length())
				if dy>.38 or h.normal.y<.93:why="uneven wheel/hoof";break
			if why=="":
				var box:=BoxShape3D.new();box.size=Vector3(1.24,1.39,2.24)
				var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;var n:Vector3=mid.normal;var f:Vector3=(dir-n*dir.dot(n)).normalized();var right:Vector3=n.cross(f).normalized()
				q.transform=Transform3D(Basis(right,n,f),base+n*.91);q.collision_mask=1;q.collide_with_areas=false
				for hit in space.intersect_shape(q,12):
					if hit.collider is StaticBody3D:why="blocked "+str(hit.collider.get_path());break
		if why!="":
			bads+=1
			if first.is_empty():first={"at":str(p),"why":why}
			return {"bad":bads,"first":first}
	return {"start":str(line[0]),"end":str(line.back()),"r":r,"samples":pts.size(),"bad":bads,"grade":grades,"first":first}


func shift(line:Array,a:float,b:float,offset:float)->Array:
	var out:Array=[]
	var steps:=maxi(2,ceili((b-a)*4.))
	for j in range(steps+1):
		var f:=lerpf(a,b,float(j)/steps);var idx:=clampi(floori(f),0,line.size()-2)
		var p:Vector3=line[idx].lerp(line[idx+1],f-idx)
		var d:Vector3=line[idx+1]-line[idx];d.y=0;d=d.normalized()
		out.append(p+Vector3.UP.cross(d)*offset)
	return out

func targeted(line:Array,region:String,pairs:Array)->void:
	var tries:=0
	for pair in pairs:
		for offset in [0.,-.35,.35,-.6,.6,-.82,.82]:
			for rad in [1.15,1.30,1.45]:
				var shifted:=shift(line,pair[0],pair[1],offset)
				var result:=survey(shifted,rad);tries+=1
				if result.bad==0:
					var coords:Array=[]
					for p:Vector3 in shifted:coords.append([p.x,p.y,p.z])
					print("CLEAR ROAD ",region," ",JSON.stringify({"pair":pair,"radius":rad,"offset":offset,"points":coords,"samples":result.samples,"grade":result.grade,"tries":tries}));return
	print("NO CLEAR ROAD ",region," tried ",tries)

func run()->void:
	var world:=Node3D.new();world.name="ActualPatrolGeometry";root.add_child(world)
	var saddle=load("res://scripts/world/saddle_place.gd").new().build(null,true)
	world.add_child(saddle);print("SADDLE AUTHENTIC BUILDER ",saddle.land.name)
	for i in 4:await physics_frame
	space=world.get_world_3d().direct_space_state
	targeted(SADDLE.ROAD,"saddle",[[4.3,7.4],[4.3,7.0],[4.4,6.8],[4.6,6.7],[5.3,7.4],[5.5,7.1],[5.7,7.0],[5.7,6.8],[4.2,5.8],[4.4,5.7],[4.6,5.7],[5.5,6.6],[6.1,7.2],[6.2,7.45],[8.5,9.5]])
	var city=load("res://scripts/world/city_place.gd").new().build(null,true)
	world.add_child(city);print("CITY AUTHENTIC BUILDER ",city.land.name)
	for i in 4:await physics_frame
	targeted(CITY.MAIN,"city",[[1,6],[1,5.7],[1,4.8],[1,4],[2.5,6],[2.5,5.6],[3,6],[3,5.7],[3,5.3],[3,5],[3.15,5.3],[3.2,5],[1.1,1.9]])
	quit()
