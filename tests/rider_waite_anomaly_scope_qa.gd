extends "res://tests/scary_mansion_secondary_scope_qa.gd"
func run()->void:
	var world:=Node3D.new();root.add_child(world)
	var high:=Mountain.new();world.add_child(high);high.build()
	var manor=load("res://scripts/scary_mansion.gd").install(world,high)
	var field=manor.get_node("RiderWaiteAnomalyField")
	if field.anchors.size()<12 or field.suspended.size()<20 or field.sparks.size()<30 or field.monument_count<2:
		print("RIDER WAITE ANOMALY COUNT FAIL ",field.anchors.size());quit(2);return
	for p:Vector3 in field.anchors:
		var w:Vector3=manor.to_global(p)
		if absf(high.land_face_y(w.x,w.z)-w.y)>.06 or not field._safe(Vector2(p.x,p.z)):
			print("RIDER WAITE ROOT FAIL ",w);quit(3);return
	var before:Transform3D=field.hover_transforms[0]
	for i in 120:await process_frame
	var after:Transform3D=field.hover_transforms[0]
	if before.origin.distance_to(after.origin)<.03 or before.basis==after.basis:
		print("RIDER WAITE MAGICAL MOTION FAIL before=",before," after=",after," clock=",field._clock," near=",field._near," active=",field._active_centers);quit(4);return
	if field.get_child_count()>60:print("RIDER WAITE EFFECT BUDGET FAIL");quit(5);return
	print("RIDER WAITE ANOMALIES PASS ",field.anchors.size()," terrain-rooted outcrops, ",field.suspended.size()," purposefully suspended shards, ",field.monument_count," monumental spires, ",field.sparks.size()," local upward sparks; magic motion; off-path bases")
	quit()
