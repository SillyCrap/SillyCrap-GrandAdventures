# Author-only SPOM integration guard correction

This is a reviewed source proposal, not active gameplay. No package/host certificate is issued here.

Two source corrections preserve standard material behavior:

* `Mats.snow_feathered()` accepts the original cached SNOWY shader or the exact cached no-discard SPOM SNOWY variant. Arbitrary duplicate/foreign shaders and silhouette variants are not admitted.
* `GameGraphics.material_settings()` applies the relief quality policy independently of a signed terrain profile deferral, before the existing host refusal return. This does not bypass or alter terrain material profile admission.

Actual Wind-Bell HoofwayFlagstones native fixture, with the real original road builder and native host profile refusal, passed 15/15 on each of the Forward+ and Compatibility headless methods. All 25 ordinary original material uniform values matched; shoulder vertex red channel spans 0..1, snow_feather remains true, duplicate shader identity is intact, no discard is present, foreign shader rejected, standard Light/full material state restored, actual host profile refusal observed. The headless dummy renderer does not expose global shader parameter readback; rendered Light switch and quality comparisons remain separate GPU validation.

All 8 region source dependency maps of the corrected exact current-main candidate equal the preceding SPOM-only scoped candidate. Fresh native regional authors produced 320/320 exact geometry/profile comparisons (151 cells per profile, 302 total), 16 actual fresh read accepts, 16 stale rejections. The scoped Full profile was Auto (-1), not explicit Full (0), so these scoped results are not package admission. Exact current combined explicit Full (0) and Mobile (1) builds, split footprints, building assemblies, authoritative host and package remain separate gates.

Source baseline main 76bf3417 and actual engine Godot 4.8 stable. No cache guard bypass, retagging, or direct main activation.
