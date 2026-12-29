# SillyPad Pet World arcade — Boots & Pants Club

The owner requested a genuinely playable cabinet in the existing club. One physically grounded retro timber/brass cabinet stands at lower-level local (31,0,-1.95), facing +Z, inside the authored arcade/coat-check partition. Its actual source geometry makes a 36-triangle outward-facing cabinet silhouette and real convex collider; no doorway, dance floor, existing furniture, route, ramp, song or landmark is removed. The actual 2D field texture is shown on the cabinet display while a local seat plays; the same field generates the nearby idle attract frame once. No always-running background viewport at remote spawn.

## Authentic Pet World core

Ported the owned SillyPad source at `9f829ee`, rather than a new unrelated mini-game. The actual 12 original WebP pieces already in GrandAdventures match SillyPad's `app/src/main/res/drawable-nodpi` blobs byte-for-byte, and the authored `BuddyView.kt` pivots/part order are preserved. Both Stiffles and Larry have six independently spring-hinged pieces, including Stiffles' bell parented to head and Larry's scarf. Papercraft edges, flip/roll, meadow, idle/nap/wander/scratch/zoomies/scoot, individual needs and personalities, stroke-head affection, butt poke fart, pick up/fling, ball chase/kick and bouncing, treat chase/eating, bounded toys, pet bumps and the original 0.12 Moon gravity feature. Existing owned character sounds and fart sound reused; no new soundtrack. This is a focused portable core, not a claim that every SillyPad activity or power-up has been ported. In-memory own-seat affection remembers visits during the current adventure; toys reset and no campaign save schema is altered.

## Controls and seat isolation

- Approach the cabinet and press the existing Interact (B / keyboard interact / mobile interact) action. It opens within that physical seat's existing view. Drag or touch the pets/toys; controller stick/D-pad moves cursor and A grabs, B treats, X ball, RB moon; Y resets tilt, Start/Back exits. On-screen controls include Treat, Ball, Moon, Tilt, Reset tilt and Exit. No charge or game reward.
- The actual per-seat artwork is a real SubViewport populated only for that session, with letterbox-correct input coordinates. Another local seat can continue the world or open its own independent field. Closing releases only its seat's input guard after held controls release; no leave or pause side effect. Cabinet closes when a seat leaves, enters a cutscene, loses its controlled pet or is physically displaced. Host world never pauses for this arcade.
- Guest can use its own view and locally play the harmless visual sandbox on the genuine cabinet; no guest authority over rewards or campaign state. Existing `menu_input_blocked` path neutralizes the guest's gameplay input while playing; no new RPC or shared save writes. This does **not** synchronize toys between clients, and actual ENet multi-device play was not rerun.
- Optional calibrated tilt uses Godot 4.8 supported Android/iOS device gravity (accelerometer fallback), and controller accelerometer only where Godot reports a supported motion sensor for that exact local controller. Godot Android sensor bridge already screen-rotates inputs, so its sample is not rotated twice. The calibrated gravity delta is deadzoned, smoothed, bounded; screen orientation change resets calibration. Missing sensor has normal downward gravity and all mouse/touch/stick controls. Controller sensors temporarily enabled only for that session if previously disabled; released on close or device reassignment. See official [Godot Input sensor API](https://docs.godotengine.org/en/latest/classes/class_input.html). Real Android/Deck sensor hardware remains unverified.

## Source provenance

SillyPad owned source at 9f829ee:
- PetWorld.kt 1f96344b07bf05825d575f99d7eaba075bca5ff9 — gravity, 0.12 moon physics, toys, bounce/drag.
- PetMeadowView.kt 95893b45384ad5e7cc51ef5838f336434d8f1663 — meadow concept.
- PetToysView.kt c91bbdc8bb972642b1cc607742266a1146681925 — ball, treat, toy interactions.
- BuddyBrain.kt d7e151186a42fe493d3d491426dc8ee19abd0519 — two personalities, needs and activity chooser.
- BuddyView.kt 3c75b25a6c1f6c164234fd36212d8002bd2b4bfa — authentic piece arrangement, parent and stiffness.
- PetSfx.kt e302e4dfa33377772aec60f053533a2d9a225cd2 — original SillyPad sound role; no new sound files.

Original art blobs (unchanged in both projects):
- `stiffles_bell.webp` `28ae3bfbfa10952dbd8f7b1828206622a033f3cd`
- `stiffles_body.webp` `43ae08f1e30f019efd07691b53dea99f6533583a`
- `stiffles_head.webp` `1440ef75f9dbdda60dfee682681f0a6c0ff4f8af`
- `stiffles_legs_back.webp` `9d4b52ca248de1d14dd714f68d3bf0eb2e2195df`
- `stiffles_legs_front.webp` `7a0f963439062202c07e4d770c5f109d071f5514`
- `stiffles_tail.webp` `6e729ffd6f19b73a016b1b22ff412df2b4b35237`
- `larry_body.webp` `8b13fbcab7aa23cca2fdc515825315142f360d5b`
- `larry_head.webp` `30decab6763214d7f77b7b6e83860a1619c8c9f3`
- `larry_legs_back.webp` `6c5f66922c12e2eef3d44b15994d230244d55c41`
- `larry_legs_front.webp` `bcec0150cac33cac210c2a2383c5aa02dbf2933c`
- `larry_scarf.webp` `7466173120d225d2a874642e7591fb6555aa488a`
- `larry_tail.webp` `f02e95c6a05c958ba78afb36a154c4a215740fc7`

## Native verification and limits

- Final compact Godot 4.8 field/panel/cabinet QA **22/22**, exit 0, no errors: exact textures/pivots, independent spring movement, stroking, fling, actual treat consumption, ball bounce, calibration and simulated gravity, no-sensor fallback, real mapped input action, independent sandbox/guard ownership, re-open affinity, pointer mapping, actual cabinet display texture, all 36 cabinet triangles outward/sharp.
- Actual authored club/native local mountain scope **PASS**: actual solid cabinet ray, real Stiffles and Larry both walked the original east aisle, approached cabinet, and returned without jumping or obstruction. Existing teardown warnings from isolated world fixtures are not gameplay failures.
- Actual complete Main **13/13** corrected retake, exit 0, no errors/warnings: real two original hero seats, mapped interact, same real arcade manager, actual Game gold and checkpoint unchanged, first seat muted while world/second seat physically moves, safe Start exit and actual return. Retake uses exact reconnect-preserving Main/Game and current Pet source. A final separate compact test covers subsequent visual-only winding/normal correction, optional controller motion-sensor handling, sound fallback, and runtime affection; no full Main claim for those extra independently tested changes. Current owned exact Main base 6a35c72c, club base 92ec089e, relevant original assets untouched.
- Graphical native screenshot attempt was blocked by unavailable graphics display socket; no synthetic/mock image presented as gameplay. Capture scripts retained for an authorized graphical executor. No new release, hardware FPS claim, physical phone sensor, or actual ENet multi-device walkthrough.
