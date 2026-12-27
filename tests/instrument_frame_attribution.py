import pathlib, re, sys
p=pathlib.Path(sys.argv[1])
targets = {
    'main': ['_process','_speed_lines','_blob','_tick_initial_hint','_chart_walk','_mobile_title_weather'],
    'far_rest':['tick','_wake_offscreen','_carry_on','_limit_view'],
    'visual_stream':['tick','_refresh_budget'],
    'land/lawn':['_process','_look','_replan','_lay'],
    'pet':['_physics_process','_animate'],
    'npc':['_physics_process'],
    'pet_camera':['_physics_process','_process'],
    'land/life':['_physics_process','_tread'],
    'folk':['_process'],
}
for name in ('quests','weather','wind','day_cycle','narrator','narrator_daughter','side_job_offer_art','snow_ground','snow_fx','world_water_contact','sky_life','sky_dolphins','sky_clouds','snow_enemy_encounters','rare_gold_director','cat_heist','photo_vista_residency','land/things','land/scatter_batch_stream','land/baked_stream_runtime','world/world_stream_host_candidate','props/dolphin_ferry','props/flock','props/weed_field','props/lantern','props/campfire','props/tree','props/rope_bridge','water_fx','visual/opaque_panel_runtime','story/opening_cinematics','story/child_conversation','opening_story_cast','opening_ambush_fissure','world/stump_morning','world/stump_home','props/scarf_cloth','props/live_cloth','props/larry_scarf_cloth','props/mine_bee','props/ivy_life','visual/hero_ear_motion','visual/belton_secondary_spring','face_pose','visual/stiffles_expression','visual/walter_ground_flippers','visual/walter_air_paddle','visual/larry_blink','speech','sfx','story','net_coop','screen_impact'):
    targets.setdefault(name,[' _process'.strip(),'_physics_process'])
for name, funcs in targets.items():
    file=p/'scripts'/f'{name}.gd'
    if not file.exists(): continue
    data=file.read_text()
    count=0
    for f in funcs:
        pat=r'^func '+re.escape(f)+r'\(([^\n]*)\)\s*->\s*(void|float|int|bool|Vector3|Dictionary|Array)\s*:\s*\n'
        m=re.search(pat,data,re.M)
        if not m: continue
        args=m.group(1)
        # all instrumented functions use straightforward single-line parameters
        if '(' in args: continue
        argnames=', '.join(x.strip().split(':')[0].split('=')[0].strip() for x in args.split(',') if x.strip())
        renamed='__audit_'+f.lstrip('_')
        r=m.group(2); label=name+'.'+f
        body=f'func {f}({args}) -> {r}:\n\tvar __t:=QA_FRAME_TRACE.begin()\n'
        invoke=f'{renamed}({argnames})'
        body+=f'\t{invoke}\n' if r=='void' else f'\tvar __result:{r}={invoke}\n'
        body+=f'\tQA_FRAME_TRACE.end("{label}",__t)\n'
        if r!='void': body+='\treturn __result\n'
        body+=f'\nfunc {renamed}({args}) -> {r}:\n'
        indent=re.match(r'[ \t]+', data[m.end():]).group()
        if indent.startswith(' '): body=body.replace('\t',indent)
        data=data[:m.start()]+body+data[m.end():]
        count+=1
    if count:
        # Append constant at end to avoid shifting class declaration or annotations.
        data+='\nconst QA_FRAME_TRACE=preload("res://tests/frame_attribution_trace.gd")\n'
        temp=file.with_suffix('.gd.tmp');temp.write_text(data);temp.replace(file)
        print(name,count)
