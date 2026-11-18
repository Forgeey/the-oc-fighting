shader_type canvas_item;
render_mode unshaded;

// Only actual object triangles are rasterized. No full-screen ray/plane solve.
// VERTEX is a normalized reference image coordinate, UV is full-master UV.
uniform mat3 reference_to_screen;
uniform sampler2D art_nearest : source_color, filter_nearest, repeat_disable;
uniform sampler2D art_filtered : source_color, filter_linear_mipmap, repeat_disable;
uniform bool filtered = false;
varying vec3 uvq;

void vertex() {
	vec3 projected = reference_to_screen * vec3(VERTEX, 1.0);
	VERTEX = projected.xy / projected.z;
	// CanvasItem clip W is 1; explicitly preserve projective texture weights.
	// A plain affine UV would bend a projective quad across the diagonal.
	uvq = vec3(UV, 1.0) / projected.z;
}

void fragment() {
	vec2 source_uv = uvq.xy / uvq.z;
	COLOR = filtered ? texture(art_filtered, source_uv) : texture(art_nearest, source_uv);
}
