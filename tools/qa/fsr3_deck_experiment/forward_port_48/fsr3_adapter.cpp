#include "fsr3_adapter.h"
#include "fsr3_upscaler.h"
#include "core/os/memory.h"

namespace RendererRD {
FSR3Adapter::FSR3Adapter() { effect = memnew(FSR3UpscalerEffect); }
FSR3Adapter::~FSR3Adapter() { memdelete(effect); }
FSR3UpscalerContext *FSR3Adapter::create_context(Size2i p_input, Size2i p_output, bool p_reactive) {
    return effect->create_context(p_input, p_output, p_reactive);
}
void FSR3Adapter::destroy_context(FSR3UpscalerContext *p_context) {
    if (p_context) { memdelete(p_context); }
}
FSR3HistoryState *FSR3Adapter::history(FSR3UpscalerContext *p_context) {
    return p_context ? &p_context->history : nullptr;
}
bool FSR3Adapter::upscale(const Parameters &p) {
    if (!p.context) { return false; }
    FSR3UpscalerEffect::Parameters args{};
    args.context = p.context;
    args.internal_size = p.internal_size;
    args.target_size = p.target_size;
    args.color = p.color; args.depth = p.depth; args.velocity = p.velocity;
    args.reactive = p.reactive; args.opaque_only = p.opaque_only; args.exposure = p.exposure;
    args.output = p.output;
    args.z_near = p.z_near; args.z_far = p.z_far; args.fovy = p.fovy;
    args.jitter = p.jitter; args.delta_time = p.delta_time; args.sharpness = p.sharpness;
    args.reset_accumulation = p.reset_accumulation; args.reprojection = p.reprojection;
    return effect->upscale(args);
}
}
