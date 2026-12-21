"""Bake the Lady Mountain card from the credited 6000x4000 original."""
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

# Source coordinates in its 1200x800 review view.
edge = [(0,326),(22,329),(50,335),(77,342),(99,351),(125,357),(144,377),
(162,377),(181,359),(198,349),(223,338),(249,333),(267,340),(285,332),
(299,312),(312,288),(326,291),(345,298),(363,278),(384,248),(407,213),
(428,177),(446,163),(461,139),(474,117),(491,108),(514,105),(534,96),
(557,92),(580,101),(610,108),(634,115),(650,111),(673,125),(696,134),
(715,132),(738,149),(759,153),(777,160),(799,174),(816,167),(833,178),
(850,175),(874,198),(896,206),(914,217),(939,258),(959,277),(982,310),
(1007,340),(1032,376),(1053,402),(1079,421),(1102,440),(1125,459),
(1148,478),(1167,481),(1181,493),(1200,507)]
src, out = map(Path,sys.argv[1:3])
im = Image.open(src).convert("RGB")
factor = im.width / 1200
top,bottom = 44,660
im = im.crop((0,round(top*factor),im.width,round(bottom*factor)))
width=4096
height=round(width*im.height/im.width)
im=im.resize((width,height),Image.Resampling.LANCZOS)
im=ImageEnhance.Color(im).enhance(.82)
scale=width/1200
mask=Image.new("L",(width,height))
points=[(round(x*scale),round((y-top)*scale)) for x,y in edge]
points += [(width,height),(0,height)]
ImageDraw.Draw(mask).polygon(points,fill=255)
im.putalpha(mask.filter(ImageFilter.GaussianBlur(1.8)))
im.save(out,"WEBP",quality=87,method=6)
print(out,im.size)
