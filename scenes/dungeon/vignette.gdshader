shader_type canvas_item;

uniform float vignette_intensity = 0.6;
uniform float vignette_opacity = 0.8;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
    // Calculate distance from the center of the screen
    vec2 uv = UV - vec2(0.5);
    float d = length(uv);
    
    // Create the vignette blur effect
    float vignette = smoothstep(0.0, vignette_intensity, d);
    
    // Mix the original screen color with the vignette color based on opacity
    COLOR = vec4(vignette_color.rgb, vignette * vignette_opacity);
}