shader_type canvas_item;
uniform float line_width = 1.0;
uniform float dash_length = 5.0;
uniform float dash_gap = 5.0;
uniform float dash_speed = 10.0;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
    vec4 col = texture(TEXTURE, UV);
    vec2 ps = TEXTURE_PIXEL_SIZE;
    
    bool near_top = UV.y < ps.y * line_width;
    bool near_bottom = UV.y > 1.0 - (ps.y * line_width);
    bool near_left = UV.x < ps.x * line_width;
    bool near_right = UV.x > 1.0 - (ps.x * line_width);
    float au = near_top ? 0.0 : texture(TEXTURE, UV + vec2(0.0, -line_width * ps.y)).a;
    float ad = near_bottom ? 0.0 : texture(TEXTURE, UV + vec2(0.0, line_width * ps.y)).a;
    float al = near_left ? 0.0 : texture(TEXTURE, UV + vec2(-line_width * ps.x, 0.0)).a;
    float ar = near_right ? 0.0 : texture(TEXTURE, UV + vec2(line_width * ps.x, 0.0)).a;
    bool is_edge = (col.a > 0.0) && (au == 0.0 || ad == 0.0 || al == 0.0 || ar == 0.0);
    if (is_edge) {
        vec2 pixel_pos = UV / ps;
        float pos = (au == 0.0 || ad == 0.0) ? pixel_pos.x : pixel_pos.y;
        float total_dash = dash_length + dash_gap;
        if (mod(pos + (TIME * dash_speed), total_dash) < dash_length) {
            COLOR = line_color;
        } else {
            COLOR = vec4(0.0, 0.0, 0.0, 1.0);
        }
    } else {
        COLOR = col * COLOR;
    }
}