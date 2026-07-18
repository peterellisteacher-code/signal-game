shader_type canvas_item;
render_mode blend_mix;

// Glitch corruption shader — controlled by corruption (0=clear, 1=fully corrupted)
// and shatter_amount (0=none, 1=full shatter pulse)

uniform float corruption : hint_range(0.0, 1.0) = 0.7;
uniform float shatter_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_offset : hint_range(-0.1, 0.1) = 0.0;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

// Simple hash function for noise
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
    vec2 uv = UV;
    vec2 screen_uv = SCREEN_UV;
    
    // Chromatic aberration — shift R and B channels when corrupted
    float aberration = corruption * 4.0;
    float r_offset = hash(vec2(floor(uv.y * 50.0), TIME * 0.5)) * aberration * 0.01;
    float b_offset = hash(vec2(floor(uv.y * 50.0) + 1.0, TIME * 0.5)) * aberration * 0.01;
    
    vec2 r_uv = screen_uv + vec2(r_offset + time_offset, 0.0);
    vec2 b_uv = screen_uv + vec2(b_offset - time_offset, 0.0);
    
    float r = texture(SCREEN_TEXTURE, r_uv).r;
    float g = texture(SCREEN_TEXTURE, screen_uv).g;
    float b = texture(SCREEN_TEXTURE, b_uv).b;
    
    vec4 color = vec4(r, g, b, 1.0);
    
    // Scanlines
    float scanline = sin(uv.y * 400.0) * 0.05 * corruption;
    color.rgb -= scanline;
    
    // VHS tracking noise — horizontal glitch lines
    float noise_line = hash(vec2(floor(uv.y * 120.0), floor(TIME * 2.0)));
    if (noise_line > 0.95 && corruption > 0.3) {
        float shift = (noise_line - 0.95) * 20.0 * corruption;
        color.rgb = texture(SCREEN_TEXTURE, screen_uv + vec2(shift * 0.02, 0.0)).rgb;
        color.rgb *= 0.8;
    }
    
    // Desaturation toward corrupted state
    float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
    color.rgb = mix(color.rgb, vec3(gray), corruption * 0.5);
    
    // Sickly magenta/green tint in corrupted state
    color.r += corruption * 0.08;
    color.b -= corruption * 0.05;
    
    // Shatter pulse — bright cyan flash
    color.rgb = mix(color.rgb, vec3(0.0, 0.9, 0.82), shatter_amount * 0.3);
    
    // Edge vignette
    float vignette = 1.0 - length(uv - 0.5) * 1.2;
    color.rgb *= max(vignette, 0.4);
    
    COLOR = color;
}
