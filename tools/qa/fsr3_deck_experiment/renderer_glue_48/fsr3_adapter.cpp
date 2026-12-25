#include "fsr3_adapter.h"
#include "fsr3_upscaler.h"
#include "core/os/memory.h"
#include "core/os/os.h"
#include "servers/rendering/rendering_device.h"

namespace RendererRD {
bool FSR3Adapter::device_eligible() {
	if (OS::get_singleton()->get_environment("GODOT_EXPERIMENTAL_FSR3") != "1" ||
			OS::get_singleton()->get_current_rendering_method() != "forward_plus" ||
			OS::get_singleton()->get_current_rendering_driver_name() != "vulkan" || !RD::get_singleton()) {
		return false;
	}
	const uint64_t width = RD::get_singleton()->limit_get(RD::LIMIT_SUBGROUP_SIZE);
	const uint64_t stages = RD::get_singleton()->limit_get(RD::LIMIT_SUBGROUP_IN_SHADERS);
	const uint64_t ops = RD::get_singleton()->limit_get(RD::LIMIT_SUBGROUP_OPERATIONS);
	const uint64_t required = RD::SUBGROUP_BASIC_BIT | RD::SUBGROUP_VOTE_BIT | RD::SUBGROUP_ARITHMETIC_BIT |
			RD::SUBGROUP_BALLOT_BIT | RD::SUBGROUP_SHUFFLE_BIT | RD::SUBGROUP_QUAD_BIT;
	return (width == 32 || width == 64) && (stages & RD::SHADER_STAGE_COMPUTE_BIT) && (ops & required) == required;
}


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
