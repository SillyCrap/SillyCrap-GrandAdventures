"""Replace only physical architecture with GLB reimport in original review scene.
Source dark master remains unchanged; same camera/light/fx for honest comparison.
Run blender -b <dark master> --python this.py -- <GLB> <output_png>.
"""
import bpy, sys, pathlib, json
argv=sys.argv[sys.argv.index("--")+1:]
src,out=map(pathlib.Path,argv)
scene=bpy.context.scene
remove=[]
for ob in list(scene.objects):
 if ob.type not in ("MESH","CURVE"):continue
 if ob.name.startswith(("Floating weathered","Neutral snow review","Weathered rubble review","Framed violet","Local rolling shadow")):continue
 names=[m.name for m in ob.data.materials if m]
 if any("lightning" in n.lower() or "spectral" in n.lower() or "core" in n.lower() for n in names):continue
 remove.append(ob)
for ob in remove:bpy.data.objects.remove(ob,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(src))
imported=[o for o in bpy.context.selected_objects if o.type=="MESH"]
print("Reimported meshes", [(o.name,len(o.data.vertices),len(o.data.polygons),[u.name for u in o.data.uv_layers]) for o in imported],flush=True)
assert len(imported)==1
scene.render.engine="CYCLES";scene.cycles.samples=64;scene.cycles.use_denoising=False
scene.render.filepath=str(out)
bpy.ops.render.render(write_still=True)
