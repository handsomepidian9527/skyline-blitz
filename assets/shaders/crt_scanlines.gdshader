shader_type canvas_item;
// Arcade CRT overlay (F2): dark scanline on every other row, faint aperture-grille columns
// and a soft corner vignette. Pure overlay: it only outputs translucent black, never reads
// the screen texture, so it is cheap on the Web / Compatibility renderer.

uniform float line_strength : hint_range(0.0, 0.5) = 0.2;
uniform float grille_strength : hint_range(0.0, 0.2) = 0.05;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.3;

void fragment() {
	float scan = mod(floor(FRAGCOORD.y), 2.0) < 1.0 ? 0.0 : line_strength;
	float grille = mod(floor(FRAGCOORD.x), 3.0) < 1.0 ? grille_strength : 0.0;
	float edge = length((UV - vec2(0.5)) * vec2(1.0, 0.5625));
	float vignette = smoothstep(0.3, 0.62, edge) * vignette_strength;
	COLOR = vec4(0.0, 0.0, 0.0, clamp(scan + grille + vignette, 0.0, 0.7));
}
