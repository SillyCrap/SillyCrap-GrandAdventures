extends SceneTree
## No world build. Real Godot viewport objects, exact graphics policy and
## local SaveGame config path. For the pixel-level test, use the separate
## actual renderer scene on a GPU with Forward+.
var G: Script
var saves: Script
var passed := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error(label)

func run() -> void:
	G=load("res://scripts/game_graphics.gd")
	saves=load("res://scripts/save_game.gd")
	var method := RenderingServer.get_current_rendering_method()
	print("FSR CAPABILITY REVIEW live method=", method, " display=", DisplayServer.get_name())
	expect(G.scaling_filter_choices(&"forward_plus",75)==[0,1,2],"Forward+ reduced scale offers bilinear, FSR1, FSR2")
	expect(G.scaling_filter_choices(&"forward_plus",100)==[0,2],"native resolution offers temporal FSR2, not inert FSR1")
	expect(G.scaling_filter_choices(&"forward_plus",150)==[0],"above-native supersampling does not claim FSR")
	for renderer: StringName in [&"gl_compatibility",&"mobile",&"unknown"]:
		expect(G.scaling_filter_choices(renderer,75)==[0] and G.scaling_filter_choices(renderer,100)==[0],"%s safely uses bilinear" % renderer)
	expect(G.scaling_filter_label(&"forward_plus",100,2)=="FSR 2.2 (native AA)","sparse native choice ID 2 cannot be mislabeled FSR1")
	expect(G.scaling_filter_label(&"forward_plus",75,2)=="FSR 2.2 (temporal)" and G.scaling_filter_label(&"forward_plus",75,1)=="FSR 1","spatial vs temporal labels are distinct")
	expect(G.scaling_filter_label(&"forward_plus",100,1).begins_with("Bilinear") and G.scaling_filter_label(&"forward_plus",125,2).contains("SSAA"),"labels disclose effective fallback for saved unavailable preference")
	expect(G.clean_value("scaling_filter",1)==1 and G.clean_value("scaling_filter",2)==2 and G.clean_value("scaling_filter",4)==0,"old saved FSR1 ID preserved; no invented FSR4 mode")
	saves.load_settings()
	saves.set_setting("anti_aliasing",G.AA.MSAA_2X)
	saves.set_setting("render_scale",75)
	saves.set_setting("scaling_filter",G.FILTER.FSR2)
	saves.load_settings()
	expect(saves.get_setting("scaling_filter")==2 and saves.get_setting("anti_aliasing")==G.AA.MSAA_2X,"temporal preference and former AA saved independently")
	var views: Array[Viewport]=[root]
	for i in 5:
		var v := SubViewport.new()
		v.size=Vector2i(640,360)
		root.add_child(v)
		views.append(v)
	var supported := method==&"forward_plus"
	for v in views:
		G.viewport_settings(v,75,2,false,G.AA.MSAA_2X)
		expect(v.scaling_3d_mode==(Viewport.SCALING_3D_MODE_FSR2 if supported else Viewport.SCALING_3D_MODE_BILINEAR) and is_equal_approx(v.scaling_3d_scale,.75),"real root/split viewport sets live supported mode")
		expect(v.msaa_3d==(Viewport.MSAA_DISABLED if supported else Viewport.MSAA_2X) and not v.use_taa and v.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED,"FSR2 owns AA only on capable renderer")
	saves.set_setting("render_scale",100)
	expect(G.temporal_aa_active()==supported and G.available_scaling_filter()==([0,2] if supported else [0]),"native availability follows actual renderer")
	if supported:
		expect(G.available_aa()==[G.AA.OFF],"redundant AA choice disabled while FSR2 active")
	for v in views:
		G.viewport_settings(v,100,2,false,G.AA.MSAA_2X)
		expect(v.scaling_3d_mode==(Viewport.SCALING_3D_MODE_FSR2 if supported else Viewport.SCALING_3D_MODE_BILINEAR) and is_equal_approx(v.scaling_3d_scale,1.0),"native filter and former AA apply per real viewport")
	# Native engine-property transition checks are only performed on the
	# declared live Forward+ backend. Never inject unsupported modes on Compatibility.
	if supported:
		var probe: Viewport=views[1]
		var chosen:int=G.apply_resolution_scaling(probe,75,&"forward_plus",2)
		expect(chosen==2 and probe.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2,"actual setter enters native Godot FSR2 enum")
		chosen=G.apply_resolution_scaling(probe,150,&"forward_plus",2)
		expect(chosen==0 and probe.scaling_3d_mode==Viewport.SCALING_3D_MODE_BILINEAR and is_equal_approx(probe.scaling_3d_scale,1.5),"leave FSR before supersampling")
		chosen=G.apply_resolution_scaling(probe,100,&"forward_plus",2)
		expect(chosen==2 and probe.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2 and is_equal_approx(probe.scaling_3d_scale,1.0),"restore FSR2 at native resolution")
	saves.set_setting("render_scale",150)
	for v in views:
		G.viewport_settings(v,150,2,false,G.AA.MSAA_2X)
		expect(v.scaling_3d_mode==Viewport.SCALING_3D_MODE_BILINEAR and v.msaa_3d==Viewport.MSAA_2X,"fallback restores saved independent AA across root and seats")
	saves.set_setting("render_scale",75)
	saves.set_setting("scaling_filter",1)
	for v in views:
		G.viewport_settings(v,75,2,false,G.AA.MSAA_2X)
		expect(v.scaling_3d_mode==(Viewport.SCALING_3D_MODE_FSR if supported else Viewport.SCALING_3D_MODE_BILINEAR) and v.msaa_3d==Viewport.MSAA_2X,"legacy FSR1 preference still works across root and seats")
	print("FSR2 NATIVE ",passed," passed / ",failed," failed")
	quit(1 if failed else 0)
