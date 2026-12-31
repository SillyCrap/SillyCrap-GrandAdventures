extends RefCounted
## Value-only catalogue and per-seat/per-character wardrobe. All gold/stock
## requests pass through the real host's numbered living Pet and vendor.
const STOCK:=preload("res://scripts/shop_stock.gd")
const RETAIL:=preload("res://scripts/shop_site_registry.gd")
const BOG:=preload("res://scripts/bog_retail_sites.gd")
const DIR:="res://assets/models/cosmetics/"
const IDS:=["lantern_party_balloon","walter_cloud_helmet","ralph_squeak_boots","bog_moss_mantle","bog_honey_medallion","bog_cattail_hatpin","bog_frog_kettle","bog_lilypad_parasol","bog_reed_crown","bog_teaspoon_badge","bog_shower_cap","bog_pond_watch","bog_mud_mitts","bog_champion_buckle","bog_horn_bells","bog_plume_clip","bog_marsh_medal","bog_rain_pack","bog_spectacle_chain","bog_crochet_shawl","bog_knitting_basket","bog_lotus_earring","bog_festival_anklets","bog_mushroom_tassel","bog_rubber_duck_hat","bog_derby_pennant","bog_mud_gaiters","bog_firefly_hatlamp","bog_detective_magnifier","bog_tackle_pouch","bog_snail_hitchhiker","bog_windsock","bog_leaf_sandals","bog_tasting_spoon","bog_honey_apron","bog_soup_crock","bog_ladybug_horn_clip","bog_picnic_pinwheel","bog_lily_tail_bow","bog_royal_moss_crown","bog_shell_pennant","bog_jade_honey_charm","lantern_noodle_sling","jade_cloud_tag","cloud_dock_spyglass","spires_pick_case","jade_grooming_kit","wind_bell_anvil_charm","spires_fish_pack","lantern_pass_chestnut_tin","wind_bell_porcelain_charm","cloud_dock_floppy_hat","lantern_pass_parade_mantle","cloud_dock_casey_whirligig","jade_casey_lucky_cuffs","jade_stiffles_bunny_slippers","lantern_pass_larry_ear_socks","lantern_pass_carl_romantic_bow","jade_belton_ringwalk_boots","spires_alf_festival_quilt","jade_gomez_paw_gaiters","wind_bell_cheeks_parade_booties","lantern_pass_ram_flower_scarflet","cloud_dock_ralph_donut_float_belt","lantern_pass_walter_skyfish_bow_tie","spires_gomez_drifter_mantle","jade_ram_garden_clogs","wind_bell_cheeks_egg_helmet","jade_casey_carrot_corsage","spires_alf_harmonica_necklace","wind_bell_belton_forge_bellows","jade_carl_ballet_wraps","cloud_dock_larry_emergency_chicken","spires_stiffles_nap_pillow","cloud_dock_walter_captain_cuffs","lantern_pass_ram_teapot_hat","wind_bell_casey_tail_rosette","lantern_pass_carl_bird_parasol","wind_bell_cheeks_parade_drum","cloud_dock_slug_emergency_milk_flask","lantern_pass_chef_spice_rack","wind_bell_slug_try_medal","lantern_chef_dinner_bell","cloud_dock_slug_backup_flight_anklets","jade_chef_kitchen_crash_clogs","jade_belton_corner_towel","cloud_dock_ralph_fishing_float_cuff","spires_alf_peace_pick_wrap","spires_gomez_evidence_notebook","jade_slug_victory_sweatband","lantern_chef_emergency_takeout_pack","jade_stiffles_trail_puttees","cloud_dock_larry_shearling_flight_gaiters","wind_bell_stiffles_storm_ram_barding","cloud_dock_larry_sky_scout_barding"]
const CATALOG:={
 "lantern_party_balloon":{"character":"stiffles","slot":"back","label":"Lantern Party Balloon","vendor":"Noodles","region":"Lantern Town","price":5,"assets":["lantern_party_balloon.glb"]},
 "walter_cloud_helmet":{"character":"walter","slot":"head","label":"Cloud-Pilot Helmet","vendor":"Pipkin","region":"Cloud Dock","price":7,"assets":["walter_cloud_helmet.glb"]},
 "ralph_squeak_boots":{"character":"ralph","slot":"feet","label":"Squeaky Bog Boots","vendor":"Mittens McSpool","region":"Jade Valley","price":6,"assets":["ralph_squeak_boot_left.glb","ralph_squeak_boot_right.glb"]},
 "bog_moss_mantle":{"character":"stiffles","slot":"back","label":"Moss Mantle","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["stiffles_bog_moss_mantle.glb"],"fit":[["stiffles_bog_moss_mantle.glb","hips",Vector3(0,.075,-.35)]]},
 "bog_honey_medallion":{"character":"stiffles","slot":"neck","label":"Honey Medallion","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["stiffles_bog_honey_medallion.glb"],"fit":[["stiffles_bog_honey_medallion.glb","neck",Vector3(0,.033,.205)]]},
 "bog_cattail_hatpin":{"character":"stiffles","slot":"head","label":"Cattail Hatpin","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["stiffles_bog_cattail_hatpin.glb"],"fit":[["stiffles_bog_cattail_hatpin.glb","head",Vector3(-.16,.59,.646)]]},
 "bog_frog_kettle":{"character":"larry","slot":"back","label":"Frog Kettle","vendor":BOG.TEA,"region":"Honey Bog","price":3,"assets":["larry_bog_frog_kettle.glb"],"fit":[["larry_bog_frog_kettle.glb","hips",Vector3(.24,.05,-.23)]]},
 "bog_lilypad_parasol":{"character":"ralph","slot":"back","label":"Lily-Pad Parasol","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["ralph_bog_lilypad_parasol.glb"],"fit":[["ralph_bog_lilypad_parasol.glb","chest",Vector3(.10,.58,-.244)]]},
 "bog_reed_crown":{"character":"larry","slot":"head","label":"Mosquito Reed Crown","vendor":BOG.TEA,"region":"Honey Bog","price":3,"assets":["larry_bog_reed_crown.glb"],"fit":[["larry_bog_reed_crown.glb","head",Vector3(-.066,.793,.51)]]},
 "bog_teaspoon_badge":{"character":"larry","slot":"neck","label":"Teaspoon Badge","vendor":BOG.TEA,"region":"Honey Bog","price":2,"assets":["larry_bog_teaspoon_badge.glb"],"fit":[["larry_bog_teaspoon_badge.glb","neck",Vector3(.184,-.055,.445)]]},
 "bog_shower_cap":{"character":"ralph","slot":"head","label":"Bog Shower Cap","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["ralph_bog_shower_cap.glb"],"fit":[["ralph_bog_shower_cap.glb","head",Vector3(.035,.944,.044)]]},
 "bog_pond_watch":{"character":"ralph","slot":"neck","label":"Pond Watch","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["ralph_bog_pond_watch.glb"],"fit":[["ralph_bog_pond_watch.glb","chest",Vector3(.093,.552,.172)]]},
 "bog_mud_mitts":{"character":"belton","slot":"hands","label":"Mud-Wrestling Mitts","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["belton_bog_mud_mitt_left.glb","belton_bog_mud_mitt_right.glb"],"fit":[["belton_bog_mud_mitt_left.glb","front_hoof.L",Vector3(0.016,0.438,0.448)],["belton_bog_mud_mitt_right.glb","front_hoof.R",Vector3(0.281,0.443,0.365)]]},
 "bog_champion_buckle":{"character":"belton","slot":"waist","label":"Marsh Champion Buckle","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["belton_bog_champion_buckle.glb"],"fit":[["belton_bog_champion_buckle.glb","hips",Vector3(0.015,0.342,0.245)]]},
 "bog_horn_bells":{"character":"belton","slot":"head","label":"Horn Bells","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["belton_bog_horn_bells.glb"],"fit":[["belton_bog_horn_bells.glb","head",Vector3(0,0.92,0.33)]]},
 "bog_plume_clip":{"character":"cheeks","slot":"head","label":"Rain Cadet Plume","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["cheeks_bog_plume_clip.glb"],"fit":[["cheeks_bog_plume_clip.glb","head",Vector3(-0.1,0.985,0.055)]]},
 "bog_marsh_medal":{"character":"cheeks","slot":"neck","label":"Marsh Service Medal","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["cheeks_bog_marsh_medal.glb"],"fit":[["cheeks_bog_marsh_medal.glb","chest",Vector3(0.111,0.335,0.219)]]},
 "bog_rain_pack":{"character":"cheeks","slot":"back","label":"Rain Cadet Pack","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["cheeks_bog_rain_pack.glb"],"fit":[["cheeks_bog_rain_pack.glb","chest",Vector3(-0.1,0.395,-0.359)]]},
 "bog_spectacle_chain":{"character":"ram","slot":"head","label":"Spectacle Chain","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["ram_bog_spectacle_chain.glb"],"fit":[["ram_bog_spectacle_chain.glb","spectacles.prop",Vector3(-0.025,0.815,0.237)]]},
 "bog_crochet_shawl":{"character":"ram","slot":"back","label":"Crochet Shawl","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["ram_bog_crochet_shawl.glb"],"fit":[["ram_bog_crochet_shawl.glb","chest",Vector3(0.073,0.67,-0.22)]]},
 "bog_knitting_basket":{"character":"ram","slot":"waist","label":"Knitting Basket","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["ram_bog_knitting_basket.glb"],"fit":[["ram_bog_knitting_basket.glb","hips",Vector3(0.292,0.447,-0.22)]]},
 "bog_lotus_earring":{"character":"alf","slot":"head","label":"Lotus Earring","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["alf_bog_lotus_earring.glb"],"fit":[["alf_bog_lotus_earring.glb","alf_ear.R",Vector3(0.127,0.956,0.215)]]},
 "bog_festival_anklets":{"character":"alf","slot":"feet","label":"Festival Anklets","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["alf_bog_festival_anklet_left.glb","alf_bog_festival_anklet_right.glb"],"fit":[["alf_bog_festival_anklet_left.glb","frontlower.L",Vector3(-0.066,0.146,0.118)],["alf_bog_festival_anklet_right.glb","frontlower.R",Vector3(0.065,0.146,0.074)]]},
 "bog_mushroom_tassel":{"character":"alf","slot":"tail","label":"Mushroom Tassel","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["alf_bog_mushroom_tassel.glb"],"fit":[["alf_bog_mushroom_tassel.glb","alf_tail_tuft",Vector3(-0.17,0.492,-0.353)]]},
 "bog_rubber_duck_hat":{"character":"casey","slot":"head","label":"Rubber Duck Hat","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["casey_bog_rubber_duck_hat.glb"],"fit":[["casey_bog_rubber_duck_hat.glb","casey_hat",Vector3(0.025,0.997,0.38)]]},
 "bog_derby_pennant":{"character":"casey","slot":"waist","label":"Bog Derby Pennant","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["casey_bog_derby_pennant.glb"],"fit":[["casey_bog_derby_pennant.glb","hips",Vector3(0.205,0.593,-0.218)]]},
 "bog_mud_gaiters":{"character":"casey","slot":"feet","label":"Mud Gaiters","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["casey_bog_mud_gaiter_left.glb","casey_bog_mud_gaiter_right.glb"],"fit":[["casey_bog_mud_gaiter_left.glb","hindfetlock.L",Vector3(-0.091,0.103,-0.329)],["casey_bog_mud_gaiter_right.glb","hindfetlock.R",Vector3(0.105,0.103,-0.318)]]},
 "bog_firefly_hatlamp":{"character":"gomez","slot":"head","label":"Firefly Hatlamp","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["gomez_bog_firefly_hatlamp.glb"],"fit":[["gomez_bog_firefly_hatlamp.glb","head",Vector3(0.187,0.894,0.17)]]},
 "bog_detective_magnifier":{"character":"gomez","slot":"neck","label":"Detective Magnifier","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["gomez_bog_detective_magnifier.glb"],"fit":[["gomez_bog_detective_magnifier.glb","chest",Vector3(-0.133,0.592,0.14)]]},
 "bog_tackle_pouch":{"character":"gomez","slot":"waist","label":"Tackle Pouch","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["gomez_bog_tackle_pouch.glb"],"fit":[["gomez_bog_tackle_pouch.glb","hips",Vector3(0.224,0.355,-0.105)]]},
 "bog_snail_hitchhiker":{"character":"walter","slot":"head","label":"Snail Hitchhiker","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["walter_bog_snail_hitchhiker.glb"],"fit":[["walter_bog_snail_hitchhiker.glb","head",Vector3(0.035,0.991,0.092)]]},
 "bog_windsock":{"character":"walter","slot":"back","label":"Bog Windsock","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["walter_bog_windsock.glb"],"fit":[["walter_bog_windsock.glb","chest",Vector3(0,0.515,-0.177)]]},
 "bog_leaf_sandals":{"character":"walter","slot":"feet","label":"Leaf Sandals","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["walter_bog_leaf_sandal_left.glb","walter_bog_leaf_sandal_right.glb"],"fit":[["walter_bog_leaf_sandal_left.glb","foot.L",Vector3(-0.2,0.019,0.015)],["walter_bog_leaf_sandal_right.glb","foot.R",Vector3(0.184,0.019,0.037)]]},
 "bog_tasting_spoon":{"character":"cat_frantic","slot":"head","label":"Honey Tasting Spoon","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["chef_bog_tasting_spoon.glb"],"fit":[["chef_bog_tasting_spoon.glb","chef_hat_crown",Vector3(-0.068,0.882,0.24)]]},
 "bog_honey_apron":{"character":"cat_frantic","slot":"waist","label":"Honey Apron","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["chef_bog_honey_apron.glb"],"fit":[["chef_bog_honey_apron.glb","hips",Vector3(0.024,0.337,0.312)]]},
 "bog_soup_crock":{"character":"cat_frantic","slot":"back","label":"Soup Crock","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["chef_bog_soup_crock.glb"],"fit":[["chef_bog_soup_crock.glb","chest",Vector3(0.09,0.42,-0.22)]]},
 "bog_ladybug_horn_clip":{"character":"carl","slot":"head","label":"Ladybug Horn Clip","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["carl_bog_ladybug_horn_clip.glb"],"fit":[["carl_bog_ladybug_horn_clip.glb","head",Vector3(0.196,0.908,0.405)]]},
 "bog_picnic_pinwheel":{"character":"carl","slot":"back","label":"Picnic Pinwheel","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["carl_bog_picnic_pinwheel.glb"],"fit":[["carl_bog_picnic_pinwheel.glb","hips",Vector3(-0.08,0.696,-0.35)]]},
 "bog_lily_tail_bow":{"character":"carl","slot":"tail","label":"Lily Tail Bow","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":2,"assets":["carl_bog_lily_tail_bow.glb"],"fit":[["carl_bog_lily_tail_bow.glb","carl_tail_mid",Vector3(-0.2,0.378,-0.566)]]},
 "bog_royal_moss_crown":{"character":"super_slug","slot":"head","label":"Royal Moss Crown","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":4,"assets":["slug_bog_royal_moss_crown.glb"],"fit":[["slug_bog_royal_moss_crown.glb","head",Vector3(-0.058,0.843,0.104)]]},
 "bog_shell_pennant":{"character":"super_slug","slot":"back","label":"Shell Pennant","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["slug_bog_shell_pennant.glb"],"fit":[["slug_bog_shell_pennant.glb","shell",Vector3(0.217,0.888,-0.135)]]},
 "bog_jade_honey_charm":{"character":"super_slug","slot":"waist","label":"Jade Honey Charm","vendor":BOG.EXCHANGE,"region":"Honey Bog","price":3,"assets":["slug_bog_jade_honey_charm.glb"],"fit":[["slug_bog_jade_honey_charm.glb","pelvis",Vector3(-0.09,0.363,0.29)]]},
 "lantern_noodle_sling":{"character":"stiffles","slot":"back","label":"Noodle Sling","vendor":"Noodles","region":"Lantern Town","price":3,"assets":["stiffles_lantern_noodle_sling.glb"],"fit":[["stiffles_lantern_noodle_sling.glb","hips",Vector3(.34,-.09,-.40)]]},
 "jade_cloud_tag":{"character":"larry","slot":"neck","label":"Jade Cloud Tag","vendor":"Mittens McSpool","region":"Jade Valley","price":2,"assets":["larry_jade_cloud_tag.glb"],"fit":[["larry_jade_cloud_tag.glb","neck",Vector3(.184,-.055,.445)]]},
 "cloud_dock_spyglass":{"character":"larry","slot":"back","label":"Dock Captain's Spyglass","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["larry_cloud_dock_spyglass.glb"],"fit":[["larry_cloud_dock_spyglass.glb","hips",Vector3(.285,.15,-.38)]]},
 "spires_pick_case":{"character":"alf","slot":"waist","label":"Spires Pick Case","vendor":"Juniper","region":"The Spires","price":2,"assets":["alf_spires_pick_case.glb"],"fit":[["alf_spires_pick_case.glb","hips",Vector3(.174,.482,-.074)]]},
 "jade_grooming_kit":{"character":"carl","slot":"waist","label":"Jade Grooming Kit","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["carl_jade_grooming_kit.glb"],"fit":[["carl_jade_grooming_kit.glb","hips",Vector3(.238,.550,-.09)]]},
 "wind_bell_anvil_charm":{"character":"belton","slot":"waist","label":"Little Anvil Charm","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["belton_wind_bell_anvil_charm.glb"],"fit":[["belton_wind_bell_anvil_charm.glb","hips",Vector3(.015,.342,.245)]]},
 "spires_fish_pack":{"character":"walter","slot":"back","label":"Flying Fish Lunch Tin","vendor":"Juniper","region":"The Spires","price":2,"assets":["walter_spires_fish_pack.glb"],"fit":[["walter_spires_fish_pack.glb","chest",Vector3(0,.47,-.19)]]},
 "lantern_pass_chestnut_tin":{"character":"gomez","slot":"waist","label":"Chestnut Warmer","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["gomez_lantern_pass_chestnut_tin.glb"],"fit":[["gomez_lantern_pass_chestnut_tin.glb","hips",Vector3(.225,.36,-.055)]]},
 "wind_bell_porcelain_charm":{"character":"ram","slot":"waist","label":"Porcelain Wind-Bell","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":2,"assets":["ram_wind_bell_porcelain_charm.glb"],"fit":[["ram_wind_bell_porcelain_charm.glb","hips",Vector3(.376,.385,-.08)]]},
 "cloud_dock_floppy_hat":{"character":"ralph","slot":"head","label":"Floppy Dock Fisher Hat","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["ralph_cloud_dock_floppy_hat.glb"],"fit":[["ralph_cloud_dock_floppy_hat.glb","head",Vector3(.04,.967,.010)]]},
 "lantern_pass_parade_mantle":{"character":"cheeks","slot":"back","label":"Overdecorated Parade Mantle","vendor":"Auntie Ginger","region":"Lantern Pass","price":4,"assets":["cheeks_lantern_pass_parade_mantle.glb"],"fit":[["cheeks_lantern_pass_parade_mantle.glb","hips",Vector3(0,.45,0)]]},
 "cloud_dock_casey_whirligig":{"character":"casey","slot":"back","label":"Tailwind Whirligig","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["casey_cloud_dock_whirligig.glb"],"fit":[["casey_cloud_dock_whirligig.glb","hips",Vector3(.135,.653,-.270)]]},
 "jade_casey_lucky_cuffs":{"character":"casey","slot":"feet","label":"Lucky Horseshoe Boot Cuffs","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["casey_jade_lucky_cuff_left.glb","casey_jade_lucky_cuff_right.glb"],"fit":[["casey_jade_lucky_cuff_left.glb","hindfetlock.L",Vector3(-.091,.103,-.329)],["casey_jade_lucky_cuff_right.glb","hindfetlock.R",Vector3(.105,.103,-.318)]]},
 "jade_stiffles_bunny_slippers":{"character":"stiffles","slot":"feet","label":"Bunny Hoof Slippers","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["stiffles_jade_bunny_slipper_left.glb","stiffles_jade_bunny_slipper_right.glb"],"fit":[["stiffles_jade_bunny_slipper_left.glb","FL_hoof",Vector3(.143,-.805,.151)],["stiffles_jade_bunny_slipper_right.glb","FR_hoof",Vector3(-.143,-.805,.151)]]},
 "lantern_pass_larry_ear_socks":{"character":"larry","slot":"head","label":"Pom-Pom Ear Socks","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["larry_lantern_pass_ear_sock_left.glb","larry_lantern_pass_ear_sock_right.glb"],"fit":[["larry_lantern_pass_ear_sock_left.glb","ear_tip.L",Vector3(.124,.855,.540)],["larry_lantern_pass_ear_sock_right.glb","ear_tip.R",Vector3(-.228,.852,.418)]]},
 "lantern_pass_carl_romantic_bow":{"character":"carl","slot":"neck","label":"Hopeless Romantic Bow","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["carl_lantern_pass_romantic_bow.glb"],"fit":[["carl_lantern_pass_romantic_bow.glb","neck",Vector3(.17,.58,.19)]]},
 "jade_belton_ringwalk_boots":{"character":"belton","slot":"feet","label":"Ringwalk Boxing Boots","vendor":"Mittens McSpool","region":"Jade Valley","price":4,"assets":["belton_jade_ringwalk_boot_left.glb","belton_jade_ringwalk_boot_right.glb"],"fit":[["belton_jade_ringwalk_boot_left.glb","rear_hoof.L",Vector3(-.244,.050,-.105)],["belton_jade_ringwalk_boot_right.glb","rear_hoof.R",Vector3(.140,.050,-.145)]]},
 "spires_alf_festival_quilt":{"character":"alf","slot":"back","label":"Festival Patchwork Saddle Quilt","vendor":"Juniper","region":"The Spires","price":4,"assets":["alf_spires_festival_quilt.glb"],"fit":[["alf_spires_festival_quilt.glb","hips",Vector3(0,.475,-.12)]]},
 "jade_gomez_paw_gaiters":{"character":"gomez","slot":"feet","label":"Patched Winter Paw Gaiters","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["gomez_jade_paw_gaiter_left.glb","gomez_jade_paw_gaiter_right.glb"],"fit":[["gomez_jade_paw_gaiter_left.glb","foot.L",Vector3(-.120,.085,-.012)],["gomez_jade_paw_gaiter_right.glb","foot.R",Vector3(.125,.085,-.085)]]},
 "wind_bell_cheeks_parade_booties":{"character":"cheeks","slot":"feet","label":"Parade March Booties","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["cheeks_wind_bell_parade_bootie_left.glb","cheeks_wind_bell_parade_bootie_right.glb"],"fit":[["cheeks_wind_bell_parade_bootie_left.glb","foot.L",Vector3(-.233,.070,-.023)],["cheeks_wind_bell_parade_bootie_right.glb","foot.R",Vector3(.053,.067,-.038)]]},
 "lantern_pass_ram_flower_scarflet":{"character":"ram","slot":"neck","label":"Mountain Flower Scarflet","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["ram_lantern_pass_flower_scarflet.glb"],"fit":[["ram_lantern_pass_flower_scarflet.glb","chest",Vector3(0,.58,.085)]]},
 "cloud_dock_ralph_donut_float_belt":{"character":"ralph","slot":"waist","label":"Honey-Doughnut Float Belt","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["ralph_cloud_dock_donut_float_belt.glb"],"fit":[["ralph_cloud_dock_donut_float_belt.glb","hips",Vector3(.025,.235,-.040)]]},
 "lantern_pass_walter_skyfish_bow_tie":{"character":"walter","slot":"neck","label":"Skyfish Bow Tie","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["walter_lantern_pass_skyfish_bow_tie.glb"],"fit":[["walter_lantern_pass_skyfish_bow_tie.glb","chest",Vector3(0,.495,.215)]]},
 "spires_gomez_drifter_mantle":{"character":"gomez","slot":"back","label":"Drifter's Patchwork Shoulder Mantle","vendor":"Juniper","region":"The Spires","price":4,"assets":["gomez_spires_drifter_mantle.glb"],"fit":[["gomez_spires_drifter_mantle.glb","chest",Vector3(0,.525,0)]]},
 "wind_bell_cheeks_egg_helmet":{"character":"cheeks","slot":"head","label":"Cracked Egg Officer Helmet","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":4,"assets":["cheeks_wind_bell_egg_helmet.glb"],"fit":[["cheeks_wind_bell_egg_helmet.glb","head",Vector3(-.065,.955,.055)]]},
 "spires_alf_harmonica_necklace":{"character":"alf","slot":"neck","label":"Flower-Power Harmonica Necklace","vendor":"Juniper","region":"The Spires","price":3,"assets":["alf_spires_harmonica_necklace.glb"],"fit":[["alf_spires_harmonica_necklace.glb","neck",Vector3(0,.636,.255)]]},
 "jade_carl_ballet_wraps":{"character":"carl","slot":"feet","label":"Champion's Ballet Ribbons","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["carl_jade_ballet_wrap_left.glb","carl_jade_ballet_wrap_right.glb"],"fit":[["carl_jade_ballet_wrap_left.glb","backfetlock.L",Vector3(-.185,.125,-.377)],["carl_jade_ballet_wrap_right.glb","backfetlock.R",Vector3(.032,.125,-.429)]]},
 "spires_stiffles_nap_pillow":{"character":"stiffles","slot":"waist","label":"Five-Minute Nap Pillow","vendor":"Juniper","region":"The Spires","price":3,"assets":["stiffles_spires_nap_pillow.glb"],"fit":[["stiffles_spires_nap_pillow.glb","hips",Vector3(-.285,-.16,-.43)]]},
 "lantern_pass_ram_teapot_hat":{"character":"ram","slot":"head","label":"Granny’s Little Teapot Bonnet","vendor":"Auntie Ginger","region":"Lantern Pass","price":4,"assets":["ram_lantern_pass_teapot_hat.glb"],"fit":[["ram_lantern_pass_teapot_hat.glb","head",Vector3(-.025,.942,.035)]]},
 "lantern_pass_carl_bird_parasol":{"character":"carl","slot":"head","label":"Little Bird's Sunnyside Parasol","vendor":"Auntie Ginger","region":"Lantern Pass","price":4,"assets":["carl_lantern_pass_bird_parasol.glb"],"fit":[["carl_lantern_pass_bird_parasol.glb","head",Vector3(-.045,.95,.34)]]},
 "wind_bell_cheeks_parade_drum":{"character":"cheeks","slot":"waist","label":"Sergeant's Pocket Parade Drum","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["cheeks_wind_bell_parade_drum.glb"],"fit":[["cheeks_wind_bell_parade_drum.glb","hips",Vector3(-.02,.228,.221)]]},
 "wind_bell_casey_tail_rosette":{"character":"casey","slot":"tail","label":"Tail-End Derby Ribbon","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["casey_wind_bell_tail_rosette.glb"],"fit":[["casey_wind_bell_tail_rosette.glb","casey_tail_mid",Vector3(-.017,.462,-.523)]]},
 "cloud_dock_walter_captain_cuffs":{"character":"walter","slot":"hands","label":"Cloud-Captain Signal Cuffs","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["walter_cloud_dock_captain_cuff_left.glb","walter_cloud_dock_captain_cuff_right.glb"],"fit":[["walter_cloud_dock_captain_cuff_left.glb","forearm.L",Vector3(-.3632,.4555,.0015)],["walter_cloud_dock_captain_cuff_right.glb","forearm.R",Vector3(.3486,.4266,.0116)]]},
 "cloud_dock_larry_emergency_chicken":{"character":"larry","slot":"waist","label":"Emergency Rubber Chicken","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["larry_cloud_dock_emergency_chicken.glb"],"fit":[["larry_cloud_dock_emergency_chicken.glb","hips",Vector3(.273,.008,-.32)]]},
 "wind_bell_belton_forge_bellows":{"character":"belton","slot":"back","label":"Tiny Travelling Forge Bellows","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":4,"assets":["belton_wind_bell_forge_bellows.glb"],"fit":[["belton_wind_bell_forge_bellows.glb","chest",Vector3(0,.59,-.143)]]},
 "jade_casey_carrot_corsage":{"character":"casey","slot":"neck","label":"Emergency Carrot Corsage","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["casey_jade_carrot_corsage.glb"],"fit":[["casey_jade_carrot_corsage.glb","chest",Vector3(.155,.575,.132)]]},
 "jade_ram_garden_clogs":{"character":"ram","slot":"feet","label":"Lacquered Garden Clogs","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["ram_jade_garden_clog_left.glb","ram_jade_garden_clog_right.glb"],"fit":[["ram_jade_garden_clog_left.glb","hoof.L",Vector3(-.024,.051,-.103)],["ram_jade_garden_clog_right.glb","hoof.R",Vector3(.282,.058,-.067)]]},
 "cloud_dock_slug_emergency_milk_flask":{"character":"super_slug","slot":"waist","label":"Hero's Emergency Honey Milk Flask","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["slug_cloud_dock_emergency_milk_flask.glb"],"fit":[["slug_cloud_dock_emergency_milk_flask.glb","pelvis",Vector3(-.19,.36,.295)]]},
 "lantern_pass_chef_spice_rack":{"character":"cat_frantic","slot":"waist","label":"Chef's Pocket Spice Rack","vendor":"Auntie Ginger","region":"Lantern Pass","price":3,"assets":["chef_lantern_pass_spice_rack.glb"],"fit":[["chef_lantern_pass_spice_rack.glb","hips",Vector3(.024,.272,.312)]]},
 "wind_bell_slug_try_medal":{"character":"super_slug","slot":"neck","label":"Hero's Medal for Trying","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["slug_wind_bell_try_medal.glb"],"fit":[["slug_wind_bell_try_medal.glb","chest",Vector3(-.015,.57,.275)]]},
 "lantern_chef_dinner_bell":{"character":"cat_frantic","slot":"neck","label":"Ring for Seconds Dinner Bell","vendor":"Noodles","region":"Lantern Town","price":3,"assets":["chef_lantern_dinner_bell.glb"],"fit":[["chef_lantern_dinner_bell.glb","chest",Vector3(.175,.435,.205)]]},
 "cloud_dock_slug_backup_flight_anklets":{"character":"super_slug","slot":"feet","label":"Hero's Backup Flight Anklets","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["slug_cloud_dock_flight_anklet_left.glb","slug_cloud_dock_flight_anklet_right.glb"],"fit":[["slug_cloud_dock_flight_anklet_left.glb","foot.L",Vector3(-.211,.091,.088)],["slug_cloud_dock_flight_anklet_right.glb","foot.R",Vector3(.062,.095,.153)]]},
 "jade_chef_kitchen_crash_clogs":{"character":"cat_frantic","slot":"feet","label":"Kitchen Crash Clogs","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["chef_jade_kitchen_clog_left.glb","chef_jade_kitchen_clog_right.glb"],"fit":[["chef_jade_kitchen_clog_left.glb","foot.L",Vector3(-.106,.040,.042)],["chef_jade_kitchen_clog_right.glb","foot.R",Vector3(.165,.040,-.025)]]},
 "jade_belton_corner_towel":{"character":"belton","slot":"neck","label":"Retired Champion's Corner Towel","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["belton_jade_corner_towel.glb"],"fit":[["belton_jade_corner_towel.glb","chest",Vector3(-.080,.64,.285)]]},
 "cloud_dock_ralph_fishing_float_cuff":{"character":"ralph","slot":"hands","label":"Emergency Fishing Float Cuff","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["ralph_cloud_dock_fishing_float_cuff.glb"],"fit":[["ralph_cloud_dock_fishing_float_cuff.glb","wrist.L",Vector3(-.300,.645,.110)]]},
 "spires_alf_peace_pick_wrap":{"character":"alf","slot":"hands","label":"Festival Peace-and-Pick Wrist Wrap","vendor":"Juniper","region":"The Spires","price":3,"assets":["alf_spires_peace_pick_wrap.glb"],"fit":[["alf_spires_peace_pick_wrap.glb","frontlower.R",Vector3(.073,.204,.070)]]},
 "spires_gomez_evidence_notebook":{"character":"gomez","slot":"hands","label":"Detective's Pocket Evidence Notebook","vendor":"Juniper","region":"The Spires","price":3,"assets":["gomez_spires_evidence_notebook.glb"],"fit":[["gomez_spires_evidence_notebook.glb","forearm.R",Vector3(.337,.505,.079)]]},
 "jade_slug_victory_sweatband":{"character":"super_slug","slot":"hands","label":"Hero's Victory Sweatband","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["slug_jade_victory_sweatband.glb"],"fit":[["slug_jade_victory_sweatband.glb","forearm.R",Vector3(.149,.380,.253)]]},
 "lantern_chef_emergency_takeout_pack":{"character":"cat_frantic","slot":"back","label":"Chef's Emergency Takeout Pack","vendor":"Noodles","region":"Lantern Town","price":3,"assets":["chef_lantern_emergency_takeout_pack.glb"],"fit":[["chef_lantern_emergency_takeout_pack.glb","chest",Vector3(.055,.470,-.185)]]},
 "jade_stiffles_trail_puttees":{"character":"stiffles","slot":"hands","label":"Trail Marshal's Lucky Puttees","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["stiffles_jade_trail_puttee_left.glb","stiffles_jade_trail_puttee_right.glb"],"fit":[["stiffles_jade_trail_puttee_left.glb","FL_upper",Vector3(.1405,-.478,.123)],["stiffles_jade_trail_puttee_right.glb","FR_upper",Vector3(-.1416,-.478,.123)]]},
 "cloud_dock_larry_shearling_flight_gaiters":{"character":"larry","slot":"feet","label":"Shearling Flight Gaiters","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["larry_cloud_dock_shearling_flight_gaiter_left.glb","larry_cloud_dock_shearling_flight_gaiter_right.glb"],"fit":[["larry_cloud_dock_shearling_flight_gaiter_left.glb","FL_lower",Vector3(.156,-.775,.266)],["larry_cloud_dock_shearling_flight_gaiter_right.glb","FR_lower",Vector3(-.157,-.775,.265)]]},
 "wind_bell_stiffles_storm_ram_barding":{"character":"stiffles","slot":"back","label":"Storm-Ram Mech Suit","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":4,"assets":["stiffles_wind_bell_mech_suit_crown.glb","stiffles_wind_bell_mech_suit_breastplate.glb","stiffles_wind_bell_mech_suit_torso_front.glb","stiffles_wind_bell_mech_suit_torso_rear.glb","stiffles_wind_bell_mech_suit_fl_upper.glb","stiffles_wind_bell_mech_suit_fr_upper.glb","stiffles_wind_bell_mech_suit_bl_upper.glb","stiffles_wind_bell_mech_suit_br_upper.glb","stiffles_wind_bell_mech_suit_fl_lower.glb","stiffles_wind_bell_mech_suit_fr_lower.glb","stiffles_wind_bell_mech_suit_bl_lower.glb","stiffles_wind_bell_mech_suit_br_lower.glb","stiffles_wind_bell_mech_suit_fl_hoof.glb","stiffles_wind_bell_mech_suit_fr_hoof.glb","stiffles_wind_bell_mech_suit_bl_hoof.glb","stiffles_wind_bell_mech_suit_br_hoof.glb"], "fit":[["stiffles_wind_bell_mech_suit_crown.glb","head",Vector3(0,0.3,0.52)],["stiffles_wind_bell_mech_suit_breastplate.glb","neck",Vector3(0,0.02,0.22)],["stiffles_wind_bell_mech_suit_torso_front.glb","chest",Vector3(0,0.1,-0.225)],["stiffles_wind_bell_mech_suit_torso_rear.glb","hips",Vector3(0,0.057,-0.55)],["stiffles_wind_bell_mech_suit_fl_upper.glb","FL_upper",Vector3(0.1405,-0.38,0.1436)],["stiffles_wind_bell_mech_suit_fr_upper.glb","FR_upper",Vector3(-0.1416,-0.38,0.141)],["stiffles_wind_bell_mech_suit_bl_upper.glb","BL_upper",Vector3(0.1918,-0.38,-0.6303)],["stiffles_wind_bell_mech_suit_br_upper.glb","BR_upper",Vector3(-0.1933,-0.38,-0.6324)],["stiffles_wind_bell_mech_suit_fl_lower.glb","FL_lower",Vector3(0.1405,-0.6015,0.1636)],["stiffles_wind_bell_mech_suit_fr_lower.glb","FR_lower",Vector3(-0.1416,-0.6015,0.161)],["stiffles_wind_bell_mech_suit_bl_lower.glb","BL_lower",Vector3(0.1918,-0.6015,-0.6103)],["stiffles_wind_bell_mech_suit_br_lower.glb","BR_lower",Vector3(-0.1933,-0.6015,-0.6124)],["stiffles_wind_bell_mech_suit_fl_hoof.glb","FL_hoof",Vector3(0.1405,-0.7828,0.1436)],["stiffles_wind_bell_mech_suit_fr_hoof.glb","FR_hoof",Vector3(-0.1416,-0.7828,0.141)],["stiffles_wind_bell_mech_suit_bl_hoof.glb","BL_hoof",Vector3(0.1918,-0.7828,-0.6303)],["stiffles_wind_bell_mech_suit_br_hoof.glb","BR_hoof",Vector3(-0.1933,-0.7828,-0.6324)]]},
 "cloud_dock_larry_sky_scout_barding":{"character":"larry","slot":"back","label":"Jadeite Heavy Panzer Suit","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["larry_cloud_dock_sky_scout_body.glb","larry_cloud_dock_sky_scout_chest.glb","larry_cloud_dock_sky_scout_neck.glb","larry_cloud_dock_sky_scout_helmet.glb","larry_cloud_dock_sky_scout_shin_front_left.glb","larry_cloud_dock_sky_scout_shin_front_right.glb","larry_cloud_dock_sky_scout_shin_rear_left.glb","larry_cloud_dock_sky_scout_shin_rear_right.glb"], "fit":[["larry_cloud_dock_sky_scout_body.glb","hips",Vector3(0,.02,-.27)],["larry_cloud_dock_sky_scout_chest.glb","chest",Vector3(0,-.02,.09)],["larry_cloud_dock_sky_scout_neck.glb","neck",Vector3(0,.30,.32)],["larry_cloud_dock_sky_scout_helmet.glb","head",Vector3(-.058,.67,.47)],["larry_cloud_dock_sky_scout_shin_front_left.glb","FL_lower",Vector3(.156,-.765,.266)],["larry_cloud_dock_sky_scout_shin_front_right.glb","FR_lower",Vector3(-.157,-.765,.265)],["larry_cloud_dock_sky_scout_shin_rear_left.glb","BL_lower",Vector3(.151,-.765,-.415)],["larry_cloud_dock_sky_scout_shin_rear_right.glb","BR_lower",Vector3(-.151,-.765,-.417)]]}
}
static func display_vendor(vendor:String)->String:
 return RETAIL.active_seller(vendor)

const RANGE:=4.0
var _owned:Dictionary={}
var _equipped:Dictionary={}
var _busy:Dictionary={}

static func stock_rows()->Dictionary:
 var rows:Dictionary={}
 for id in IDS:
  var d:Dictionary=CATALOG[id]
  rows[STOCK.item_key(d.vendor,id)]={"shop":d.vendor,"item":id,"price":d.price,"capacity":3,"restock":180.,"stealable":true}
 return rows

static func assets_present(id:String)->bool:
 if not CATALOG.has(id):return false
 for f in CATALOG[id].assets:
  var path:String=DIR+f
  if not ResourceLoader.exists(path,"PackedScene") and not FileAccess.file_exists(path):return false
 return true

static func player_pet(main,slot:int):
 if not is_instance_valid(main) or main.guest or not main.is_playing() or main.get("in_cutscene")==true:return null
 var row=main.player(slot)
 if row==null or row.leaving or not is_instance_valid(row.pet):return null
 var pet=row.pet
 if not pet.controlled or pet.puppet or pet.fainted or pet.roster_dormant or pet.bubble_visit!=null or pet.frozen or pet.death_active:return null
 return pet

static func near_vendor(main,pet,id:String)->bool:
 if not CATALOG.has(id) or not is_instance_valid(main.get("folk")) or not is_instance_valid(pet):return false
 var name_:String=CATALOG[id].vendor
 if BOG.SITES.has(name_):return BOG.near(main,pet,name_,RANGE)
 var npc=main.folk.by_name.get(RETAIL.active_seller(name_))
 return is_instance_valid(npc) and npc.is_inside_tree() and npc.visible and not npc.hidden_for_player and npc.global_position.distance_to(pet.global_position)<=RANGE

func reset()->void:
 _owned.clear();_equipped.clear();_busy.clear()

func owns(slot:int,id:String)->bool:
 return id in _owned.get(slot,[])

## Character-specific fit slots, stable catalogue ordering. Legacy
## single-fit saves and callers retain their existing item-string form.
const SLOTS:=["head","neck","back","feet","hands","waist","tail"]
# Full costumes occupy their primary back slot plus the actual covered parts.
# Owning them never removes other owned attire. Switching any covered piece
# simply takes off the conflicting costume, exactly like swapping two hats.
const FULL_OUTFIT_COVERS:={
 "wind_bell_stiffles_storm_ram_barding":["head","neck","feet","hands","waist"],
 "cloud_dock_larry_sky_scout_barding":["head","neck","waist","hands","feet"]
}
static func occupied_slots(id:String)->Array:
 if not CATALOG.has(id):return []
 var slots:Array=[CATALOG[id].slot]
 slots.append_array(FULL_OUTFIT_COVERS.get(id,[]))
 return slots

static func _fit_conflicts(a:String,b:String)->bool:
 var slots:=occupied_slots(b)
 for part in occupied_slots(a):
  if part in slots:return true
 return false
static func character_ids(character:String)->Array:
 var out:Array=[]
 for id in IDS:
  if CATALOG[id].character==character:out.append(id)
 return out

func equipped_ids(slot:int,character:String)->Array:
 var by_char:Dictionary=_equipped.get(slot,{})
 var fit:Dictionary=by_char.get(character,{})
 var out:Array=[]
 for id in character_ids(character):
  if fit.get(CATALOG[id].slot)==id:out.append(id)
 return out

func equipped(slot:int,character:String)->String:
 var items:=equipped_ids(slot,character)
 return str(items[0]) if not items.is_empty() else ""

func _set_fit(slot:int,id:String,remove:=false)->void:
 var info:Dictionary=CATALOG[id]
 var by_char:Dictionary=_equipped.get(slot,{})
 var fit:Dictionary=by_char.get(info.character,{})
 if remove:
  if fit.get(info.slot)==id:fit.erase(info.slot)
 else:
  for old_slot in fit.keys():
   if _fit_conflicts(id,str(fit[old_slot])):fit.erase(old_slot)
  fit[info.slot]=id
 if fit.is_empty():by_char.erase(info.character)
 else:by_char[info.character]=fit
 _equipped[slot]=by_char

func to_save()->Dictionary:
 var rows:Dictionary={}
 for slot in range(1,6):
  var saved_fit:Dictionary={}
  for character in _equipped.get(slot,{}):
   var fit:Dictionary=_equipped[slot][character]
   var items:=equipped_ids(slot,character)
   if items.size()==1:saved_fit[character]=items[0]
   elif not items.is_empty():saved_fit[character]=fit.duplicate()
  rows[str(slot)]={"owned":_owned.get(slot,[]).duplicate(),"equipped":saved_fit}
 return rows

func restore(data:Variant)->void:
 reset()
 if not data is Dictionary:return
 for slot in range(1,6):
  var row:Variant=data.get(str(slot),{})
  if not row is Dictionary:continue
  var owned:Array=[]
  var raw:Variant=row.get("owned",[])
  if raw is Array:
   for id in IDS:
    if id in raw:owned.append(id)
  _owned[slot]=owned
  raw=row.get("equipped",{})
  if not raw is Dictionary:continue
  for id in owned:
   var item:Dictionary=CATALOG[id]
   var char_fit:Variant=raw.get(item.character)
   if (char_fit is String and char_fit==id) or (char_fit is Dictionary and char_fit.get(item.slot)==id):_set_fit(slot,id)

## The caller can't nominate another character or vendor, choose a price,
## provide a balance, or grant an outfit. Purchase auto-equips; re-equip is free.
func request(main,g,slot:int,id:String,action:String)->String:
 if slot<1 or slot>5 or not CATALOG.has(id) or action not in ["buy","toggle"]:return "unavailable"
 var pet=player_pet(main,slot)
 if not is_instance_valid(pet) or g.wallet_owner(pet)!=slot or pet.who!=CATALOG[id].character:return "unavailable"
 if not assets_present(id):return "unavailable"
 var info:Dictionary=CATALOG[id]
 if _busy.has(slot):return "busy"
 if action=="toggle":
  if not owns(slot,id):return "unavailable"
  _set_fit(slot,id,id in equipped_ids(slot,info.character))
  return "ok"
 if owns(slot,id):return "already_owned"
 if not near_vendor(main,pet,id):return "too_far"
 var ledger=main.folk.shop_stock
 _busy[slot]=true
 var result:String=ledger.purchase(STOCK.item_key(info.vendor,id),slot,true,true,func(price:int,owner:int):return g.spend_gold(price,owner))
 if result=="ok":
  var owned:Array=_owned.get(slot,[])
  owned.append(id);_owned[slot]=owned
  _set_fit(slot,id)
 _busy.erase(slot)
 return result

## Private current-character stock/ownership only. The host never
## projects other characters' inventories or global catalogue quantities.
func projection(main,slot:int)->Array:
 var out:Array=[]
 var pet=player_pet(main,slot)
 if not is_instance_valid(pet):return out
 var fits:=equipped_ids(slot,pet.who)
 for id in character_ids(pet.who):
  var info:Dictionary=CATALOG[id]
  var status:Dictionary={}
  var nearby:bool=not owns(slot,id) and assets_present(id) and near_vendor(main,pet,id)
  if nearby:status=RETAIL.availability(main.folk.shop_stock,info.vendor,STOCK.item_key(info.vendor,id))
  out.append([id,owns(slot,id),id in fits,nearby,int(status.get("quantity",0)),str(status.get("cause","")),int(status.get("seconds",0))])
 return out

func worn(main)->Dictionary:
 var out:Dictionary={}
 if main.guest:return out
 for slot in range(1,6):
  var row=main.player(slot)
  if row==null or row.leaving or not is_instance_valid(row.pet) or not row.pet.controlled or row.pet.puppet:continue
  var ids:=equipped_ids(slot,row.pet.who)
  if ids.size()==1:out[row.pet.who]=ids[0]
  elif not ids.is_empty():out[row.pet.who]=ids
 return out

static func visual_ids(value:Variant,character:String)->Array:
 var raw:Array=[value] if value is String and not value.is_empty() else value if value is Array else []
 var out:Array=[]
 var used:Dictionary={}
 for id in raw:
  if not id is String or not CATALOG.has(id):continue
  var info:Dictionary=CATALOG[id]
  if info.character!=character:continue
  var slots:=occupied_slots(id)
  var conflicts:=false
  for part in slots:
   if used.has(part):conflicts=true;break
  if conflicts:continue
  for part in slots:used[part]=true
  out.append(id)
 return out

static func validate_view(rows:Variant,worn_:Variant)->bool:
 if not rows is Array or rows.size()>20 or not worn_ is Dictionary or worn_.size()>5:return false
 var ids:Array=[]
 var character:=""
 var equipped_slots:Dictionary={}
 for row in rows:
  if not row is Array or row.size()!=7 or not row[0] is String or not CATALOG.has(row[0]) or row[0] in ids or not row[1] is bool or not row[2] is bool or not row[3] is bool or not row[4] is int or not row[5] is String or not row[6] is int:return false
  var c:String=CATALOG[row[0]].character
  if character.is_empty():character=c
  if c!=character:return false
  ids.append(row[0])
  if row[2]:
   for part in occupied_slots(row[0]):
    if equipped_slots.has(part):return false
    equipped_slots[part]=true
  if row[2] and not row[1] or row[4]<0 or row[4]>3 or row[5] not in ["","sold_out","thief"] or row[6]<0 or row[6]>180:return false
  if not row[3] and (row[4]!=0 or row[5]!="" or row[6]!=0):return false
  if row[4]>0 and (row[5]!="" or row[6]!=0):return false
 if not ids.is_empty() and ids!=character_ids(character):return false
 for c in worn_:
  if not c is String:return false
  var raw:Variant=worn_[c]
  if not raw is String and not raw is Array:return false
  var valid:=visual_ids(raw,c)
  if valid.is_empty() or valid.size()!=(1 if raw is String else raw.size()):return false
 return true

static func result_label(result:String)->String:
 return {"ok":"Wardrobe updated.","already_owned":"Already yours. Equip it for free.","too_far":"Visit this item's counter first.","sold_out":"Sold out. Try again after restock.","no_gold":"Not enough gold.","busy":"Please wait.","unavailable":"Not available right now."}.get(result,"")
