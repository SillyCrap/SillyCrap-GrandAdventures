#pragma once
// Experimental 4.8 bridge boundary. No AMD SDK headers leak to the renderer.
#include "core/math/projection.h"
#include "core/math/vector2i.h"
#include "core/math/vector2.h"
#include "core/templates/rid.h"
#include "fsr3_history_state.h"

namespace RendererRD {
class FSR3UpscalerEffect;
class FSR3UpscalerContext;
class FSR3Adapter {
public:
    struct Parameters {
        FSR3UpscalerContext *context = nullptr;
        Size2i internal_size;
        Size2i target_size;
        RID color, depth, velocity, reactive, opaque_only, exposure, output;
        float z_near = 0.0f, z_far = 0.0f, fovy = 0.0f;
        Vector2 jitter;
        float delta_time = 0.0f, sharpness = 0.0f;
        bool reset_accumulation = false;
        Projection reprojection;
    };
    // Eligibility, not proof of completed GPU upscaling.
    static bool device_eligible();
    FSR3Adapter();
    ~FSR3Adapter();
    FSR3Adapter(const FSR3Adapter &) = delete;
    FSR3Adapter &operator=(const FSR3Adapter &) = delete;
    FSR3UpscalerContext *create_context(Size2i p_input, Size2i p_output, bool p_reactive);
    static void destroy_context(FSR3UpscalerContext *p_context);
    static FSR3HistoryState *history(FSR3UpscalerContext *p_context);
    bool upscale(const Parameters &p);
private:
    FSR3UpscalerEffect *effect = nullptr;
};
}
