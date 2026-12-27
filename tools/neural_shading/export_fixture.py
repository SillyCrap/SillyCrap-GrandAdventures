import bpy, sys
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]); dest=Path(sys.argv[sys.argv.index('--')+2]); dest.mkdir(parents=True,exist_ok=True)
# Exactly the same imported fixture used for capture; don't add new geometry.
sys.argv=sys.argv[:sys.argv.index('--')+2]+[str(dest/'unused'),'0']
exec(compile((Path(__file__).parent/'capture.py').read_text(),'capture.py','exec'))
bpy.ops.object.select_all(action='DESELECT')
for obj in list(bpy.context.scene.objects):
    if obj.type=='MESH' and obj.pass_index in (1,2,3,4):
        obj.name=f"Neural{obj.pass_index}_{obj.name}"
        # Bake world transform out of fixture parent without changing vertices,
        # normals or UV; Godot's coordinate convention is glTF Y-up.
        matrix=obj.matrix_world.copy();obj.parent=None;obj.matrix_world=matrix
        obj.select_set(True)
        if obj.pass_index==4:
            mat=bpy.data.materials.new('Fallback snow');mat.diffuse_color=(.8,.88,.98,1)
            mat.use_nodes=True;bs=mat.node_tree.nodes.get('Principled BSDF')
            bs.inputs['Base Color'].default_value=(.8,.88,.98,1);bs.inputs['Roughness'].default_value=.8
            obj.data.materials.clear();obj.data.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=str(dest/'fixture.glb'),export_format='GLB',use_selection=True,export_yup=True,export_apply=False)
print('EXPORTED ACTUAL FIXTURE',dest/'fixture.glb',flush=True)
