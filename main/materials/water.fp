#version 140

#define WATER_COL vec3(0.0, 0.4453, 0.7305)
#define WATER2_COL vec3(0.0, 0.3180, 0.5758)
#define FOAM_COL vec3(0.8125, 0.9609, 0.9648)
#define FOG_COL vec3(0.6406, 0.9453, 0.9336)
#define SKY_COL vec3(0.0, 0.8203, 1.0)

#define M_2PI 6.283185307
#define M_6PI 18.84955592

in vec2 var_texcoord0;
in vec3 var_world_pos;

out vec4 out_fragColor;

uniform fragment_inputs
{
	vec4 time;        // time.x = game time
	vec4 movement_direction; // .xy will be our 2D direction vector
	vec4 movement_speed;     // .x will be our speed multiplier
};

// uniform vec4 movement_direction; // .xy will be our 2D direction vector
// uniform vec4 movement_speed;     // .x will be our speed multiplier

float iTime;

vec2 hash22(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Foam pattern - Cellular / Worley Noise Borders
float waterlayer(vec2 uv)
{
	// Scale the UVs to set the density of the foam cells.
	// An 8.0 scale creates 64 cells per 1.0 UV unit, roughly matching your old circle count.
	uv *= 8.0;

	vec2 g = floor(uv);
	vec2 f = fract(uv);

	float f1 = 8.0; // Distance to closest point
	float f2 = 8.0; // Distance to second closest point

	// Search the 3x3 neighborhood for the nearest moving seeds
	for(int y = -1; y <= 1; y++)
	{
		for(int x = -1; x <= 1; x++)
		{
			vec2 lattice = vec2(x, y);
			vec2 seed = hash22(g + lattice);

			// Move the seeds over time in random directions.
			// Using sine/cosine with random frequencies ensures the point wanders 
			// smoothly but stays bounded within its cell so the grid doesn't break.
			vec2 drift = vec2(
				sin(1.15 * iTime * (0.5 + 0.5 * seed.x) + M_2PI * seed.y), // "1.15" is an accelerator multiplier
				cos(1.15 * iTime * (0.5 + 0.5 * seed.y) + M_2PI * seed.x)  // "1.15" is an accelerator multiplier
			);

			// Map drift to a 0.5 center with a 0.4 radius to keep it inside the cell bounds
			vec2 offset = 0.5 + 0.4 * drift;
			vec2 r = lattice + offset - f;

			// Euclidean distance to the seed
			float d = length(r);

			// Track the closest and second closest distances
			if(d < f1)
			{
				f2 = f1;
				f1 = d;
			}
			else if(d < f2)
			{
				f2 = d;
			}
		}
	}

	// Calculate the border and round it out.
	// f2 - f1 is 0.0 exactly on the boundary, growing as you move into the cell.
	float border = f2 - f1;

	// smoothstep softens the sharp Voronoi corners into natural, rounded foam lines.
	// We invert it (1.0 - ...) so it returns 1.0 (Foam) at the border and 0.0 (Water) inside.
	// TIP: Change 0.15 to adjust the thickness of the foam lines.
	return 1.0 - smoothstep(0.01, 0.15, border);
}

vec3 water(vec2 uv, vec3 view_dir)
{
	uv *= 0.25;
	vec3 ret = mix(WATER_COL, WATER2_COL, waterlayer(uv));
	ret = mix(ret, FOAM_COL, waterlayer(vec2(1.0) - uv));
	return ret;
}

void main()
{
	iTime = time.x;

	// Calculate the base UV from the world position
	vec2 world_uv = var_world_pos.xz * 0.035;   // Adjustable Tiling scale

	// Calculate the movement offset
	// We normalize the direction so the speed remains constant regardless of the input vector's magnitude
	vec2 scroll_dir = normalize(movement_direction.xy);

	// Offset = Direction * Speed * Time
	vec2 scroll_offset = scroll_dir * movement_speed.x * iTime;

	// Apply the offset. 
	// NOTE: Use `-=` if you want to simulate the camera moving forward over the water.
	// Use `+=` if you want to simulate the water flowing past a stationary camera.
	world_uv -= scroll_offset;

	// Approximate view direction from camera to fragment
	vec3 view_dir = normalize(var_world_pos - vec3(0.0));

	// Generate the water color
	vec3 col = water(world_uv, view_dir);

	// Optional light fog / depth fade
	float depth_fade = clamp(length(var_world_pos.x) * 0.003, 0.0, 1.0); // Replace "var_world_pos.x" with "var_world_pos" to make the fade effect radial insted of linear
	col = mix(col, FOG_COL, depth_fade);

	out_fragColor = vec4(col, 1.0);
}