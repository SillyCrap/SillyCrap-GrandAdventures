import pathlib,json,struct,hashlib,numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import sys
# Root contains fishing-net/fishing-net.glb and fish-drying-rack/fish-drying-rack.glb.
root=pathlib.Path(sys.argv[1]);
def load(slug):
 p=root/slug/(slug+'.glb');raw=p.read_bytes();assert hashlib.sha256(raw).hexdigest()=={'fishing-net':'156f1f8bba237bc86ce3815c3262c9ca5d381de7de00f7130f7ab101a7f8ace1','fish-drying-rack':'d6217805ebba35af371a13086928b9151fa277ece84349b32ea7254b0925680c'}[slug];n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=bytearray(raw[28+n:]);return d,b,raw

def extract(slug,name,choose):
 d,b,raw=load(slug);pr=d['meshes'][0]['primitives'][0];a=pr['attributes']
 def access(i):
  k=d['accessors'][i];v=d['bufferViews'][k['bufferView']];typ={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[k['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[k['type']];return np.ndarray((k['count'],num),dtype=typ,buffer=b,offset=v.get('byteOffset',0)+k.get('byteOffset',0),strides=(v.get('byteStride',num*np.dtype(typ).itemsize),np.dtype(typ).itemsize)).copy()
 P=access(a['POSITION']);I=access(pr['indices']).reshape(-1,3);U,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=iv[I];E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);G=coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(U),len(U)));n,L=connected_components(G,directed=False);labels=L[iv];tri=labels[I[:,0]];assert np.all(tri[:,None]==labels[I]);chosen=[j for j in range(n) if choose(j,P[labels==j])];J=I[np.isin(tri,chosen)];verts,inverse=np.unique(J,return_inverse=True); I2=inverse.astype('<u4').reshape(-1,1); P2=P[verts];lo=P2.min(0);hi=P2.max(0)
 def append(v,old_idx,target):
  old=d['accessors'][old_idx];b.extend(b'\0'*(-len(b)%4));offset=len(b);blob=v.tobytes();b.extend(blob);bv=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':offset,'byteLength':len(blob),'target':target});new={'bufferView':bv,'componentType':old['componentType'],'count':len(v),'type':old['type']}
  if target==34963:new['componentType']=5125
  if 'normalized' in old:new['normalized']=old['normalized']
  if 'min' in old or target==34963:new['min']=v.min(0).tolist();new['max']=v.max(0).tolist()
  d['accessors'].append(new);return len(d['accessors'])-1
 for key,old in list(a.items()):a[key]=append(access(old)[verts],old,34962)
 pr['indices']=append(I2,pr['indices'],34963);d['nodes'][0]['translation']=[-float((lo[0]+hi[0])/2),-float(lo[1]),-float((lo[2]+hi[2])/2)];d['nodes'][0]['name']=name+'_body';d['nodes'][1]['name']=name;d['meshes'][0]['name']=name
 b.extend(b'\0'*(-len(b)%4));d['buffers'][0]['byteLength']=len(b);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4);out=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b
 (root/(name+'.glb')).write_bytes(out);print(name,len(J),'tris',len(verts),'vertices','bounds',(hi-lo).tolist(),'components',chosen,'sha',hashlib.sha256(out).hexdigest())
 return {'source':slug,'source_sha256':hashlib.sha256(raw).hexdigest(),'sha256':hashlib.sha256(out).hexdigest(),'bytes':len(out),'triangles':len(J),'size_m':(hi-lo).tolist(),'component_ids':chosen,'geometry':'exact selected source triangle indices/attributes; omitted other disconnected components; recentered at foot; all original image and PBR bytes retained'}
meta={}
meta['g3d_coiled_rope']=extract('fishing-net','g3d_coiled_rope',lambda j,p:j==89)
meta['g3d_hanging_net']=extract('fishing-net','g3d_hanging_net',lambda j,p:j==0 or (9<=j<=101 and j!=89))
meta['g3d_dried_fish_line']=extract('fish-drying-rack','g3d_dried_fish_line',lambda j,p:j==11 or (p[:,0].min()>-.8 and p[:,0].max()<.8 and p[:,1].min()>.96 and p[:,1].max()<1.56 and np.abs(p[:,2]).max()<.11))
(root/'derivatives.json').write_text(json.dumps(meta,indent=2)+'\n')
