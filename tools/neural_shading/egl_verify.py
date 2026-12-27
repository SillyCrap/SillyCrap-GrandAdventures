"""Execute the same Godot neural shader core in a real GLES3 offscreen context.
Mesa software GL is used where no physical GPU exists; this is numerical
execution evidence, not a performance benchmark or native Godot GPU claim.
"""
import ctypes as c, ctypes.util as u, numpy as np, os, json
from pathlib import Path
from PIL import Image
E=c.CDLL('libEGL.so.1'); G=c.CDLL('libGLESv2.so.2'); P=c.c_void_p; I=c.c_int; U=c.c_uint; F=c.c_float
def bind(lib,name,rest,*args):
 f=getattr(lib,name); f.restype=rest;f.argtypes=list(args);return f
def egl(name,rest,*args):return bind(E,name,rest,*args)
def gl(name,rest,*args):return bind(G,name,rest,*args)
display=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None)
a=I();b=I(); assert egl('eglInitialize',U,P,P,P)(display,c.byref(a),c.byref(b))
assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038)
config=P();num=I();assert egl('eglChooseConfig',U,P,P,P,I,P)(display,attrs,c.byref(config),1,c.byref(num)) and num.value
ctx=egl('eglCreateContext',P,P,P,P,P)(display,config,None,(I*3)(0x3098,3,0x3038));assert ctx
# Real G-buffer samples at 256×160; all four materials, no original textures.
d=np.load('data_v2/frame_004.npz'); W,H=256,160
surf=egl('eglCreatePbufferSurface',P,P,P,P)(display,config,(I*5)(0x3057,W,0x3056,H,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(display,surf,surf,ctx)
print('Renderer',gl('glGetString',c.c_char_p,U)(0x1F01).decode(),flush=True)
source=Path('project/shaders/neural_material.gdshader').read_text()
core=source[source.index('const float PI_F'):source.index('vec3 blender_axis')]+source[source.index('float soft_visibility'):source.index('void fragment')]
body=source[source.index('void fragment'):].replace('void fragment()', 'void main()')
start=body.index('vec3 p ='); end=body.index('float f[66]')
body=body[:start]+'''ivec2 px=ivec2(gl_FragCoord.xy);
 vec3 p=texelFetch(pos_tex,px,0).xyz;
 vec3 n=normalize(texelFetch(normal_tex,px,0).xyz);
 vec2 uv=texelFetch(uv_tex,px,0).xy;
 int material_id=int(texelFetch(id_tex,px,0).r+0.5);
 if(material_id<1 || material_id>4){color=vec4(0.12,0.18,0.25,1.0);return;}
 vec3 l=normalize(light_blender);
 vec3 view=normalize(camera_blender-p);
 '''+body[end:]
body=body[:body.index('vec3 linear_rgb')]+ 'color=vec4(rgb,1.0);\n}'
fs='''#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform sampler2D weights, latent_a, latent_b, proxy_depth, pos_tex, normal_tex, uv_tex, id_tex;
uniform vec3 light_blender, camera_blender;
out vec4 color;
'''+core+body
vs='''#version 300 es
void main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));gl_Position=vec4(p*2.0-1.0,0,1);}
'''
def compile_shader(kind,src):
 sh=gl('glCreateShader',U,U)(kind); buf=c.c_char_p(src.encode());gl('glShaderSource',None,U,I,P,P)(sh,1,c.byref(buf),None);gl('glCompileShader',None,U)(sh)
 ok=I();gl('glGetShaderiv',None,U,U,P)(sh,0x8B81,c.byref(ok))
 if not ok.value:
  log=c.create_string_buffer(32000);gl('glGetShaderInfoLog',None,U,I,P,P)(sh,len(log),None,log);raise RuntimeError(log.value.decode())
 return sh
prog=gl('glCreateProgram',U)()
for kind,src in [(0x8B31,vs),(0x8B30,fs)]:gl('glAttachShader',None,U,U)(prog,compile_shader(kind,src))
gl('glLinkProgram',None,U)(prog);ok=I();gl('glGetProgramiv',None,U,U,P)(prog,0x8B82,c.byref(ok));assert ok.value
gl('glUseProgram',None,U)(prog)
def uniform(name):return gl('glGetUniformLocation',I,U,c.c_char_p)(prog,name.encode())
def tex(name,arr,unit):
 arr=np.ascontiguousarray(arr,np.float32);h,w=arr.shape[:2];channels=arr.shape[2] if arr.ndim==3 else 1
 assert channels in (1,4)
 t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84C0+unit)
 gl('glBindTexture',None,U,U)(0x0DE1,t)
 for param,val in [(0x2801,0x2600),(0x2800,0x2600),(0x2802,0x812F),(0x2803,0x812F)]:gl('glTexParameteri',None,U,U,I)(0x0DE1,param,val)
 gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x822E if channels==1 else 0x8814,w,h,0,0x1903 if channels==1 else 0x1908,0x1406,arr.ctypes.data)
 gl('glUniform1i',None,I,I)(uniform(name),unit)
root=Path('project/assets')
tex('weights',np.fromfile(root/'weights.bin',np.float32).reshape(131,67),0)
for unit,key in [(1,'latent_a'),(2,'latent_b')]:tex(key,np.fromfile(root/(key+'.bin'),np.float32).reshape(320,64,4),unit)
tex('proxy_depth',d['proxy_depth'],3)
for unit,key in [(4,'pos'),(5,'normal'),(6,'uv'),(7,'id')]:tex(key+'_tex',d[key],unit)
for key in ['light','camera']:gl('glUniform3f',None,I,F,F,F)(uniform(key+'_blender'),*d[key])
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao)
gl('glViewport',None,I,I,I,I)(0,0,W,H);gl('glDrawArrays',None,U,I,I)(4,0,3)
gl('glFinish',None)()
rgb=np.empty((H,W,4),np.uint8);gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,rgb.ctypes.data)
err=gl('glGetError',U)();assert err==0,hex(err)
Image.fromarray(rgb[...,:3]).save('gles_actual.png')
# Reimplement the training exact input and baseline; test pixelwise shader parity.
pos=d['pos'][...,:3];normal=d['normal'][...,:3]; normal/=np.maximum(np.linalg.norm(normal,axis=-1,keepdims=True),1e-5);uv=d['uv'][...,:2];ids=d['id'][...,0].astype(int).clip(0,4)
light=np.broadcast_to(d['light'],pos.shape);view=d['camera']-pos;view/=np.maximum(np.linalg.norm(view,axis=-1,keepdims=True),1e-5)
parts=[pos/4,normal,uv,light,view,np.eye(5)[ids][...,1:],(normal*light).sum(-1,keepdims=True),d['visibility'][...,None]]
for f in [1,2,4]:parts.extend([np.sin(pos*f*np.pi),np.cos(pos*f*np.pi)])
for f in [1,2,4,8,16]:parts.extend([np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi)])
x=np.concatenate(parts,axis=-1).astype(np.float32);weights=np.load('weights_proxy64.npz');latent=weights['E']
uv2=np.clip(uv,0,1)*63;lo=np.floor(uv2).astype(int);frac=uv2-lo
h=np.zeros((H,W,8),np.float32)
for dx,dy in [(0,0),(1,0),(0,1),(1,1)]:
 k=(ids,np.minimum(lo[...,1]+dy,63),np.minimum(lo[...,0]+dx,63))
 w=(frac[...,0] if dx else 1-frac[...,0])*(frac[...,1] if dy else 1-frac[...,1])
 h+=latent[k]*w[...,None]
x=np.concatenate([x,h],axis=-1)
for j in range(3):
 x=x@weights[f'W{j}']+weights[f'B{j}']
 x=np.maximum(x,0) if j<2 else np.clip(x,0,1)
mask=(ids>0)&(d['rgb'][...,3]>.98) # ignore multisample/discontinuity edge
delta=np.abs(rgb[...,:3]/255-x)[mask]
print('Shader parity',len(delta),'mean',float(delta.mean()),'p99',float(np.percentile(delta,99)),'max',float(delta.max()),flush=True)
assert delta.mean()<.006 and np.percentile(delta,99)<.018
