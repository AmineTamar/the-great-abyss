shader_type canvas_item;
// Character silhouette outline (screen-pixel thickness, any zoom/mirroring) plus mild local contrast.
// Works with Sprite2D and AnimatedSprite2D; the original texture is untouched.

uniform bool outline_enabled = true;
uniform float outline_px : hint_range(0.0, 4.0) = 1.25; // thickness in screen pixels
uniform vec4 outline_color : source_color = vec4(0.17, 0.10, 0.06, 1.0);
uniform float outline_opacity : hint_range(0.0, 1.0) = 0.75;
uniform float contrast : hint_range(0.8, 1.3) = 1.06; // 1.0 = original
uniform float contrast_pivot : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	col.rgb = clamp((col.rgb - contrast_pivot) * contrast + contrast_pivot, 0.0, 1.0);

	float edge = 0.0;
	if (outline_enabled && outline_px > 0.0) {
		vec2 d = fwidth(UV) * outline_px;
		edge = max(edge, texture(TEXTURE, UV + vec2(d.x, 0.0)).a);
		edge = max(edge, texture(TEXTURE, UV - vec2(d.x, 0.0)).a);
		edge = max(edge, texture(TEXTURE, UV + vec2(0.0, d.y)).a);
		edge = max(edge, texture(TEXTURE, UV - vec2(0.0, d.y)).a);
		edge = max(edge, texture(TEXTURE, UV + d * 0.7071).a);
		edge = max(edge, texture(TEXTURE, UV - d * 0.7071).a);
		edge = max(edge, texture(TEXTURE, UV + vec2(d.x, -d.y) * 0.7071).a);
		edge = max(edge, texture(TEXTURE, UV + vec2(-d.x, d.y) * 0.7071).a);
	}
	float outline_a = edge * outline_opacity * outline_color.a;
	// Outline sits only under the art: opaque pixels keep their original colour.
	COLOR = vec4(mix(outline_color.rgb, col.rgb, col.a), max(col.a, outline_a)) * COLOR;
}
