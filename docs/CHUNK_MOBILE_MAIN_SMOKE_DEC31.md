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
