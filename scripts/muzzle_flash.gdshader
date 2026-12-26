shader_type spatial;
// Fire that leaves a barrel, turned to the camera around the direction of the shot, and the star of a hit.
// Pictures from tools/effects/blast_render.gd: pages 0 to 11 are six flashes in two ages, 12 to 15 four stars.
render_mode skip_vertex_transform, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
uniform float power = 1.5;
uniform float cold = 0.0;
// How thin it is compared with its length.
uniform float slim = 1.0;
instance uniform float page = 0.0;

void vertex() {
	// The node looks along its x axis and is as large as the flash is long.
	vec3 way = MODEL_MATRIX[0].xyz;
	float size = length(way);
	vec3 seen = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 along = (VIEW_MATRIX * vec4(way / max(size, 0.001), 0.0)).xyz;
	vec2 dir = normalize(along.xy + vec2(0.0001, 0.0));
	vec2 p = VERTEX.xy * 2.0;
	bool star = page > 11.5;
	if (!star) {
		// The barrel ends at -0.6 on the page. A shot towards the camera looks shorter.
		p = vec2((p.x + 0.6) / 1.35 * clamp(length(along.xy), 0.6, 1.0), p.y / 1.35 * slim);
	}
	seen.xy += (dir * p.x + vec2(-dir.y, dir.x) * p.y) * size;
	// A little closer to the camera, so that neither barrel nor floor cut into it.
	seen *= 1.0 - 0.35 / max(length(seen), 1.0);
	VERTEX = seen;
}

void fragment() {
	vec4 c = book_page(book, UV, floor(page + 0.5), 4.0);
	vec3 light = c.rgb;
	light = mix(light, vec3(light.b * 1.2 + light.r * 0.06, light.g * 0.95 + light.r * 0.22, light.r * 1.1), cold);
	ALBEDO = light * power;
	ALPHA = c.a * 0.45;
}
