# FSR provider contract (native source-only experiment)
This narrow C++ contract for a future Windows Vulkan adapter is compiled against the actual official AMD FSR SDK 2.4 headers. It is not connected to production Godot, gameplay, driver, DLL, GPU or rendered output, and is not implemented FSR4. The test injects MOCK C-ABI function pointers; its provider IDs/names are fictional.

- provider_contract.hpp constructs actual API descriptors, selects explicit provider ID, verifies context identity, queries context resource requirements, isolates viewport history and exposes dispatch diagnostics. 
- test_provider_contract.cpp: 38 isolated CPU mock checks, no fake GPU result.
- Production requires actual signed provider, type-correct persistent backend, render-thread ownership, GPU fence-safe teardown and real device rendering. No production option/module is enabled.

## Reproduce
Use the public header source snapshot at [GPUOpen FidelityFX SDK commit 7539ae8b](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/tree/7539ae8b6568ad29ed78a753404351daf3b5cca7), examined FSR 4.1.2 interface. No vendor DLL is needed. Preserve official header directory structure:
- Kits/FidelityFX/api/include/ffx_api.h SHA256 4d9dcf243ef5efbf03340a02f16b51a22053243a22e8a9a0b3ce91c26982b4bf
- Kits/FidelityFX/api/include/ffx_api_types.h SHA256 53f07c113a9ba493f297656e4481b6539aed0afc9f3cc8da682aa477d270c46c
- Kits/FidelityFX/upscalers/include/ffx_upscale.h SHA256 13091e7fe5fd9c82b1fb7c044b9f08f664d9653f599d2ea500738709236fca4d

```
g++ -std=c++17 -O2 -Wall -Wextra -Werror \
  -I/path/to/FidelityFX-SDK/Kits/FidelityFX/upscalers/include \
  test_provider_contract.cpp -o /tmp/provider_contract_cpu
/tmp/provider_contract_cpu
```

On Linux the test itself neutralizes the public header's Windows export annotation; this does not create a Linux vendor loader. No real backend objects are instantiated. ViewportSession owns create/version/override descriptors throughout context lifetime; the actual backend descriptor is supplied by and retained by the engine. Copy/move forbidden. Explicit close_after_gpu_idle must be called once render thread proves all submitted frames using the context are GPU complete. The destructor asserts missed cleanup in debug; it does not destroy in-flight contexts. Fixture passes dummy backend header and opaque addresses only to mocks, never real SDK routines.
