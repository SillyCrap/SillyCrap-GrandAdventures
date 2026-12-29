# Original lookout and West Pass visual corrections — Dec 25

Owner photos: OG Lantern Town lookout has visible buildings over apparently missing hillside until approaching; route beside the Jade Valley sign and camp still has flat tan square-chip material.

## Original lookout
This city is a decorative, fully baked vista east/south of the playable border; `ValleyCity.put_up()` loads all 35 hill cell pairs and 125 houses, not a newly traversable streamed region. Original near/plain terrain bounds centers sometimes differ by up to 2.0m; native 1,881 approximate lookout camera positions did not produce a distance-only gap, so do not claim a confirmed LOD threshold root cause. Old terrain occlusion proxy can reject hill surface while differently bounded buildings remain. Narrow mitigation: preserve original cell mesh resources and thresholds, give each explicit near/plain pair the same union bounds, bypass occlusion for those 70 hill mesh instances only, retain frustum and depth culling (buildings' occlusion unchanged). 31 pairs share mesh resource identity, so match the original publication order instead of looking up by mesh alone. Native actual baked city 198/198; 61,569 total near triangles / 25,977 far triangles, no new mesh or collision, no artificial streaming near threshold. The user screenshot has not been reproduced on actual GPU; test same lookout in next device build.

## West Pass
**Superseded Dec 29:** the pass was rebuilt with a real road in its ground; `worn_path.gd` and its test are gone. See [West Pass](west-pass.md).

Exact `BeeRouteSigns` breadcrumb path uses `WornPath.guide_trail` near Valley.CAMP. It was still shading old procedural stamped square chips. Now binds the existing high-quality photographed stony dirt road color, normal and roughness maps, world-scaled UVs (.83) and real tangent basis; preserves geometric profile/coverage, feathered edges and existing snow appearing at the verge, near-solid center prevents old stamp showing through. Native 9/9 actual West Pass route fixture; 2,106 vertices, 3,864 triangles, original vs revised vertex/index/feather color SHA-256 identical. No route movement or collider changes. Real shader appearance must be judged on render-capable device, not a dummy headless renderer.

No release/tag changes.
