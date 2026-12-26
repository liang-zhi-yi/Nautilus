shader_type spatial;
render_mode blend_mix,depth_draw_never, cull_back;
uniform sampler2D grime:source_color, repeat_enable;
void fragment(){
 vec3 dirt=texture(grime,UV*1.52).rgb;
 vec2 p=reflect(-VIEW,NORMAL).xy;
 float rim=pow(1.-abs(dot(VIEW,NORMAL)),2.);
 ALBEDO=vec3(.014,.035,.043);
 METALLIC=.46;
 SPECULAR=.27;
 ROUGHNESS=.23;
 ALPHA=clamp(.115+rim*.46+dirt.x*.35,.10,.43);
}
