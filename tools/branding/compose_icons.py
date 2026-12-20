#!/usr/bin/env python3
"""Compose Stiffles and Larry's native transparent portraits into launch artwork."""
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import argparse, math
from pathlib import Path
import numpy as np

p=argparse.ArgumentParser()
p.add_argument("--portraits",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
p.add_argument("--preview",type=Path)
a=p.parse_args()
a.out.mkdir(parents=True,exist_ok=True)
S=1024
RES=Image.Resampling.LANCZOS

def solid_color(rgb,alpha=255):
 return Image.new("RGBA",(S,S),(*rgb,alpha))

def badge_back():
 xx,yy=np.meshgrid(np.linspace(-1,1,S),np.linspace(-1,1,S))
 gradient=np.maximum(0,np.exp(-((xx*.8)**2+(yy*.86+.08)**2)*2.1))
 lower=np.clip(yy*.70,0,1)
 colors=np.empty((S,S,4),np.uint8)
 for i,(top,lift,end) in enumerate(zip((9,23,34),(35,67,75),(8,18,28))):
  colors[:,:,i]=np.clip(top+lift*gradient-(top-end)*lower,0,255)
 colors[:,:,3]=255
 bg=Image.fromarray(colors,"RGBA")
 d=ImageDraw.Draw(bg)
 # Thin travel-poster geometry that survives even when faces fill the mark.
 d.ellipse((229,82,794,648),fill=(45,85,92,255))
 d.arc((214,67,809,662),187,347,fill=(145,137,92,255),width=4)
 d.polygon([(0,593),(144,402),(238,510),(377,341),(467,486),(622,343),(751,523),(854,406),(1024,586),(1024,1024),(0,1024)],fill="#31535d")
 d.polygon([(70,522),(144,402),(165,468),(196,463),(236,517),(141,492)],fill="#56757d")
 d.polygon([(529,464),(622,343),(681,420),(655,413),(640,441),(612,407),(594,442)],fill="#688589")
 d.polygon([(0,732),(175,586),(325,638),(462,565),(573,654),(749,578),(868,638),(1024,529),(1024,1024),(0,1024)],fill="#172f40")
 d.polygon([(0,839),(225,717),(365,762),(511,715),(724,813),(916,674),(1024,722),(1024,1024),(0,1024)],fill="#101f2e")
 for x,y,r in [(174,231,7),(858,201,7),(130,301,3),(888,303,4),(743,130,4)]:
  d.polygon(((x,y-r),(x+r//2,y),(x,y+r),(x-r//2,y)),fill="#ddb570")
 return bg

def mascot(name,bottom,where,height,tilt):
 im=Image.open(a.portraits/(name+".png")).convert("RGBA")
 bbox=im.getchannel("A").getbbox()
 im=im.crop((bbox[0],bbox[1],bbox[2],bottom))
 w,h=im.size
 alpha=np.asarray(im.getchannel("A"),np.float32).copy()
 # Feather only the bottom portrait cut; no black matte on the fur.
 f=np.clip((h-1-np.arange(h))/58,0,1)
 alpha*=f[:,None]
 im.putalpha(Image.fromarray(alpha.astype(np.uint8)))
 im=im.resize((round(w*height/h),height),RES)
 im=im.rotate(tilt,Image.Resampling.BICUBIC,expand=True)
 out=Image.new("RGBA",(S,S))
 out.alpha_composite(im,(round(where[0]-im.width/2),round(where[1]-im.height/2)))
 return out

def outline(layer):
 mask=layer.getchannel("A")
 out=solid_color((11,24,31))
 out.putalpha(mask.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(3)))
 edge=solid_color((247,204,141))
 edge.putalpha(mask.filter(ImageFilter.MaxFilter(5)).point(lambda x:int(x*.45)))
 out.alpha_composite(edge)
 out.alpha_composite(layer)
 return out

bg=badge_back()
fg=Image.new("RGBA",(S,S))
fg.alpha_composite(outline(mascot("larry",803,(724,442),715,-5)))
fg.alpha_composite(outline(mascot("stiffles",827,(324,494),746,6)))

def circle_border(im):
 d=ImageDraw.Draw(im)
 d.rounded_rectangle((24,24,999,999),radius=211,outline="#d7ab72",width=10)
 d.rounded_rectangle((38,38,985,985),radius=199,outline="#674d3a",width=3)
 # small bottom trail crest; mostly absent at application-menu icon sizes.
 d.line(((472,932),(508,887),(545,932)),fill="#ce9d63",width=6,joint="curve")
 d.line(((499,927),(518,905),(532,926)),fill="#ce9d63",width=5,joint="curve")
 
badge=bg.copy()
badge.alpha_composite(fg)
circle_border(badge)
mask=Image.new("L",(S,S))
ImageDraw.Draw(mask).rounded_rectangle((15,15,1008,1008),radius=233,fill=255)
classic=badge.copy()
classic.putalpha(mask)
classic=classic.resize((512,512),RES)
classic.save(a.out/"grandadventures.png",optimize=True)
classic.save(a.out/"grandadventures.ico",sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])

# Android will apply its own mask. Keep the animated foreground in the
# center safe zone and leave the separate landscape background full bleed.
android_size=512
ad=Image.new("RGBA",(S,S))
z=.68
pfg=fg.resize((int(S*z),int(S*z)),RES)
ad.alpha_composite(pfg,((S-pfg.width)//2,(S-pfg.height)//2+12))
ad=ad.resize((android_size,android_size),RES)
ad.save(a.out/"android_foreground.png",optimize=True)
ab=bg.resize((android_size,android_size),RES).convert("RGB")
ab.save(a.out/"android_background.png",optimize=True)
mono=Image.new("RGBA",(android_size,android_size),(0,0,0,0))
mono.putalpha(ad.getchannel("A").point(lambda x:round(255*(x/255)**1.12)))
mono.save(a.out/"android_monochrome.png",optimize=True)
play=bg.copy()
play.alpha_composite(fg)
play=play.resize((512,512),RES).convert("RGB")
play.save(a.out/"play_store_icon.png",optimize=True)
if a.preview:
 d=Image.new("RGBA",(1240,650),"#19232e")
 dr=ImageDraw.Draw(d)
 try:
  from PIL import ImageFont
  font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",31)
  small=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",22)
 except OSError: font=small=None
 dr.text((65,40),"STIFFLES & LARRY  /  APP ICON",font=font,fill="#ffe6b9")
 for at,name,im in [(78,"Windows / Linux",classic),(471,"Android adaptive",None),(863,"Play listing artwork",play)]:
  if im is None:
   # Preview a representative circular system mask over the adaptive safe area.
   layered=ab.convert("RGBA")
   layered.alpha_composite(ad)
   inset=layered.crop((90,90,422,422)).resize((512,512),RES)
   m=Image.new("L",(512,512));ImageDraw.Draw(m).ellipse((3,3,509,509),fill=255)
   inset.putalpha(m)
   im=inset
  d.alpha_composite(im.convert("RGBA").resize((303,303),RES),(at,125))
  dr.text((at+10,449),name,font=small,fill="#f4f0e9")
 for x,n in [(100,48),(190,32),(259,16)]:
  d.alpha_composite(classic.resize((n,n),RES),(x,528+(48-n)//2))
 dr.text((323,540),"48, 32, and 16 px",font=small,fill="#abb8c3")
 d.convert("RGB").save(a.preview,quality=94,optimize=True)
