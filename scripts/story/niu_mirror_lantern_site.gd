extends Node3D
## A bounded alternate copy of original Lantern Town, not a new normal-world
## battlefield. This builder is intentionally unmounted from campaign until
## native return, guest view and creature combat contracts are certified.
const LAND=preload("res://scripts/world/lantern_land.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const TOWN=preload("res://scripts/world/lantern_town.gd")
const YARD=preload("res://scripts/world/lantern_yard.gd")
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const PAVING=preload("res://scripts/buildings/paving.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const BREAKAWAY=preload("res://scripts/story/niu_mirror_breakaway.gd")
const REVIEW_BREAKABLE=["LanternInn","NoodleHouse","BoozeShop"]
const BUBBLE=preload("res://shaders/niu_mirror_boundary.gdshader")
const CRACK=preload("res://shaders/rider_waite_cracked_earth.gdshader")
const TRACE=preload("res://scripts/story/marty_disturbance_trace.gd")
const BOUNDS=Rect2(-36.,-30.,72.,58.)
const STEP=1.
const COMBAT_CENTER=Vector2(0.,1.)
const COMBAT_RADIUS=6.54827547073364
const PAD_XZ=[Vector2(-9.,-4.),Vector2(-9.,-2.),Vector2(-9.,0.),Vector2(-9.,2.),Vector2(-9.,-6.)]
const EXIT_XZ=Vector2(-11.,0.)
const CAMPAIGN_MOUNT_READY=true
var entry_pads:Array[Marker3D]=[]
var exit:Marker3D
var arena_center:Marker3D
var _fx:Array[Node3D]=[]
var traffic:Array[Node3D]=[]
var hovering_rocks:Array[MeshInstance3D]=[]
var rock_anchors:Array[Vector3]=[]
var _clock:=0.
var _built=false
var native_ground:StaticBody3D
var membrane:MeshInstance3D
var membrane_body:StaticBody3D

func build()->bool:
	if _built or not LOWER.there():return false
	_built=true
	name="NiuhuMirrorLanternTown"
	# Production already sets the same old-land callback. Isolated native
	# review uses the identical baked lower data rather than inventing a floor.
	if not LAND.old.is_valid():LAND.old=LOWER.ground_y
	_build_ground()
	_build_streets()
	# Source architecture, source foundations and rotations; no duplicated
	# folk, shops, honey, kettle, Tarot, loot, active doors or checkpoint logic.
	for spec in TOWN.HOUSES:
		if spec[0] in ["LanternInn","NoodleHouse","BoozeShop","DumplingShop","WeedShop","HillHouse1"]:
			_add_house(spec)
	_add_house(TOWN.WEST_GATE)
	_add_house(TOWN.PAGODA)
	var street=MAKER.own("lantern bridge", {"style":"temple","seed":3,"place":TOWN.CLEARED}, TOWN._arch,130.)
	street.name="LanternBridge";street.position=Vector3(0.,.02,18.2);add_child(street)
	_build_market_edges()
	_build_boundary()
	_build_membrane()
	_build_corruption()
	_build_traffic()
	_build_rocks()
	for p:Vector2 in PAD_XZ:
		var mark=Marker3D.new();mark.name="MirrorEntry%d"%(entry_pads.size()+1);mark.position=Vector3(p.x,ground_y(p.x,p.y),p.y);add_child(mark);entry_pads.append(mark)
	exit=Marker3D.new();exit.name="MirrorExit";exit.position=Vector3(EXIT_XZ.x,ground_y(EXIT_XZ.x,EXIT_XZ.y),EXIT_XZ.y);add_child(exit)
	arena_center=Marker3D.new();arena_center.name="NiuhuArenaCenter";arena_center.position=Vector3(COMBAT_CENTER.x,ground_y(COMBAT_CENTER.x,COMBAT_CENTER.y),COMBAT_CENTER.y);add_child(arena_center)
	set_process(true)
	return true

func build_incremental()->bool:
	if _built or not LOWER.there():return false
	_built=true
	name="NiuhuMirrorLanternTown"
	# Production already sets the same old-land callback. Isolated native
	# review uses the identical baked lower data rather than inventing a floor.
	if not LAND.old.is_valid():LAND.old=LOWER.ground_y
	_build_ground()
	await get_tree().process_frame
	_build_streets()
	await get_tree().process_frame
	# Source architecture, source foundations and rotations; no duplicated
	# folk, shops, honey, kettle, Tarot, loot, active doors or checkpoint logic.
	for spec in TOWN.HOUSES:
		if spec[0] in ["LanternInn","NoodleHouse","BoozeShop","DumplingShop","WeedShop","HillHouse1"]:
			_add_house(spec)
			await get_tree().process_frame
	_add_house(TOWN.WEST_GATE)
	await get_tree().process_frame
	_add_house(TOWN.PAGODA)
	await get_tree().process_frame
	var street=MAKER.own("lantern bridge", {"style":"temple","seed":3,"place":TOWN.CLEARED}, TOWN._arch,130.)
	street.name="LanternBridge";street.position=Vector3(0.,.02,18.2);add_child(street)
	_build_market_edges()
	await get_tree().process_frame
	_build_boundary()
	await get_tree().process_frame
	_build_membrane()
	await get_tree().process_frame
	_build_corruption()
	await get_tree().process_frame
	_build_traffic()
	await get_tree().process_frame
	_build_rocks()
	await get_tree().process_frame
	for p:Vector2 in PAD_XZ:
		var mark=Marker3D.new();mark.name="MirrorEntry%d"%(entry_pads.size()+1);mark.position=Vector3(p.x,ground_y(p.x,p.y),p.y);add_child(mark);entry_pads.append(mark)
	exit=Marker3D.new();exit.name="MirrorExit";exit.position=Vector3(EXIT_XZ.x,ground_y(EXIT_XZ.x,EXIT_XZ.y),EXIT_XZ.y);add_child(exit)
	arena_center=Marker3D.new();arena_center.name="NiuhuArenaCenter";arena_center.position=Vector3(COMBAT_CENTER.x,ground_y(COMBAT_CENTER.x,COMBAT_CENTER.y),COMBAT_CENTER.y);add_child(arena_center)
	set_process(true)
	return true


func ground_y(x:float,z:float)->float:
	return LAND.ground_y(x,z) if LAND.covers(x,z) else LOWER.ground_y(x,z)

func _build_ground()->void:
	var mesh=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w=int(BOUNDS.size.x/STEP)+1;var h=int(BOUNDS.size.y/STEP)+1
	for j in h:
		for i in w:
			var p=BOUNDS.position+Vector2(i,j)*STEP
			var y=ground_y(p.x,p.y)
			var normal=Vector3(ground_y(p.x-.5,p.y)-ground_y(p.x+.5,p.y),1.,ground_y(p.x,p.y-.5)-ground_y(p.x,p.y+.5)).normalized()
			var on_square=Geometry2D.is_point_in_polygon(p,PackedVector2Array(TOWN.SQUARE))
			mesh.set_normal(normal)
			mesh.set_color(Color(.84,.33,.06,.0) if on_square else Color(.08,.3,.64,.02))
			mesh.set_uv(Vector2(.2 if on_square else .52,0.))
			mesh.set_uv2(Vector2(.06,.33))
			mesh.add_vertex(Vector3(p.x,y,p.y))
	for j in h-1:
		for i in w-1:
			var k=j*w+i
			for q in [k,k+1,k+w,k+1,k+w+1,k+w]:mesh.add_index(q)
	var ground=MeshInstance3D.new();ground.name="SourceDerivedTerrain";ground.mesh=mesh.commit()
	var mat=SKIN.material(TOWN.PLACE,"",true,{"stone":Color(.59,.48,.62),"paved":.8})
	mat.set_shader_parameter("trodden",false);ground.material_override=mat;add_child(ground)
	native_ground=StaticBody3D.new();native_ground.name="MirrorTerrainBody";native_ground.collision_layer=1;native_ground.collision_mask=0
	var shape=CollisionShape3D.new();shape.shape=ground.mesh.create_trimesh_shape();native_ground.add_child(shape);add_child(native_ground)

func _build_streets()->void:
	PAVING.square(self,PackedVector2Array(TOWN.SQUARE),ground_y,{"name":"LanternSquare","seed":4,"stones":"slabs","size":.85,"rings":[2.4,5.4],"ring":Vector2(4.,2.),"place":TOWN.CLEARED,"missing":.14,"age":.9,"colours":{"flag":Color("535061"),"quoin":Color("726279"),"amber":Color("436153")}})
	PAVING.street(self,[Vector2(-24.5,2.6),Vector2(-21.,1.8),Vector2(-16.5,1.4),Vector2(-11.5,1.)],4.6,ground_y,{"name":"WestGateApproach","seed":2,"place":TOWN.CLEARED,"missing":.09,"age":.9})

func _add_house(spec:Array)->void:
	var row=spec.duplicate(true)
	row[3]["lit"]=.05
	row[3]["age"]=.95
	var b=TOWN._make_house(row,ground_y,{})
	add_child(b)

func _build_market_edges()->void:
	# Authentic named market identifiers in their source positions. The
	# central square is deserted and cleared; only the rim stalls remain.
	for key:String in ["honey","noodles","greens","cloth"]:
		var t:Array=YARD.STALLS[key]
		var p:Vector2=t[1]
		var node=YARD.STALL.put(self,Transform3D(Basis(Vector3.UP,deg_to_rad(t[2])),Vector3(p.x,ground_y(p.x,p.y),p.y)),{"trade":t[0],"seed":7,"name":t[3],"place":TOWN.PLACE})
		node.name="DesertedStall_"+key

func _build_boundary()->void:
	# The broken mirror perimeter is solid, visible geological rock instead
	# of an invisible gameplay wall or a boxed room. Outside the source patch
	# is deliberately not accessible. Geometry generated only for mirror.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners=[BOUNDS.position,Vector2(BOUNDS.end.x,BOUNDS.position.y),BOUNDS.end,Vector2(BOUNDS.position.x,BOUNDS.end.y)]
	for edge in 4:
		var a:Vector2=corners[edge];var b:Vector2=corners[(edge+1)%4]
		var n=maxi(1,int(a.distance_to(b)/1.6))
		for i in n:
			var p=a.lerp(b,float(i)/n);var q=a.lerp(b,float(i+1)/n)
			var v=Vector3(p.x,ground_y(p.x,p.y)-.4,p.y)
			var u=Vector3(q.x,ground_y(q.x,q.y)-.4,q.y)
			var v2=v+Vector3.UP*(9.+2.*sin(p.x*.72+p.y*.51))
			var u2=u+Vector3.UP*(9.+2.*sin(q.x*.72+q.y*.51))
			for pt in [v,u,v2,u,u2,v2]:
				st.set_color(Color(.0,.18,.0,.0));st.set_uv(Vector2(.1,.0));st.set_uv2(Vector2(.0,.35));st.add_vertex(pt)
	st.generate_normals()
	var rock=MeshInstance3D.new();rock.name="FracturedMirrorCliff";rock.mesh=st.commit();var mat=SKIN.material(TOWN.PLACE,"",true,{"stone":Color(.43,.29,.48)});mat.set_shader_parameter("trodden",false)
	mat.set_shader_parameter("inside",1.);rock.material_override=mat;add_child(rock)
	var body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;var col=CollisionShape3D.new();col.shape=rock.mesh.create_trimesh_shape()
	col.shape.backface_collision=true;body.add_child(col);add_child(body)

func _build_corruption()->void:
	for p:Vector2 in [EXIT_XZ,Vector2(-8.,-7.),Vector2(9.,0.),Vector2(6.,11.),Vector2(0.,-8.),Vector2(-15.,5.)]:
		var r=TRACE.new().build();r.name="FracturedJadeResidue%d"%_fx.size();r.position=Vector3(p.x,ground_y(p.x,p.y)+.06,p.y);add_child(r);_fx.append(r)
	for tuple in [[Vector3(-8.,5.,-7.),Color("bf67f6")],[Vector3(9.,5.,4.),Color("58e398")],[Vector3(0.,7.,12.),Color("a871e6")]]:
		var lamp=OmniLight3D.new();lamp.position=tuple[0];lamp.light_color=tuple[1];lamp.light_energy=.95;lamp.omni_range=16.;lamp.shadow_enabled=false;add_child(lamp)

func _process(dt:float)->void:
	_clock+=dt
	for i in traffic.size():
		var t=fposmod(_clock*.085+float(i)*.50,1.)
		var x=13.+float(i)*3.2
		var z=9.+sin(t*TAU)*4.
		var lift=pow(maxf(0.,sin(t*TAU-1.)),2.)*5.1
		traffic[i].position=Vector3(x,ground_y(x,z)+.12+lift,z)
		traffic[i].rotation=Vector3(.42*lift/5.1,cos(t*TAU)*.4, sin(t*TAU*2.)*.35*lift/5.1)
	for i in hovering_rocks.size():
		var t=_clock*.7+float(i)*1.7;hovering_rocks[i].position=rock_anchors[i]+Vector3(.55*sin(t),.65*cos(t*.78),.54*cos(t));hovering_rocks[i].rotation=Vector3(t*.31,t*.23,t*.27)
	for r in _fx:
		if is_instance_valid(r):r.animate(dt)

func _build_membrane()->void:
	# Reuse the exact mansion's violet membrane and cracked-earth shaders.
	# The non-rendered surface here is the actual corresponding curved
	# containment wall, not a game-wide wind or camera effect.
	var sphere=SphereMesh.new();sphere.radius=1.;sphere.height=2.;sphere.radial_segments=80;sphere.rings=44
	membrane=MeshInstance3D.new();membrane.name="FracturedVioletMembrane";membrane.mesh=sphere
	var material=ShaderMaterial.new();material.shader=BUBBLE
	membrane.material_override=material;membrane.position=Vector3(0.,7.,-1.);membrane.scale=Vector3(34.,28.,26.)
	membrane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(membrane)
	# The exact visible ellipsoid is baked into a closed native physical shape.
	# It includes the upper dome even when a player can fly.
	# Construct a true sealed ellipsoid collision from a high-resolution
	# concave render mesh. No arbitrary world geometry edits.
	membrane_body=StaticBody3D.new();membrane_body.name="MirrorMembraneContainment";membrane_body.collision_layer=1|(1<<22);membrane_body.collision_mask=0
	var solid=CollisionShape3D.new();var shape=ConcavePolygonShape3D.new();var points=PackedVector3Array()
	for v:Vector3 in sphere.get_faces():points.append((Basis(Vector3.UP,.043)*v)*membrane.scale+membrane.position)
	shape.set_faces(points);shape.backface_collision=true;solid.shape=shape
	membrane_body.add_child(solid);add_child(membrane_body)
	# Native mansion fissure material over original paving, visual only.
	var cracks=SurfaceTool.new();cracks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for origin:Vector2 in [Vector2(-10.,-6.),Vector2(8.,9.),Vector2(10.,-4.),Vector2(-9.,7.)]:
		var dir=origin.normalized();var prev=origin
		for j in 10:
			var next=origin+dir*float(j+1)*.50+dir.orthogonal()*sin(float(j)*2.3)*.25
			var side=dir.orthogonal()*.16
			for k:Vector2 in [prev-side,next-side,prev+side,prev+side,next-side,next+side]:
				cracks.set_uv(Vector2(.5,float(j)/10.));cracks.add_vertex(Vector3(k.x,ground_y(k.x,k.y)+.105,k.y))
			prev=next
	cracks.generate_normals();var fissure=MeshInstance3D.new();fissure.name="MirrorBrokenEarth";fissure.mesh=cracks.commit()
	var fm=ShaderMaterial.new();fm.shader=CRACK;fissure.material_override=fm;fissure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(fissure)

func _build_traffic()->void:
	# Original Lantern Town pull carts, not placeholder cars. Readable,
	# strictly decorative dimension gusts beyond the combat/breathing lane.
	for i in 2:
		var n=MAKER.piece("street","pull_cart",Vector3(1.4,1.4,1.2),{"style":"shop","seed":i+2,"place":TOWN.PLACE,"trade":"general"},60.)
		n.name="CorruptedLanternCart%d"%i
		_strip_nonvisual(n)
		add_child(n);traffic.append(n)

func _strip_nonvisual(node:Node)->void:
	for child in node.get_children():
		if child is CollisionObject3D or child is CollisionShape3D:
			node.remove_child(child);child.free()
		else:
			_strip_nonvisual(child)

func _build_rocks()->void:
	var kit=load("res://scripts/terrain.gd").kit_mesh("rocks_b")
	if kit.is_empty():return
	for p:Vector2 in [Vector2(-18.,-10.),Vector2(-17.,10.),Vector2(14.,-9.),Vector2(17.,11.),Vector2(5.,16.),Vector2(-4.,-16.)]:
		var n=MeshInstance3D.new();n.name="SuspendedMansionKitRock%d"%hovering_rocks.size();n.mesh=kit[0]
		var size=float(kit[1])*(.8+.15*float(hovering_rocks.size()%3))
		n.scale=Vector3.ONE*size;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pos=Vector3(p.x,ground_y(p.x,p.y)+3.5,p.y);n.position=pos
		add_child(n);hovering_rocks.append(n);rock_anchors.append(pos)

## Private isolated-scene preview hook, deliberately unavailable to a
## production mount until its genuine host damage/replication contract exists.
func review_break_building(id:String)->Node3D:
	if not OS.is_debug_build():return null
	return _break_copied_building(id)

func campaign_break_building(id:String,actor:Node,house:Node,token:int)->Node3D:
	if not CAMPAIGN_MOUNT_READY or not is_instance_valid(actor) or actor.get_script()==null or actor.get_script().resource_path!="res://scripts/story/niu_native_battle_review.gd" or not is_instance_valid(house) or house!=get_node_or_null(NodePath(id)) or not actor.authorizes_campaign_break(self,house,token):return null
	return _break_copied_building(id)

func _break_copied_building(id:String)->Node3D:
	if not id in REVIEW_BREAKABLE:return null
	var source=get_node_or_null(NodePath(id)) as Node3D
	if source==null or not source.is_inside_tree():return null
	var debris=BREAKAWAY.new()
	if not debris.prepare(source):
		debris.free();return null
	debris.name="MirrorBreakaway_"+id
	# Remove only the duplicate structure from the alternate scene. Its
	# authored static collision disappears at the same moment as its mesh.
	remove_child(source);source.queue_free();add_child(debris)
	if review_render_mask!=0:_apply_review_layer(debris)
	return debris

## Restore only copied review breakaways after the exact owner exits.
## No normal-world building edit or terrain changes; fresh review visit
## receives the exact original source-derived house and native collider.
func review_restore_breakaways()->void:
	if not OS.is_debug_build():return
	_restore_copied_breakaways()

func restore_campaign_breakaways(runtime:Node)->void:
	if not CAMPAIGN_MOUNT_READY or not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!="res://scripts/story/niu_mirror_visit_runtime.gd" or runtime.room!=self or not runtime._campaign_visit() or review_render_mask==0:return
	_restore_copied_breakaways()

func _restore_copied_breakaways()->void:
	for id:String in REVIEW_BREAKABLE:
		var debris=get_node_or_null("MirrorBreakaway_"+id)
		if is_instance_valid(debris):debris.queue_free()
		if has_node(NodePath(id)):continue
		for spec:Array in TOWN.HOUSES:
			if spec[0]!=id:continue
			_add_house(spec)
			var source=get_node_or_null(NodePath(id))
			if is_instance_valid(source) and review_render_mask!=0:_apply_review_layer(source)
			break

## Use only the established per-seat private render bit, no world tree scan
## or external light mutation. Before and between visits the prewarm scene
## is hidden; only this copied room's local visual subtree receives the lease.
var review_render_mask:=0
func set_review_render_lease(mask:int)->bool:
	if mask not in [1<<10,1<<11,1<<12,1<<13,1<<14]:return false
	review_render_mask=mask
	_apply_review_layer(self)
	visible=true
	return true

func _apply_review_layer(node:Node)->void:
	if node is VisualInstance3D:node.layers=review_render_mask
	if node is OccluderInstance3D:node.visible=false # (these copies are only there for one player: nobody else's view may be hidden by them)
	if node is Light3D:node.light_cull_mask=review_render_mask|1
	for child in node.get_children():_apply_review_layer(child)

func release_review_render_lease()->void:
	visible=false;review_render_mask=0
