# Chef carry rig streaming (native diagnosis)
 
Current production baseline: main 8c6faf, exact NPC and visual-stream scripts,
not the rejected visual mount coalescing trial.

## Cause and limited fix

Both ordinary honey thieves use `cat_frantic.glb` for the empty-pawed
character and `cat_honey.glb` for the distinct original jar-carry pose. The
old primary mount synchronously loaded and instanced the hidden second GLB
even when nothing was being stolen. Actual first cold Chef Purrcy mount
47.850 ms, including:

* alternate synchronous resource load 45.817 ms;
* alternate instantiation .282 ms, attach .149 ms, face .066 ms, walk .108 ms;
* main instantiation .420 ms, main face .056 ms, walk .134 ms.

The new primary mount is complete and visible in the same atomic call,
with original mesh, face, hat, animations, wardrobe and collision.
It simply does not acquire the hidden alternate. On equivalent direct
native mount (primary source already loaded asynchronously), first Chef
1.185 ms, following two .777/.638 ms. Stock cached-following mounts
2.450/1.856 ms. These are scoped CPU samples, not physical GPU frame-rate
or an overall game performance guarantee.

The existing shared visual manager polls a low-priority carry dependency
only for a wanted resident ordinary chef who has a live theft target,
is carrying, or is within four actor-clock seconds of its normal theft
interval. No whole-map preloading or new resident global resource cache.
The manager uses its existing adaptive cap and weak path owner/orphan
drain; ready primary paths are processed before this carry dependency,
and new alternate requests occur after the normal visible demand scan.
Two seats may keep their own local thief and carry instances. The stock
primary mount/release limits and all unrelated alternative rigs remain
unchanged. In particular Brock's seated pose remains eager.

Once acquired, the original alternate keeps its own FacePose/animation
and current visual lease, and the exact old swap restores each rig.
If a real sudden theft occurs before its predicted asynchronous asset
is ready (or the actor was restored already carrying), the existing
immediate switch deliberately acquires the actual alternate synchronously.
This rare event can still cost a cold load; it prevents a visible fake
carry pose or changing theft timing. It is not a promise that the loader
never produces a hitch during gameplay.

## Native verification

Run on existing actual imported project:
`godot --headless --path . --script tests/chef_carry_stream_qa.gd`
and `tests/npc_visual_residency_qa.gd`.

New actual Chef fixture 22/22: cold alternate absent; primary plus second
seat and adjacent genuine rat mount; future schedule does not load hidden
rig; predicted alternate uses actual threaded lease; only correct local
actor gets authentic jar rig, authored walk and FacePose; real
`_grabbed()` updates carrying/stolen counter, swaps original rig, pins
residency; actual den return consumes honey and advances theft clock;
empty-rig animation restoration; independent second seat instance;
both district models released; primary returns without hidden rig;
unpredicted real theft still visibly switches; manager teardown clears
request bookkeeping. Ordinary visual residency regression 20/20.

Headless actual Godot 4.8 native, existing imported authentic assets,
no changes to source GLBs/texture masters, imports, LAN protocol or exports.
Physical RTX4090 A/B and device frame times not claimed; existing guest
folk snapshot protocol did not carry ordinary cat alternate-state bit,
and this patch does not alter it.
