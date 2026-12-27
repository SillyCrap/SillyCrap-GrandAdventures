"""Real shader parity against the exact aligned-card original Python feature
extractor and trained weights. Actual EGL/GLES3; not a native FPS test."""
from pathlib import Path
import ctypes as c,sys,os,re,json,time
import numpy as np
from PIL import Image,ImageDraw,ImageFont
base=Path(__file__).resolve().parents[2];R=base/'tools/neural_cardboard/authoring'
raw_dir=Path(os.environ.get('CARD_RAW_DIR',str(base/'repro')))
weights=np.load(R/'weights.npz')
bounds=weights['bounds']
# Load original frozen authoring functions without executing training or rewriting images.
source=(R/'train_aligned.py').read_text()
defs=source[source.index('def rays('):source.index('def select(')]
defs=defs.replace('CARDS,CARD_META=make_cards()',"""CARDS=[np.asarray(Image.open(R/f'Card_{k}.png').convert('RGBA')).astype(np.float32)/255 for k in (1,2,3)];CARD_META=json.loads((R/'reference_cards.json').read_text())""")
exec(defs,globals())
GW=[weights[f'GW{k}'] for k in range(4)];GB=[weights[f'GB{k}'] for k in range(4)]
CW=[weights[f'CW{k}'] for k in range(3)];CB=[weights[f'CB{k}'] for k in range(3)]
def forward(x,W,B):
 for i,(w,b) in enumerate(zip(W,B)):
  x=x@w+b
  if i<len(W)-1:x=np.maximum(x,0)
 return x
def prediction(x,e):
 g=forward(x,GW,GB)
 c=forward(np.concatenate([g[:,2:],e],1),CW,CB)
 return 1/(1+np.exp(-np.clip(g[:,:1],-20,20))),np.clip(g[:,1:2],0,1),np.clip(c,0,1)
exec(source[source.index('def image(d,neutral=False):'):source.index('imgs=[];abl=[]')],globals())
PRESETS=[
(np.array([4.53276205,.14244778,2.27426314]),np.array([-.65287554,-.31799075,.6874848])),
(np.array([2.67398834,-3.26968622,2.29930997]),np.array([.3643657,-.55358803,.74885106]))]
E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2');P=c.c_void_p;I=c.c_int;U=c.c_uint;F=c.c_float
def bind(lib,n,r,*arg):
 f=getattr(lib,n);f.restype=r;f.argtypes=arg;return f
def egl(n,r,*arg):return bind(E,n,r,*arg)
def gl(n,r,*arg):return bind(G,n,r,*arg)
dpy=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None)
a=I();b=I();assert egl('eglInitialize',U,P,P,P)(dpy,c.byref(a),c.byref(b));assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038)
cfg=P();n=I();assert egl('eglChooseConfig',U,P,P,P,I,P)(dpy,attrs,c.byref(cfg),1,c.byref(n)) and n.value
ctx=egl('eglCreateContext',P,P,P,P,P)(dpy,cfg,None,(I*3)(0x3098,3,0x3038));assert ctx
surf=egl('eglCreatePbufferSurface',P,P,P,P)(dpy,cfg,(I*5)(0x3057,1,0x3056,1,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(dpy,surf,surf,ctx)
print('Renderer:',gl('glGetString',c.c_char_p,U)(0x1F01).decode(),flush=True)
def chk():
 e=gl('glGetError',U)();assert e==0,hex(e)
def shader_src(name):
 s=(base/'shaders/cardboard'/name.removeprefix('cardboard/')).read_text()
 s=re.sub(r'#include "res://shaders/(.*?)"',lambda m:shader_src(m.group(1)),s)
 s=re.sub(r'^shader_type .*?;\s*|^render_mode .*?;\s*','',s,flags=re.M)
 s=re.sub(r'(uniform\s+\w+\s+\w+)\s*:\s*[^;]+;',r'\1;',s)
 s=re.sub(r'(uniform\s+\w+\s+\w+)\s*=\s*[^;]+;',r'\1;',s)
 return s
vs='#version 300 es\nvoid main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));gl_Position=vec4(p*2.-1.,0,1);}'
fs='#version 300 es\nprecision highp float;precision highp int;precision highp sampler2D;out vec4 COLOR;uniform vec2 target_size;\n#define UV (gl_FragCoord.xy/target_size)\n'+shader_src('cardboard.gdshader').replace('void fragment()','void main()')
def shader(kind,s):
 sh=gl('glCreateShader',U,U)(kind);data=c.c_char_p(s.encode())
 gl('glShaderSource',None,U,I,P,P)(sh,1,c.byref(data),None);gl('glCompileShader',None,U)(sh)
 ok=I();gl('glGetShaderiv',None,U,U,P)(sh,0x8B81,c.byref(ok))
 if not ok.value:
  log=c.create_string_buffer(64000);gl('glGetShaderInfoLog',None,U,I,P,P)(sh,len(log),None,log);raise RuntimeError(log.value.decode())
 return sh
prog=gl('glCreateProgram',U)()
for k,src in [(0x8b31,vs),(0x8b30,fs)]:
 sh=shader(k,src);gl('glAttachShader',None,U,U)(prog,sh);gl('glDeleteShader',None,U)(sh)
gl('glLinkProgram',None,U)(prog);ok=I();gl('glGetProgramiv',None,U,U,P)(prog,0x8b82,c.byref(ok))
if not ok.value:
 log=c.create_string_buffer(64000);gl('glGetProgramInfoLog',None,U,I,P,P)(prog,len(log),None,log);raise RuntimeError(log.value.decode())
print('PASS actual analytic box / card / seven trained layers shader compiled',flush=True)
gl('glUseProgram',None,U)(prog)
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao)
gl('glDisable',None,U)(0x0bd0)
fbo=U();gl('glGenFramebuffers',None,I,P)(1,c.byref(fbo));gl('glBindFramebuffer',None,U,U)(0x8d40,fbo)
def tex(w,h,arr=None,float_tex=False):
 t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glBindTexture',None,U,U)(0xde1,t)
 for p,v in [(0x2801,0x2600),(0x2800,0x2600),(0x2802,0x812f),(0x2803,0x812f)]:
  gl('glTexParameteri',None,U,U,I)(0xde1,p,v)
 data=np.ascontiguousarray(arr,dtype='f' if float_tex else 'uint8') if arr is not None else None
 gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0xde1,0,0x8814 if float_tex else 0x8058,w,h,0,0x1908,0x1406 if float_tex else 0x1401,data.ctypes.data if data is not None else None);chk()
 return t
def uniform(name):return gl('glGetUniformLocation',I,U,c.c_char_p)(prog,name.encode())
def bindtex(name,t,i):
 gl('glActiveTexture',None,U)(0x84c0+i);gl('glBindTexture',None,U,U)(0xde1,t);gl('glUniform1i',None,I,I)(uniform(name),i)
res=json.loads((raw_dir/'resource_map.json').read_text())
textures={}
cards=np.concatenate([np.fromfile(raw_dir/f'card_{k}.bin',np.uint8).reshape(192,192,4) for k in (1,2,3)])
textures['images']=tex(192,576,cards)
textures['descriptor_tex']=tex(4,12,np.fromfile(raw_dir/'descriptor.bin',np.uint8))
for name in ['g0','g1','g2','g3','c0','c1','c2']:
 w,h,_=res['shapes'][name];textures[name]=tex(w,h,np.fromfile(raw_dir/(name+'.bin'),np.float32),True)
def render(cam,light,w,h,mode,group=-1,asset=0):
 out=tex(w,h,None,group>=0)
 gl('glFramebufferTexture2D',None,U,U,U,U,I)(0x8d40,0x8ce0,0xde1,out,0)
 assert gl('glCheckFramebufferStatus',U,U)(0x8d40)==0x8cd5
 for i,(name,t) in enumerate(textures.items()):bindtex(name,t,i)
 for name in ['camera','light']:gl('glUniform3f',None,I,F,F,F)(uniform(name),*(cam if name=='camera' else light))
 for name in ['target_size','resolution']:gl('glUniform2f',None,I,F,F)(uniform(name),w,h)
 for name,val in [('mode',mode),('debug_feature_group',group),('debug_asset',asset)]:gl('glUniform1i',None,I,I)(uniform(name),val)
 gl('glViewport',None,I,I,I,I)(0,0,w,h);gl('glDrawArrays',None,U,I,I)(4,0,3)
 result=np.empty((h,w,4),dtype='f' if group>=0 else np.uint8)
 gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,w,h,0x1908,0x1406 if group>=0 else 0x1401,result.ctypes.data);chk()
 gl('glDeleteTextures',None,I,P)(1,c.byref(out))
 return result if group>=0 else result[...,:3].astype('f')/255
def stats(x,y):
 e=np.abs(x-y);return dict(mae=float(e.mean()),p99=float(np.percentile(e,99)),max=float(e.max()),mse=float(np.mean(e**2)))
def reference(cam,light,w,h,neutral=False):
 d={'camera':cam,'light':light,'id':np.zeros((h,w,1),dtype='f'),'rgb':np.zeros((h,w,3),dtype='f')}
 return image(d,neutral)
def diagnostics(cam,l,w,h,neutral):
 ray=rays(cam,h,w);result=[]
 for k in range(3):
  hit,en,ex,f,e=box_features(cam,ray,l,k);cm,card,_=card_input(cam,ray,l,k,en,ex,neutral)
  hit&=cm;f=np.concatenate([f,card],-1);f=np.pad(f,((0,0),(0,0),(0,2)))
  gpu=[]
  for group in range(41):gpu.append(render(cam,l,w,h,2 if neutral else 1,group,k))
  g=np.concatenate(gpu,axis=-1)
  err=stats(g[hit],f[hit]);err['samples']=int(hit.sum());result.append(err)
  print('all 162 mapped features',k,'neutral',neutral,err,flush=True)
 return result
def compare_image(arrays,labels,path):
 h,w=arrays[0].shape[:2];scale=2 if w<=192 else 1
 W=w*scale+12;H=h*scale
 out=Image.new('RGB',(W*len(arrays)+12,H+80),(16,25,36));d=ImageDraw.Draw(out)
 font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
 small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15)
 d.text((12,4),'ACTUAL CARD-CONDITIONED SHADER • UNSEEN CAMERA',font=font,fill='white')
 for i,(arr,label) in enumerate(zip(arrays,labels)):
  x=12+i*W;d.text((x,32),label,font=small,fill='white')
  out.paste(Image.fromarray(np.uint8(np.clip(arr,0,1)*255+.5)).resize((w*scale,H),Image.Resampling.LANCZOS),(x,55))
 d.text((12,H+60),'Three original photos • analytic boxes • no detailed geometry or teacher inputs',font=small,fill='#aab7c4')
 out.save(path)
if __name__=='__main__':
 out=base/'evidence';out.mkdir(exist_ok=True)
 result={}
 for i,(cam,l) in enumerate(PRESETS):
  start=time.time()
  # Exact actual held-out cameras and lights, 192x120 runtime grid.
  w,h=192,120
  raw,pred,_,labels,_=reference(cam,l,w,h)
  _,neutral,_,neutral_labels,_=reference(cam,l,w,h,True)
  graw=render(cam,l,w,h,0);gpred=render(cam,l,w,h,1);gneutral=render(cam,l,w,h,2)
  result[str(i)]={'raw':stats(graw,raw),'learned':stats(gpred,pred),'neutral':stats(gneutral,neutral)}
  print('actual complete native composite',i,result[str(i)],'elapsed',time.time()-start,flush=True)
  compare_image([graw,gpred,gneutral],['Original one-picture cards','Actual learned shader','Neutralized picture diagnostic'],out/f'Cardboard-Native-{i}.png')
  if i==0:
   result[str(i)]['features']=diagnostics(cam,l,96,60,False)
   result[str(i)]['neutral_features']=diagnostics(cam,l,96,60,True)
 (out/'metrics.json').write_text(json.dumps(result,indent=2))
 assert all(x['raw']['mae']<.0025 and x['learned']['mae']<.003 and x['neutral']['mae']<.003 for x in result.values())
 assert all(x['mae']<.00015 and x['p99']<.001 for key in ['features','neutral_features'] for x in result['0'][key])
 print('PASS exact shader features and actual full composite parity',flush=True)
 gl('glDeleteFramebuffers',None,I,P)(1,c.byref(fbo));gl('glDeleteVertexArrays',None,I,P)(1,c.byref(vao))
 for t in textures.values():gl('glDeleteTextures',None,I,P)(1,c.byref(t))
 gl('glDeleteProgram',None,U)(prog)
 egl('eglMakeCurrent',U,P,P,P,P)(dpy,None,None,None);egl('eglDestroyContext',U,P,P)(dpy,ctx);egl('eglDestroySurface',U,P,P)(dpy,surf);egl('eglTerminate',U,P)(dpy)
 print('PASS explicit GPU test cleanup',flush=True)
