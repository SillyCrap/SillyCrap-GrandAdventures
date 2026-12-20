# Photographic horizon rollout

Goal: use realistic, region-specific photographs for scenery that stays
distant and cannot be walked on, not to paper over unfinished terrain.
Use two or three depths, a clean skyline cutout, and a low atmosphere
bank to hide the crop. The playable route and the nearest cliff stay 3D.

| Vista | Treatment | State |
|---|---|---|
| The Spires | Snowy Dolomite / distant stone ridges, low cloud | Desktop on main |
| Glacier Overlook | Snowy Swiss ridges behind the real tarn/cliffs | Desktop on main |
| Cloud Dock | Three unique cutouts, mobile and oblique 3D fallback | Desktop on main |
| Alf's Plateau / exposed eastern shelf | Grand Teton and Isolation Lake beyond the original cloud turtle, towns, and 3D valley; continuous distant terrain shoulders support the photo foothills and hide the gap | Desktop on main |
| West alpine switchback, Frostbite → Jadeite | Denali and Deborah fill the genuine gap behind the mine-side shoulder; Mount Gloom stays unmodified | Desktop on main |
| Lantern Pass / Wind-Bell | The standard approaches are filled by playable terrain and architecture. Add a distant view only where a real gap is verified | Survey if needed |
| Bear Summit / Watch Terrace | Keep the familiar thick cloud sea; use far photographs only behind it where panoramas stay readable | Survey before changes |
| Mount Gloom and its wharf | Dark volcanic ranges and localized ash; no replacement of the Eye, volcano, or ash plume | Survey before changes |
| Jade Valley / Honey Bog | Use silhouettes across real valley openings, never put alpine scenery in an enclosed cave or across the bog's fog cloud | Survey before changes |

The desktop pilots now use [distance-based residency](photo-vista-residency.md): both local cameras can retain a different backdrop, and unloaded zones keep their original 3D scenery. Assets fade in together. The Godot texture objects are released when neither player needs them; this does not quantify GPU memory or frame rate.
Keep Android/iOS on original scenery until peak memory and framerate are
measured on actual hardware.

For each region: wide and normal player-height comparisons, an oblique
handoff check, two-camera check where relevant, inspection for sky seams
and visible cutout feet, and a route/collision sanity check. Do not
claim full-scene or physical-device validation from a fixture render.
