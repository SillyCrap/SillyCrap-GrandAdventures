# Public atlas landmark follow-up

The discovery registry previously lacked stable IDs for Monk Forest, the High Lake Stone Bridge, the Great Wall Lakeshore, and Great Wall Play Shore. New IDs register from the existing installed public checkpoint floors and the native bridge's ContinuousStoneDeck. Registration does not discover a location, unlock it, create a checkpoint, or change terrain. No secret entrance, alternate encounter, home or proposed point is registered. Existing save IDs remain unchanged; prior saves discover new IDs on grounded visits. The existing Jade Mine marker represents its underground exchange, not a false surface path.

These original owner concepts were retrieved from the supplied game concept folder, visually matched to the intended location and downsized without crop to 1440px-wide JPEGs for the Polaroid UI:

| Source concept | Atlas ID |
|---|---|
| Monk.jpg | monk_forest |
| Bridge.jpg (three-arch High Lake crossing) | high_lake_bridge |
| LanternCity.jpg | three_lantern_city |
| BootsAndPants.jpg | boots_club |
| Mansion.jpg | haunted_mansion |
| Coliseum.jpg | pit_coliseum |

BabyCheekRoost.jpg was inspected but is actually labeled Chasm Settlements in the artwork and was not reused as Cheeks's own camp. Where no matching source concept exists, an inspected pin presents its real location name instead of an invented image.

Source and derived hashes:
130cd01749826f6a1f2ddf46edaeabfa78040aa704c55faa7b01be9680c68170  Monk.jpg
ada138811928e4e44efdaf450f37593ddaaecf7fbd92940c7ab62bf2d61de206  Bridge.jpg
6add03d6d20bd33c9e6973cd8cc7d468472327ac25221c03dc5b363ed5366da9  LanternCity.jpg
e2d51679d0d83f54be4052dbe722167d3c38d862b44016a0fa9790dc15d30a5e  BootsAndPants.jpg
f8f1cba60a48c26721e428b42d8370ebad12ad9ff6409075d9779eae50a22dc2  Mansion.jpg
55c67b19a085fe2e89eabd4df589866b2ed8187b27d7f98a0cc4d9916d567155  Coliseum.jpg
8baec0fe66075f8887a29b24966c01aa6e25b3fed0bd75e0c4e2e69cad6157fc  boots_club.jpg
dd6e823dc789f8fa9c8806bdd7d138341b09ca513b2cef2b37ae3692038d3c0d  haunted_mansion.jpg
99961f33966b2079a936472d8afd9e440bac875e4e8de63d21bcbbcdf5e64cd7  high_lake_bridge.jpg
456dd7a4ac7b664a56f62612af6a6ee47a0ba18e3830115cd4f14984f784420a  monk_forest.jpg
f6d06a33ea483c9897abb099774d3ab2a144a42e97358cb20a9f384d719fb4bd  pit_coliseum.jpg
9d1b4acfabc3cbad83d94db6e9e95ef2f60bee24e666467ec73ae0c6d7552def  three_lantern_city.jpg

Validation: scoped native Godot 4.8 test reconstructed original baked High Mountain cells, Monk Forest's actual terrain and High Lake's actual bridge/builders, and ran the original checkpoint installer for the three shore/forest points. 37/37 checks passed: existing save unchanged by registration, duplicate registration rejected, ground contact and airborne rejection for all four real sites, standing discovery, exact snapshot anchor/seat marker, correct art gating, save round-trip, six imported photographs. This is not a full-world or physical Android playtest.
