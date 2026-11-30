#version 140

// Inputs should match the vertex shader's outputs.
in vec4 vertex_color;

// The final color of the fragment.
out lowp vec4 final_color;

uniform fs_uniforms
{
	mediump vec4 tint; // Unused tint parameter. 
};                     // Still here to prevent errors/warnings when setting tint to model

void main()
{
	// brightening up the displayed vertex colors
	lowp float brightness = 0.05;
	// Pre-multiply alpha for tint
	vec4 tint_pm = vec4(tint.xyz * tint.w, tint.w);

	// Sample the vertex color from vertices, add a little brightness with tint.
	vec4 color = (vertex_color + brightness) + (tint * 0.00001); // Adds irrelevant tint to stop errors/warnings

	// Override final color with Tint alpha channel
	color.w = tint.w;

	// Output the sampled color.
	final_color = color;
}