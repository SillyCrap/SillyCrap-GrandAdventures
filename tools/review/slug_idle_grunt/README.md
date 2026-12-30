# Super Slug idle flex voice — native scope
The owner asked for a superhero grunt when Super Slug poses at idle (Dec 30, 04:57 CST).
The existing RingKeeper uses a 22-second patrol with a five-second flex. The playable body previously passed only action-check flex strength to the actual HoneySlug model. This adds the same native flex after eight uninterrupted stationary seconds, repeat at 22 seconds; no new move, collision, prop, rig, combat, save, or network fields. Genuine idle cue is latched once on the rising .35 flex crossing. Action-check/flight/drink/chew/recovery/menus/cinematic/preview/dormancy do not opt in; cut or hidden edges are consumed without a delayed replay. The original transformation sting is not interrupted.
Two nonverbal takes alternate locally, real actual head position, Voice volume -12 dB, 18 m range, unit size 2.5. Both non-looping. No new stream player: use Sfx's existing 32-voice pool.

## Source and rights
takareads, **strenuous_grunts** (Freesound 841313), Creative Commons Zero 1.0:
https://freesound.org/people/takareads/sounds/841313/
https://creativecommons.org/publicdomain/zero/1.0/
Direct public high-quality preview source https://cdn.freesound.org/previews/841/841313_18316981-hq.mp3
(source SHA-256 31cc13af90551bc755aec7a6583b26bfdf5beeaa09368044f7aaa4a55dc309b0, 44.1 kHz stereo compressed preview; not a claim of lossless source). Artist states self-recorded exertion.
Trim 4.34–4.90s and 9.55–10.15s, convert to mono 48k, asetrate=36000/resample 48000 for exaggerated deeper voice, 75Hz HP/10kHz LP, gentle compression, short fades; native Ogg Vorbis q5. 0.7467 and 0.8000 seconds, decoded peak -7.2/-7.3 dBFS. No words, music, actor imitation, generated speech, or protected dialogue.
Audio decoded and measured; listening perception and physical speaker/device not verified.

## Reproduce scoped native regression
Prepare a scratch project from the exact game checkout's scripts/honey_slug.gd, ring_island.gd, slug_encounter.gd, sfx.gd, opening_chapter_state.gd, opening_chapter_route.gd, story/voice_scene_gate.gd, visual/motion_ribbon.gd, visual/how_fine.gd; assets/models/folk/super_slug.glb (actual original Git blob acf0d55cc41ff5442ba1be76128117622c1450db) and assets/sfx/slug/*.ogg. Copy project and test/stub review files removing the .review suffix. Stubs support only autoloads/Main scene gates, no gameplay claims. Existing ring sting remains exact, not replayed by fixture. Use an allowed XDG_DATA_HOME.
    godot --headless --editor --path . --import
    godot --headless --path . -s flex_voice_qa.gd
Test actual native HoneySlug original weighted model, Sfx pool, and actual RingKeeper source _pose; 23/23. Check native.log. No full-world Pet physics, live network, actual listening, or physical devices. Pet changes separately verified against exact source; no unrelated source modified.

## Owner rejection — Dec 30 05:23 CST
The owner rejected the original cough-like takes and subsequent adapted/generated samples. No later sample shipped. The approved voice bank is intentionally empty, preserving the live flex and original reveal sting without playing rejected assets. The earlier audio/provenance and 23/23 QA above document the historical prototype only. Native muted scope 5/5 actual original rig and cave actor: `muted_qa.gd.review` and `muted.log`. Fill the bank only after an actual performed classic-superhero voice is approved.
