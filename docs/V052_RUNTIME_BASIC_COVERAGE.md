# Runtime basic locomotion coverage

Main fb504983a60123e518c0fe0675aa6ba2dd1e5ed4. 65 structural authoring rows, distinct from regular campaign actors. This is a read-only source audit, not a fresh native test. Every runtime asset listed is byte-identical to the local parsed GLB/glTF metadata. No paths are claimed for absent models; authoring candidates and Dev-only encounters are not live campaign coverage.

{"live":30,"live_stationed":3,"live_flying":5,"dev_preview_only":8,"candidate_only":19}

| Character | Scope | Runtime path | Effective basic motion | Seam |
|---|---|---|---|---|
| alf | live | assets/models/folk/alf.glb | idle / baked walk / stock run | pet.gd; npc.gd:181; character_walk.gd; Alf performance mesh swaps preserve rig |
| badger | live | assets/models/folk/badger.glb | stock idle / walk / run | folk.gd:50; npc.gd:181–287; town_walk_style |
| bear | live | assets/models/folk/bear.glb | stock idle / walk / run; sleep role state | folk.gd:52; npc.gd:181–287 |
| belton | live | assets/models/folk/belton.glb | idle / walk / run; playable fitted mesh/skin | pet.gd:205; visual/belton_boxer_skin.gd; npc.gd |
| carl | live | assets/models/folk/carl.glb | idle / baked walk / stock run | pet.gd; npc.gd; character_walk.gd |
| casey | live | assets/models/folk/casey.glb | idle / baked walk / stock run | NPC.setup; character_walk.gd |
| casey_overdrive | live | assets/models/folk/casey_overdrive.glb | idle / rebase articulate walk and jog/run | pet.gd:195,227–229; character_walk.gd::_rebase_casey_walk |
| cat_frantic | live | assets/models/folk/cat_frantic.glb | idle / baked walk with chef elbow rebase; playable chef gait supersedes | pet.gd:227–231; visual/chef_gait.gd; character_walk.gd; npc.gd |
| cat_honey | live | assets/models/folk/cat_honey.glb | idle / baked walk / run | folk.gd:346; npc.gd:1523–1538; world/harbour_folk.gd:176; character_walk.gd |
| cheeks | live | assets/models/folk/cheeks.glb | idle / baked walk / run | npc.gd; character_walk.gd |
| cheeks_playable_airhorn | live | assets/models/folk/cheeks_playable_airhorn.glb | idle / baked walk + final Cheeks gait; actual variant | pet.gd:199,232; visual/cheeks_gait.gd |
| chick | live | assets/models/folk/chick.glb | stock idle / walk / run | folk.gd:213,311; npc.gd |
| gomez | live | assets/models/folk/gomez.glb | stock NPC idle/walk/run; playable gait override | pet.gd:223; visual/frog_dog_gait.gd; npc.gd |
| jui_herder | live | assets/models/folk/jui_herder.glb | stock idle / walk / run | folk.gd:432; npc.gd |
| medusa | live | assets/models/folk/medusa.glb | idle / baked walk / run; no Tarot reuse | folk.gd:49; npc.gd; character_walk.gd |
| mountain_snail | live | assets/models/folk/mountain_snail.glb | real bone procedural idle/crawl; no embedded animation | ring_island.gd:127–159; honey_slug.gd::pose |
| ralph | live | assets/models/folk/ralph.glb | stock NPC idle/walk/run; playable gait override; laugh | folk.gd:48,839; pet.gd:223; visual/frog_dog_gait.gd |
| ram | live | assets/models/folk/ram.glb | stock idle / walk / run, playable cane skin | pet.gd:203; visual/granny_cane_skin.gd; npc.gd |
| rat | live | assets/models/folk/rat.glb | stock idle / walk / run | folk.gd:44,236,277; npc.gd |
| ratkid | live | assets/models/folk/ratkid.glb | idle / baked walk / run | folk.gd:45–47; npc.gd; character_walk.gd |
| super_slug | live | assets/models/folk/super_slug.glb | real procedural idle / walk / flight / flex / sip; no embedded animation | pet.gd:200,2268; ring_island.gd; honey_slug.gd::pose |
| walter | live | assets/models/folk/walter.glb | idle / baked walk / run and flap | folk.gd:42,264; npc.gd; character_walk.gd |
| walter_playable | live | assets/models/folk/walter_playable.glb | idle / custom Walter walk / run / flap; actual PC/Android model | pet.gd:197,225; _install_walter_gaits |
| yak | live | assets/models/folk/yak.glb | stock idle / walk / run role; some stationed | folk.gd:51; npc.gd |
| larry | live | assets/models/larry.glb | idle / walk / run; specialized Larry overrides effective | pet.gd:194–255; NPC.setup alias llama; character_walk.gd; visual/larry_gait.gd |
| stiffles | live | assets/models/stiffles.glb | idle / walk / run; Pet installs stiffles_player_contact.res walk and stiffles_run.tres run; NPC gets shared baked walk | pet.gd:194–255; NPC.setup alias goat; character_walk.gd |
| narrator_daughter | live | assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf | idle / walk / salute; source-specific shadow response, fidgets | narrator_daughter.gd:15–16,105,350,474–476 |
| narrator_son | live | assets/models/characters/narrator_son/narrator_son_motion.gltf | idle / walk / salute; verified selection shares controller | narrator_daughter.gd:15–16,105,350,474–476; narrator_child_form.gd |
| doc | live_stationed | assets/models/folk/professor_chan_temporal_molter_face_fidget.gltf | idle / fidget / mouth_gesture; explicitly stationary, no walk | rider_waite_guide_plan.gd; rider_waite_guides_actor.gd::_think/_animate |
| marty | live_stationed | assets/models/folk/marty_mcfly_temporal_drifter_face_fidget.gltf | idle / fidget / mouth_gesture; explicitly stationary, no hover yet | rider_waite_guide_plan.gd; rider_waite_guides_actor.gd::_think/_animate |
| pom_eye | live | assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf | idle / walk / run selected by snow enemy; authored attack/etc | snow_enemy.gd:4,108–137,226–238,491 onward |
| general_pom_kai | live | assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf | idle / walk / run selected by snow enemy; authored attack/etc | snow_enemy.gd:5,108–137,226–238,491 onward |
| dolphin_seraphic | live_flying | assets/models/sky/dolphin_seraphic.glb | loop fly; world movement and ferry controls; no need ground walk | sky_dolphins.gd:8,39–41; props/dolphin_ferry.gd:133–145 |
| dolphin_angelwing | live_flying | assets/models/sky/dolphin_angelwing.glb | loop fly; authored travel | sky_dolphins.gd:8,39–41 |
| queenbee | live_flying | assets/models/folk/queenbee.glb | embedded idle wings + procedural body and hover; moving defaults to idle if no walk | folk.gd:53; npc.gd:169–173,444–448,2495; queen_body_motion.gd / queen_wing_cadence.gd |
| mine_bee | live_flying | assets/models/props/mine_bee_rigged.glb | real weighted wing flap, hover and pickaxe procedural; no embedded clip | props/mine_bee.gd:52,202–260; world/bee_folk.gd |
| turtle | live_stationed | assets/models/props/turtle_rigged.glb | fixed court shell, weighted breathing/head/leg twitches; intentionally stationary | world/queen_cave.gd:130; bee_colossus_turtle.gd; visual/sleeping_turtle_motion.gd |
| walter_mini | live_flying | assets/models/folk/walter_mini_rigged.glb | weighted procedural wing and leg flap; no embedded clip | props/flock.gd:44,85,151–167 |
| niu_hu_crushing_chasm | dev_preview_only | assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/niu_hu_crushing_chasm_locomotion.gltf | Idle Breathing; Contact Walk Preview explicitly requestable, not autonomous mover | dev_dimension_beast_actor.gd:15,146,235–267 |
| phantom_blizzard_fox | dev_preview_only | assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf | Idle Plume Drift; Tail Fan Preview only; no walk/hover selection | dev_dimension_beast_actor.gd:16,235–267 |
| thunderhorn_bellwraith | dev_preview_only | assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig/thunderhorn_bellwraith_motion.gltf | Heavy Vigil idle, Warning Stomp, Horn Sweep, Ram Recoil, Yielding Kneel; no walk/hover | dev_dimension_beast_actor.gd:17,235–267 |
| tusker_boar_demon_fengxi | dev_preview_only | assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf | Idle Snort; Stance Shift Preview; no walk | dev_dimension_beast_actor.gd:18,235–267 |
| shadow_wing_crane_xianhe | dev_preview_only | assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf | Idle Watchful Breath, Suspended Wingbeat preview; no autonomous flying/travel | dev_dimension_beast_actor.gd:19,235–267 |
| tarot_01_spore_rot_moldfang | dev_preview_only | assets/characters/tarot/tarot_01_spore_rot_moldfang.gltf | Idle; attack previews; no walk | tarot_boss_catalog.gd; dev_tarot_test_actor.gd |
| tarot_02_venom_coil_serpent_queen | dev_preview_only | assets/characters/tarot/tarot_02_venom_coil_serpent_queen.gltf | Idle; attack preview; no walk; #2 live entrance not defined | tarot_boss_catalog.gd; dev_tarot_test_actor.gd; tarot_boss_encounter.gd |
| tarot_03_swarm_blight_queen | dev_preview_only | assets/characters/tarot/tarot_03_swarm_blight_queen.gltf | Idle + Flight_Advance_Preview selected by Dev distance; no regular campaign actor | tarot_boss_catalog.gd; dev_tarot_test_actor.gd::_physics_process |
| tarot_04_tyrant_sergeant_cheeks | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_05_larry_the_llama | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_06_corrupted_carl | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_07_cinder_draught_casey | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_08_blood_mad_boxer_bear | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_16_mayor_chuanshan | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_17_dark_gomez | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_18_feral_honey_thief | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_13_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_09_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_12_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_14_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| tarot_15_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| plague_rat_villager | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| riot_croak_ralph_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| textured_rat_villager | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| black_bull | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| berry_mad_jui_jui | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |
| badger_officer_raw | candidate_only | not deployed | Authoring derivative only; see register and retake QA; not production | No exact model path/catalog entry on recursive main tree |


Separate source blockers outside 65 register (docs/tarot-model-intake-dec24.md): Tarot #10, #11, #19–24 and −1; #0 is not a boss. Neutral ordinary Mayor Chuanshan still needs its own authentic source. Corrupted Tarot #16 cannot substitute.

Exact local files matching the register’s output digest (where retained) are listed in matrix.json; newer candidates may have a different recorded digest. No absent path counts as a failed asset unless explicitly documented.
