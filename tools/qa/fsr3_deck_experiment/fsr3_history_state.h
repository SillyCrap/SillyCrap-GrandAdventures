/**************************************************************************/
/* Experimental FSR3 history state — source-only local test helper.        */
/**************************************************************************/
#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstddef>

namespace RendererRD {

struct FSR3FrameStep {
	float milliseconds = 16.667f;
	bool discontinuity = false;
};

// Godot render time_step is seconds; the AMD FSR3 SDK expects milliseconds.
// Extremely short/long or invalid steps fail to a bounded value and reset
// temporal history rather than poison exposure/accumulation after a pause.
inline FSR3FrameStep fsr3_frame_step(double p_seconds) {
	if (!std::isfinite(p_seconds) || p_seconds <= 0.0) {
		return { 16.667f, true };
	}
	const double ms = p_seconds * 1000.0;
	if (!std::isfinite(ms)) {
		return { 16.667f, true };
	}
	return { float(std::clamp(ms, 1.0, 100.0)), ms < 1.0 || ms > 100.0 };
}

class FSR3HistoryState {
public:
	struct Frame {
		uint64_t draw_frame = 0;
		uint64_t content_generation = 0;
		uint32_t input_width = 0;
		uint32_t input_height = 0;
		uint32_t output_width = 0;
		uint32_t output_height = 0;
		bool orthographic = false;
		std::array<double, 3> origin{};
		std::array<double, 3> forward{};
		std::array<double, 3> up{};
		std::array<double, 16> projection{};
	};

	// Rule is deliberately a conservative cut detector, not a substitute for
	// explicit reset on character mesh replacement, checkpoint teleport, etc.
	bool needs_reset(const Frame &p_frame, bool p_discontinuous_step) const {
		if (!valid(p_frame) || !ready || p_discontinuous_step ||
				p_frame.draw_frame <= previous.draw_frame ||
				p_frame.draw_frame - previous.draw_frame != 1 ||
				p_frame.content_generation != previous.content_generation ||
				p_frame.input_width != previous.input_width ||
				p_frame.input_height != previous.input_height ||
				p_frame.output_width != previous.output_width ||
				p_frame.output_height != previous.output_height ||
				p_frame.orthographic != previous.orthographic) {
			return true;
		}
		double distance_squared = 0.0;
		for (std::size_t i = 0; i < 3; ++i) {
			const double d = p_frame.origin[i] - previous.origin[i];
			distance_squared += d * d;
		}
		// >4 world units in one frame or >45 degrees in facing/roll.
		if (distance_squared > 16.0 ||
				unit_dot(p_frame.forward, previous.forward) < 0.70710678 ||
				unit_dot(p_frame.up, previous.up) < 0.70710678) {
			return true;
		}
		// Camera matrices here are the projection before TAA jitter.
		// Smooth zoom should accumulate; a sudden projection change should not.
		for (std::size_t i = 0; i < p_frame.projection.size(); ++i) {
			const double a = p_frame.projection[i];
			const double b = previous.projection[i];
			const double norm = std::max({ 1.0, std::abs(a), std::abs(b) });
			if (std::abs(a - b) / norm > 0.12) {
				return true;
			}
		}
		return false;
	}

	void finish(const Frame &p_frame, bool p_recorded) {
		// Only a successful dispatch owns history. Invalid or failed frames
		// cause the very next successfully rendered frame to reset.
		ready = p_recorded && valid(p_frame);
		if (ready) {
			previous = p_frame;
		}
	}

	void invalidate() { ready = false; }

private:
	bool ready = false;
	Frame previous{};

	static double unit_dot(const std::array<double, 3> &p_a, const std::array<double, 3> &p_b) {
		double aa = 0.0, bb = 0.0, ab = 0.0;
		for (std::size_t i = 0; i < 3; ++i) {
			aa += p_a[i] * p_a[i];
			bb += p_b[i] * p_b[i];
			ab += p_a[i] * p_b[i];
		}
		if (aa < 1e-8 || bb < 1e-8) {
			return -1.0;
		}
		return ab / std::sqrt(aa * bb);
	}
	static bool valid(const Frame &p_frame) {
		if (!p_frame.input_width || !p_frame.input_height ||
				!p_frame.output_width || !p_frame.output_height) {
			return false;
		}
		for (const auto *a : { &p_frame.origin, &p_frame.forward, &p_frame.up }) {
			for (double v : *a) {
				if (!std::isfinite(v)) {
					return false;
				}
			}
		}
		for (double v : p_frame.projection) {
			if (!std::isfinite(v)) {
				return false;
			}
		}
		return unit_dot(p_frame.forward, p_frame.forward) > 0.99 &&
				unit_dot(p_frame.up, p_frame.up) > 0.99;
	}
};

} // namespace RendererRD
