# Authentic Slug models — source record

Owner confirmed the exact two December 19, 2026 Meshy OBJ archives in StifflePets Drive; approved putting the converted models and exact matching character card portrait in this private repository. Full 8192×8192 color masters remain on Drive. Runtime generated from original OBJ triangle and UV data: spatial clustering, silhouette decimation, retained original UV/material, 4096×4096 JPEG texture, centered to unit ground height. No fabricated anatomy or new shell/accessories. Shader movement is an initial face/arm/leg deformation pass, not a fully rigged character; the original baked bottle remains visible and tilts toward mouth. Further skeletal/cloth work is tracked in roster rig audit.

| Archive | Original SHA256 | Native GLB | GLB SHA256 |
|---|---|---|---|
| Meshy_AI_Golden_Ring_Slug_20261219_image-to-3d-texture_obj.zip | 0982ad39aba6f91eb0590a2100c1fceaba580fa5853b6498275fcd6daabd6694 | `assets/models/folk/super_slug.glb` | a053504000983bf40eb4f665e3f90773f62d32652d0b6cf6e600463e49259625 |
| Meshy_AI_Mountain_Snail_20261219_image-to-3d-texture_obj.zip | ca8a7ac1b3b587a6a3d35161f554613bed3a610af62c35c5d146b8b1328216b3 | `assets/models/folk/mountain_snail.glb` | 8930499059e4ec2fb31526acf1bba29bc24a015458d15ebccd1bae09d7ce32ec |

QA: native art import/motion checks, actual Main roster checks 23/23, existing full ring island live test passed (walk routes, late occupied clock, cue, persistence, reveal, unlock, hold-jump flight, sip, landing, one-time award), real Godot Compatibility rendered rest/sip/flex. Hardware, full rig and LAN remain open.


### Dec 23 skeletal derivative
Both owner-approved GLBs are now weighted skeletal meshes, with original geometry/index/UV/normal and embedded image bytes intact. Earlier unrigged GLB hashes in the table above remain recorded for provenance; the current native rig GLBs are SHA-256 `e93ebd7d65ff94037e297bb61ff3b172d481f41df5168e8c43dee9f6fb47e2d6` (Super Slug) and `074577d501cd4f44a6181f6d7e4639cc40c9bde3fc25a74f18be38ee1dfcd5a1` (Mountain Snail). The two rigs have 42 and 24 joints respectively, with all non-root controls weighted. Native tests and rendered poses recorded in [roster rig readiness](roster-rig-readiness.md); original archives unchanged on Drive. The hand/belt baked contact limits the extreme right-arm lift: maintain restrained flex until mesh de-fusion is properly repaired. Source `tools/rig/rig_slug.py`.
