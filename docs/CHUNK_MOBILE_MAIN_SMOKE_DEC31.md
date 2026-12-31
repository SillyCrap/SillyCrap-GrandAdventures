# Actual ordinary mobile-budget Main cold startup smoke — Dec 31

Native Godot 4.8 headless, one actual `scenes/main.tscn`, actual staged title and named New Adventure flow, mobile main-thread construction and lite/plain materials, no unsigned streaming. Uses disposable profile only. This is **source-native** evidence; Android-export-only slope compaction is correctly disabled here, with its separate 9b exact immediate tests. It is not an Android/GPU/physical-device playtest or whole-game playthrough.

Reproduce from the project (do not use a real save profile):

```sh
scratch=$(mktemp -d /tmp/main-opt-smoke-XXXXXX)
XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" \
XDG_CACHE_HOME="$scratch/cache" LIGHT_WORLD=1 \
godot --headless --path . --script res://tests/whole_main_mobile_optimization_smoke.gd -- \
  --spawn-local-production-qa --mobile-main-thread-build --startup-profile --profile-world --qa-harbour-far-source
```

Original run bounded to 300s, 4.5GiB process RSS and 1.8GiB system-available floor. The existing native imported world source fixture was updated with exact current GitHub optimization production scripts and current map/narrator source/required assets (no claim every unrelated concurrent art/animation commit was newly imported). Important verified source blobs at the run: Main `04827e5e306f51270245a9d576227d45207d2421`, Level `8690707c6395a5bd4bad956375c154f636e7f5bd`, BakedLand `eec9dc1c295c6b1384f2aebbfbd72053d865e583`, MountainRock `be7fd630b291dbbfe388fcf8db1fee3f8fb7ba24`, CanyonPlace `a329368abe0fe1da27d850e2d1808f33353f5fd4`, HarbourPlace `29db19b6ad050735157f8dfe4abc7bf2b16ce054`, BuildingMaker `3ada12197b7ddd18d6568dd310d4c6d0e11717cd`, BeeBowl `1ef0a98663fac060bc90a8039d12ed45215a264e`, Things `ff80a68e2bf53cf2cd2962d80f89f8613ce94d2c`. All optimization phase1–7 staged paths (40 unique latest blobs) separately matched live GitHub; phase8 and phase9/9b production sources verified after corrected publication.

**22/22 native checks passed, exit 0.** Complete real mobile-budget Main world arrived at gameplay/Ready with one build. Actual five local seats and views were created. All far passenger regions and original authentic Canyon vista were cold at home. In the disposable fixture, moving frozen fifth seat to the Canyon's interest region (not a traversal/transport proof) woke the complete coupled original settlement, restored original bridge, registered three sets of five actual surveyed checkpoint pads and retained the authored ice, boulder and nugget object identities. No unsigned partial provider activated. Export-only compaction remained appropriately disabled on the source process. Cold harbour itself remained unbuilt; its independent native seven-house exact cache proof is separate.

Timing and memory in this run (headless native, not device metrics):
- Actual world ready 177.332s from startup profiler, full test 232.849s.
- Largest traced static increments: Jade Valley + queen cave + Honey Bog ~439MB/45.745s, high mountain + towns ~510MB/44.477s. Lantern Town ~103MB/22.874s; cold farm terraces 11ms and shrine/ridge 237ms.
- Complete mountain before world budget 1.866GB traced, world budget ~2.066s; actual `Ready` 2.275GB traced after five seats, final 2.510GB, traced peak 2.564GB. Sampled process RSS peak 2,694,988KiB (~2.57GiB) with 71,773 final nodes.
- At immediate process exit, dummy renderer dependency/RID and ObjectDB leak warnings were emitted; no runtime script error or crash was demonstrated by this smoke. These exit warnings do not establish or rule out a live Android resource leak.

See the filtered original profiler/check transcript in `CHUNK_MOBILE_MAIN_SMOKE_DEC31.log`. Current dominant eager region residency is hundreds of MB, while source scatter compaction alone is ~5.3MB conditional native traced reduction. Do not claim Android crashes resolved. Further meaningful memory reduction should focus on exact jointly certified terrain/scatter residency and real device telemetry, not disabling original gameplay geometry.

## 06:51 CST integration recheck after combat and local AI changes

Repeated the same documented staged title/fresh-world/mobile-budget smoke in a new disposable profile after updating all 18 changed production GDScript files since the original smoke commit `aa8ec776a93006c82fa5430c156099e77deafd22` to their exact main blobs at `a9efa6f26319ae5b98e9cef752c9031ffff375ec`. This includes combat residency, map narrator generation, desktop Auto setup, confirmed deletion, Main and PauseMenu. The preexisting fixture's world/import assets and prior optimization sources were reused; no claim of a fresh complete Git checkout or new Android APK installation. One preliminary eager-mode invocation used the wrong flags and was deliberately interrupted; the results below are the corrected invocation with the original documented flags.

**22/22 passed, exit 0**, no runtime script errors in the checked log. Headless elapsed 211.472s, final traced 2.509 GB, peak 2.572 GB, 71,750 nodes. Same five-seat cold-region/wake and object identity checks passed. This is integration smoke, not a device crash diagnosis or benchmark. Wardrobe changes were not yet included.

```text
STARTUP_PROFILE startup 0.005ms
STARTUP_PROFILE title_shell 8871.911ms
STARTUP_PROFILE title_visible 9913.891ms
PASS actual selected title interactive
PASS actual fresh named adventure picker
STARTUP_PROFILE build_start 10009.072ms
STARTUP_PROFILE detached_build_done 138291.935ms
STARTUP_PROFILE registration_start 138292.604ms
STARTUP_PROFILE world_ready 159843.085ms
STARTUP_PROFILE build_count=1 phases={ "startup": 0.005, "title_shell": 8871.911, "title_visible": 9913.891, "build_start": 10009.072, "detached_build_done": 138291.935, "registration_start": 138292.604, "world_ready": 159843.085 }
PASS actual cold mobile-budget Main reached gameplay
PASS ordinary selected fresh-local startup, no unsigned streaming
PASS exact one world build
PASS actual Canyon coupled settlement stays cold with authentic vista
PASS all unrelated passenger regions remain cold
PASS real mobile-lite/plain profile retained
PASS real full slope terrain/Things present
PASS native source launch retains inspection rows as designed
PASS actual local seat 2 created with view
PASS actual local seat 3 created with view
PASS actual local seat 4 created with view
PASS actual local seat 5 created with view
PASS five actual home seats leave distant Canyon cold
PASS actual fifth seat wakes complete Canyon region
PASS Canyon bridge and original coupled supports restore
PASS original saved gameplay objects unchanged after wake
PASS actual five surveyed restore pads SouthBankSurveyFire
PASS actual five surveyed restore pads NorthBankSurveyFire
PASS actual five surveyed restore pads ChasmBellTowerFire
PASS real startup guard reports Ready after gameplay frames
WHOLE MAIN MOBILE SMOKE 22/22 elapsed_ms=211472 static=2509045759 peak=2572353238.0 nodes=71750.0
```
