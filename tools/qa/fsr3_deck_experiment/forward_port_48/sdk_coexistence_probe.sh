#!/usr/bin/env bash
# Run from isolated source_48 after native renderer object build.
set -euo pipefail
p="$(mktemp -d)"
trap 'rm -rf "$p"' EXIT
g++ -std=c++17 -DFFX_GCC -Ithirdparty/amd-fsr2 -c thirdparty/amd-fsr2/ffx_assert.cpp -o "$p/stock_assert.o"
g++ -std=c++17 -DFFX_GCC -Ithirdparty/amd-fsr2 -c thirdparty/amd-fsr2/ffx_fsr2.cpp -o "$p/stock_fsr2.o"
for f in ffx_assert ffx_fsr3upscaler ffx_message ffx_object_management; do
  g++ -std=c++17 -DFFX_GCC -Ithirdparty/amd-ffx -c "thirdparty/amd-ffx/$f.cpp" -o "$p/new_$f.o"
  g++ -std=c++17 -fno-exceptions -fvisibility=hidden -DFFX_GCC \
    -DffxAssertReport=fsr3_private_AssertReport \
    -DffxAssertSetPrintingCallback=fsr3_private_AssertSetPrintingCallback \
    -Ithirdparty/amd-ffx -c "thirdparty/amd-ffx/$f.cpp" -o "$p/prefixed_$f.o"
done
nm --defined-only -g "$p"/stock*.o | awk 'NF==3 {print $3}' | sort -u > "$p/stock.txt"
nm --defined-only -g "$p"/new_*.o | awk 'NF==3 {print $3}' | sort -u > "$p/new.txt"
comm -12 "$p/stock.txt" "$p/new.txt"
if ld -r "$p"/stock_assert.o "$p"/new_ffx_assert.o -o "$p/invalid.o"; then
    echo "Expected duplicate symbols, but link unexpectedly succeeded"; exit 1
fi
ld -r "$p"/stock*.o "$p"/prefixed*.o -o "$p/coexistence.o"
nm --defined-only -g "$p/coexistence.o" | grep -E 'ffxFsr2ContextCreate|ffxFsr3UpscalerContextCreate|ffxAssertReport|fsr3_private_AssertReport'
if nm -u "$p/coexistence.o" | grep -E 'ffx|fsr3_private'; then exit 1; fi
BRIDGE=bin/obj/servers/rendering/renderer_rd/effects/ffx
ld -r "$p/coexistence.o" bin/obj/servers/rendering/renderer_rd/effects/fsr2.linuxbsd.template_debug.x86_64.o \
  "$BRIDGE"/{ffx_common,fsr3_upscaler,fsr3_adapter,fsr3_facade_header_probe}.linuxbsd.template_debug.x86_64.o \
  -o "$p/renderer_coexistence.o"
if nm -u "$p/renderer_coexistence.o" | grep -E 'ffx[A-Z]|fsr3_private'; then exit 1; fi
echo "renderer relocatable link PASS (not full engine)"
