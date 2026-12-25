#!/usr/bin/env bash
# Run from patched exact 4.8 source_48; official SCons source in ../scons_source.
set -euo pipefail
base=(platform=linuxbsd target=template_debug arch=x86_64 x11=no wayland=no alsa=no pulseaudio=no dbus=no speechd=no fontconfig=no udev=no accesskit=no vulkan=yes opengl3=no optimize=none -j1)
suffix=linuxbsd.template_debug.x86_64.o
core=(
  bin/obj/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.$suffix
  bin/obj/servers/rendering/renderer_rd/renderer_scene_render_rd.$suffix
  bin/obj/servers/rendering/renderer_rd/storage_rd/render_scene_buffers_rd.$suffix
  bin/obj/servers/rendering/renderer_viewport.$suffix
  bin/obj/servers/rendering/rendering_server.$suffix
  bin/obj/scene/main/viewport.$suffix
)
effects=(
  bin/obj/servers/rendering/renderer_rd/effects/ffx/fsr3_adapter.$suffix
  bin/obj/servers/rendering/renderer_rd/effects/ffx/ffx_common.$suffix
  bin/obj/servers/rendering/renderer_rd/effects/ffx/fsr3_upscaler.$suffix
  bin/obj/servers/rendering/renderer_rd/effects/fsr2.$suffix
)
sdk=(bin/obj/thirdparty/amd-ffx/{ffx_assert,ffx_fsr3upscaler,ffx_message,ffx_object_management}.$suffix bin/obj/thirdparty/amd-fsr2/{ffx_assert,ffx_fsr2}.$suffix)
export PYTHONPATH=../scons_source
python ../scons_source/scripts/scons.py "${base[@]}" fsr3_experimental=yes "${core[@]}" "${effects[@]}"
p="$(mktemp -d)"
trap 'rm -rf "$p"' EXIT
ld -r "${sdk[@]}" "${core[@]}" "${effects[@]}" -o "$p/renderer.o"
nm -g --defined-only "$p/renderer.o" | grep -E 'ffxFsr2ContextCreate|ffxFsr3UpscalerContextCreate|ffxAssertReport|fsr3_private_AssertReport|viewport_get_fsr3_dispatch_recorded'
if nm -u "$p/renderer.o" | grep -E 'ffx[A-Z]|fsr3_private'; then exit 1; fi
echo "Opt-in renderer relocatable link PASS (not full engine)"
python ../scons_source/scripts/scons.py "${base[@]}" fsr3_experimental=no "${core[@]}"
if nm -g "${core[@]}" | grep -Ei 'fsr3|ffxcommon'; then exit 1; fi
echo "Default-disabled object targets: no FSR3 or FFXCommon symbols"
