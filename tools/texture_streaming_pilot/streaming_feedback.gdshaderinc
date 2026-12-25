// Explicit sampled UV feedback for isolated Forward+/Mobile candidate shaders.
// Native global LOD is normalized to 4096. Conservative anisotropy ceiling 16.
float sampled_uv_streaming_lod(vec2 sample_uv) {
	vec2 dx = dFdx(sample_uv);
	vec2 dy = dFdy(sample_uv);
	float px_sq = dot(dx, dx);
	float py_sq = dot(dy, dy);
	return clamp(0.5 * log2(max(max(min(px_sq,py_sq),max(px_sq,py_sq)/256.0), 1e-12)) + 12.0, 0.0, 13.0);
}
