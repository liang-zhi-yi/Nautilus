shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform float m;
uniform float r;
uniform bool deck;
uniform bool stripe;
uniform float porthole_reflect_z0 = .746;
uniform float porthole_reflect_z1 = 2.235;
uniform float porthole_reflect_x = .72;
uniform float deck_alarm = 0.0;
varying vec3 wp;
varying float flank;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 n=abs(NORMAL);
 flank=1.-smoothstep(.86,.999,max(n.x,max(n.y,n.z)));
}
void fragment(){
 vec2 st = UV * (deck ? 1.11 : 0.535);
 vec3 stain = texture(sheet,st).rgb;
 float g=dot(stain,vec3(0.3,0.56,0.14));
 float gr=texture(rough,st).r;
 vec2 p=vec2(wp.x+wp.z*.73,wp.y);
 vec3 dirt=texture(grime,deck||stripe?wp.xz*.477:p*vec2(1.25,.36)).rgb;
 float patina=dot(dirt,vec3(.27,.58,.15));
 float wear=clamp((gr-.404)*.75+g*.94+flank*.12,0.,1.);
 vec3 color=tint.rgb*clamp(.34+g*6.6,.38,1.23);
 float dirtAmount=1.-smoothstep(.022,.091,patina);
 color*=1.-.46*dirtAmount;
 float chip=smoothstep(.42,.62,wear+.13*dirtAmount);
 color=mix(color,vec3(.145,.145,.126),chip*.8);
 float rust=smoothstep(.59,.81,wear+dirtAmount*.265)*.68;
 ALBEDO=mix(color,vec3(.157,.063,.026),rust*.72);
 METALLIC=mix(m,.79,chip);
 ROUGHNESS=clamp(r+.013+(gr-.5)*.58+.12*dirtAmount-.19*chip,.21,.88);
 vec3 normal=texture(bump,st).rgb;
 NORMAL_MAP=normal;
 NORMAL_MAP_DEPTH=.54;
 if(deck||stripe){
    float mask=texture(grime,wp.xz*vec2(.45,.22)+.412).r;
    float wet=smoothstep(.041,.105,patina*.6+mask*.57+.02*abs(wp.x));
    NORMAL_MAP_DEPTH=deck?mix(.93,.24,wet):.48;
    ALBEDO=mix(tint.rgb,stain*.82,stripe?smoothstep(.11,.17,g):.39)*(.84-.31*wet)*(.57+3.2*patina);
    ROUGHNESS=mix(.38+.12*gr,.114,wet);
    METALLIC=mix(m,.52,wet);
    CLEARCOAT=.92*wet; CLEARCOAT_ROUGHNESS=.14;
    vec2 q=wp.xz;
    float cyan=0.;
    for(int j=0;j<2;j++){
       float u=q.y+(j==0?porthole_reflect_z0:porthole_reflect_z1)-q.x*.24+.34;
       cyan+=exp(-u*u*4.-pow(abs(q.x-porthole_reflect_x)*1.36,2.));
    }
    float ripples=sin(q.y*13.+q.x*12.+sin(q.y*18.-TIME*.5)+TIME*.5);
    EMISSION=vec3(.006,.125,.148)*cyan*(.33+.77*wet)*(.83+.17*ripples);
    if(deck_alarm>0.0){
       float pulse=.5+.5*sin(TIME*3.45);
       CLEARCOAT=min(1.0,CLEARCOAT+deck_alarm*.06*pulse);
       EMISSION*=1.0+deck_alarm*.10*pulse;
    }
 }
}
