shader_type canvas_item;

// Put this on a ColorRect that covers the whole screen, inside a CanvasLayer
// ABOVE the characters and BELOW the HUD. Set the ColorRect's mouse_filter to Ignore.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

// ==========================================
// 1. PIXELIZE
// ==========================================
uniform bool pixelize_enabled = false;
uniform float pixel_size : hint_range(1.0, 64.0) = 4.0;
uniform float pixelize_mix : hint_range(0.0, 1.0) = 1.0;

// ==========================================
// 2. PNG LAYERS (applied in order, 1 first)
// An empty slot is transparent, so it does nothing.
// Export each layer from Krita at the game resolution (e.g. 1920x1080).
// ==========================================
// Blend modes: 0 Normal, 1 Soft Light, 2 Multiply, 3 Screen, 4 Overlay, 5 Add

uniform sampler2D layer_1_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_1_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_1_blend : hint_range(0, 5) = 1;

uniform sampler2D layer_2_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_2_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_2_blend : hint_range(0, 5) = 3;

uniform sampler2D layer_3_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_3_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_3_blend : hint_range(0, 5) = 0;

uniform sampler2D layer_4_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_4_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_4_blend : hint_range(0, 5) = 0;

uniform sampler2D layer_5_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_5_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_5_blend : hint_range(0, 5) = 0;

uniform sampler2D layer_6_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_6_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_6_blend : hint_range(0, 5) = 0;

uniform sampler2D layer_7_tex : hint_default_transparent, filter_linear, repeat_disable;
uniform float layer_7_opacity : hint_range(0.0, 1.0) = 1.0;
uniform int layer_7_blend : hint_range(0, 5) = 0;

// ==========================================
// 3. COLOR CURVE
// A 256x1 strip: a black-to-white gradient run through your Krita curves filter.
// Import with Filter on, Mipmaps off, Compress off (Lossless).
// Left empty it does nothing.
// ==========================================
uniform sampler2D contrast_curve : hint_default_white, filter_linear, repeat_disable;
uniform bool curve_enabled = false;
uniform float curve_opacity : hint_range(0.0, 1.0) = 1.0;

// ==========================================
// 4. VIGNETTE
// ==========================================
uniform float vignette_intensity : hint_range(0.0, 3.0) = 0.4;
uniform float vignette_opacity : hint_range(0.0, 1.0) = 0.5;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);


// ---------- blend helpers (per channel) ----------

float soft_light_ch(float base, float blend) {
	if (blend <= 0.5) {
		return 2.0 * base * blend + base * base * (1.0 - 2.0 * blend);
	}
	return 2.0 * base * (1.0 - blend) + sqrt(max(base, 0.0)) * (2.0 * blend - 1.0);
}

float overlay_ch(float base, float blend) {
	if (base <= 0.5) {
		return 2.0 * base * blend;
	}
	return 1.0 - 2.0 * (1.0 - base) * (1.0 - blend);
}

vec3 blend_colors(vec3 base, vec3 top, int mode) {
	if (mode == 1) {
		return vec3(soft_light_ch(base.r, top.r), soft_light_ch(base.g, top.g), soft_light_ch(base.b, top.b));
	} else if (mode == 2) {
		return base * top;
	} else if (mode == 3) {
		return 1.0 - (1.0 - base) * (1.0 - top);
	} else if (mode == 4) {
		return vec3(overlay_ch(base.r, top.r), overlay_ch(base.g, top.g), overlay_ch(base.b, top.b));
	} else if (mode == 5) {
		return base + top;
	}
	return top; // Normal
}

vec3 apply_layer(vec3 base, sampler2D tex, float opacity, int mode, vec2 uv) {
	vec4 layer = texture(tex, uv);
	float amount = layer.a * opacity;
	if (amount <= 0.0) {
		return base;
	}
	vec3 blended = clamp(blend_colors(base, layer.rgb, mode), 0.0, 1.0);
	return mix(base, blended, amount);
}

float curve_lookup(float v, float channel_width) {
	// sample at texel centers so 0 and 1 hit the first and last texel exactly
	float x = clamp(v, 0.0, 1.0) * (channel_width - 1.0) + 0.5;
	return x / channel_width;
}


void fragment() {
	// --- 1. pixelize ---
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;

	if (pixelize_enabled && pixel_size > 1.0) {
		vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 cells = screen_size / pixel_size;
		vec2 pixel_uv = (floor(SCREEN_UV * cells) + 0.5) / cells;
		vec3 pixelated = texture(screen_texture, pixel_uv).rgb;
		color = mix(color, pixelated, pixelize_mix);
	}

	// --- 2. PNG layers ---
	color = apply_layer(color, layer_1_tex, layer_1_opacity, layer_1_blend, SCREEN_UV);
	color = apply_layer(color, layer_2_tex, layer_2_opacity, layer_2_blend, SCREEN_UV);
	color = apply_layer(color, layer_3_tex, layer_3_opacity, layer_3_blend, SCREEN_UV);
	color = apply_layer(color, layer_4_tex, layer_4_opacity, layer_4_blend, SCREEN_UV);
	color = apply_layer(color, layer_5_tex, layer_5_opacity, layer_5_blend, SCREEN_UV);
	color = apply_layer(color, layer_6_tex, layer_6_opacity, layer_6_blend, SCREEN_UV);
	color = apply_layer(color, layer_7_tex, layer_7_opacity, layer_7_blend, SCREEN_UV);

	// --- 3. curves ---
	if (curve_enabled) {
		float w = float(textureSize(contrast_curve, 0).x);
		vec3 curved = vec3(
			texture(contrast_curve, vec2(curve_lookup(color.r, w), 0.5)).r,
			texture(contrast_curve, vec2(curve_lookup(color.g, w), 0.5)).g,
			texture(contrast_curve, vec2(curve_lookup(color.b, w), 0.5)).b
		);
		color = mix(color, curved, curve_opacity);
	}

	// --- 4. vignette ---
	vec2 from_center = SCREEN_UV - vec2(0.5);
	float vignette = clamp(dot(from_center, from_center) * vignette_intensity * 4.0, 0.0, 1.0);
	color = mix(color, vignette_color.rgb, vignette * vignette_opacity);

	COLOR = vec4(color, 1.0);
}
