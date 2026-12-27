"""One-shot local sidecar, no socket or remote service. Atomic reply protocol."""
import argparse,hashlib,json,os,re,sys,io
from pathlib import Path
from backend import Registry,Model,Scheduler,BackendError
import numpy as np
P=argparse.ArgumentParser();P.add_argument('--job-dir',type=Path,required=True);a=P.parse_args()
root=Path(__file__).resolve().parent.parent
job=a.job_dir.resolve(strict=True)
# Job is a freshly created local directory; input paths cannot be supplied
# inside request. Refuse unexpected symlinks in protocol filenames.
if not job.is_dir() or not re.fullmatch(r'job_[0-9a-f]{32}',job.name):
 raise SystemExit('Invalid job directory')
def path(name):
 p=job/name
 if p.is_symlink():raise BackendError('Protocol symlink rejected')
 return p
def atomic(name,data):
 dst=path(name);tmp=path(name+'.tmp')
 if dst.exists() or tmp.exists():raise BackendError('Unexpected existing result file')
 with tmp.open('xb') as f:f.write(data);f.flush();os.fsync(f.fileno())
 os.replace(tmp,dst)
def fingerprint(data):return hashlib.sha256(data).hexdigest()
def read_request():
 p=path('request.json')
 if not p.is_file() or p.stat().st_size>16384:raise BackendError('Malformed request file')
 d=json.loads(p.read_text('utf-8'))
 if not isinstance(d,dict) or set(d)!={'protocol','nonce','command','devices','gpu_count','fallback','batch','cpu_workers'}:raise BackendError('Malformed request fields')
 if d['protocol']!=1 or not isinstance(d['nonce'],str) or d['nonce']!=job.name[4:]:raise BackendError('Nonce mismatch')
 if d['command'] not in ('probe','infer'):raise BackendError('Unknown operation')
 if not isinstance(d['devices'],list) or len(d['devices'])>8 or any(not isinstance(x,str) or len(x)>256 for x in d['devices']):raise BackendError('Invalid device list')
 if d['gpu_count'] is not None and (type(d['gpu_count']) is not int or not 1<=d['gpu_count']<=8):raise BackendError('Invalid GPU count')
 if type(d['fallback']) is not bool:raise BackendError('Invalid fallback flag')
 for k,maximum in [('batch',65536),('cpu_workers',32)]:
  if type(d[k]) is not int or not 1<=d[k]<=maximum:raise BackendError('Invalid '+k)
 if d['command']=='probe' and (d['devices'] or d['gpu_count'] is not None or d['fallback']):raise BackendError('Probe cannot select devices')
 return d
def render(v,honey):
 h,w=v.shape[:2];alpha=v[...,0,None];l=v[...,1,None]
 xx,yy=np.meshgrid(np.linspace(-1,1,w),np.linspace(1,0,h))
 halo=np.exp(-4*(xx*xx+.48*(yy-.48)**2))
 bg=np.array([.012,.019,.028])+halo[...,None]*np.array([.023,.03,.041])
 amb=np.array([.28,.13,.045] if honey else [.15,.18,.24]);sun=np.array([1.02,.73,.28] if honey else [.78,.86,.92])
 c=np.clip(bg*(1-alpha)+alpha*amb+l*sun,0,1)**(1/2.2)
 return np.concatenate([np.uint8(c*255+.5),np.full((h,w,1),255,np.uint8)],axis=-1)
nonce=job.name[4:];command="unknown"
try:
 d=read_request();command=d['command']
 r=Registry()
 if command=='probe':
  payload={'devices':[x.public() for x in r.devices],'issues':r.issues}
 else:
  selected,why=r.select(d['devices'],d['gpu_count'],d['fallback'])
  m=Model(root/'assets/weights.npz')
  meta=json.loads((root/'assets/capture_meta.json').read_text())
  chunks=sorted((root/'assets').glob('capture_*.bin'))
  if len(chunks)!=8 or any(x.is_symlink() or x.stat().st_size>180000 for x in chunks):raise BackendError('Captured feature chunks unavailable or malformed')
  sample=b''.join(x.read_bytes() for x in chunks)
  if m.sha256!=meta['model_sha256'] or fingerprint(sample)!=meta['sample_sha256']:raise BackendError('Model/sample fingerprint mismatch')
  with np.load(io.BytesIO(sample),allow_pickle=False) as cap:
   if set(cap.files)!={'features','base'} or cap['features'].shape!=(meta['height'],meta['width'],23) or cap['base'].shape!=(meta['height'],meta['width'],2):raise BackendError('Invalid captured feature layout')
   with Scheduler(r,m,selected,d['batch'],d['cpu_workers']) as s:out,audit=s.infer(cap['features'],cap['base'])
  if out.shape!=(meta['height'],meta['width'],2) or not np.isfinite(out).all() or np.any(out<0) or np.any(out>1) or np.any(out[...,1]>out[...,0]):raise BackendError('Malformed optical output')
  rgba=render(out,meta['honey']).tobytes(order='C')
  # Both optical and display buffers fingerprinted. Godot uses RGBA for
  # display and validates the actual optical sample, never a stock image.
  optical=np.ascontiguousarray(out,dtype='<f4').tobytes(order='C')
  atomic('optical.bin',optical);atomic('preview.rgba',rgba)
  payload={'selected':[x.public() for x in selected],'fallback_reason':why,'audit':audit,'width':meta['width'],'height':meta['height'],'model_sha256':m.sha256,'sample_sha256':meta['sample_sha256'],'optical_sha256':fingerprint(optical),'preview_sha256':fingerprint(rgba)}
 response={'protocol':1,'nonce':nonce,'command':command,'ok':True,'payload':payload,'error':''}
except Exception as e:
 response={'protocol':1,'nonce':nonce,'command':command,'ok':False,'payload':{},'error':str(e)[:1000]}
try:atomic('reply.json',json.dumps(response,allow_nan=False,separators=(',',':')).encode('utf-8'))
except Exception as e:raise SystemExit(str(e))
sys.exit(0 if response['ok'] else 2)
