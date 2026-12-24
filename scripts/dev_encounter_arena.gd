extends Node3D
## Temporary offline dev practice chamber. Physical floor and bounds, separate
## from campaign map and rewards. Source assets are real; this is not a story arena.
const TAROT_ACTOR := preload("res://scripts/dev_tarot_test_actor.gd")
const BEAST_SCRIPT := "res://scripts/dev_dimension_beast_actor.gd"
const ROOT := Vector3(1500,475,-1300)
var actor: Node3D
var kind := ""
var owner_slot := 0
var pet: Pet
var note: Label3D

static func origin_for(slot: int) -> Vector3:
	return ROOT+Vector3(48.0*slot,0,0)

static func beast_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if ResourceLoader.exists(BEAST_SCRIPT):
		var script:=load(BEAST_SCRIPT) as Script
		if script: result.assign(script.catalog())
	return result

static func available(mode: String, identifier: Variant) -> bool:
	if mode=="tarot":return TAROT_ACTOR.available(int(identifier))
	if mode=="beast":
		for row in beast_catalog():
			if str(row.get("id"))==str(identifier) and ResourceLoader.exists(str(row.get("path",""))):return true
	return false

func setup(main: Node, slot: int, mode: String, identifier: Variant, test_pet: Pet) -> bool:
	if not available(mode,identifier) or not is_instance_valid(test_pet):return false
	kind=mode; owner_slot=slot; pet=test_pet
	name="DevEncounterP%d"%slot
	position=origin_for(slot)
	_build_chamber()
	if kind=="tarot":
		var boss=TAROT_ACTOR.new();actor=boss;add_child(boss)
		if not boss.setup(main,slot,int(identifier),pet):return false
	else:
		var script:=load(BEAST_SCRIPT) as Script
		if script==null:return false
		var beast=script.new();actor=beast
		if not beast.setup(main,pet,str(identifier),3):beast.free();actor=null;return false
		add_child(beast)
		if not beast.arm():return false
	note=Label3D.new();note.position=Vector3(0,3.4,11.4);note.font_size=50;note.outline_size=9;note.billboard=BaseMaterial3D.BILLBOARD_ENABLED;note.text="DEV PRACTICE • NO PROGRESSION\nRam to test. Pause → Inventory → Return to adventure.";add_child(note)
	return true

func _box(at: Vector3, size: Vector3, color: Color, solid:=true) -> void:
	var body:=StaticBody3D.new();body.position=at;add_child(body)
	var mesh:=MeshInstance3D.new();var shape:=BoxMesh.new();shape.size=size;mesh.mesh=shape
	var material:=StandardMaterial3D.new();material.albedo_color=color;material.roughness=.8;mesh.material_override=material;body.add_child(mesh)
	if solid:
		var collider:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;collider.shape=box;body.add_child(collider);body.collision_layer=1;body.collision_mask=0
	else:body.collision_layer=0;body.collision_mask=0

func _build_chamber() -> void:
	_box(Vector3(0,-.5,0),Vector3(26,1,26),Color("#454055"))
	# Bounded walking space: small clear rails and a high collision wall where
	# needed, no exposed fall edges or approach/return overlap between seats.
	for axis in [-12.75,12.75]:
		_box(Vector3(axis,2.4,0),Vector3(.5,4.8,26),Color("#453257"))
		_box(Vector3(0,2.4,axis),Vector3(26,4.8,.5),Color("#453257"))
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#a985c5");mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.emission_enabled=true;mat.emission=Color("#946bce")
	var ring:=MeshInstance3D.new();var torus:=TorusMesh.new();torus.inner_radius=6.6;torus.outer_radius=6.75;ring.mesh=torus;ring.material_override=mat;ring.position.y=.07;add_child(ring)
	for corner in [Vector3(10,4,10),Vector3(-10,4,10),Vector3(10,4,-10),Vector3(-10,4,-10)]:
		var l:=OmniLight3D.new();l.position=corner;l.light_color=Color("#cdb0ff");l.light_energy=1.7;l.omni_range=23.0;add_child(l)

func capture_demo() -> bool:
	return kind=="beast" and is_instance_valid(actor) and actor.has_method("demo_capture") and actor.demo_capture(pet)
