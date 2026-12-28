#!/usr/bin/env python3
"""Render the exact Godot shader's portable fragment kernel on Mesa EGL GLES3.
No Godot screenshot or physical-GPU claim. Outputs raw RGBA, metrics and
composite over a neutral dark backdrop to review the actual shader pixels.
Linux QA only, stdlib ctypes + NumPy + Pillow.
"""
import ctypes as C
import json, hashlib, os, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
os.environ.setdefault("EGL_PLATFORM","surfaceless")

root=Path(__file__).resolve().parents[2]
p=root/"shaders/dungeons/gateway_shadow_vortex.gdshader"
source=p.read_text()
kernel=source[source.index("float hash2"):source.index("\nvoid fragment() {")]
shader_bytes=kernel.encode()
out=Path(sys.argv[1] if len(sys.argv)>1 else "shadow-portal-gles-review")
out.mkdir(parents=True,exist_ok=True)
EGL=C.CDLL("libEGL.so.1")
GL=C.CDLL("libGLESv2.so.2")
P=C.c_void_p
I=C.c_int
U=C.c_uint
F=C.c_float
B=C.c_char_p

def bind(lib,name,result,args):
 f=getattr(lib,name);f.restype=result;f.argtypes=args;return f

eglGetDisplay=bind(EGL,"eglGetDisplay",P,[P])
eglInitialize=bind(EGL,"eglInitialize",U,[P,C.POINTER(I),C.POINTER(I)])
eglBindAPI=bind(EGL,"eglBindAPI",U,[U])
eglChooseConfig=bind(EGL,"eglChooseConfig",U,[P,C.POINTER(I),C.POINTER(P),I,C.POINTER(I)])
eglCreatePbufferSurface=bind(EGL,"eglCreatePbufferSurface",P,[P,P,C.POINTER(I)])
eglCreateContext=bind(EGL,"eglCreateContext",P,[P,P,P,C.POINTER(I)])
eglMakeCurrent=bind(EGL,"eglMakeCurrent",U,[P,P,P,P])
eglDestroyContext=bind(EGL,"eglDestroyContext",U,[P,P])
eglDestroySurface=bind(EGL,"eglDestroySurface",U,[P,P])
eglTerminate=bind(EGL,"eglTerminate",U,[P])
def arr(*v):return (I*len(v))(*v)
display=eglGetDisplay(None)
assert display
major,minor=I(),I()
assert eglInitialize(display,C.byref(major),C.byref(minor))
assert eglBindAPI(0x30A0) # EGL_OPENGL_ES_API
cfg=P();n=I()
assert eglChooseConfig(display,arr(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038),C.byref(cfg),1,C.byref(n)) and n.value
W,H=768,768
surface=eglCreatePbufferSurface(display,cfg,arr(0x3057,W,0x3056,H,0x3038));assert surface
context=eglCreateContext(display,cfg,None,arr(0x3098,3,0x3038));assert context
assert eglMakeCurrent(display,surface,surface,context)
getstr=bind(GL,"glGetString",B,[U])
create_shader=bind(GL,"glCreateShader",U,[U])
shader_source=bind(GL,"glShaderSource",None,[U,I,C.POINTER(B),C.POINTER(I)])
compile_shader=bind(GL,"glCompileShader",None,[U])
shaderiv=bind(GL,"glGetShaderiv",None,[U,U,C.POINTER(I)])
shaderlog=bind(GL,"glGetShaderInfoLog",None,[U,I,C.POINTER(I),P])
create_program=bind(GL,"glCreateProgram",U,[])
attach=bind(GL,"glAttachShader",None,[U,U])
link=bind(GL,"glLinkProgram",None,[U])
programiv=bind(GL,"glGetProgramiv",None,[U,U,C.POINTER(I)])
programlog=bind(GL,"glGetProgramInfoLog",None,[U,I,C.POINTER(I),P])
use=bind(GL,"glUseProgram",None,[U])
location=bind(GL,"glGetUniformLocation",I,[U,B])
uniform=bind(GL,"glUniform1f",None,[I,F])
viewport=bind(GL,"glViewport",None,[I,I,I,I])
draw=bind(GL,"glDrawArrays",None,[U,I,I])
read=bind(GL,"glReadPixels",None,[I,I,I,I,U,U,P])
finish=bind(GL,"glFinish",None,[])
disable=bind(GL,"glDisable",None,[U])
error=bind(GL,"glGetError",U,[])
vsrc=b"""#version 300 es
precision highp float;
out vec2 uv;
void main() {
 vec2 p=vec2(gl_VertexID==1 ? 3.0 : -1.0,gl_VertexID==2 ? 3.0 : -1.0);
 gl_Position=vec4(p,0.0,1.0);
 uv=vec2(p.x*0.5+0.5,1.0-(p.y*0.5+0.5));
}
"""
fsrc=(f"""#version 300 es
precision highp float;
in vec2 uv;
uniform float sim_time;
uniform float pattern_seed;
uniform float linear_out;
out vec4 color;
{kernel}
void main() {{
 vec4 pixel=portal_sample(uv,sim_time,pattern_seed);
 color=vec4(pixel.a<0.002 ? vec3(0.0) : (linear_out>0.5 ? srgb_to_linear(pixel.rgb) : pixel.rgb), pixel.a<0.002 ? 0.0:pixel.a);
}}
""").encode()

def compile_one(kind,src):
 handle=create_shader(kind);ptr=B(src);size=I(len(src))
 shader_source(handle,1,C.byref(ptr),C.byref(size));compile_shader(handle)
 status=I();shaderiv(handle,0x8B81,C.byref(status))
 if not status.value:
  log=C.create_string_buffer(8192);shaderlog(handle,len(log),None,log);raise RuntimeError(log.value.decode())
 return handle

program=create_program()
attach(program,compile_one(0x8B31,vsrc));attach(program,compile_one(0x8B30,fsrc));link(program)
status=I();programiv(program,0x8B82,C.byref(status))
if not status.value:
 log=C.create_string_buffer(8192);programlog(program,len(log),None,log);raise RuntimeError(log.value.decode())
use(program);viewport(0,0,W,H)
disable(0x0BE2) # GL_BLEND; retain raw fragment pixels
disable(0x0BD0) # GL_DITHER
lt=location(program,b"sim_time");ls=location(program,b"pattern_seed");ll=location(program,b"linear_out")
assert min(lt,ls,ll)>=0
def frame(seed,t,linear=False):
 uniform(lt,t);uniform(ls,seed);uniform(ll,float(linear));draw(4,0,3);finish()
 a=np.empty((H,W,4),dtype=np.uint8)
 read(0,0,W,H,0x1908,0x1401,a.ctypes.data_as(P))
 assert not error()
 return a[::-1].copy()

def composite(frame):
 a=frame.astype(np.float32)/255
 # Neutral checker behind the shader for opacity QA, not a game backdrop.
 y,x=np.mgrid[:H,:W]
 g=(.115+.035*((x//64+y//64)%2)+.055*(1-y/H))
 bg=np.stack([g*.75,g*.82,g],axis=-1)
 rgb=a[:,:,:3]*a[:,:,3:]+bg*(1-a[:,:,3:])
 return Image.fromarray(np.uint8(np.clip(rgb*255,0,255)),"RGB")

names=["Hall of Mirrors","Mountain of Knives","Cauldron of Reincarnation","Dragon King's Vault","Weaver Maiden's Loom"]
rows=[];gallery=Image.new("RGB",(5*W, H+44),(14,14,19));d=ImageDraw.Draw(gallery)
for i,name in enumerate(names):
 seed=(i+1)*1.731
 a=frame(seed,1.6)
 b=frame(seed,2.8)
 lin=frame(seed,1.6,True)
 image=Image.fromarray(a,"RGBA");image.save(out/f"portal_{i+1:02d}_raw.png")
 c=composite(a);gallery.paste(c,(i*W,0));d.text((i*W+14,H+12),name,fill=(240,240,240))
 alpha=a[:,:,3];rgb=a[:,:,:3].astype(np.int16)
 border=np.concatenate([alpha[0],alpha[-1],alpha[:,0],alpha[:,-1]])
 yy,xx=np.mgrid[:H,:W]
 center=((xx-W/2)/(W*.06))**2+((yy-H/2)/(H*.06))**2<1.
 rgbf=rgb/255.
 pred=np.where(rgbf<.04045,rgbf/12.92,((rgbf+.055)/1.055)**2.4)
 mask=alpha>24
 linear_mae=float(np.abs(pred[mask]-lin[:,:,:3][mask]/255.).mean())
 # Distinct pink/jade chroma outside the otherwise dark core.
 pink=(rgb[:,:,0]>145)&(rgb[:,:,0]>rgb[:,:,1]*1.10)&(rgb[:,:,2]>80)&(alpha>20)
 jade=(rgb[:,:,1]>145)&(rgb[:,:,1]>rgb[:,:,0]*1.10)&(rgb[:,:,2]>80)&(alpha>20)
 changed=np.abs(a.astype(np.int16)-b.astype(np.int16)).max(2)>15
 stats={"dungeon":name,"outside_border_alpha_max":int(border.max()),"dark_core_alpha_mean":float(alpha[center].mean()/255.),"dark_core_rgb_mean":float(rgb[center].mean()/255.),"pink_pixels":int(pink.sum()),"jade_pixels":int(jade.sum()),"temporal_changed_fraction":float(changed.mean()),"linear_transfer_mae":linear_mae}
 assert stats["outside_border_alpha_max"]==0
 assert stats["dark_core_alpha_mean"]>.85 and stats["dark_core_rgb_mean"]<.13
 assert stats["pink_pixels"]>0 and stats["jade_pixels"]>0
 assert .008<stats["temporal_changed_fraction"]<.95
 assert linear_mae<.004
 rows.append(stats)
gallery.save(out/"Shadow-Portals-GLES-Shader-Review.jpg",quality=92)
report={"driver":getstr(0x1F01).decode(),"api":getstr(0x1F02).decode(),"egl":[major.value,minor.value],"kernel_sha256":hashlib.sha256(shader_bytes).hexdigest(),"source_sha256":hashlib.sha256(source.encode()).hexdigest(),"resolution":[W,H],"rows":rows,"scope":"Actual EGL GLES3 shader-kernel pixels, exact shared portable function; neutral checker composite, no engine/game/world/physical-device screenshot or frame-time claim."}
(out/"metrics.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
eglMakeCurrent(display,None,None,None);eglDestroyContext(display,context);eglDestroySurface(display,surface);eglTerminate(display)
