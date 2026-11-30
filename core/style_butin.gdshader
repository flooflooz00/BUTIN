// Le style BUTIN : un contour sombre autour de chaque forme, comme dans une bande dessinée.
//
// Ce shader est appliqué sur un rectangle qui couvre tout l'écran (voir core/post_fx.gd).
// Il regarde la profondeur et l'orientation des surfaces déjà dessinées : là où elles
// changent brusquement (le bord d'un meuble devant un mur, l'arête d'une boîte…),
// il dessine un trait. Il ne dessine QUE les traits (le reste est transparent).
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;

// Épaisseur du trait, en pixels pour une image de 720 pixels de haut.
uniform float thickness = 1.8;
// Écart de profondeur (en proportion de la distance) qui fait un contour.
uniform float depth_threshold = 0.04;
// Écart d'orientation des surfaces qui fait un contour (0 = aucun, 1 = angle droit).
uniform float normal_threshold = 0.45;
uniform vec3 outline_color : source_color = vec3(0.05, 0.03, 0.09);
uniform float strength = 0.9;
// Au-delà de cette distance (m), les traits s'effacent (évite le fouillis au loin).
uniform float fade_distance = 35.0;

void vertex() {
	// Le rectangle couvre tout l'écran, où que soit la caméra.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_tex, uv).r;
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

vec3 surface_normal(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 pixel = thickness * (VIEWPORT_SIZE.y / 720.0) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float d0 = linear_depth(uv, INV_PROJECTION_MATRIX);
	vec3 n0 = surface_normal(uv);
	float edge = 0.0;
	vec2 offsets[4] = vec2[](vec2(pixel.x, 0.0), vec2(-pixel.x, 0.0), vec2(0.0, pixel.y), vec2(0.0, -pixel.y));
	for (int i = 0; i < 4; i++) {
		float d = linear_depth(uv + offsets[i], INV_PROJECTION_MATRIX);
		edge = max(edge, step(depth_threshold * d0, abs(d - d0)));
		edge = max(edge, step(normal_threshold, 1.0 - dot(n0, surface_normal(uv + offsets[i]))));
	}
	edge *= 1.0 - smoothstep(fade_distance * 0.6, fade_distance, d0);
	ALBEDO = outline_color;
	ALPHA = edge * strength;
}
