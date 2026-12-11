shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform vec3 scene_tint : source_color = vec3(1.0, 0.98, 0.95);
uniform float saturation : hint_range(0.0, 1.0) = 0.84;
uniform float contrast : hint_range(0.5, 1.5) = 1.06;

void fragment() {
	vec3 source = texture(screen_texture, SCREEN_UV).rgb;
	float luminance = dot(source, vec3(0.2126, 0.7152, 0.0722));
	vec3 graded = mix(vec3(luminance), source, saturation);
	graded = clamp((graded - vec3(0.5)) * contrast + vec3(0.5), vec3(0.0), vec3(1.0));
	COLOR = vec4(graded * scene_tint, 1.0);
}
