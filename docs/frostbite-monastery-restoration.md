# Frostbite Monastery — reopened pilgrim precinct

The Great Wall’s market mountain had raised the original Frostbite bell courtyard
around 40–45 metres above its authored ground. Its houses independently sampled
the terrain and appeared scattered across the ridge, but the bronze bell,
monks, giant berry, smoke and original arrival were below rock.

The monastery now uses one coherent **185m** western terrace at its original
map identity. The raised gold-roofed principal hall, tiered pagoda, side cloister
houses, textured stone, snow-tracked bent plaza, six prayer wheels and the
original interactive bronze bell remain. A tiled timber pilgrim gate, stone
trail lanterns, a sheltered snowy pine grove and a proper solid hall landing
restore the old mountain refuge. The original bell is at its same x/z
(-78.2,-769.1), on the native surface rather than underground.

## Connections and continuity
- Pilgrim path branches from the **existing signed Jadeite Mine road** at
  (-134,155.3,-750), bends west and around the mountain on a broad profile,
  then rises into the west gate and bell plaza. The original main highway
  toward the Great Wall/shops and Bear’s Peak, southern market branch,
  rail bore, Rider–Waite and lake/waterfall remain in their own terrain.
- Original monastery, TempleBell, named monks, Bo’s crate quest, narrator,
  and Frostbite giant berry preserved. The recovered lower
  FrostbiteTrailFire stays on the signed mine road. A separate high
  FrostbiteCourtFire provides five native clear arrival pads.
- The five named monk rigs use authored little routines (sit/meditate, chat,
  work, honey smoking), leave room for visitors in the court, and Brother
  Tenzo complains about the ‘vow of silence’ when somebody rings the bell.
  The old two-penguin snowball play yard and the tracked court powder
  remain local to the new surface.
- No release or new quest gate. Existing IDs remain save-compatible.

## QA
frostbite_grade_survey_qa.gd samples actual four-metre triangular terrain:
before/after 1,236 route positions including ±0.9m margins. Great Wall hiking
(360), bridge connectors (186) and lake rail (273) unchanged; mine spur (417)
maximum elevation change 0.00027 m. The plan affects the original western
monastery ridge and new pilgrim spur only, not the water source or lake.

frostbite_reopened_scope_qa.gd uses actual native-heightmap collision and both
real Pet bodies over the restored road and chapel courtyard, with a five-seat
court checkpoint drop test and stair landing. frostbite_reopened_main_qa.gd
checks the assembled Main with the actual NPC/bronze bell/checkpoint nodes.

The principal hall is now **a real walk-in ground-level temple**, connected
to the original exterior staircase and court. The upper story, pagoda and
other cloister houses retain their furnished-window shells. A single continuous
level landing/ramp collision replaces the old overlapping raised triangle that
caught player bodies on exit. The hall uses an actual open framed doorway and
separate solid walls, preserving the existing solid upper story. Its center
aisle reaches a honey offering altar with four existing imported jar models,
red-gold lattice and a honey-sun medallion, warm lanterns and benches with
meditation mats. The jars are decorative, not new required collectibles.

Brother Hush, an anonymous real goat kin using the existing animation rig,
sits and tends the altar with honey-themed local dialogue. He is nonblocking
and remains inside the hall; the original five monks and their routines stay
unchanged. Both heroes physically entered the hall to its center and returned
down the stairs after the same approach and bell interaction. Native scoped
render of the actual temple confirms the front doorway and altar; the real
actor is verified in the assembled Main, not in the cropped art fixture.

Final actual Main acceptance: both real heroes walked existing mine road to the raised court, rang the original bell, walked up/down the physical hall staircase and returned; five named monks, three animated penguin catches and both five-seat checkpoint fires observed. Native GL cropped scene rendered the road shader and court without shader errors. Final integrated Snowy Ridge checkpoint rerun 31/31, no skipped-checkpoint warnings. Terrace art remains a first pass: blend the angular buttress into natural layered rock, improve masonry footings and interiors without narrowing the verified walking route.
