shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float amount=1.;
uniform float alarm_vignette = 0.0;
void fragment(){
 vec2 xy=UV-.5;
 float radius=length(xy*vec2(1.2,1.));
 float grain=fract(52.982*fract(dot(floor(FRAGCOORD.xy)+mod(floor(TIME*24.),33.)*.273,vec2(.06711056,.00583715))));
 float alpha=.012+.365*smoothstep(.25,.82,radius);
 vec3 toe=mix(vec3(.058,.079,.083),vec3(.009,.016,.019),smoothstep(.17,.7,radius));
 if(alarm_vignette>0.0){
    float edge=smoothstep(.30,.86,radius);
    float breath=.5+.5*sin(TIME*3.45);
    alpha+=alarm_vignette*edge*(.045+.025*breath);
    toe=mix(toe,vec3(.092,.036,.020),alarm_vignette*edge*.30*(.65+.35*breath));
 }
 COLOR=vec4(toe,amount*max(.0,alpha+(grain-.5)*.046));
}
