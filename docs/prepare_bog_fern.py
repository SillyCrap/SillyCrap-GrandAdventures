"""Restore the source glTF MASK material using original CC0 alpha and AO.
The input directory must contain checksum-verified Poly Haven 2K fern_02 package and alpha PNG.
"""
from PIL import Image
import numpy as np, pathlib,json,shutil,sys
src=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);(out/'textures').mkdir(parents=True,exist_ok=True)
doc=json.load(open(src/'fern_02_2k.gltf'))
diff=Image.open(src/'textures/fern_02_diff_2k.jpg').convert('RGBA')
alpha=np.asarray(Image.open(src/'textures/fern_02_alpha_2k.png'))
if alpha.dtype==np.uint16 or alpha.max()>255:alpha=np.round(alpha.astype(np.float32)/257).astype(np.uint8)
else:alpha=alpha.astype(np.uint8)
assert alpha.shape==(2048,2048);diff.putalpha(Image.fromarray(alpha));diff.save(out/'textures/fern_02_diff_alpha_2k.png')
doc['images'][1]['mimeType']='image/png';doc['images'][1]['uri']='textures/fern_02_diff_alpha_2k.png'
doc['materials'][0]['occlusionTexture']={'index':2}
for n in ['fern_02.bin','textures/fern_02_nor_gl_2k.jpg','textures/fern_02_arm_2k.jpg']:shutil.copy2(src/n,out/n)
(out/'fern_02.gltf').write_text(json.dumps(doc,indent=2))
