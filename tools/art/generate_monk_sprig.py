"""Deterministic transparent procedural conifer foliage texture for native 3D cards.

No third-party images. Render needles at subpixel resolution, taper twigs and
lay softly shaded powder snow on a few upper sprigs. Run from repo root.
"""
import math, random
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
random.seed(43097)
W,H=768,1024
im=Image.new("RGBA",(W,H)); draw=ImageDraw.Draw(im)
def pix(p): return (int(p[0]*W),int(p[1]*H))
def lerp(a,b,t): return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def unit(v):
    n=math.hypot(*v)
    return v[0]/n,v[1]/n
def rgb(c,s=1):
    return tuple(max(0,min(255,int(x*s))) for x in c)+(255,)
def needle(p,angle,length,width,shade):
    ang=math.radians(angle); end=(p[0]+math.cos(ang)*length,p[1]+math.sin(ang)*length)
    direction=unit((end[0]-p[0],end[1]-p[1]));side=(-direction[1]*width,direction[0]*width)
    mid=lerp(p,end,.28)
    color=rgb(shade,random.uniform(.75,1.22))
    draw.polygon([pix(p),pix((mid[0]+side[0],mid[1]+side[1])),pix(end),pix((mid[0]-side[0],mid[1]-side[1]))],fill=color)
    if random.random()<.36:
        draw.line([pix(p),pix(lerp(p,end,.78))],fill=rgb(shade,1.22),width=1)
def twig(a,b,needle_size=.045,density=1,shade=(38,91,57)):
    # Slightly kinked woody branchlet, visible only through the needle fan.
    draw.line([pix(a),pix(lerp(a,b,.48)),pix(b)],fill=rgb((80,61,37),random.uniform(.8,1.2)),width=2)
    angle=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
    steps=max(12,int(math.dist(a,b)*180*density))
    for i in range(steps):
        t=(i+random.uniform(.1,.9))/steps
        p=lerp(a,b,t)
        length=needle_size*(.55+.45*math.sin(math.pi*t))*(1-.42*t)
        for side in [-1,1]:
            needle(p,angle+side*random.uniform(35,79),length*random.uniform(.7,1.35),random.uniform(.0008,.0016),shade)
        if random.random()<.66:
            needle(p,angle+random.uniform(-29,29),length*1.06,.0012,shade)
    for i in range(5):
        needle(b,angle+random.uniform(-40,40),needle_size*.7,.0011,shade)
# Central curved stem and a layered arrangement of lateral branches.
centers=[(.51+.017*math.sin(i*.42),.94-i*.81/15) for i in range(16)]
snow_spots=[]
for i in range(13):
    f=(i+1)/14
    a=centers[i+1]
    for side in [-1,1]:
        reach=.335*pow(1-f,.62)*random.uniform(.87,1.10)+.025
        b=(a[0]+side*reach,a[1]-reach*random.uniform(.43,.66))
        dark=random.choice([(33,74,48),(36,87,59),(30,80,52),(47,98,64),(40,90,68)])
        twig(a,b,.066,1.55,dark)
        # A dense secondary feather on each side of the branch.
        for j in range(5):
            k=.19+j*.15
            p=lerp(a,b,k)
            for flank in [-1,1]:
                tip=(p[0]+side*reach*random.uniform(.18,.29),
                     p[1]+flank*reach*random.uniform(.13,.22)-.036)
                twig(p,tip,.048,1.12,dark)
        if random.random()<.83:
            for j in range(random.randint(1,3)):
                q=lerp(a,b,random.uniform(.24,.77))
                snow_spots.append((q,random.uniform(.029,.063)*(1-f*.55),random.uniform(.016,.039)*(1-f*.40)))
# Stem itself, then short needles pointing into the terminal crown.
for i in range(15):
    twig(centers[i],centers[i+1],.05,2,(44,93,62))
for side in [-1,1]:
    for i in range(3):
        a=centers[-3+i];b=(a[0]+side*(.07-i*.014),a[1]-.05)
        twig(a,b,.038,2,(41,96,64))
# Keep snow anchored to the drawn needles: clamp its mask against foliage.
base_alpha=im.getchannel("A")
snow=Image.new("RGBA",(W,H))
for (x,y),rx,ry in snow_spots:
    mask=Image.new("L",(W,H));md=ImageDraw.Draw(mask)
    phase=random.random()*math.tau
    pts=[]
    for i in range(56):
        a=math.tau*i/56
        wobble=1+.12*math.sin(a*5+phase)+.07*math.sin(a*9+phase*1.9)
        pts.append(pix((x+math.cos(a)*rx*wobble,y+math.sin(a)*ry*wobble)))
    md.polygon(pts,fill=255);mask=mask.filter(ImageFilter.GaussianBlur(.85))
    # Gradual shaded lower edge, real granular powder across the upper face.
    left=max(0,int((x-rx*1.3)*W));right=min(W,int((x+rx*1.3)*W)+1)
    top=max(0,int((y-ry*1.4)*H));bottom=min(H,int((y+ry*1.4)*H)+1)
    m=mask.load();a0=base_alpha.load();p=snow.load()
    for py in range(top,bottom):
        for px in range(left,right):
            a=min(m[px,py],a0[px,py]+45)
            if a<8:continue
            shade=.88+.13*(1-(py-top)/max(1,bottom-top))+random.uniform(-.045,.04)
            p[px,py]=(int(218*shade),int(236*shade),min(255,int(252*shade)),a)
atlas=Image.new("RGBA",(W*2,H))
atlas.paste(im,(0,0))
atlas.paste(Image.alpha_composite(im,snow),(W,0))
# Avoid black channels in nearly transparent edge texels when mipmapping
# while retaining exact generated alpha; Godot imports mipmaps on texture.
target=Path("assets/shared/world_detail/monk_snow_sprig.webp")
atlas.save(target,format="WEBP",quality=87,method=6,exact=True)
print(target, target.stat().st_size)
