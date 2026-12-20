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
| Alf's Plateau / exposed eastern shelf | Softer distant ridges; keep all farmland, skyline trees, and existing cloud turtle | Next survey |
| Lantern Pass / Wind-Bell / Frostbite | Survey their open faces separately, reuse only where geography should line up | Next survey |
| Bear Summit / Watch Terrace | Keep the familiar thick cloud sea; use far photographs only behind it where panoramas stay readable | Survey before changes |
| Mount Gloom and its wharf | Dark volcanic ranges and localized ash; no replacement of the Eye, volcano, or ash plume | Survey before changes |
| Jade Valley / Honey Bog | Use silhouettes across real valley openings, never put alpine scenery in an enclosed cave or across the bog's fog cloud | Survey before changes |

Before adding more than these three desktop pilots, use per-camera/party
distance to load nearby layer sets and release inactive ones. Keep a
3D fallback and hysteresis. PNG/WebP file size is not decoded GPU memory.
Keep Android/iOS on original scenery until peak memory and framerate are
measured on actual hardware.

For each region: wide and normal player-height comparisons, an oblique
handoff check, two-camera check where relevant, inspection for sky seams
and visible cutout feet, and a route/collision sanity check. Do not
claim full-scene or physical-device validation from a fixture render.
