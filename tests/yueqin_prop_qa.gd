extends SceneTree
var fails:=0
var checks:=0
func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
    checks+=1; print("PASS " if ok else "FAIL ",label)
    if not ok: fails+=1
func run():
    var packed=load("res://assets/shared/world_detail/bog_props/yueqin.glb") as PackedScene
    check(packed!=null,"native packed source")
    if packed==null:quit(1);return
    var actor=packed.instantiate();root.add_child(actor)
    var meshes=actor.find_children("*","MeshInstance3D",true,false)
    var strs:=0; var pegs:=0; var frets:=0; var maps:=0; var tris:=0;var all=AABB(); var first:=true;var boards:=0
    for m in meshes:
        var name_=str(m.name)
        if name_.begins_with("Gut string"):strs+=1
        if name_.begins_with("Peg "):pegs+=1
        if name_.begins_with("Raised wooden fret"):frets+=1
        if name_=="Soundboard" or name_=="Back board":boards+=1
        var bound=m.global_transform*m.get_aabb();all=bound if first else all.merge(bound);first=false
        for i in m.mesh.get_surface_count():
            var a=m.mesh.surface_get_arrays(i); tris+=int(a[Mesh.ARRAY_INDEX].size()/3)
            var mat=m.mesh.surface_get_material(i) as StandardMaterial3D
            if mat and mat.albedo_texture and mat.normal_texture:
                if mat.albedo_texture.get_width()==1024 and mat.normal_texture.get_width()==1024:maps+=1
    print("NATIVE yueqin model ",meshes.size()," parts ",tris," triangles ",all," mapped ",maps," strings ",strs," pegs ",pegs," frets ",frets," boards ",boards)
    check(meshes.size()==33,"33 separate physical components")
    check(tris==10608,"exact exported geometry")
    check(absf(all.position.y)<.0002 and absf(all.size.y-.575)<.001 and absf(all.size.x-.345)<.001,"metric feet & measured height/diameter")
    check(strs==4,"four separate playable-looking gut strings")
    check(pegs==4,"four individual turned tuning pegs")
    check(frets==10,"ten separate raised wooden frets")
    check(boards==2,"solid front and back soundboards")
    check(maps>=25,"native photo-grain base/normal maps across wooden components")
    print("YUEQIN ","PASS" if fails==0 else "FAIL"," ",checks-fails,"/",checks)
    quit(fails)
