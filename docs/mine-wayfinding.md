# Public Jadeite Mine wayfinding

## In-game route

- From Lantern Town, take the upper mountain climb through Ice Canyon and Two Falls Camp. Follow the road through Lantern Pass, Wind-Bell / Spires, toward Frostbite.
- Before reaching Frostbite Monastery, turn onto the signed **Jadeite Mine** branch. The green-tipped wooden guides and worn, packed road run around the southern foot of Frostbite's mountain, then rise over the existing Falls Arcade tunnel and descend to the timber-framed ore-cart entrance.
- Enter the regular Jadeite Incline and board the mine cart for the Exchange. The three ordinary lines are Line 1 (Honeyvein Lower Works), Line 2 (Cliffworks) and Line 3 (Ash Adit / Mount Gloom). Follow station destination boards for onward transfers.
- From Mount Gloom, the ordinary mine return is beside the Eye-side green-lit tunnel; its sign names Line 3 / Exchange.
- The Pause menu's map shows a named public **Jadeite Mine entrance** waypoint in both Atlas and World views before discovery. This is only a navigation marker: the pin still becomes a discovered, counted, saved location when a hero actually reaches it.

## Route repair and validation

The old branch sent players into two terrain defects: the high road crossed a steep raised market approach, and the nominal mine spur ran into the southern mountain face (around world x=-75, z=-753, actual height near 196 m rather than intended 148 m). The mine terrain refit also snagged both pets near x=-164.4, z=-774.2. Further probing identified the real enclosed Falls rail rock cheek as a separate obstruction, so the repaired public route crosses **above** the intact tunnel crown rather than attempting to walk through or underneath it.

The signed mine fork is now at x=-40, z=-743 on the shared lower approach. The spur follows a broad southern bench around Frostbite, then an alpine crest above the existing rail enclosure and a descending route into the same east-facing entrance at x=-174, y=160, z=-800. The ordinary portal remains at its original location; its shallow beveled stone threshold is beneath the cart's rolling plane. No new teleports, no rail reroute, and no changes to hidden locations or their discovery rules.

Validation commands (use disposable profiles; no player save data touched):

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . --script tests/mine_wayfinding_data_qa.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . --script tests/mine_carve_regression_qa.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . --script tests/mine_last_approach_qa.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . --script tests/mine_wayfinding_qa.gd
```

- Scoped native heightfield survey: 1,053 route and ±1 m lateral samples; maximum longitudinal slope 31.57°, 95th percentile 21.58°. Actual pets have a 50° floor limit. Worn path continuous (minimum center .920).
- Scoped actual collision: 1,035 established Falls Arcade wagon envelope rays clear; production Stiffles and Larry each walked into the ordinary mouth and continuously back, no jump or teleport.
- The collision refit preserves a coarse heightfield vertex only when every adjacent originally masked triangle is proven free of removed bore-air subtriangles. This avoids invisible concave seams without suppressing real tunnel cuts.
- Final source (same terrain grade): native baseline-vs-optimized refit restored 58 eligible ground vertices and 79 intact triangles; no removed bore air was closed, no new holes introduced, and 165,594 concave face vertices outside the approach (combined with the verified lower-market exit cut) were identical. All 300 physics ray pairs around 12 existing portal/stop anchors matched.
- Assembled Main, with the lower-market hiking/exit repair included: Stiffles and Larry each walked all 87 real route waypoints (about 234 metres horizontally) from the high road into the ordinary loading lane and continuously returned along the same signed path. Both started only once at the high road, walked normally with no jump or teleport, and reached the original entrance floor. All 12 guide signs were planted on the actual terrain and render-only (no new hidden walls). Native test exited 0.
