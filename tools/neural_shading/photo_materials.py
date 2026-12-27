"""Photorealistic teacher using licensed CC0 photographic PBR data only
during offline rendering, exact existing game models and authored identity.
No original photo maps are used by the inference shader."""
from pathlib import Path
import bpy
def apply_photo(scene,directory):
    root=Path(directory)
    maps={'snow':('snow_02','diff'), 'rock':('rock_surface','diff'), 'wood':('fine_grained_wood','col')}
    cache={}
    def load(key,channel):
        stem,col=maps[key]; actual=col if channel=='color' else channel
        f=root/f'{stem}_{actual}_4k.jpg'
        k=(key,channel)
        if k not in cache:
            im=bpy.data.images.load(str(f),check_existing=True)
            im.colorspace_settings.name='sRGB' if channel=='color' else 'Non-Color'
            cache[k]=im
        return cache[k]
    seen=set()
    for o in scene.objects:
      if o.type!='MESH' or o.pass_index not in (2,3,4):continue
      for m in o.data.materials:
        if not m or m in seen or not m.use_nodes:continue
        seen.add(m);n=m.node_tree.nodes;l=m.node_tree.links
        bs=next((x for x in n if x.type=='BSDF_PRINCIPLED'),None)
        if bs is None:continue
        key={2:'rock',3:'wood',4:'snow'}[o.pass_index]
        coord=n.new('ShaderNodeTexCoord');scale=n.new('ShaderNodeVectorMath');scale.operation='SCALE'
        # true physical snow scan is 2m across, our plane 24m.
        scale.inputs['Scale'].default_value={'rock':2.0,'wood':3.0,'snow':12.0}[key]
        l.new(coord.outputs['UV'],scale.inputs[0])
        def tex(channel):
            t=n.new('ShaderNodeTexImage');t.image=load(key,channel);t.extension='REPEAT';l.new(scale.outputs[0],t.inputs['Vector']);return t.outputs['Color']
        color=tex('color');rough=tex('rough');normal=tex('nor_gl')
        def mix(a,b,fac,mode='MIX'):
            z=n.new('ShaderNodeMixRGB');z.blend_type=mode
            for j,v in enumerate((fac,a,b)):
                if isinstance(v,(float,int,tuple)):z.inputs[j].default_value=v
                else:l.new(v,z.inputs[j])
            return z.outputs[0]
        original=bs.inputs['Base Color'].links[0].from_socket if bs.inputs['Base Color'].is_linked else tuple(bs.inputs['Base Color'].default_value)
        # Preserve original colour and art identity. Rock photo scan supplies
        # most material information; photo timber affects wooden parts only.
        if key=='rock':
            tint=mix(color,(.78,.86,.94,1),.3,'MULTIPLY')
            l.new(mix(original,tint,.72),bs.inputs['Base Color']);l.new(rough,bs.inputs['Roughness'])
            strength=.85
        elif key=='snow':
            l.new(mix(color,(1.75,1.75,1.75,1),1.0,'MULTIPLY'),bs.inputs['Base Color']);l.new(rough,bs.inputs['Roughness'])
            bs.inputs['IOR'].default_value=1.31;bs.inputs['Coat Weight'].default_value=.06
            strength=1.0
        else:
            # Source red lantern cloth stays recognisable. Use photo on the
            # wooden base only, with a gradual original red-colour mask.
            sep=n.new('ShaderNodeSeparateColor');sep.mode='RGB'
            if isinstance(original,tuple):sep.inputs[0].default_value=original
            else:l.new(original,sep.inputs[0])
            sub=n.new('ShaderNodeMath');sub.operation='SUBTRACT';l.new(sep.outputs['Red'],sub.inputs[0]);l.new(sep.outputs['Green'],sub.inputs[1])
            mask=n.new('ShaderNodeMapRange');mask.inputs['From Min'].default_value=.08;mask.inputs['From Max'].default_value=.25;mask.inputs['To Min'].default_value=.8;mask.inputs['To Max'].default_value=.06;l.new(sub.outputs[0],mask.inputs[0])
            l.new(mix(original,color,mask.outputs[0]),bs.inputs['Base Color'])
            l.new(mix((.62,.62,.62,1),rough,mask.outputs[0]),bs.inputs['Roughness']);strength=.65
        nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength;nm.space='TANGENT';l.new(normal,nm.inputs['Color']);l.new(nm.outputs[0],bs.inputs['Normal'])
    # Real winter HDR illumination. Direct sun is still a separate moving
    # experimental control; weaker HDR fill provides authentic sky/bounce.
    nt=scene.world.node_tree;n=nt.nodes;l=nt.links;n.clear()
    env=n.new('ShaderNodeTexEnvironment');env.image=bpy.data.images.load(str(root/'snowy_hillside_4k.exr'),check_existing=True);env.image.colorspace_settings.name='Linear Rec.709'
    fill=n.new('ShaderNodeBackground');l.new(env.outputs['Color'],fill.inputs['Color']);fill.inputs['Strength'].default_value=.55
    back=n.new('ShaderNodeBackground');l.new(env.outputs['Color'],back.inputs['Color']);back.inputs['Strength'].default_value=.62
    path=n.new('ShaderNodeLightPath');m=n.new('ShaderNodeMixShader');l.new(path.outputs['Is Camera Ray'],m.inputs[0]);l.new(fill.outputs[0],m.inputs[1]);l.new(back.outputs[0],m.inputs[2])
    out=n.new('ShaderNodeOutputWorld');l.new(m.outputs[0],out.inputs[0])
