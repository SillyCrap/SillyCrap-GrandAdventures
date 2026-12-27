"""Bake original two-tone supernatural veins on the authentic ordinary Bear UV.
No model, skin, material or source texture is edited. Inputs are the exact
ordinary bear.glb and its embedded texture, not Tarot #8 or Belton.
Usage: python author_bear_corruption_emission.py bear.glb output.png [early|stage1|stage2|stage3|stage4|stage5]
Default early is the original exact approved atlas. Stages 1–5 add progressive limb-only veins.
Dependencies: numpy, Pillow. +Y up/+Z face.
"""
import io, json, pathlib, struct, sys
import numpy as np
from PIL import Image, ImageFilter

def bake(source, output, stage="early"):
    if stage not in ("early","stage1","stage2","stage3","stage4","stage5"):raise ValueError("unknown corruption stage")
    band=0 if stage=="early" else int(stage[-1])
    raw=pathlib.Path(source).read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    gltf=json.loads(raw[20:20+n]); data=raw[20+n+8:]
    prim=gltf['meshes'][0]['primitives'][0]
    def read(i):
        a=gltf['accessors'][i];v=gltf['bufferViews'][a['bufferView']]
        width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        dtype={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
        return np.frombuffer(data,dtype=dtype,count=a['count']*width,
            offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],width)
    verts=read(prim['attributes']['POSITION'])
    uv=read(prim['attributes']['TEXCOORD_0'])
    tris=read(prim['indices']).reshape(-1,3)
    if not (np.allclose(verts.min(0),[-.3860454,0,-.2941915],atol=.002)
            and np.allclose(verts.max(0),[.3860454,1,.2941915],atol=.002)):
        raise ValueError('Unexpected ordinary Bear master dimensions; re-author eye fit')
    view=gltf['bufferViews'][gltf['images'][0]['bufferView']]
    tex=Image.open(io.BytesIO(data[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGB')
    W,H=tex.size
    pixels=np.asarray(tex,dtype=np.float32)/255
    xyz=np.zeros((H,W,3),dtype=np.float32)
    known=np.zeros((H,W),dtype=bool)
    xy=uv*np.asarray([W,H],np.float32)
    for f in tris:
        a,c,e=xy[f]
        mi=np.maximum(np.floor(np.min([a,c,e],axis=0)).astype(int),0)
        ma=np.minimum(np.ceil(np.max([a,c,e],axis=0)).astype(int),[W-1,H-1])
        if np.any(ma<mi):continue
        xx,yy=np.meshgrid(np.arange(mi[0],ma[0]+1)+.5,np.arange(mi[1],ma[1]+1)+.5)
        dx,dy=xx-a[0],yy-a[1]; u=c-a;w=e-a;den=u[0]*w[1]-u[1]*w[0]
        if abs(den)<1e-8:continue
        c1=(dx*w[1]-dy*w[0])/den; c2=(u[0]*dy-u[1]*dx)/den; c0=1-c1-c2
        inside=(c0>=0)&(c1>=0)&(c2>=0)
        area=xyz[mi[1]:ma[1]+1,mi[0]:ma[0]+1]
        area[inside]=(c0[...,None]*verts[f[0]]+c1[...,None]*verts[f[1]]+c2[...,None]*verts[f[2]])[inside]
        known[mi[1]:ma[1]+1,mi[0]:ma[0]+1] |= inside
    x,y,z=np.moveaxis(xyz,-1,0)
    luma=pixels@np.array([.2126,.7152,.0722],np.float32)
    def smooth(v,lo,hi):
        t=np.clip((v-lo)/(hi-lo),0,1);return t*t*(3-2*t)
    # Only actual dark sculpted fur, not towel, white wraps, red gloves,
    # teeth, mouth or painted boxing belt. Veins follow hand-authored
    # rest-space lightning scratches rather than UV-space noise.
    fur=(1-smooth(luma,.21,.34))*(1-smooth(pixels[...,0]-pixels[...,1],.08,.20))
    fur*=known
    front=smooth(z,.025,.11)
    back=1-smooth(z,-.12,-.04)
    def path_distance(points):
        out=np.full((H,W),10.,np.float32)
        for a,b in zip(points,points[1:]):
            a=np.asarray(a);b=np.asarray(b);u=b-a
            t=np.clip(((x-a[0])*u[0]+(y-a[1])*u[1])/np.dot(u,u),0,1)
            out=np.minimum(out,np.hypot(x-a[0]-t*u[0],y-a[1]-t*u[1]))
        return out
    # Asymmetric facial cracks lead from both eyes through the original
    # fur/muzzle border, while torso/shoulder branches grow on the body.
    front_p=[
        [(-.025,.851),(-.043,.841),(-.050,.823),(-.081,.817),(-.092,.795),(-.112,.786)],
        [(-.044,.842),(-.058,.856),(-.077,.864),(-.087,.878)],
        [(-.020,.864),(-.004,.887),(-.015,.903),(.002,.928)],
        [(-.115,.718),(-.100,.686),(-.119,.664),(-.081,.643),(-.092,.607),(-.052,.575)],
        [(-.119,.664),(-.158,.643),(-.148,.612)],
        [(-.280,.768),(-.253,.737),(-.266,.702),(-.229,.686),(-.247,.644)],
        [(-.267,.615),(-.291,.585),(-.278,.563),(-.315,.530)],
    ]
    front_g=[
        [(.083,.852),(.106,.836),(.098,.816),(.135,.798),(.145,.775)],
        [(.107,.836),(.125,.853),(.140,.854),(.151,.874)],
        [(.074,.866),(.081,.895),(.062,.909),(.078,.936)],
        [(.123,.731),(.145,.698),(.128,.663),(.164,.640),(.139,.611),(.156,.573)],
        [(.128,.663),(.094,.634),(.102,.602)],
        [(.275,.776),(.251,.742),(.270,.713),(.238,.686),(.26,.648)],
        [(.291,.601),(.265,.577),(.294,.553),(.283,.527)],
    ]
    back_p=[
        [(-.116,.89),(-.094,.846),(-.125,.812),(-.092,.772),(-.116,.718),(-.069,.679)],
        [(-.135,.765),(-.187,.734),(-.164,.699),(-.210,.667)],
        [(-.20,.64),(-.232,.605),(-.212,.57),(-.249,.533)],
    ]
    back_g=[
        [(.117,.88),(.086,.847),(.125,.815),(.092,.765),(.120,.724),(.072,.674)],
        [(.125,.815),(.17,.789),(.159,.749),(.205,.728)],
        [(.20,.645),(.232,.601),(.211,.577),(.253,.534)],
    ]
    def lines(paths,gate):
        dist=np.min([path_distance(p) for p in paths],axis=0)
        core=(1-smooth(dist,.0018,.0042))
        halo=(1-smooth(dist,.004,.012))
        return (.36*core+.09*halo)*fur*gate
    pink=np.maximum(lines(front_p,front),lines(back_p,back)*.71)
    green=np.maximum(lines(front_g,front),lines(back_g,back)*.71)
    # Measured eye spheroids from actual front geometry. Strong sclera
    # glows, pupil remains darker and is recognizably the original eye.
    def eye(cx,cy,rx,ry,minz):
        t=np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2)
        contour=1-smooth(t,.58,1.02)
        brightness=.34+.66*smooth(luma,.12,.80)
        return contour*brightness*smooth(z,minz,minz+.018)*known
    pink=np.maximum(pink,.98*eye(-.018,.855,.017,.012,.143))
    green=np.maximum(green,.98*eye(.073,.849,.016,.012,.130))
    if band>0:
        # Extra *narrow* limb fissures mapped onto the real gloves,
        # wrist wraps, paw fur and ankle wraps in the measured front
        # orthographic study. Skin UV interpolation keeps them attached
        # to the original deformation, not floating paint/geometry.
        def view_path(points):
            return [((px-425.)/950.,(975.-py)/950.) for px,py in points]
        hand_left=[
            [(231,333),(252,353),(245,374),(278,388),(269,408),(300,430),(278,452),(251,469)],
            [(245,374),(215,386),(227,407),(194,421)],
            [(269,408),(309,413),(322,395)],
            [(251,449),(220,440),(203,462),(179,455)],
            [(252,353),(274,340),(292,356),(312,352)],
        ]
        hand_right=[
            [(640,237),(667,257),(650,281),(687,294),(680,319),(707,337),(703,366),(690,389),(713,398),(690,423)],
            [(650,281),(618,293),(634,314),(605,330)],
            [(680,319),(716,310),(731,332)],
            [(701,365),(665,373),(680,391),(650,409)],
            [(667,257),(694,247),(706,268),(726,264)],
        ]
        # Complementary diagonal color on the feet (opposite their
        # corresponding gloves). Branches cross real fur and wraps
        # without bathing the whole glove or paw in emissive color.
        foot_left=[
            [(211,884),(198,905),(167,915),(163,935),(138,954)],
            [(198,905),(226,914),(216,935),(240,947),(252,958)],
            [(163,935),(185,947),(179,965)],
            [(211,884),(185,875),(168,897)],
            [(184,949),(198,940),(208,964)],
        ]
        foot_right=[
            [(606,884),(625,906),(613,928),(643,938),(660,961)],
            [(625,906),(650,899),(673,919),(696,925),(709,946)],
            [(643,938),(624,952),(611,967)],
            [(606,884),(578,876),(561,896)],
            [(641,939),(665,950),(690,943),(703,958)],
        ]
        # The staged texture controls arc extent: one to five authored
        # chains per limb, with stronger core in each new receipt band.
        # Hand globes are positive-Z, paw routes encompass heel sides.
        left_gate=(x<-.055)&(x>-.35)&(y>.48)&(y<.75)
        right_gate=(x>.085)&(x<.386)&(y>.53)&(y<.82)
        paw_left=(x<-.065)&(y<.145)
        paw_right=(x>.065)&(y<.145)
        hand_gate=smooth(z,-.045,.07)
        material_weight=.78+.22*(1-luma)
        def limb(paths,gate):
            use=paths[:band]
            dist=np.min([path_distance(view_path(q)) for q in use],axis=0)
            # Antialiased narrow fault line + modest local underglow.
            core=1-smooth(dist,.00155,.0048)
            halo=1-smooth(dist,.0048,.0105)
            weight=(.36,.50,.66,.82,1.)[band-1]
            return weight*(.62*core+.10*halo)*gate*known*material_weight
        pink=np.maximum(pink, limb(hand_left,left_gate*hand_gate))
        green=np.maximum(green, limb(hand_right,right_gate*hand_gate))
        green=np.maximum(green, limb(foot_left,paw_left))
        pink=np.maximum(pink, limb(foot_right,paw_right))
    rgb=(pink[...,None]*np.array([1.,.10,.47],np.float32)
        +green[...,None]*np.array([.12,1.,.58],np.float32))
    rgb=np.clip(rgb,0,1)
    # One texel bleed only into non-surface atlas gutters, preserving
    # other real islands. Avoid glaring seams along the fractured fur.
    out=np.uint8(np.round(rgb*255))
    expanded=np.stack([np.asarray(Image.fromarray(out[:,:,i]).filter(ImageFilter.MaxFilter(3))) for i in range(3)],axis=-1)
    out[~known]=expanded[~known]
    Image.fromarray(out).save(output,optimize=True)
    print('Mask pixels',np.count_nonzero(np.any(out,axis=2)),'pink eye',int(np.max(out[:,:,0])),'green eye',int(np.max(out[:,:,1])))

if __name__=='__main__':
    if len(sys.argv) not in (3,4):raise SystemExit('source bear.glb output mask.png [early|stage1|stage2|stage3|stage4|stage5]')
    bake(sys.argv[1],sys.argv[2],sys.argv[3] if len(sys.argv)==4 else "early")
