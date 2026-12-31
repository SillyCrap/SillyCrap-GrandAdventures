# Android runtime stability — Dec 31
Owner physically verified that Load Game now succeeds on Android in testing candidate v0.5.7-test.1. Two subsequent gameplay crashes happened in different locations; no native crash trace was available, and the title screen after restart cannot establish the cause.

Three concrete resource-lifetime defects were independently reproduced from the real runtime source:
- 400 water entries/exits retained 400 one-shot actor-exit closures on the same live body. A wet contact now owns one bound cleanup callback, disconnected on dry exit.
- 200 temporary retired liquid ShaderMaterials remained strongly referenced by the global ring registry. Ring subscriptions now use weak references, prune under a small mutex and hold live materials only for the update, retaining genuine visual ring updates.
- 400 dry/snowbank crossings retained 400 one-shot tree-exit closures. A snowbank contact now owns at most one callback and disconnects it on departure.
Native baseline/candidate tests: liquid 4/8→8/8, snow 2/4→4/4; after 400 crossings max one callback, zero after leaving, 200/200 retired materials released, native free-while-inside clean. Existing contact forces, wetness, snow, ring and effects behavior preserved.

A separate coarse Android-only diagnostic heartbeat records phase/elapsed time, memory monitors, resource/node counts and stream residency every 15 seconds during play, distinguishing orderly exit and app backgrounding. Prior *interrupted* gameplay sample is shown on title and logged locally; no account/player coordinates, input, save contents, voice or identity data. Native helper checks 19/19. Actual Main script load/compile passed before merging. No claim that these leaks caused the reported crashes, that a physical Android retest passed, or that optional chunk streaming is active. Owner explicitly holds any new release until bug fixes and map work are ready.
