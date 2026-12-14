shader_type canvas_item;

// 加载UI 的半调淡入淡出：方形网点从左上角出现，沿对角线向右下角逐渐放大直至铺满；
// 淡出沿同一方向推进，左上角先消失、右下角最后消失。
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool fading_out = false;
uniform vec2 page_size = vec2(1280.0, 720.0);
uniform float cell_size = 24.0;
uniform float softness : hint_range(0.01, 1.0) = 0.35;

void fragment() {
	vec2 grid = UV * page_size / cell_size;
	vec2 center = (floor(grid) + 0.5) * cell_size;
	float diagonal = (center.x / page_size.x + center.y / page_size.y) * 0.5;
	float tone = clamp((progress * (1.0 + softness) - diagonal) / softness, 0.0, 1.0);
	if (fading_out) {
		tone = 1.0 - tone;
	}
	float radius = sqrt(tone) * 0.56;
	vec2 offset = abs(fract(grid) - 0.5);
	float distance = max(offset.x, offset.y);
	float edge = min(fwidth(distance) * 0.5, 0.03);
	float mask = (1.0 - smoothstep(radius - edge, radius + edge, distance)) * step(0.001, tone);
	vec4 content = texture(screen_texture, SCREEN_UV);
	COLOR = vec4(content.rgb, content.a * mask);
}
