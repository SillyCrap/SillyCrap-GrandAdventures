extends SceneTree
const SEAT:=preload("res://scripts/terrain_prop_seating.gd")

func _initialize()->void:
	var mesh:=SphereMesh.new()
	mesh.radial_segments=16
	mesh.rings=8
	var contacts:=SEAT.supports(mesh)
	var plane:=func(p:Vector2)->float:return 12.0+.23*p.x-.35*p.y
	var flat:=func(_p:Vector2)->float:return 12.
	var broken:=func(p:Vector2)->float:return 12.0+(1.1 if p.x>0.07 else 0.0)
	var anchor:=Transform3D(Basis.IDENTITY,Vector3(0.0,11.82,0.0))
	var seat:=SEAT.fit(anchor,contacts,plane,.04,.58)
	var buried:=SEAT.fit(Transform3D(Basis.IDENTITY,Vector3(0,11,0)),contacts,flat,.03,.58)
	var rejected:=SEAT.fit(anchor,contacts,broken,.04,.44)
	var ok:=contacts.size()>=8 and is_finite(seat.x) and buried.x>.9 and not is_finite(rejected.x)
	anchor.origin.y+=seat.x
	var high:float=-INF
	var low:float=INF
	for local in contacts:
		var v:=anchor*local
		var delta:float=v.y-plane.call(Vector2(v.x,v.z))
		high=maxf(high,delta)
		low=minf(low,delta)
	ok=ok and low<0.0 and high>-.04 and high<.28 and low>-.37
	if not ok:printerr("SEATING FAIL ",contacts.size()," ",seat," buried ",buried," rejected ",rejected," span ",low," / ",high);quit(1);return
	print("SEATING PASS: ",contacts.size()," mesh contacts, sloped bank, buried base lifted and cliff-edge span rejected")
	quit()
