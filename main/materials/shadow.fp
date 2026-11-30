#version 140

in vec2 var_texcoord;

out lowp vec4 final_color;

uniform fs_uniforms
{
    mediump vec4 tint;
};

void main()
{
    // A rounded box signed-distance test in UV space. The corner radius is a
    // share of the rectangle, so every shadow keeps rounded corners even
    // though they have very different world sizes.
    vec2 half_extent = vec2(0.5);
    float radius = 0.16;
    vec2 closest = abs(var_texcoord - half_extent);
    float dist = length(max(closest - (half_extent - radius), 0.0)) - radius;
    float alpha = 1.0 - smoothstep(-0.015, 0.0, dist);
    if (alpha <= 0.0)
    {
        discard;
    }
    final_color = vec4(tint.rgb, tint.a * alpha);
}
