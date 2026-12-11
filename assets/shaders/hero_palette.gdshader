shader_type canvas_item;
// Hero shader: per-agent palette swap (vest / pants / headband by hue band), Burnout Zombie
// look (sickly green skin, dark under-eye bags, bloodshot eyes) and white hit-flash.
// Each part: vec3(target hue 0..1 or < 0 to keep, saturation multiplier, value multiplier).

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform bool recolor = false;
uniform vec3 vest = vec3(-1.0, 1.0, 1.0);
uniform vec3 pants = vec3(-1.0, 1.0, 1.0);
uniform vec3 band = vec3(-1.0, 1.0, 1.0);
uniform bool zombie = false;
uniform float zombie_pulse : hint_range(0.0, 1.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

vec3 swap(vec3 hsv, vec3 p) {
	if (p.x >= 0.0) {
		hsv.x = p.x;
	}
	hsv.y = clamp(hsv.y * p.y, 0.0, 1.0);
	hsv.z = clamp(hsv.z * p.z, 0.0, 1.0);
	return hsv2rgb(hsv);
}

bool is_skin(vec4 c) {
	vec3 hsv = rgb2hsv(c.rgb);
	float h = hsv.x * 360.0;
	return c.a > 0.0 && h >= 12.0 && h <= 32.0 && hsv.y > 0.25 && hsv.y < 0.75 && hsv.z > 0.55;
}

bool is_eye(vec4 c) {
	// Eye whites (pure white) and pupils (near black, slightly red).
	return c.a > 0.0 && ((c.r > 0.97 && c.g > 0.97 && c.b > 0.97) || (c.r < 0.12 && c.g < 0.08 && c.b < 0.08));
}

void fragment() {
	vec4 src = COLOR;
	if (recolor && COLOR.a > 0.0) {
		vec3 hsv = rgb2hsv(COLOR.rgb);
		float h = hsv.x * 360.0;
		if (h >= 60.0 && h <= 95.0 && hsv.y > 0.3) {
			COLOR.rgb = swap(hsv, vest);           // olive vest, pouches
		} else if (h >= 33.0 && h <= 47.0 && hsv.y > 0.3) {
			COLOR.rgb = swap(hsv, pants);          // khaki pants + shirt
		} else if ((h < 11.0 || h > 340.0) && hsv.y > 0.55 && hsv.z > 0.45) {
			COLOR.rgb = swap(hsv, band);           // red headband
		}
	}
	if (zombie && src.a > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		if (is_skin(src)) {
			// Skin pixels right under an eye become dark under-eye bags; the rest turns sickly green.
			bool bag = is_eye(texture(TEXTURE, UV - vec2(0.0, px.y))) || is_eye(texture(TEXTURE, UV - vec2(0.0, px.y * 2.0)));
			vec3 hsv = rgb2hsv(src.rgb);
			COLOR.rgb = bag ? vec3(0.27, 0.13, 0.32) : hsv2rgb(vec3(0.27, 0.32, hsv.z * 0.82));
		} else if (src.r > 0.97 && src.g > 0.97 && src.b > 0.97) {
			COLOR.rgb = vec3(1.0, 0.82, 0.62);     // bloodshot eye whites
		} else {
			COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * vec3(0.78, 0.86, 0.72), 0.6);  // sickly desaturation
		}
		COLOR.rgb = mix(COLOR.rgb, vec3(0.55, 1.0, 0.45), zombie_pulse * 0.25);
	}
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}
