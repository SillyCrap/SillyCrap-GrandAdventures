"""Create photo cards from the credited unretouched source JPEGs.

Run with Python/Pillow: bake_alf_hd_ranges.py originals/ output/
Source credit, crop units and resolution are in the asset SOURCES.md.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
import sys

DENALI = [
(0,109),(14,86),(32,67),(43,69),(52,76),(63,81),(84,67),(108,77),(126,67),(139,69),
(152,63),(166,67),(178,59),(193,51),(218,50),(231,53),(249,65),(265,72),(281,85),
(304,92),(319,88),(337,87),(352,83),(360,75),(379,82),(398,94),(415,90),(428,95),
(440,91),(461,92),(478,86),(497,91),(514,84),(534,79),(552,76),(570,75),(594,81),
(609,76),(630,69),(650,74),(669,94),(684,107),(705,95),(729,110),(746,90),(760,83),
(773,92),(792,76),(823,62),(836,54),(850,52),(869,42),(893,44),(916,43),(936,45),
(956,56),(970,61),(995,77),(1010,84),(1030,103),(1045,107),(1068,120),(1088,132),
(1103,139),(1128,138),(1155,132),(1179,132),(1200,129)]
TETON = [
(0,420),(29,410),(58,404),(78,400),(86,376),(102,365),(111,374),(119,377),(126,389),
(132,377),(146,368),(165,341),(182,334),(199,322),(213,312),(231,292),(245,301),
(269,318),(280,330),(307,340),(315,358),(323,354),(337,363),(346,381),(372,380),
(392,390),(404,382),(426,398),(437,428),(448,394),(464,367),(479,351),(495,326),
(514,310),(529,286),(545,254),(555,217),(571,200),(587,192),(606,191),(625,194),
(646,205),(667,210),(685,221),(695,260),(708,244),(723,241),(742,252),(758,252),
(775,252),(790,265),(802,267),(820,295),(843,310),(856,329),(875,337),(887,360),
(901,381),(923,389),(934,393),(951,409),(963,430),(980,442),(993,443),(1008,452),
(1027,466),(1038,472),(1041,481),(1052,466),(1070,446),(1089,424),(1106,415),(1128,402),
(1149,393),(1170,392),(1183,397),(1200,409)]

def card(inputfile, outputfile, line, top, bottom, out_width, saturation, bright):
    rgb=Image.open(inputfile).convert("RGB")
    w,h=rgb.size
    scale=w/1200
    box=(0,round(top*scale),w,min(round(bottom*scale),h))
    rgb=rgb.crop(box)
    output_size=(out_width,round(rgb.height*out_width/w))
    rgb=rgb.resize(output_size,Image.Resampling.LANCZOS)
    rgb=ImageEnhance.Color(rgb).enhance(saturation)
    rgb=ImageEnhance.Brightness(rgb).enhance(bright)
    mask=Image.new("L",output_size)
    ss=out_width/1200
    pts=[(round(x*ss),round((y-top)*ss)) for x,y in line]
    pts.extend([(out_width,output_size[1]),(0,output_size[1])])
    ImageDraw.Draw(mask).polygon(pts,fill=255)
    mask=mask.filter(ImageFilter.GaussianBlur(1.75))
    rgb.putalpha(mask)
    rgb.save(outputfile,"WEBP",quality=88,method=6,exact=False)
    print(outputfile, output_size)

if __name__=="__main__":
    origin,out=map(Path,sys.argv[1:3])
    out.mkdir(parents=True,exist_ok=True)
    card(origin/"denali.jpg",out/"Alaska-Snowrange.webp",DENALI,15,291,4096,.83,1.13)
    card(origin/"teton.jpg",out/"Teton-Slatewall.webp",TETON,149,775,3072,.63,.97)
