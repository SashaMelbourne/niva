shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 world = textureLod(scene, SCREEN_UV, 1.55).rgb;
	vec2 scale = 1. / (SCREEN_PIXEL_SIZE * vec2(1440., 900.));
	vec2 p = (SCREEN_UV - .5) / SCREEN_PIXEL_SIZE / min(scale.x, scale.y);
	float vignette = smoothstep(.15, .76, length(SCREEN_UV - .5));
	float shadow = 1. - smoothstep(.0, 1., length((p - vec2(.0, 355.)) / vec2(183., 32.)));
	COLOR = vec4(world * (.78 - vignette * .29) * (1. - .68 * shadow), 1.);
}
