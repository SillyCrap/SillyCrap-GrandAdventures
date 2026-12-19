extends RefCounted
## Silhouettes on the opposite ravine wall, not part of the ferry network.
## All the docks in this helper are one shadowless batch per tier.
const ART := preload("res://scripts/dock_harbor_art.gd")
# x, deck height, number of fingers, frontage z, dock pitch
const ROWS := [
	[90.5, 45.9, 4, -116.25, 4.05],
	[111.4, 56.1, 3, -116.72, 3.85],
	[135.5, 65.7, 4, -117.05, 3.65],
]


static func attach(parent: Node3D, ground: Terrain, samples: PackedVector3Array) -> void:
	if ground == null or samples.is_empty():
		return
	var root := Node3D.new()
	root.name = "CliffsidePierRows"
	parent.add_child(root)
	var larch := ART._finish(Color("#71533f"), .92)
	var dark := ART._finish(Color("#42342e"), .96)
	var worn := ART._finish(Color("#856650"), .94)
	var lacquer := ART._finish(Color("#823c30"), .86)
	var slate := ART._finish(Color("#344b58"), .93)
	var gold := ART._finish(Color("#efa053"), .78)
	gold.emission_enabled = true
	gold.emission = Color("#d46a26")
	gold.emission_energy_multiplier = .54
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var art := ART.new()
		art.name = "ScenicPierTier%d" % (i + 1)
		root.add_child(art)
		art.set_process(false)
		var n := int(row[2])
		var pitch := float(row[4])
		var x := float(row[0])
		var y := float(row[1])
		var z := float(row[3])
		var span := float(n - 1) * pitch + 4.2
		var rail_end := span * .5
		art.position = Vector3(x, y, z)
		art.box(Vector3(0,-.16,-.30),Vector3(span,.32,2.32),larch)
		art.box(Vector3(0,-.43,.77),Vector3(span+.16,.32,.24),lacquer)
		for j in n:
			var u := (float(j) - (n - 1) * .5) * pitch
			# Tips are intentionally staggered. The outer row handles freight;
			# the short sockets higher up read as separate stations.
			var tip: float = [4.12,5.58,4.61,3.75][(j+i)%4] - i*.36
			art.box(Vector3(u,-.23,(tip+.68)*.5),Vector3(2.52,.33,tip-.63),larch)
			for plank in 6:
				var planksize := (tip-.66)/6.0
				var plank_z := .66+(plank+.5)*planksize
				art.box(Vector3(u,-.044,plank_z),Vector3(2.49,.11,planksize-.04),worn if (plank+j*3+i)%5<2 else larch)
			art.box(Vector3(u,-.38,tip),Vector3(2.67,.31,.24),lacquer)
			for edge in [-1.10,1.10]:
				art.box(Vector3(u+edge,.32,tip-.19),Vector3(.25,1.05,.29),dark)
				art.strut(Vector3(u+edge,-.36,tip-.14),Vector3(u+edge,-.38,.25),Vector2(.23,.27),dark)
				if j%2==0:
					art.box(Vector3(u+edge,.78,tip-.19),Vector3(.20,.25,.24),gold)
			var seat_z := _surface_back(ground,samples,x+u,y-4.3,z)
			var foot := Vector3(u,-4.35,seat_z-z-.22)
			art.strut(foot,Vector3(u,-.42,tip-.4),Vector2(.42,.52),dark)
			art.strut(foot,Vector3(u,-.43,.46),Vector2(.32,.38),larch)
			art.strut(Vector3(u,-.42,seat_z-z-1.30),Vector3(u,-.42,1.08),Vector2(.34,.48),dark)
			if j == (i+1)%n:
				art.box(Vector3(u-.22,.42,.34),Vector3(.76,.84,.69),dark)
				art.box(Vector3(u+.51,.26,.15),Vector3(.47,.52,.53),larch)
		if i != 1:
			var boom_x := rail_end-1.8 if i == 0 else -rail_end+1.0
			var upright := Vector3(boom_x,3.54,.36)
			var nose := upright+Vector3(.52,.48,2.27)
			art.strut(Vector3(boom_x,0,.36),upright,Vector2(.25,.31),dark)
			art.strut(upright,nose,Vector2(.24,.27),lacquer)
			art.strut(upright-Vector3.UP*.92,nose.lerp(upright,.38),Vector2(.18,.19),larch)
			art.strut(nose,nose-Vector3.UP*1.23,Vector2(.077,.077),dark)
			art.box(nose-Vector3.UP*1.27,Vector3(.22,.25,.19),gold)
		var roof_x := -rail_end+2.25 if i != 1 else rail_end-2.25
		art.working_roof(Vector3(roof_x,2.23,-.49),[Vector2(-2.24,.29),Vector2(-1.83,.07),
			Vector2(0,.89),Vector2(1.83,.07),Vector2(2.24,.29)],1.32,slate,lacquer,0)
		for u in [-1.53,1.53]:
			art.box(Vector3(roof_x+u,1.1,.50),Vector3(.24,2.2,.27),lacquer)
			art.box(Vector3(roof_x+u,1.75,.69),Vector3(.30,.42,.24),gold)
			art.strut(Vector3(roof_x+u,1.30,.50),Vector3(roof_x+u*.68,2.25,.50),Vector2(.16,.21),dark)
		# An access path curls into this wall, not toward the player. The
		# terraces do not connect across the air gap or invite boarding.
		var side := -1.0 if i != 1 else 1.0
		var foot_x := rail_end*side
		var old := Vector3(foot_x-side*.38,-.04,-1.02)
		for k in 5:
			var t:=float(k+1)/5.0
			var next_x := foot_x + side*t*3.45
			var next_z := _surface_back(ground,samples,x+next_x,y+t*2.3,z)-z
			var next := Vector3(next_x,t*2.3-.16,next_z-.20*t)
			art.strut(old,next,Vector2(.99,.20),larch)
			var below := ground.visual_surface_y(x+next.x,z+next.z,samples)-y
			art.strut(next,Vector3(next.x,minf(next.y-.53,below-.21),next.z),Vector2(.30,.31),dark)
			old=next
		art.flush("DistantTimberPiers")
		for child in art.get_children():
			if child is MeshInstance3D:
				child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _surface_back(ground: Terrain, samples: PackedVector3Array, x: float, y: float, z: float) -> float:
	for step in range(31):
		var target := z-float(step)*.22
		if ground.visual_surface_y(x,target,samples)>y:
			return target
	return z-6.6
