# Glacier Overlook: field references for the terrain material

This is a surface treatment, not a reconstruction of a real park. The reference photos are for observation; no pixels from them are packaged in the game.

- [NPS: Alberta Falls photograph](https://npgallery.nps.gov/AssetDetail/2eac9a98-155d-451f-676d-7f99757f5195). The dry cap reads as broad gray rock with fine grain and broken horizontal seams. The rock along the water reads much darker. Borrow the wet-to-dry contrast, not the real waterfall’s geometry.
- [NPS: Rocky Mountain alpine fellfield photograph](https://www.nps.gov/romo/alpen_fellfield.htm). At foot level, plant cushions occur in separate little pockets among many sizes of rubble; there is no continuous lawn. In the Glacier material, keep green localized instead of tinting the entire bank.
- [USGS: Mount Rainier taluses and block fields](https://pubs.usgs.gov/bul/1288/report.pdf#page=40). Loose angular fragments accumulate beneath cliffs. Vegetation and bare debris can follow downslope bands. Use an understated, broken downslope pattern in the soil and larger-scale fractures in the bedrock so the bank reads at trail and overlook distances.
- [US Forest Service: alpine herb-sedge snowbeds](https://www.fs.usda.gov/pnw/pubs/pnw_gtr286.pdf#page=194). Late snow and its meltwater favor sheltered depressions. Preserve the existing pale snow in those pockets rather than painting the wet rock edge white.

The implementation uses the existing bank’s scanned rock albedo, packed relief, and stony soil color, normal and roughness maps. The mask is tied to Glacier’s authored spillway, fade margins and terrain slope. Existing water, terrain heights, paths, collisions and foliage stay on their existing systems. These references describe the look, not a new physics simulation.

Follow-up at the upper spillway: the rendered fall shoulders are tucked into the bank and the upper tarn's shallow rim loses its opaque sheen before the rock edge. The flow centerline, water level and gameplay collision are unchanged. The bank now breaks into distinct pale stone ribs, dark runoff streaks and dry grit pockets. The Glacier live QA checks that both edges tuck below the rendered terrain while the center stays above it.

Landform pass: alternating shoulders and a soft gravel apron are cut into the terrain on the dry sides of the existing spillway. Five short terraced ribs are seated in the rendered hillside with buried perimeters. They are local art, not walls, platforms, or new channels. The dry overlook and the flow centerline remain where they were; live edge-contact and both local-seat gate routes were checked in Godot.
