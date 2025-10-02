shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float fade = 1.0;
uniform vec4 color = vec4(0.9, 0.9, 0.9, 1.0); // Changed to light grey
uniform float arc_angle = 330.0;
uniform float fade_angle = 165.0;
uniform float window_size = 40.0;
uniform float thickness = 0.03;

void vertex() {
}

void fragment() {
    vec2 uv = UV * 2.0 - 1.0;
    
    float angle = degrees(atan(uv.y, uv.x));
    angle = mod(angle + 360.0, 360.0);
    
    if (angle > 180.0) {
        angle -= 360.0;
    }
    
    float arc_half_angle = arc_angle * 0.5;
    if (abs(angle) > arc_half_angle) {
        discard;
    }
    
    float window_half_size = window_size * 0.5;
    float angle_diff = angle - fade_angle;
    if (angle_diff > 180.0) {
        angle_diff -= 360.0;
    } else if (angle_diff < -180.0) {
        angle_diff += 360.0;
    }
    if (abs(angle_diff) > window_half_size) {
        discard;
    }
    
    float dist = length(uv);
    if (dist < (1.0 - thickness) || dist > 1.0) {
        discard;
    }
    
    ALBEDO = color.rgb;
    ALPHA = color.a * fade * (1.0 - (dist - (1.0 - thickness)) / thickness);
}