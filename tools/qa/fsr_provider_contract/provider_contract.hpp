// Source-only experimental FSR provider contract. Not linked to game/engine.
// Build with official AMD SDK 2.4 headers. Never synthesize a provider version.
#pragma once
#include <ffx_upscale.h>
#include <algorithm>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

namespace silly::fsr_experiment {

struct Api {
    PfnFfxCreateContext create = nullptr;
    PfnFfxDestroyContext destroy = nullptr;
    PfnFfxQuery query = nullptr;
    PfnFfxDispatch dispatch = nullptr;
    bool complete() const { return create && destroy && query && dispatch; }
};

struct Provider {
    uint64_t id = 0;
    std::string name;
};

inline std::vector<Provider> enumerate(const Api &api, void *device) {
    // The actual AMD query, never infer a driver provider from headers/model names.
    if (!api.complete() || !device) return {};
    ffxQueryDescGetVersions q{};
    q.header.type = FFX_API_QUERY_DESC_TYPE_GET_VERSIONS;
    q.createDescType = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE;
    q.device = device;
    uint64_t count = 0;
    q.outputCount = &count;
    if (api.query(nullptr, &q.header) != FFX_API_RETURN_OK || count == 0 || count > 128) return {};
    std::vector<uint64_t> ids(size_t(count), 0);
    std::vector<const char *> names(size_t(count), nullptr);
    const uint64_t capacity = count;
    q.versionIds = ids.data();
    q.versionNames = names.data();
    if (api.query(nullptr, &q.header) != FFX_API_RETURN_OK || count > capacity) return {};
    std::vector<Provider> out;
    for (uint64_t i = 0; i < count; ++i) {
        if (ids[i] != 0 && names[i] && *names[i])
            out.push_back({ids[i], names[i]});
    }
    return out;
}

struct Diagnostic {
    uint64_t generation = 0;
    uint64_t context_provider_id = 0;
    std::string context_provider_name; // copied from query against actual context
    uint64_t dispatch_attempts = 0;
    uint64_t dispatch_recorded = 0;
    uint64_t dispatch_failures = 0;
    uint64_t recorded_frame = 0;
    ffxReturnCode_t last_code = FFX_API_RETURN_NO_PROVIDER;
    uint64_t required_resources = 0;
    uint64_t optional_resources = 0;
    bool context_verified = false;
    bool frame_recorded = false;
    bool fallback_required = true;
};

// Each viewport owns a nonmovable context generation and independent history.
// The engine backend descriptor must be retained by the owning engine context
// until GPU-complete close. Actual GPU fence/driver integration is not in this test.
class ViewportSession {
public:
    explicit ViewportSession(Api api) : api_(api) {}
    ViewportSession(const ViewportSession &) = delete;
    ViewportSession &operator=(const ViewportSession &) = delete;
    ViewportSession(ViewportSession &&) = delete;
    ViewportSession &operator=(ViewportSession &&) = delete;
    ~ViewportSession() { assert(!context_ && "explicit fence-safe close required"); }

    bool create(const Provider &selected, void *device, ffxApiHeader *stable_backend,
                FfxApiDimensions2D max_render, FfxApiDimensions2D output,
                uint32_t flags) {
        if (context_ || !stable_backend || !positive(max_render) || !positive(output) ||
            max_render.width > output.width || max_render.height > output.height) return false;
        const auto providers = enumerate(api_, device);
        const auto found = std::find_if(providers.begin(), providers.end(), [&](const Provider &p) {
            return p.id == selected.id && p.name == selected.name;
        });
        if (found == providers.end()) return false;
        const uint64_t generation = diagnostic_.generation + 1;
        diagnostic_ = {};
        diagnostic_.generation = generation;
        // Upstream SDK 2.1+ requires a header compatibility descriptor.
        // The override ID is opaque and must be selected from the actual query.
        backend_ = stable_backend;
        create_desc_ = {};
        api_version_ = {};
        override_ = {};
        create_desc_.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE;
        create_desc_.header.pNext = &api_version_.header;
        create_desc_.flags = flags;
        create_desc_.maxRenderSize = max_render;
        create_desc_.maxUpscaleSize = output;
        api_version_.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE_VERSION;
        api_version_.version = FFX_UPSCALER_VERSION;
        api_version_.header.pNext = &override_.header;
        override_.header.type = FFX_API_DESC_TYPE_OVERRIDE_VERSION;
        override_.versionId = selected.id;
        override_.header.pNext = stable_backend;
        diagnostic_.last_code = api_.create(&context_, &create_desc_.header, nullptr);
        if (diagnostic_.last_code != FFX_API_RETURN_OK || !context_) {
            if (context_) close_after_gpu_idle();
            return false;
        }
        ffxQueryGetProviderVersion version{};
        version.header.type = FFX_API_QUERY_DESC_TYPE_GET_PROVIDER_VERSION;
        diagnostic_.last_code = api_.query(&context_, &version.header);
        if (diagnostic_.last_code != FFX_API_RETURN_OK || version.versionId != selected.id ||
            !version.versionName || selected.name != version.versionName) {
            close_after_gpu_idle(); // no dispatch has occurred yet
            return false;
        }
        const Provider actual{version.versionId,version.versionName};
        // FSR4 need not use reactive/composition input; query actual context.
        // If an older provider cannot answer the latest contract, fail closed.
        ffxQueryDescUpscaleGetResourceRequirements requirements{};
        requirements.header.type = FFX_API_QUERY_DESC_TYPE_UPSCALE_GET_RESOURCE_REQUIREMENTS;
        diagnostic_.last_code = api_.query(&context_, &requirements.header);
        if (diagnostic_.last_code != FFX_API_RETURN_OK) {
            close_after_gpu_idle();
            return false;
        }
        constexpr uint64_t known = FFX_API_QUERY_RESOURCE_INPUT_COLOR | FFX_API_QUERY_RESOURCE_INPUT_DEPTH |
            FFX_API_QUERY_RESOURCE_INPUT_MV | FFX_API_QUERY_RESOURCE_INPUT_EXPOSURE |
            FFX_API_QUERY_RESOURCE_INPUT_REACTIVEMASK | FFX_API_QUERY_RESOURCE_INPUT_TRANSPARENCYCOMPOSITION;
        if (requirements.required_resources & ~known) {
            close_after_gpu_idle();
            return false;
        }
        diagnostic_.context_provider_id = actual.id;
        diagnostic_.context_provider_name = actual.name;
        diagnostic_.required_resources = requirements.required_resources;
        diagnostic_.optional_resources = requirements.optional_resources;
        diagnostic_.context_verified = true;
        need_reset_ = true;
        return true;
    }

    void mark_discontinuity() { need_reset_ = true; diagnostic_.frame_recorded = false; diagnostic_.fallback_required = true; }
    bool dispatch(ffxDispatchDescUpscale frame, uint64_t frame_number) {
        diagnostic_.frame_recorded = false;
        diagnostic_.fallback_required = true;
        diagnostic_.dispatch_attempts++;
        if (!diagnostic_.context_verified || !context_ || !valid_frame(frame)) {
            diagnostic_.last_code = FFX_API_RETURN_ERROR_PARAMETER;
            diagnostic_.dispatch_failures++;
            need_reset_ = true;
            return false;
        }
        // Render and output discontinuity cannot borrow history from the old frame.
        // Dynamic render resolution is allowed only inside the original context.
        const bool resized = last_render_.width != frame.renderSize.width ||
            last_render_.height != frame.renderSize.height;
        if (last_render_.width && resized &&
            !(create_desc_.flags & FFX_UPSCALE_ENABLE_DYNAMIC_RESOLUTION)) {
            diagnostic_.last_code = FFX_API_RETURN_ERROR_PARAMETER;
            diagnostic_.dispatch_failures++;
            need_reset_ = true;
            return false; // create a new context at a GPU-safe point instead
        }
        frame.header.type = FFX_API_DISPATCH_DESC_TYPE_UPSCALE;
        frame.header.pNext = nullptr;
        frame.reset = frame.reset || need_reset_ || resized;
        diagnostic_.last_code = api_.dispatch(&context_, &frame.header);
        if (diagnostic_.last_code != FFX_API_RETURN_OK) {
            diagnostic_.dispatch_failures++;
            need_reset_ = true;
            return false; // engine schedules safe real fallback; no fake FSR label.
        }
        diagnostic_.dispatch_recorded++;
        diagnostic_.recorded_frame = frame_number;
        diagnostic_.frame_recorded = true;
        diagnostic_.fallback_required = false;
        last_render_ = frame.renderSize;
        need_reset_ = false;
        return true; // command recording accepted, NOT GPU completion or pixel proof.
    }
    bool close_after_gpu_idle() {
        diagnostic_.frame_recorded = false;
        diagnostic_.context_verified = false;
        diagnostic_.fallback_required = true;
        diagnostic_.context_provider_id = 0;
        diagnostic_.context_provider_name.clear();
        if (!context_) return true;
        const auto rc = api_.destroy(&context_, nullptr);
        last_render_ = {};
        need_reset_ = true;
        return rc == FFX_API_RETURN_OK && !context_;
    }
    const Diagnostic &diagnostic() const { return diagnostic_; }
private:
    static bool positive(FfxApiDimensions2D d) { return d.width > 0 && d.height > 0; }
    static bool size(const FfxApiResource &r, FfxApiDimensions2D d) {
        return r.resource && r.description.type == FFX_API_RESOURCE_TYPE_TEXTURE2D &&
            r.description.width == d.width && r.description.height == d.height;
    }
    static bool compute_read(const FfxApiResource &r) {
        return r.state & FFX_API_RESOURCE_STATE_COMPUTE_READ;
    }
    static bool optional_read(const FfxApiResource &r, FfxApiDimensions2D d) {
        return !r.resource || (size(r, d) && compute_read(r));
    }
    bool valid_frame(const ffxDispatchDescUpscale &f) const {
        auto r = f.renderSize; auto o = f.upscaleSize;
        const auto max_r = create_desc_.maxRenderSize;
        const auto max_o = create_desc_.maxUpscaleSize;
        if (!positive(r) || !positive(o) || r.width > max_r.width || r.height > max_r.height ||
            r.width > o.width || r.height > o.height || o.width != max_o.width || o.height != max_o.height ||
            !f.commandList || !size(f.color, r) || !size(f.depth, r) ||
            !size(f.motionVectors, (create_desc_.flags & FFX_UPSCALE_ENABLE_DISPLAY_RESOLUTION_MOTION_VECTORS) ? o : r) ||
            !size(f.output, o) || !compute_read(f.color) || !compute_read(f.depth) ||
            !compute_read(f.motionVectors) || !(f.output.state & FFX_API_RESOURCE_STATE_UNORDERED_ACCESS) ||
            f.color.resource == f.output.resource || f.depth.resource == f.output.resource ||
            f.motionVectors.resource == f.output.resource || f.exposure.resource == f.output.resource ||
            f.reactive.resource == f.output.resource || f.transparencyAndComposition.resource == f.output.resource) return false;
        // Scope intentionally uses known linear HDR float, float depth and two-component motion.
        // Additional verified format conversions belong in actual renderer binding.
        if (create_desc_.flags & FFX_UPSCALE_ENABLE_HIGH_DYNAMIC_RANGE) {
            const auto hdr = [](uint32_t x) {
                return x == FFX_API_SURFACE_FORMAT_R16G16B16A16_FLOAT ||
                    x == FFX_API_SURFACE_FORMAT_R32G32B32A32_FLOAT ||
                    x == FFX_API_SURFACE_FORMAT_R11G11B10_FLOAT;
            };
            if (!hdr(f.color.description.format) || !hdr(f.output.description.format)) return false;
        }
        if (f.depth.description.format != FFX_API_SURFACE_FORMAT_R32_FLOAT &&
            f.depth.description.format != FFX_API_SURFACE_FORMAT_R16_FLOAT) return false;
        if (f.motionVectors.description.format != FFX_API_SURFACE_FORMAT_R16G16_FLOAT &&
            f.motionVectors.description.format != FFX_API_SURFACE_FORMAT_R32G32_FLOAT) return false;
        if (!(f.output.description.usage & FFX_API_RESOURCE_USAGE_UAV)) return false;
        if (f.reactive.resource && f.reactive.description.format != FFX_API_SURFACE_FORMAT_R8_UNORM) return false;
        if (f.transparencyAndComposition.resource && f.transparencyAndComposition.description.format != FFX_API_SURFACE_FORMAT_R8_UNORM) return false;
        if (f.exposure.resource && f.exposure.description.format != FFX_API_SURFACE_FORMAT_R32_FLOAT) return false;
        const auto required = diagnostic_.required_resources;
        if ((required & FFX_API_QUERY_RESOURCE_INPUT_EXPOSURE) && !f.exposure.resource &&
            !(create_desc_.flags & FFX_UPSCALE_ENABLE_AUTO_EXPOSURE)) return false;
        if ((required & FFX_API_QUERY_RESOURCE_INPUT_REACTIVEMASK) && !f.reactive.resource) return false;
        if ((required & FFX_API_QUERY_RESOURCE_INPUT_TRANSPARENCYCOMPOSITION) && !f.transparencyAndComposition.resource) return false;
        if (!optional_read(f.exposure, {1,1}) || !optional_read(f.reactive, r) ||
            !optional_read(f.transparencyAndComposition, r)) return false;
        return std::isfinite(f.frameTimeDelta) && f.frameTimeDelta >= 1.0f &&
            std::isfinite(f.preExposure) && f.preExposure > 0 &&
            std::isfinite(f.jitterOffset.x) && std::isfinite(f.jitterOffset.y) &&
            std::isfinite(f.motionVectorScale.x) && std::isfinite(f.motionVectorScale.y) &&
            f.motionVectorScale.x != 0 && f.motionVectorScale.y != 0 &&
            std::isfinite(f.cameraNear) && f.cameraNear > 0 &&
            std::isfinite(f.cameraFar) && f.cameraFar > f.cameraNear &&
            std::isfinite(f.cameraFovAngleVertical) && f.cameraFovAngleVertical > 0 &&
            f.cameraFovAngleVertical < 3.1415927f &&
            std::isfinite(f.viewSpaceToMetersFactor) && f.viewSpaceToMetersFactor > 0 &&
            std::isfinite(f.sharpness) && f.sharpness >= 0 && f.sharpness <= 1;
    }
    Api api_;
    ffxContext context_ = nullptr;
    ffxApiHeader *backend_ = nullptr; // caller guarantees persistent backend lifetime
    ffxCreateContextDescUpscale create_desc_{};
    ffxCreateContextDescUpscaleVersion api_version_{};
    ffxOverrideVersion override_{};
    FfxApiDimensions2D last_render_{};
    bool need_reset_ = true;
    Diagnostic diagnostic_{};
};
} // namespace silly::fsr_experiment
