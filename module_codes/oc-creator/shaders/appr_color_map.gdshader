shader_type canvas_item;
render_mode unshaded;

// 两行颜色表：第0行为素材源色，第1行为玩家目标色；与原纹理使用相同颜色空间。
uniform sampler2D color_map : source_color, filter_nearest, repeat_disable;
varying vec4 item_color;

// 保留节点调制色，不将已替换的颜色再次拿来匹配。
void vertex() {
	item_color = COLOR;
}

// 仅替换原始RGB，未登记色保持原样，透明度始终取自原图。
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 result = original.rgb;
	int count = textureSize(color_map, 0).x;
	if (original.a > 0.0) {
		for (int i = 0; i < count; i++) {
			vec3 source = texelFetch(color_map, ivec2(i, 0), 0).rgb;
			if (all(lessThan(abs(original.rgb - source), vec3(0.00001)))) {
				result = texelFetch(color_map, ivec2(i, 1), 0).rgb;
				break;
			}
		}
	}
	COLOR = vec4(result, original.a) * item_color;
}
