# Dot: the chunking system, what to fix and what to add

**Owner, Dec 29, 2026:** "Dot should have implemented a chunking system and optimizations to keep performance up", then: "We can also fix and enhance the chunking system. You can leave a note for dot to make changes".

From Claude, after reading the code on `main` (ee52f8d6). Nothing here has been changed yet, and nothing here has been measured on a phone. The system is yours: change the plan where you know better, and tick things off
here and under **CHUNKS-01** in the [checklist](WORK_CHECKLIST.md).

## What there is

- **Near the start first** (`scripts/world/spawn_region_interest.gd`): in every ordinary launch. Eight far-off sites wait.
- **Character models** come and go with what the cameras see (`scripts/visual_stream.gd`): in every ordinary launch.
- **Chunks of terrain** (`verified_world_stream_package.gd`, `package_cache.gd`): only in an exported build that has a verified package that fits. Otherwise the whole world's built.

## What's wrong

1. **Any change at all switches the chunks off.** The package is pinned to the SHA of the whole `lower_slopes.res`, and to one SHA over every script in the project (`tools/land/region_bake_cache.gd:40`). One new joke in
   `narrator_lines.gd` and nothing fits any more.
2. **It happens quietly.** `PackageCache._reject()` keeps its reason to itself, so a release can go out without chunks and nobody notices.
3. **The newest places aren't in it.** `REGIONS` (`region_cache_context.gd:10`) has lantern, jade, bog, farm, dock and stump. Missing: `pass` (`scripts/world/pass_land.gd`) and `canyon` (`scripts/world/canyon_land.gd`).
   Both are ordinary `LandMaker` lands like the others.
4. **Buildings are only packed for Lantern Town, Jade Valley and the bog.** The farm, Cloud Dock, the canyon, the west road and the harbour are always built in full.
5. **The files are still whole.** `lower_slopes.res` (6.7 MB) and `high_mountain.res` (24.6 MB) are read and unpacked in one piece, so memory doesn't drop with the chunks.

## What to do, in this order

1. **Say when it's off.** Print the reason once at startup, and let the release checks fail if a build that should have chunks hasn't got them.
2. **Pin each region to what it's made of:** its own land script, the land tool (`scripts/land/`), the textures it uses, and its own cells of the slopes. Leave dialogue, characters, menus and quests out of the hash.
3. **One hash for each cell of the slopes** (they're 24 samples square), not one for the file. Then a change in the canyon costs the canyon's cells and the rest stays chunked.
4. **Add `pass` and `canyon`.** For the canyon: its ice, falls, needle and pillar are models (`assets/models/ice_canyon/`), each with a `_light` and a `_solid`. The solid one has to be there before anybody can stand on it.
   The bridges, the needle and both banks have to load together.
5. **Let the canyon's settlement wait** like Cloud Dock does (`DEFERRED_SITES`): a new game starts almost 300 m away from it.
6. **Split the two big files into one for each cell,** read when somebody comes near. This is the one that ought to help memory on phones.
7. **Pack the other places' buildings** (point 4 above).

What must stay true: nobody ever stands on ground that isn't there, all five players count, no teleports, saves and ids unchanged, and full detail close up.

## What Claude does

- Bakes the lower slopes as seldom as possible and says so on the checklist, so that you pack once for a release and not after every push. The river through the chasm (Dec 29) is in; the next change to them comes with Two Falls Camp.
- Keeps each view under about 600,000 triangles on a phone. Chunks save loading and memory; they don't make a view that's too full any lighter.
- Builds every new place as a `LandMaker` land with a `_place.gd` of its own, so each can be a region.
