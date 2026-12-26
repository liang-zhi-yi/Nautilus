shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float amount=1.;
void fragment(){
 vec2 xy=UV-.5;
 float radius=length(xy*vec2(1.2,1.));
 float grain=fract(52.982*fract(dot(floor(FRAGCOORD.xy)+mod(floor(TIME*24.),33.)*.273,vec2(.06711056,.00583715))));
 float alpha=.012+.365*smoothstep(.25,.82,radius);
 vec3 toe=mix(vec3(.058,.079,.083),vec3(.009,.016,.019),smoothstep(.17,.7,radius));
 COLOR=vec4(toe,amount*max(.0,alpha+(grain-.5)*.046));
}

