# Windows FSR 4.1.2 actual context telemetry — minimal implementation sketch

This is an implementation sketch for the isolated [Concept Engine 65cffc2f manager source](https://github.com/GravyDigital/concept-engine/blob/65cffc2f887ca5d4fd060a300b0bfca11d212f08/modules/fidelityfx/fidelityfx_manager.cpp), not a patch applied to production or a compiled Windows engine. Use the tested original `tools/qa/fsr_provider_contract/provider_contract.hpp` against the real official AMD 2.4 headers. No downloaded/loaded signed DLL, no GPU dispatch or proof, no UI option. The pinned Concept module's own [upscale header](https://github.com/GravyDigital/concept-engine/blob/65cffc2f887ca5d4fd060a300b0bfca11d212f08/thirdparty/fidelityfx/include/ffx_upscale.h) already has the 4.1.2 compatibility and context resource structs. Keep the stock 4.8 renderer untouched.

## Exact adapter boundary (sketch, not compiled against engine)

The existing manager registers actual VkDevice/VkPhysicalDevice/VkGetDeviceProcAddr and has four dynamically loaded function pointers. Keep this binding and signed DLL validation; require both explicit loader AND upscaler provider verified loaded, prevent ambiguous loaded DLLs or locations. Restrict to isolated Windows x64 Vulkan. Do not substitute arbitrary binaries or parse model/GPU branding to claim support.

Inside manager .cpp, use an owning heap object so Godot HashMap copies its pointer, never the nonmovable ViewportSession:

```cpp
using silly::fsr_experiment::Api;
using silly::fsr_experiment::Provider;
using silly::fsr_experiment::ViewportSession;
struct NativeFsrBundle {
    ffxCreateBackendVKDesc backend{};
    ViewportSession session;
    explicit NativeFsrBundle(Api api) : session(api) {}
};
// existing bound entry points, do not invent a DLL:
Api api{
    reinterpret_cast<PfnFfxCreateContext>(fn_ffxCreateContext),
    reinterpret_cast<PfnFfxDestroyContext>(fn_ffxDestroyContext),
    reinterpret_cast<PfnFfxQuery>(fn_ffxQuery),
    reinterpret_cast<PfnFfxDispatch>(fn_ffxDispatch)
};
```

The actual engine header must forward-declare NativeFsrBundle and store a pointer in ViewportContext or a stable private manager map; replace raw context-pointer retirement with ownership of both the stable backend descriptor and tested session. Allocate the bundle in prepare_viewport, populate its backend:
```cpp
bundle->backend.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_BACKEND_VK;
bundle->backend.deviceContext.vkDevice = static_cast<VkDevice>(vk_device);
bundle->backend.deviceContext.vkPhysicalDevice = static_cast<VkPhysicalDevice>(vk_physical_device);
bundle->backend.deviceContext.vkDeviceProcAddr =
    reinterpret_cast<PFN_vkGetDeviceProcAddr>(vk_get_device_proc_addr);
auto available = silly::fsr_experiment::enumerate(api, &bundle->backend.deviceContext);
// Select explicit requested opaque Provider from queried real list; never infer
// the selected version from bundled headers or assume first entry is actual.
if (!bundle->session.create(selected_provider, &bundle->backend.deviceContext,
    &bundle->backend.header, max_render, output,
    FFX_UPSCALE_ENABLE_HIGH_DYNAMIC_RANGE | FFX_UPSCALE_ENABLE_DEPTH_INVERTED |
    FFX_UPSCALE_ENABLE_AUTO_EXPOSURE | FFX_UPSCALE_ENABLE_DYNAMIC_RESOLUTION)) {
    // No provider/context proof: destroy safe, unused bundle; request stock fallback.
}
```
max_render/output are FfxApiDimensions2D; use validated positive viewport actual dimensions. The contract internally builds stable API-version/override/backend chain and queries actual context provider ID/name plus requirements. Do not label enumeration's first name or SDK header as active provider. If query mismatches selected real ID/name or required inputs unavailable, no vendor dispatch. FSR4 can omit masks only when provider requirements allow it, not for older provider by assumption.

Inside actual native render callback/evaluate path, construct ffxDispatchDescUpscale from current frame color/depth/motion/output using existing _make_ffx_vk_resource and correct jitter, motion scale, sizes, delta ms, camera radians, preExposure. Pass the actual descriptor to bundle->session.dispatch(dd, frame_number). Reset on model/camera discontinuity, seat context generation/resize/pause/hidden, or failure recovery. If SDK recording fails or callback couldn't enqueue, mark effective fallback and guarantee current-frame output via stock renderer current internal color; don't consume stale output or label bilinear as FSR4. Do not retry an unknown partial-recording into same target; retire/recreate safe contexts. Confirm full GPU resource transitions and fences in real engine.

Context lifetime: do not use nominal frame count alone. Retire bundle only once engine fence proves all submissions using it completed. The first isolated pilot can use a verified render-thread device-idle safe point for resize/leave (costly, not production). Call session.close_after_gpu_idle before deleting the bundle; renderer shutdown must wait before destroying device/provider loader. Avoid moving descriptor/session objects.

## Diagnostic API sketch
Expose one explicit get_viewport_diagnostics(viewport_id) under manager ctx_mutex and copy an immutable snapshot of the actual Session::Diagnostic. Fields:
- stable viewport ID and engine monotonic generation, effective mode/fallback, actual queried provider name and opaque provider ID as hex string (avoid signed script integer overflow), context verified boolean
- active render/output sizes, dispatch attempt/accepted/failure counts, last SDK return and last recorded frame number; frame_recorded is false on fallback, stale context, unsubmitted/failed frame
- separate build SDK header version for diagnostics only, never active-provider result.

Only set actual advertised FSR4 when real queried context identifies it and per-viewport successful command recording is observed. GPU fence/pixel validation must still follow; the return code proves recording, not rendered reconstruction. P1 cannot certify P2, hidden title or another viewport. Retain stock FSR2 on unsupported devices. Frame generation separate entirely. Keep renderer/UI settings unchanged until real Windows Radeon GPU test. Native Deck FSR4 support unknown/not established. 
