# Startup movie and concurrent loading review

Owner request: the actual opening video must play while the adventure loads, rather than waiting for the load screen to finish. The unchanged owner clip `assets/video/intro.ogv` is 1280×720, 30fps, Theora/Vorbis, 27.52 seconds.

## Implementation

- Boot begins the actual movie and gives the native decoder a bounded opportunity (900ms, plus a frame) to present before starting the real threaded Main resource request. The same CanvasLayer/movie instance survives handoff to Main; no new movie or audio.
- The movie now carries the existing authentic five-stage gold loading progress as well as the current phase label. Completed stages only; no simulated progress.
- Main's detached mountain construction continues on its existing worker while the video advances. Renderer servicing on the main thread is budgeted to 2.8ms per frame while the film/fade is active (formerly 11ms on every startup frame), and after the film uses the previous 11ms budget.
- Scene-tree/physics registration of the fully built mountain is necessarily synchronous on the main thread. If the worker finishes before the movie, show that the mountain is built, keep the video running smoothly, then perform this blocking registration after the movie/fade (or explicit skip). Resource loading and the full detached world construction overlap; we do not claim synchronous post-build setup can be parallelized safely. Low-resource worker creation failure/failed threaded resource request use the same safe fallback.
- Decoder stall policy counts responsive polls, not a single long blocked frame. A failed decoder still exits instead of trapping the menu. Original skip behavior and disabled-film setting preserved. Title remains gated on both final game readiness and movie/fade.

## Evidence

- Native Godot 4.8 actual movie clock, with real isolated cover/loading character assets: 12/12 (`tests/startup_intro_timing_qa.gd`). Real first frame, visible gold progress with stage, simulated one blocked 5s frame did not false-abort, actual OGV advanced alongside a background worker for at least 2 seconds (167 advancing samples), ready during playback, controller skip, fade gate, no replay, explicit disable.
- Existing actual-source Main resource request and transferred cover/Boot handoff QA: 14/14 (`tests/startup_intro_overlap_qa.gd`). The real complete assembly is not instantiated by this test; the handoff lifecycle uses a declared stand-in after loading the actual Main resource.
- Baseline diagnostic using the unchanged film with the actual detached mountain worker under Godot headless: movie advanced naturally to 27.48s (27.398s wall), 1,707 overlapping worker frames, largest observed frame gap 98ms. Full headless *threaded* world assembly did not finish within 150s, and dummy-renderer reported terrain normal generation; this is not a completed-world or graphical-device claim. Ordinary headless Boot does not use this threaded graphical path.
- Final candidate actual detached mountain worker and real original movie (headless review intentionally stops after the film at 34.00s using existing mid-build close): 27.473s decoded movie position in 27.373s wall, 3,353 overlapping worker frames, 1,903 advancing decoder samples total, largest observed frame gap 82ms, zero >150ms frame gaps. Same dummy-renderer terrain warning, no full assembly claimed. Compared baseline maximum 98ms; not a hardware performance benchmark.
- Strengthened `tests/startup_intro_graphical_qa.gd` to require multiple advancing frames during actual world construction, an actual visible movie progress bar, natural completion near the original clip end and no one-second frame blockage. Xorg dummy display could not open sockets in the test environment, so this real-renderer suite and Windows/Steam Deck/Android physical playback remain to execute. No asset/audio change; no release.

Run on a computer with an actual graphical display/Godot imports to verify rendered start through title: `godot --path . --rendering-method gl_compatibility --script tests/startup_intro_graphical_qa.gd`.
