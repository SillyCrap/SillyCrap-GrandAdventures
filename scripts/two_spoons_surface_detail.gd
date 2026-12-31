extends RefCounted
## Real tangent normals matched to the supplied station's own UVs and materials.
## Keep physically molded geometry, transparent honey and printed signs intact.
const ASSET := "res://assets/scenery/two_spoons/"
const PANELS := {"OriginalPumpPanelA":"pump_panel_1_relief_n.png","OriginalPumpPanelB":"pump_panel_2_relief_n.png"}
const CAST := {"PumpWarmCastBrass":0.25,"PumpPatinatedBronze":0.32,"PumpPolishedBrassTrim":0.12}

static func apply(shop: Node3D, far_textures:=false) -> int:
	# The fallback original GLB has a different UV-coverage census; retain
	# that exact old material if the rebuilt asset is unavailable.
	if shop.find_child("PumpGlazedCylinder",true,false) == null:
		return 0
	var count := 0
	var roofs: Dictionary = {}
	for item: Node in shop.find_children("*","MeshInstance3D",true,false):
		var mesh := item as MeshInstance3D
		var original := mesh.get_active_material(0)
		if original is ShaderMaterial and str(mesh.name).begins_with("RebuiltCurved"):
			var shader := original as ShaderMaterial
			# The local roof helper already makes a private station material;
			# slightly strengthen its real tile normals only; no extra samples.
			if not roofs.has(shader):
				var fit := shader.duplicate() as ShaderMaterial
				fit.set_shader_parameter("bump",0.38)
				roofs[shader] = fit
			mesh.material_override = roofs[shader]
			count += 1
			continue
		if original is ShaderMaterial and mesh.name == "RebuiltConcaveRoofDeck":
			var shader := original as ShaderMaterial
			if not roofs.has(shader):
				var fit := shader.duplicate() as ShaderMaterial
				fit.set_shader_parameter("bump",0.38)
				roofs[shader] = fit
			mesh.material_override = roofs[shader]
			count += 1
			continue
		if not original is StandardMaterial3D:
			continue
		var path := ""
		var strength := 0.0
		match str(mesh.name):
			"StationInterim":
				path = "station_structural_relief_n-far.png" if far_textures else "station_structural_relief_n.png"
				strength = 0.88
			"RebuiltTimberEaves","RebuiltSolidTimberAwning":
				strength = 0.62
			_:
				if PANELS.has(str(mesh.name)):
					path = PANELS[str(mesh.name)]
					strength = 0.72
				elif CAST.has(str(mesh.name)):
					path = "pump_cast_brass_n.png"
					strength = CAST[str(mesh.name)]
		if strength == 0.0:
			continue
		# Do not replace shared imported materials; each station instance remains
		# independent. Reuse the authored timber normal texture already imported.
		var m := original.duplicate() as StandardMaterial3D
		if not path.is_empty():
			if not ResourceLoader.exists(ASSET+path):
				continue
			m.normal_texture = load(ASSET+path) as Texture2D
		if m.normal_texture == null:
			continue
		m.normal_enabled = true
		m.normal_scale = strength
		mesh.material_override = m
		count += 1
	return count
