# Medusa's Hollow — petrified visitors

Preserve Medusa's existing hidden, physically accessible retreat off the
Jade pass, her single live NPC and existing weather trade. This art pass
does not implement Tarot card ownership, quest assignments, portals,
superbosses or progression Honey Pots; those remain in
[Medusa's Tarot design](medusa-tarot-dimensions.md).

The original three capsule-shaped stone people are replaced by actual
authored animal meshes: a frantic cat frozen mid-swat, a ram frozen during
an exaggerated gesture, and a crouching rat. The imported skeletal
animation frames are evaluated once, then native skin weights and bind
matrices are baked into static vertex/normal geometry. No active
AnimationPlayer or skeleton remains on the sculpture; UV seams not
needed by the triplanar stone material are removed and duplicate
position/normal vertices welded without changing shape. Native static
LOD index groups then reduce distant sculpture cost. The three actual
meshes contain 7,704, 4,077 and 4,029 welded vertices respectively,
with 9/8/8 native LODs. Original character asset files are unchanged.

The stone plinths sit on the native terrain, with measured extensions
into the slope where needed. Two former statue positions were nudged
toward the flat court, not the public route or checkpoint, to avoid a
0.83 m and 1.58 m height spread across their old footprints. Actual
twelve-point native surface samples around each new plinth show no
positive gap. Existing capsule collision envelopes retained. Two
imported ordinary honey jars and three plain divining tokens are scenic
offerings, not pickups or card art, and the little "NO REFUNDS ON STONING"
sign adds the requested silly honey-world personality. The sign and
scenic props don't change the actual weather purchase or card progression.
The original cauldron had a bright liquid disk floating above its vessel
rim. Native mesh survey found the actual lip is .525m above the asset
root; the replacement liquid top is .513m with .235m radius, and smaller
bubbles rise from inside the bowl rather than above the hanging sticks.

Native crop uses the real assembled Main terrain render vertices and
production scene builder. Run actual Main baseline/survey:
`godot --headless --fixed-fps 60 --script tests/medusa_hollow_main_qa.gd -- --sample`.
Then capture crops with graphical Compatibility renderer:
`godot --rendering-method gl_compatibility --script tests/medusa_hollow_native_views.gd -- <absolute-output-dir>`.
Final actual hero route and statue checks:
`godot --headless --fixed-fps 60 --script tests/medusa_hollow_main_qa.gd -- --petrified`.
Both heroes start at the existing public Jade pass spur, physically walk
to Medusa's court and return. The five existing checkpoint seat pads
and unchanged single Medusa home are checked. Small native static
mesh/LOD test: `tests/petrified_guest_qa.gd`.

No new release or hardware frame-rate claim.

Final exact assembled Main run passed both real controller-driven heroes
out and back without jumping or checkpoint respawn, three static pose
meshes with no remaining skin arrays or skeletons, all native plinth
surface probes without a positive gap, actual five-pad checkpoint and
unchanged Medusa home. The fitted cauldron liquid surface top measured
0.513m, beneath the 0.525m lip. Four native cropped final camera views
passed. Native scope generated 9/8/8 LODs for the three sculptures.
Scoped software-CPU bake and simplification measurements were about
115, 92 and 329 ms, respectively (concurrent rendering; not a device
startup benchmark). Android/Steam Deck hardware validation remains open.
