extends SceneTree
## Exact live gate and arrival assets, without full Main. Verify the stone
## inscription, light layers, no new collision, and original story seal.
class FixtureMain extends Node3D:
	var story=FixtureStory.new()
class FixtureStory extends RefCounted:
	var beaten:=false

func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	print("BEE STONE ", "PASS " if ok else "FAIL ",why)
	return ok
func plaque_ok(plaque:Node3D,layer:int)->bool:
	var glyph:MeshInstance3D=plaque.get_node("StoneReliefLettering")
	var base:MeshInstance3D=plaque.get_node("BeveledSandstoneLintel")
	var text:TextMesh=glyph.mesh
	var bounds:AABB=text.get_aabb()
	var back:float=glyph.position.z+bounds.position.z
	var tip:float=back+bounds.size.z
	if not check(text.text=="GRAND BEE-LANTIS" and plaque.get_meta("inscription")=="GRAND BEE-LANTIS","correct visible canonical spelling"):return false
	if not check(bounds.size.z>.055 and tip-base.mesh.get_aabb().end.z>.045 and back<base.mesh.get_aabb().end.z,"extruded stone lettering touches backing stone and projects enough for shadows"):return false
	if not check(glyph.material_override is StandardMaterial3D and glyph.material_override.albedo_texture!=null and glyph.material_override.normal_texture!=null and not glyph.material_override.emission_enabled and glyph.material_override.roughness>.85,"textured matte non-glowing stone"):return false
	if not check(glyph.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON and plaque.find_children("*","CollisionObject3D",true,false).is_empty() and plaque.find_children("*","Label3D",true,false).is_empty(),"shadow geometry, no billboard or new collider"):return false
	if not check(plaque.find_children("*","VisualInstance3D",true,false).all(func(v):return v.layers&~(1<<18)==layer),"correct cave or city visual layer"):return false
	return true

func run()->void:
	var game:=FixtureMain.new()
	game.name="Main";root.add_child(game)
	var gate=load("res://scripts/bee_latis_gate.gd").new()
	game.add_child(gate)
	await physics_frame;await physics_frame
	var plaque=gate.get_node("BeeLantisStoneInscription")
	if not plaque_ok(plaque,2):quit(1);return
	var space:PhysicsDirectSpaceState3D=gate.get_world_3d().direct_space_state
	var count:=0
	for x:float in [-1.3,-.7,0.,.7,1.3]:
		for y:float in [.3,.9,1.4,2.0]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y,.0),Vector3(x,y,-3.8),1))
			if not check(not hit.is_empty() and hit.collider.name=="RoyalSeal","sealed entrance x %.1f y %.1f"%[x,y]):quit(2);return
			count+=1
	game.story.beaten=true
	for i in 4:await physics_frame
	if not check(gate.road!=null and gate._gate_body.collision_layer==0 and plaque.visible,"same story condition unlocks real stair; stone inscription remains"):quit(3);return
	var city:Node3D=gate.road.get_node("GrandBeeLatis")
	var city_plaque:Node3D=city.get_node("BeeLantisStoneInscription")
	if not plaque_ok(city_plaque,1):quit(4);return
	for x:float in [-1.3,-.7,0.,.7,1.3]:
		for y:float in [.3,.9,1.4,2.0]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y,.0),Vector3(x,y,-3.8),1))
			if not check(hit.is_empty(),"open gate aperture x %.1f y %.1f"%[x,y]):quit(5);return
			count+=1
	var view=load("res://scripts/bee_latis_view_access.gd")
	if not check(city.is_in_group(view.GROUP) and city.get_node("HoneyCloudWrap").layers==view.MASK,"player-specific skyline preserved"):quit(6);return
	game.story.beaten=false
	for i in 4:await physics_frame
	if not check(gate.road==null and gate._gate_body.collision_layer==1 and plaque.visible,"seal closes again without deleting masonry"):quit(7);return
	print("BEE-LANTIS STONE INSCRIPTION VERIFIED ",count," closed/open aperture rays")
	game.queue_free();await process_frame;quit()
