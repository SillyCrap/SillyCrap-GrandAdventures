import bpy,os,sys,math,json
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
V=Path(__file__).resolve().parent.parent;P=Path(sys.argv[sys.argv.index('--')+1]);R=Path(__file__).resolve().parent
os.environ['PHOTO_TEACHER_DIR']=str(V/'neural-shading/photographic_teacher')
os.environ['CAPTURE_WIDTH']='384';os.environ['CAPTURE_HEIGHT']='384';os.environ['CAPTURE_SAMPLES']='96'
sys.argv=sys.argv[:sys.argv.index('--')+1]+[str(P),str(R/'unused'),'0']
# preserve capture.py helper relative module path
__file__=str(V/'neural-shading/capture.py');exec(compile(Path(__file__).read_text(),__file__,'exec'))
s=bpy.context.scene;s.use_nodes=False;s.render.film_transparent=True;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.render.image_settings.color_depth='8';s.cycles.use_denoising=False
meta=[]
for k in (1,2,3):
 objs=[o for o in s.objects if o.type=='MESH' and o.pass_index==k]
 for o in s.objects:
  if o.type=='MESH':o.hide_render=o.pass_index!=k
 pts=[o.matrix_world@Vector(v) for o in objs for v in o.bound_box];mn=Vector(tuple(min(p[i] for p in pts) for i in range(3)));mx=Vector(tuple(max(p[i] for p in pts) for i in range(3)));center=(mn+mx)/2
 # One deliberate canonical three-quarter reference image per object.
 view=Vector((-.63,-.77,.32)).normalized();cam.location=center+view*6;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=(mx-mn).length*1.12
 light=Vector((-.48,-.33,.81)).normalized();sun.rotation_euler=(-light).to_track_quat('-Z','Y').to_euler()
 bpy.context.view_layer.update();bb=[world_to_camera_view(s,cam,q) for q in pts]
 b=[min(q.x for q in bb),1-max(q.y for q in bb),max(q.x for q in bb),1-min(q.y for q in bb)]
 s.render.filepath=str(R/f'OriginalCard_{k}.png')
 if not os.environ.get('CARDS_METADATA_ONLY'):bpy.ops.render.render(write_still=True)
 meta.append({'class':k,'reference_camera':list(cam.location),'reference_light':list(light),'orthographic_bounds':b,'center':list(center),'ortho_scale':cam.data.ortho_scale,'view_direction':list(view),'reference_source':'authentic isolated game asset, non-heldout photo'})
(R/'card_capture_metadata.json').write_text(json.dumps(meta,indent=2))
