"""Read-only verification of detached production integration patch.

Run:
    python tools/dungeon_campaign_integration/verify_candidate.py /path/to/exact/base/checkout
This never writes the supplied checkout. It copies only verified exact
text sources to a temporary directory, applies the patch there, and
checks structural invariants. It is not a full Godot game test.
"""
from pathlib import Path
import hashlib, json, re, shutil, subprocess, sys, tempfile
here=Path(__file__).resolve().parent
source=Path(sys.argv[1]).resolve()
manifest=json.loads((here/'source_manifest.json').read_text())
patch=here/'production_candidate.patch'
checks=0

def check(ok,label):
    global checks
    assert ok,label
    checks+=1
    print("PASS",label)

def blob(path):
    b=Path(path).read_bytes()
    return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()

def function(text,name):
    a=text.index("func "+name+"(")
    b=re.search(r"(?m)^func |^static func ",text[a+1:])
    return text[a:a+1+b.start()] if b else text[a:]

for rel,sha in manifest['base_git_blobs'].items():
    check((source/rel).is_file() and blob(source/rel)==sha,"base exact Git blob "+rel)
check(not (source/manifest['new_file']).exists(),"new bridge does not overwrite real base")
check(not (here.parent.parent/'scripts').exists(),"detached publication contains no discoverable runtime scripts directory")
check(all(p.name.endswith('.review') for p in here.glob('*.gd.review')) and not list(here.rglob('*.gd')) and not list(here.rglob('project.godot')),"only review-suffixed Godot source/project templates in package")
with tempfile.TemporaryDirectory(prefix="detached-dungeon-source-") as tmp:
    work=Path(tmp)
    for rel in manifest['base_git_blobs']:
        dst=work/rel;dst.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(source/rel,dst)
    subprocess.run(['git','apply','--check',str(patch)],cwd=work,check=True)
    check(True,"surgical git patch applies cleanly to exact base")
    subprocess.run(['git','apply',str(patch)],cwd=work,check=True)
    for rel,sha in manifest['candidate_git_blobs'].items():
        check(blob(work/rel)==sha,"exact detached output "+rel)
    check(blob(here/'dungeon_campaign_runtime.gd.review')==manifest['candidate_git_blobs'][manifest['new_file']], "review-suffixed bridge matches exact detached patch output")
    get=lambda rel:(work/('scripts/'+rel)).read_text()
    original=lambda rel:(source/('scripts/'+rel)).read_text()
    main,pet,net,game,stream,bridge=(get(p) for p in ["main.gd","pet.gd","net_coop.gd","game.gd","world/lan_stream_seats.gd","dungeons/dungeon_campaign_runtime.gd"])
    check(function(pet,"_read_input")==function(original("pet.gd"),"_read_input"),"actual raw local and existing cumulative remote input reader unchanged")
    check(function(net,"_input_from")==function(original("net_coop.gd"),"_input_from"),"existing authenticated sender cumulative edge RPC unchanged")
    check(re.findall(r'(?m)^@rpc.*$',net)==re.findall(r'(?m)^@rpc.*$',original("net_coop.gd")),"no new RPC declarations or trust permissions")
    check(pet.index('dungeon_campaign.route_input(self,inp)')<pet.index('inp=Powers.steer(self,inp,dt)'),"raw B intercept before public Powers.steer timestamp")
    check('if dungeon_edge.get("transitioned",false):return' in pet and 'if not dungeon_edge.get("consumed",false):inp=Powers.steer' in pet,"consumed B suppresses legacy steer and returns movement on real transition")
    check('if sliding>0.0:target=mv*speed;accel=28.0' in pet and 'target+=wind' in pet and 'velocity+=wind' not in pet,"Mountain wind is noncumulative desired velocity even when sliding")
    check('dungeon_campaign.owns_fall_check(self)' in function(pet,"_follow_ragdoll") and 'if room_fall:' in pet,"actual ragdoll and regular fall use room authority before ordinary death")
    check(function(pet,"_complete_respawn")==function(original("pet.gd"),"_complete_respawn"),"ordinary native registered checkpoint respawn unchanged")
    check('actor.respawn()' in function(bridge,"_kettle") and 'session.confirm_kettle_recovery(slot)' in function(bridge,"_respawned"),"real Pet existing checkpoint and actual arrival signal, no new kettle")
    check('CATALOG.APPROVED_SITES.is_empty()' in function(bridge,"install") and function(bridge,"install").index('APPROVED_SITES.is_empty()')<function(bridge,"install").index('host.add_child(runtime)'),"empty catalog before runtime creation")
    check('site.bounds.has_point(at)' in function(bridge,"interior_motion_allowed") and 'session._recover(slot,actor)' in function(bridge,"interior_motion_allowed"),"only actual approved chamber bounds bypass mountain sweep, fail closed")
    check('session.unmount_site(id)' in function(bridge,"unmount") and function(bridge,"unmount").index('session.unmount_site(id)')<function(bridge,"unmount").index('row.residency.call("unmount"'),"actual no-visitor unmount before provider release")
    check('dungeon_surface_interest' in stream and 'points[surface]=true' in stream,"world streaming retains trusted exterior return point")
    check('main.dungeon_has_visit(slot)' in function(game,"set_checkpoint") and function(game,"set_checkpoint").index('dungeon_has_visit')<function(game,"set_checkpoint").index('seed_checkpoint_for'),"existing checkpoint mutation blocked during actual dungeon lease")
    check(blob(work/"scripts/save_game.gd")==manifest['base_git_blobs']["scripts/save_game.gd"] and '"seat_checkpoints": g.secondary_checkpoints_to_save()' in get("save_game.gd"),"existing save schema and ordinary kettle serialization unchanged")
    check('roster_reservations[pl.slot]={"old":old,"next":next}' in main and 'row.old==old and row.next==next' in bridge,"host actual canonical roster reservation, not guest body ID")
    check(function(main,"_dungeon_apply_queued_pick").index('session.prepare_actor_handoff')<function(main,"_dungeon_apply_queued_pick").index('pl.pet=next')<function(main,"_dungeon_apply_queued_pick").index('session.confirm_actor_handoff'),"native preflight before actual seat mutation and actual confirmation after")
    check(function(main,"_dungeon_apply_queued_pick").index('next.adopt_injury_health(old)')<function(main,"_dungeon_apply_queued_pick").index('old.set_roster_dormant(true)'),"adopt other native injury before retiring original body")
    check('POLICY.actor_for_admitted_remote' in function(bridge,"_physics_process") and 'main.menu_for(slot)!=null' in function(bridge,"_physics_process"),"queued roster waits for actual menu release and authenticated remote body")
    check('func dungeon_room_replication_ready()->bool:return false' in net and 'network_ready()' in function(bridge,"register_site"),"production LAN admission intentionally fail-closed until real room replication")
    check('session.attach_view(' in bridge and 'session.release_view(' in bridge and 'WorldEnvironment.new' not in bridge,"per-player existing view lease only; no global environment override")
    check('dungeon_request_departure' in function(net,"_on_peer_gone") and '_dungeon_departures' in function(net,"_process"),"source disconnect pending native departure hook, not immediate actor deletion")
    check('APPROVED_SITES: Dictionary = {}' in get("dungeons/dungeon_catalog.gd"),"true canonical catalog untouched; no live site coordinates")

print(f"DETACHED PRODUCTION SOURCE {checks}/{checks} checks passed")
