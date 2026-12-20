shader_type canvas_item;

// Captures whatever is behind the panel on the screen
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Panel pixel dimensions. Set dynamically by DetailPanel.gd, or falls back to UV derivatives.
uniform vec2 size = vec2(0.0, 0.0);

// Border thickness and corner radius in pixels
uniform float border_thickness : hint_range(0.0, 50.0) = 4.0;
uniform float corner_radius : hint_range(0.0, 100.0) = 16.0;

// Optional border / glow color override. If alpha > 0, overrides the vertex/StyleBox color.
uniform vec4 border_color_override : source_color = vec4(0.0);

// Soft glow controls
// glow_style: 0 = Luminous Rim (Preset 1), 1 = Pure Soft Feather (Preset 2)
uniform bool enable_soft_glow = true;
uniform int glow_style : hint_range(0, 1) = 0;
uniform float outer_glow_size : hint_range(0.0, 80.0) = 16.0;
uniform float inner_glow_size : hint_range(0.0, 80.0) = 24.0;
uniform float glow_intensity : hint_range(0.0, 3.0) = 1.0;
uniform float glow_falloff : hint_range(0.5, 6.0) = 2.2;
uniform float rim_core_ratio : hint_range(0.05, 1.0) = 0.35;
uniform float core_softness : hint_range(0.0, 1.0) = 0.35;
uniform float core_highlight : hint_range(0.0, 1.0) = 0.25;

// Optional breathing pulse animation
uniform bool enable_glow_pulse = false;
uniform float pulse_frequency : hint_range(0.05, 5.0) = 0.6;
uniform float pulse_strength : hint_range(0.0, 1.0) = 0.25;

// Signed Distance Field helper function for a rounded box in isotropic 2D space
float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void fragment() {
	// 1. Determine effective panel size in pixels
	vec2 panel_size = size;
	if (panel_size.x <= 0.0 || panel_size.y <= 0.0) {
		vec2 fw = fwidth(UV);
		if (fw.x > 0.0 && fw.y > 0.0) {
			panel_size = 1.0 / fw;
		} else {
			panel_size = vec2(200.0, 100.0);
		}
	}

	// 2. Get the base texture color combined with StyleBox / Control modulation
	vec4 button_color = texture(TEXTURE, UV) * COLOR;

	// 3. Grab the background color right behind this pixel
	vec4 background_color = texture(screen_texture, SCREEN_UV);

	// 4. Remap UV coordinates from [0, 1] to centered pixel coordinates
	vec2 center_pixel = (UV - vec2(0.5)) * panel_size;
	vec2 half_size = panel_size * 0.5;

	// Inset the rounded box by outer_glow_size when soft glow is active so the outer halo never clips
	float effective_outer_glow = enable_soft_glow ? min(outer_glow_size, min(half_size.x, half_size.y) * 0.45) : 0.0;
	vec2 panel_half_size = max(half_size - vec2(effective_outer_glow), vec2(1.0));

	// Clamp corner radius to not exceed half the smallest inset dimension
	float max_radius = min(panel_half_size.x, panel_half_size.y);
	float clamped_radius = clamp(corner_radius, 0.0, max_radius);

	// 5. Calculate isotropic signed distance to rounded panel edge (d < 0 inside, d > 0 outside)
	float d = sd_rounded_box(center_pixel, panel_half_size, clamped_radius);
	float edge_smoothing = max(fwidth(d), 1.0);

	// 6. Perform the Figma Multiply math: Top Layer * Bottom Layer
	vec3 multiplied_result = button_color.rgb * background_color.rgb;
	vec3 interior_color = mix(background_color.rgb, multiplied_result, button_color.a);

	// 7. Determine active border / glow color
	vec4 effective_border = (border_color_override.a > 0.0) ? border_color_override : button_color;

	if (!enable_soft_glow) {
		// Legacy crisp border mode
		float border_mask = smoothstep(-border_thickness - edge_smoothing, -border_thickness, d);
		float alpha_clip = smoothstep(edge_smoothing, 0.0, d);
		COLOR.rgb = mix(interior_color, effective_border.rgb, border_mask);
		COLOR.a = mix(button_color.a, effective_border.a, border_mask) * alpha_clip;
	} else {
		// Optional subtle breathing pulse modulating glow intensity
		float pulse_wave = 0.5 + 0.5 * sin(TIME * pulse_frequency * 6.2831853);
		float pulse_factor = enable_glow_pulse ? mix(1.0 - pulse_strength, 1.0, pulse_wave) : 1.0;
		float eff_intensity = glow_intensity * pulse_factor;

		// Smooth mask separating panel interior (1.0) from outer halo region (0.0)
		float inside_mask = smoothstep(edge_smoothing, -edge_smoothing, d);

		// Inner soft glow using a concentric inner rounded box with the SAME corner radius as the border
		float inner_halo = 0.0;
		float inner_t = 0.0;
		if (inner_glow_size > 0.001) {
			vec2 inner_half_size = max(panel_half_size - vec2(inner_glow_size), vec2(1.0));
			float inner_radius = min(clamped_radius, min(inner_half_size.x, inner_half_size.y));
			float d_inner = sd_rounded_box(center_pixel, inner_half_size, inner_radius);
			inner_t = clamp(d_inner / max(d_inner - d, 0.0001), 0.0, 1.0);
			inner_halo = pow(inner_t, glow_falloff) * smoothstep(0.0, edge_smoothing * 2.0, d_inner);
		}
		float inner_strength = clamp(inner_halo * eff_intensity * 0.65, 0.0, 1.0);
		vec3 lit_interior = mix(interior_color, effective_border.rgb, inner_strength * 0.75)
			+ effective_border.rgb * (inner_strength * 0.25);
		float lit_interior_alpha = max(button_color.a, inner_strength * effective_border.a);

		// Outer soft halo using an outer rounded box with the SAME corner radius as the border
		float outer_halo = 0.0;
		float outer_t = 0.0;
		if (effective_outer_glow > 0.001) {
			float outer_radius = min(clamped_radius, min(half_size.x, half_size.y));
			float d_outer = sd_rounded_box(center_pixel, half_size, outer_radius);
			outer_t = clamp(-d_outer / max(d - d_outer, 0.0001), 0.0, 1.0);
			outer_halo = pow(outer_t, glow_falloff) * smoothstep(0.0, -edge_smoothing * 2.0, d_outer);
		}
		float outer_alpha = clamp(outer_halo * eff_intensity * 0.85, 0.0, 1.0) * effective_border.a;

		// Combine interior glass + inner glow with outer halo seamlessly across d = 0
		vec3 final_rgb = mix(effective_border.rgb, lit_interior, inside_mask);
		float final_alpha = mix(outer_alpha, lit_interior_alpha, inside_mask);

		if (glow_style == 0) {
			// Preset 1: Thin Luminous Core Rim + Soft Inner & Outer Halo
			float core_w = max(1.0, border_thickness * rim_core_ratio);
			float core_feather = max(edge_smoothing, border_thickness * core_softness);
			float inner_edge = smoothstep(-core_w - core_feather, -core_w * 0.35, d);
			float outer_edge = smoothstep(core_feather, 0.0, d);
			float core_mask = clamp(inner_edge * outer_edge, 0.0, 1.0);

			// Slight white-hot highlight concentrated at the rim peak
			float peak_mask = clamp(core_mask * core_mask, 0.0, 1.0);
			vec3 core_rgb = mix(effective_border.rgb, vec3(1.0), core_highlight * peak_mask * pulse_factor);

			float core_blend = clamp(core_mask * mix(0.85, 1.0, pulse_factor), 0.0, 1.0);
			final_rgb = mix(final_rgb, core_rgb, core_blend);
			final_alpha = max(final_alpha, core_blend * effective_border.a);
		} else {
			// Preset 2: Pure Soft Feather (no hard rim line — follows exact border corner radius on both sides)
			float band_t = mix(outer_t, inner_t, inside_mask);
			float soft_peak = clamp(pow(band_t, max(glow_falloff * 1.5, 1.5)) * eff_intensity * 0.55, 0.0, 1.0);
			vec3 feather_rgb = mix(effective_border.rgb, vec3(1.0), core_highlight * 0.5 * soft_peak);
			final_rgb = mix(final_rgb, feather_rgb, soft_peak * 0.65);
			final_alpha = max(final_alpha, soft_peak * effective_border.a);
		}

		COLOR = vec4(final_rgb, clamp(final_alpha, 0.0, 1.0));
	}
}
