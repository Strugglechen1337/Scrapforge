// Pages of a flipbook with `grid` x `grid` pictures, blended into each other.

// Colours were multiplied with alpha as they are seen on a screen. Light is added up in linear space.
vec4 book_linear(vec4 c) {
	float whole = max(max(c.a, 0.004), max(c.r, max(c.g, c.b)));
	return vec4(pow(max(c.rgb / whole, vec3(0.0)), vec3(2.2)) * whole, c.a);
}

vec4 book_page(sampler2D book, vec2 uv, float page, float grid) {
	float last = grid * grid - 1.0;
	float a = clamp(floor(page), 0.0, last);
	float b = min(a + 1.0, last);
	vec2 cell_a = vec2(mod(a, grid), floor(a / grid));
	vec2 cell_b = vec2(mod(b, grid), floor(b / grid));
	vec4 first = texture(book, (cell_a + uv) / grid);
	vec4 second = texture(book, (cell_b + uv) / grid);
	return book_linear(mix(first, second, clamp(page - a, 0.0, 1.0)));
}
