shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, blend_mix;

uniform sampler2D depth_texture : hint_depth_texture;
uniform vec3 volume_size = vec3(1.0, 0.025, 1.0);
varying vec3 model_world_position;

varying mat4 main_cam_inv_view_matrix;

void vertex(){
	main_cam_inv_view_matrix = MAIN_CAM_INV_VIEW_MATRIX;
	model_world_position = MODEL_MATRIX[3].xyz;
}

void fragment() {
	float raw = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	if (raw < 0.000000001) { discard; }
	vec2 ndc = SCREEN_UV * 2.0 - 1.0;
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, raw, 1.0);
	view_pos /= view_pos.w;
	vec3 world_pos = (main_cam_inv_view_matrix * view_pos).xyz;
	vec3 uvw = (world_pos - model_world_position + volume_size/2.0) / volume_size;
	ALBEDO = uvw;
	//ALBEDO = vec3(uvw.x, 0.0, uvw.z);
	
	ALPHA = 1.0;
}
