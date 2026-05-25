shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_nearest;
uniform float cell_size : hint_range(1.0, 64.0) = 8.0;
uniform vec4 color_a : source_color = vec4(0.75, 0.75, 0.75, 1.0);
uniform vec4 color_b : source_color = vec4(0.9, 0.9, 0.9, 1.0);

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec2 pixel = floor(UV * vec2(textureSize(TEXTURE, 0)));
    float checker = mod(floor(pixel.x / cell_size) + floor(pixel.y / cell_size), 2.0);
    vec4 board = mix(color_a, color_b, checker);
    COLOR = mix(board, tex, tex.a);
}