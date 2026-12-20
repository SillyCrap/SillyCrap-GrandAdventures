extends RefCounted
## Local, material-only adaptation of Snow Cover Shader (Godot 4).
## Copyright (c) 2026 gennai (https://gennai.itch.io), MIT License.
## Original notice and license: docs/shader-reference-downloads/MIT.txt.
## Keep its world-facing, noisy snow deposition; omit displacement and
## sparkles. Use the original tile normal, palette, and roof geometry.

const FINISH_HOOK := "\tcover *= 1.0-water_wear;"
const FRAGMENT_HOOK := "void fragment() {"

# The reference's MIT hash/value-noise, reduced to a 2D field over the
# selected pitched roof. Cost is bounded to this one material/pass.
const ROOF_FN := """
float eave_hash(vec2 p) {
	vec3 h = fract(vec3(p.x,p.y,p.x+p.y) * 0.3183099 + 0.1) * 17.0;
	return fract(h.x*h.y*h.z*(h.x+h.y+h.z));
}
float eave_noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(eave_hash(i),eave_hash(i+vec2(1.,0.)),f.x),
		mix(eave_hash(i+vec2(0.,1.)),eave_hash(i+vec2(1.,1.)),f.x),f.y);
}
"""
const EAVE_FINISH := """
	// The material is installed only on Wind-Bell's packed green roofs.
	// Roof-local gate coordinates constrain the change to the high front
	// eave. Preserve both lower bays, the backside and the ridge ornament.
	vec3 eave = transpose(mat3(MODEL_MATRIX))*(wpos-MODEL_MATRIX[3].xyz);
	float drift_scope = smoothstep(.17,.40,eave.z)
		* smoothstep(4.26,4.40,eave.y)
		* (1.0-smoothstep(2.53,2.85,abs(eave.x)));
	if (drift_scope>.001) {
		vec2 wave=wpos.xz;
		float broken_edge=eave_noise(wave*vec2(1.45,4.7)+vec2(3.9,1.8));
		float deposited=eave_noise(wave*vec2(.61,1.98)+vec2(-5.1,3.49));
		float sky_facing=max(dot(nrm, normalize(vec3(-.16,1.0,.22))),0.0);
		// Wind scours the outer tile lip; the next row retains a quiet
		// soft band. Break its edge with stable, low-frequency scallops.
		float wind_lip=smoothstep(.42,.79,eave.z+(broken_edge-.5)*.30);
		float field=smoothstep(.59,.78,sky_facing*.79+deposited*.23);
		float drift_cap=(1.0-wind_lip*.91)*field;
		cover=mix(cover,drift_cap,drift_scope);
	}
"""


static func install(gate: Node3D) -> MeshInstance3D:
	var base := Mats.roof("green")
	var source := base.shader.code
	# Fail closed if the shared shader stops exposing one expected anchor;
	# no changes to the original material or to any other gate.
	if source.count(FRAGMENT_HOOK) != 1 or source.count(FINISH_HOOK) != 1:
		return null
	for child in gate.get_children():
		if not child is MeshInstance3D or child.material_override != base:
			continue
		var variant := Shader.new()
		variant.code = source.replace(FRAGMENT_HOOK,ROOF_FN+FRAGMENT_HOOK).replace(FINISH_HOOK,EAVE_FINISH+FINISH_HOOK)
		var material := ShaderMaterial.new()
		material.resource_name = "WindBellHighFrontEaveDrift"
		material.shader = variant
		for field in base.shader.get_shader_uniform_list():
			var key: StringName = field.name
			var value: Variant = base.get_shader_parameter(key)
			if value != null:
				material.set_shader_parameter(key,value)
		child.material_override = material
		return child
	return null
