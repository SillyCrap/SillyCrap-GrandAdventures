# Shallow unpainted water contact audio

Source base: `67c030d723edc803c9468afa18586a9a897e40cb`. Actual native `WorldWaterContact.step()` and `crossing()` already require genuine sampled wet geometry, river/water depth and unobstructed physical contact. The unpainted jet-only branch previously had no localized sound. This adds a quiet spatial water step or impact at that exact validated point using the existing 32-voice Sfx pool, with original drip/plop fallback when the new clip is absent.

The painted water path continues to own its original Liquid ring/burst/splash, and receives no new recorded cue. Existing land wade, honey sound, water shake/mist, particles, geometry, contacts and player animation remain untouched. Same 1.2m 3D wet cell is coalesced for 180ms, and at most 24 cells can issue audio during that interval (e.g. falling rubble entering water together). Separate valid foot contacts remain distinct. The contact counter and return values are unchanged; this is only audio added at the already validated event.

## Focused native verification

Godot 4.8 stable. Real authored triangle test meshes, actual WorldWaterContact source and original production Sfx; visual-only Liquid/WaterFx presentation stubs keep the fixture isolated. Actual physical ray roof rejection, dry/upward rejection, distinct wet steps/impact, exact source position and near gain, same-cell debris burst coalescing, cadence after cooldown, existing painted Liquid invocation and no extra new cue, 24-cell bound, and unchanged physical event counts. Existing exact fallback `drip_1.ogg` and `plop_1.ogg` verified on fixture; **15/15** native tests pass clean. Full assembled world, actual Android/live LAN and physical listening remain unverified.

New recorded variant run: **15/15** with all four verified CC0-derived water step and small splash OGGs imported and played in the same fixture. The recorded water step uses actual shoes in rainwater; the splash uses actual small pond splashes from fallen stones (material Foley, not an exact hoof recording). Both test logs clean. Exact source preimage rechecked on live main cac9a235956e89cb919d7f58c38490f3ed097587; the clip pack is staged separately by the recording author. The fixture imports these exact Git blob hashes:
- `contact_water_step_01.ogg`: `50dc198b8614c72c2dc05ad41a47e8359377a2fe`
- `contact_water_step_02.ogg`: `dd525665f95130d3dc60bc6c0b73d9d8a35c1a1c`
- `contact_water_splash_01.ogg`: `b2d7bc564da64e5bcaff858dd0cfa148d38f5986`
- `contact_water_splash_02.ogg`: `e634964f6bedb0a517587fbd3fbe2627a3394af4`
