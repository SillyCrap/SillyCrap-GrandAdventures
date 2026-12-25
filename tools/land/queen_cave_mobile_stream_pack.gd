extends SceneTree
## Source-only exact author; no source asset edits or generated mesh simplification.
func _initialize():call_deferred("run")
func run():
	var gate=load("res://scripts/world/queen_cave_stream_owner.gd")
	var at=gate.AT;var sources={}
	for source in gate.MOBILE_SOURCES:
		var digest=FileAccess.get_sha256(at+source)
		if digest.length()!=64:quit(1);return
		sources[source]=digest
	var solid=load(at+"solid.res")
	var faces:PackedVector3Array=solid.get_faces()
	var split=gate.partition(faces)
	var high=load(at+"rock_light_hall.res").get_meta("blocks")
	var proxy=load(at+"rock_light_hall.res").get_meta("blocks")
	var hall_bounds=AABB();var first=true;var hall_triangles=0;var proxy_triangles=0
	for mesh in high:
		hall_bounds=mesh.get_aabb() if first else hall_bounds.merge(mesh.get_aabb());first=false;hall_triangles+=gate._triangles(mesh)
	for mesh in proxy:proxy_triangles+=gate._triangles(mesh)
	var artifact=Resource.new()
	artifact.set_meta("queen_cave_mobile_stream",{"schema":gate.SCHEMA,"cut_z":gate.CUT_Z,"sources":sources,"faces":faces,"faces_sha":gate.face_sha(faces),"resident_triangles":split.resident.size()/3,"deep_triangles":split.deep.size()/3,"backface":solid.backface_collision,"hall_bounds":hall_bounds,"hall_triangles":hall_triangles,"hall_blocks":high.size(),"proxy_triangles":proxy_triangles,"proxy_blocks":proxy.size()})
	var path="user://queen_cave_mobile_stream_exact.res"
	if FileAccess.file_exists(path):quit(1);return
	var ok=ResourceSaver.save(artifact,path)==OK
	print("QUEEN_CAVE_PACK ",ok," faces=",faces.size()/3," resident=",split.resident.size()/3," deep=",split.deep.size()/3," near=",hall_triangles," proxy=",proxy_triangles," artifact_sha=",FileAccess.get_sha256(path))
	quit(0 if ok else 1)
