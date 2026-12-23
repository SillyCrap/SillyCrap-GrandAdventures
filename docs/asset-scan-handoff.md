# Dot → Claude: asset sourcing, December 22

Owner requested parallel asset research while Claude rebuilds the world. Dot owns only the source/staging asset pass. Claude owns existing implementation claims. Reuse `assets/shared/world_detail/` first (Snow 01, 02, 04; Stony Dirt Path; Fabric 016; crate and bucket). No changes to builders or world layout, and no releases from this pass.

## Highest-impact candidates (source/license checked; import and appearance verification pending)

| Priority | CC0 source | Intended role |
| --- | --- | --- |
| P0 | [Rock Face 01](https://polyhaven.com/a/rock_face_01), [Boulder 01](https://polyhaven.com/a/boulder_01), [Mountainside](https://polyhaven.com/a/mountainside) | Fractured real stone geometry at giant bridge portals, mountain overhangs, coliseum rim and exposed cliffs; use only as grounded detail on LandMaker terrain, not standalone tiny mountains. |
| P0 | [Lichen Rock](https://polyhaven.com/a/lichen_rock), [Granite Wall](https://polyhaven.com/a/granite_wall), [Grey Stone Path](https://polyhaven.com/a/grey_stone_path) | Separate rocky outcrop, dressed retaining masonry, wet worn stairs/sidewalk materials; retain geometry and native routes. |
| P1 | [Dark Planks](https://polyhaven.com/a/dark_planks), [Clay Roof Tiles](https://polyhaven.com/a/clay_roof_tiles) | Close timber and ceramic weathering; use as surface reference; keep specific Chinese curved roof silhouettes and tile geometry, not generic roof swaps. |
| P1 | [Tree Stump 01](https://polyhaven.com/a/tree_stump_01), [Dead Tree Trunk 02](https://polyhaven.com/a/dead_tree_trunk_02), [Pine Roots](https://polyhaven.com/a/pine_roots), [Forest Ground 04](https://polyhaven.com/a/forest_ground_04), [Bark 014](https://ambientcg.com/view?id=Bark014) | Stump House, monk forest and lake shore: roots, sticks, fallen logs, forest-floor transition, not floating scenic props. |
| P1 | [Wooden Barrels 01](https://polyhaven.com/a/wooden_barrels_01), [Wicker Basket 01](https://polyhaven.com/a/wicker_basket_01), [Bamboo 001 A](https://ambientcg.com/view?id=Bamboo001A) | Honey brewing/markets/warehouse/coliseum concessions, baskets and woven bamboo wall finishes; avoid generic European architecture. |
| P2 | [Chinese Temple Pavilion](https://mint.gg/free-3d-models/chinese-temple-pavilion), [Chinese Pagoda](https://mint.gg/free-3d-models/chinese-pagoda) | AI-generated CC0 candidates only for visual component inspection. Do not swap whole buildings; quality/UVs/topology, roof construction, walkable geometry, provenance and style need review before adoption. |

Sources: [Poly Haven license](https://polyhaven.com/license) and [ambientCG catalog](https://ambientcg.com/). Maintain original source credit, license, and processing steps. No payment or accounts required for the sources above. 


## Owner clarification: full-detail masters first

Keep the **unmodified geometry and original 4K or 8K source maps**. The owner specifically asked not to optimize prematurely; reducing master quality is easier than inventing detail later. No reduced meshes were committed. Only choose smaller runtime variants/LODs after the artistic result is approved and actual device measurements call for it.

The [source manifest](asset-scan-source-manifest.json) includes exact provider CDN files, byte counts, creator credits, and MD5 checks for the ten core scans/materials, at 2K, 4K and 8K. The clay roof material is weathering reference rather than a replacement for Chinese cylindrical roof tiles. The original rock, stump, branch and basket are real scans; keep their high-detail topology. Source files alone are not a whole playable mountain or a complete town.

From the repo root:

```sh
# Select particular assets as needed; keep original artist masters outside
# the game project until the builder owns their placement.
python3 docs/fetch_scan_sources.py --out /tmp/grandadventures-art-masters --quality 4k rock_face_01 granite_wall
python3 docs/fetch_scan_sources.py --out /tmp/grandadventures-art-masters --quality 4k tree_stump_01 dead_tree_trunk_02 wicker_basket_01
python3 docs/fetch_scan_sources.py --out /tmp/grandadventures-art-masters --quality 4k grey_stone_path dark_planks clay_roof_tiles lichen_rock forest_ground_04
# Or --quality 8k for preserved hero source textures. All 4K downloads total
# about 557 MB; 8K about 1.87 GB; the manifest permits exact selective fetches.
```

**Verified:** actual original 4K rock-face source and granite material downloaded from their publisher with every supplied byte count/checksum verified. A clean native Godot 4.8 source import verified all 20,174 original rock triangles, 4096px color and OpenGL normal maps, and all five 4096px granite maps (color, normal, roughness, AO, displacement). The exact fetch helper also downloaded and checksum-verified the five original 2K Dark Planks files. All six candidate color/normal/roughness sets and four original model silhouettes were inspected from source. No world-scene integration or phone benchmark is claimed.

## Next source candidates for culturally appropriate detail

- [Smithsonian Open Access China 3D collection](https://3d.si.edu/explore?edan_fq%5B%5D=media_usage%3A%22CC0%22&edan_fq%5B%5D=place%3A%22China%22&edan_q=chinese): authentic Chinese material culture, including vessels and Buddhist sculpture. Use respectful decorative references near monastery and interiors; create fictional animal-world variants as appropriate. [World Culture Museums' Golden Temple scale model](https://sketchfab.com/3d-models/model-of-the-golden-temple-wan-fa-gui-yi-hall-97673d5721d743328022c282b77b33ae) is CC0 and a promising roof/bracket reference, not a walk-in building. [Minneapolis Institute of Art food vessel](https://sketchfab.com/3d-models/gui-chinese-food-vessel-81983aa41fe4981b06dd2f26d98213c) is useful for decorative animal motifs and honey vessels. Do not add actual historical religious objects as jokes or targets.
- [ambientCG Ice 002](https://ambientcg.com/view?id=Ice002) for lake ice/meltwater surface detail; the liquid tool owns movement, collisions, transparency and transitions.
- [Poly Haven Pine Tree 01](https://polyhaven.com/a/pine_tree_01), [Fir Tree 01](https://polyhaven.com/a/fir_tree_01) and [Pine Roots](https://polyhaven.com/a/pine_roots) for tree silhouette and rooted detail. Use varied sizes and retain actual rooted positions on the land; snow and wind response are the procedural tools' job.
- [Grey Roof Tiles 02](https://polyhaven.com/a/grey_roof_tiles_02) for weathered slate material only. Architectural authenticity comes from existing Chinese eave geometry, carved timber brackets, cylindrical tile rows and physical interiors.

No asset payment, license obligation, or game-scene changes from this pass. All referenced Poly Haven source assets are CC0, commercially usable and redistributable per its [license](https://polyhaven.com/license); credit creators in metadata regardless.
