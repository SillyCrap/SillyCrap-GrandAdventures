#!/usr/bin/env python3
"""Prepare only a disposable, explicitly named experimental Godot checkout.
No downloads, APK signing, publication, or stock-project modifications."""
import argparse, pathlib, re, shutil, zipfile
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--project',type=pathlib.Path,required=True)
p.add_argument('--llama-aar',type=pathlib.Path,required=True)
p.add_argument('--voice-aar',type=pathlib.Path,required=True)
p.add_argument('--confirm-disposable-preview',action='store_true',required=True)
a=p.parse_args()
root=a.project.resolve()
src=pathlib.Path(__file__).resolve().parent
project=root/'project.godot'
presets=root/'export_presets.cfg'
if not project.is_file() or not presets.is_file() or root==src.parents[1]:
    p.error('Use a separate disposable game checkout, never the source checkout.')
configs=[('llama','child_local_ai','child-local-ai.aar',a.llama_aar,'libchild_local_ai.so'),
         ('voice','child_local_voice','child-local-voice.aar',a.voice_aar,'libchildvoice_g2p.so')]
for kind,addon,name,aar,lib in configs:
    with zipfile.ZipFile(aar) as z:
        if not {'AndroidManifest.xml','classes.jar','jni/arm64-v8a/'+lib}.issubset(z.namelist()) or z.testzip():
            p.error('Invalid ARM64 AAR: '+str(aar))
s=project.read_text()
t=presets.read_text()
plugin_pattern=r'(?m)^enabled=PackedStringArray\(([^\n]*)\)$'
if len(re.findall(plugin_pattern,s))!=1 or 'child_mic_export/plugin.cfg' not in s:
    p.error('Unexpected editor plugin config')
if 'name="Android Local AI Preview"' in t:
    p.error('Already prepared; start with a fresh copy')
m=re.search(r'(?ms)^\[preset\.2\]\s*\n.*?(?=^\[preset\.(?!2\.)\d+\]|\Z)',t)
if not m or 'name="Android"' not in m.group():
    p.error('Base Android preset not found')
ids=[int(i) for i in re.findall(r'(?m)^\[preset\.(\d+)\]$',t)]
idx=max(ids)+1
preset=m.group().replace('[preset.2]',f'[preset.{idx}]').replace('[preset.2.options]',f'[preset.{idx}.options]')
for old,new in [('name="Android"','name="Android Local AI Preview"'),('runnable=true','runnable=false'),
    ('gradle_build/use_gradle_build=false','gradle_build/use_gradle_build=true'),
    ('package/unique_name="io.github.sillycrap.grandadventures"','package/unique_name="io.github.sillycrap.grandadventures.localaipreview"'),
    ('package/name="Stiffles & Larry"','package/name="Stiffles & Larry Local AI Preview"'),
    ('export_path="build/android/GrandAdventures.apk"','export_path="build/android/GrandAdventuresLocalAIPreview.apk"')]:
    if old not in preset:p.error('Expected base preset setting missing: '+old)
    preset=preset.replace(old,new,1)
# Optional preview gates apply only for the explicitly chosen export command.
s=re.sub(plugin_pattern,lambda m:'enabled=PackedStringArray('+m.group(1)+', '+', '.join('"res://addons/'+c[1]+'/plugin.cfg"' for c in configs)+')',s,count=1)
for kind,addon,name,aar,lib in configs:
    dst=root/'addons'/addon
    if dst.exists():p.error('Addon already exists: '+str(dst))
    shutil.copytree(src/kind/'addons'/addon,dst,ignore=shutil.ignore_patterns('*.aar'))
    shutil.copyfile(aar,dst/name)
project.write_text(s)
presets.write_text(t.rstrip()+'\n\n'+preset.rstrip()+'\n')
print('Prepared separate preview with existing version identifier; stock project untouched.')
print('After installing the Android build template, export ONLY the named isolated preset:')
print('SILLYCRAP_CHILD_LOCAL_AI_ANDROID=1 SILLYCRAP_CHILD_LOCAL_VOICE_ANDROID=1 godot --headless --path "'+str(root)+'" --export-debug "Android Local AI Preview" /absolute/path/GrandAdventuresLocalAIPreview.apk')
