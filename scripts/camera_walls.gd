extends RefCounted
## Rock that's only painted scenery (nothing walks into it) still has to stop the camera, or it ends up inside the cliff.
## These bodies are on a layer only the cameras look at.

const LAYER := 1 << 23
## Big drawn rock and stonework that has no solid shape of its own.
const NAMES := ["BeddedStoneAndSnow", "StoneSpringHeadsAndRetainers", "ShrineArchitecture", "WetChannelRock", "SurveyTowerAndBanks"]
const UNDER := ["GlacierMeltwaterSource"]        # and any stone set down under these


static func install(level: Node3D) -> int:
	var done := 0
	for n in level.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or n.skin != null:
			continue
		var wanted := String(n.name).rstrip("0123456789") in NAMES
		if not wanted:
			var up := (n as Node).get_parent()
			while up and up != level and not wanted:
				wanted = String(up.name) in UNDER and n.mesh.get_aabb().size.length() > 0.5 and not n.mesh is PlaneMesh
				up = up.get_parent()
			var m: Material = n.material_override if n.material_override else n.get_active_material(0)
			if wanted and m is ShaderMaterial and ("ALPHA" in m.shader.code or "blend_" in m.shader.code):      # (that's the water)
				wanted = false
		if wanted:
			var faces: PackedVector3Array = preload("res://scripts/land/collision_faces.gd").extract(n.mesh)
			if faces.size() >= 3:
				n.add_child(body(faces))
				done += 1
	return done


static func body(faces: PackedVector3Array) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.name = "CameraWall"
	wall.collision_layer = LAYER
	wall.collision_mask = 0
	var form := ConcavePolygonShape3D.new()
	form.backface_collision = true
	form.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = form
	wall.add_child(shape)
	return wall


## A box's twelve triangles, for lumps of rock.
static func box(xf: Transform3D, size: Vector3, into: PackedVector3Array) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	for v in bm.get_faces():
		into.append(xf * v)
