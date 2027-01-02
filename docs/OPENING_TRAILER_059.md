# Approved native opening film â€” 0.5.9

Owner approved January 2, 07:57 CST: use the revised opening for release. At 08:08 CST the owner requested removal of two seconds of the bed-shot hold. Exactly frames 144–191 were removed from the existing render; no shots were remade. The complete original narrator begins at 0.3s and the original music begins at 6s, without clipping dialogue. No further re-render for 0.5.9. The 21.208 second, 24 fps film was rendered as actual Godot 4.8 world and character footage on an RTX 4090. It uses the six-second Stump House prelude with the project's own recorded narrator preset and fireplace, followed by the owner's authorized existing soundtrack. Original artwork, world, actors and native character animations remain unchanged. The high-quality 4K downsample was retained; temporary raw 8K master frames were removed at the owner's request after both 1080p and 4K decoded cleanly.

## Runtime variants

All four OGVs derive from the approved high-quality 4K downsample and preserve identical story timing/audio.
- opening_720.ogv: 1280x720, 16,484,868 bytes
- opening.ogv: 1920x1080, 29,858,424 bytes
- opening_1440.ogv: 2560x1440, 32,565,593 bytes
- opening_2160.ogv: 3840x2160, 59,265,727 bytes

The runtime uses the actual physical window/display dimensions and chooses the highest fitting 16:9 tier, independent of the platform or texture setting. Ultrawide layouts retain the original 16:9 picture. A stalled native decoder retries a smaller existing resource, retains the user's skip controls, and ultimately releases startup if even 720p fails. All four OGVs decoded without error in FFmpeg. Native Godot 4.8 Forward+ on the RTX 4090 passed 40/40 checks with clean exit, including all display tiers, 32:9 fit, actual decoded video length and audio, 1080p natural ending, real 4K-to-1440p fallback after a forced stall, keyboard/controller/touch skipping and missing-stream cleanup. This is not a claim of physical Android performance.

## 0.6.0 follow-up (not a 0.5.9 release blocker)

- Carl's staircase shot eases a stationary acting pose along the stairs; future cinematic polish should use properly planted locomotion or keep him stationary. The owner explicitly declined a new video render for 0.5.9.
- Audit SPOM coverage across opaque building surfaces, including Stump House fireplace and floorboards. The building shader is a separate procedural material system from Mats.SNOWY's mapped SPOM families; the screenshot shows planar relief. Integrate a bounded building-material-specific method only after real render and performance checks. Do not indiscriminately apply relief to glass, foliage, or characters. No current 0.5.9 video or gameplay shader change.

Version metadata: 0.5.9, Android code 514 (monotonic after 0.5.8.3 source code 513). The owner explicitly approved a new dedicated Android signing key because the old local-test signing key could not be recovered. Android 0.5.9 requires uninstalling the previous signed sideload build first, which removes local saves; Windows/Linux are unaffected. New public signing certificate SHA-256: FC79878F06C4BD76D7C8490116679F85BB056FCB92B0D15326FD4B91E492ADDE. No private signing material belongs in the repository.
