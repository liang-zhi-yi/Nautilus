shader_type spatial;
uniform sampler2D grime: source_color, filter_linear_mipmap, repeat_enable;
uniform float porthole_z_front = 2.23;
uniform float porthole_z_mid = -.746;
uniform float porthole_z_aft = -2.235;
uniform float porthole_threshold_front = 0.0;
uniform float porthole_threshold_aft = -1.48;
uniform float porthole_center_y = 1.565;
uniform float porthole_radius = .453;
uniform float purge_turbulence = 0.0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float h(vec2 p){vec3 v=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float spray(vec2 u){
 vec2 f=fract(u)-.5;
 float s=h(floor(u));
 f+=vec2(s-.5,fract(23.*s)-.5)*.54;
 float d=length(f*vec2(1.,.77));
 return smoothstep(.5,.99,s)*(1.-smoothstep(.06,.115,d))*(.32+f.y*5.8);
}
void fragment(){
 vec2 centre=vec2(world.z>porthole_threshold_front?porthole_z_front:(world.z< porthole_threshold_aft?porthole_z_aft:porthole_z_mid),porthole_center_y);
 vec2 c=(world.zy-centre)/porthole_radius;
 float rim=smoothstep(.54,1.03,length(c));
 vec2 uv0=world.zy;
 vec3 dust=texture(grime,uv0*vec2(1.2,.53)).rgb;
 vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
 vec2 uv=ray.zy*.76+ray.zy*ray.x*.23+c*.022;
 float a=uv.x-.32*uv.y+world.z*.019;
 float glow=pow(clamp(uv.y+.67,.04,1.5),2.9);
 float t=TIME*.26;
 float d=sin(a*12.5+1.45*sin(a*6.7+t))*.19+.67;
 float beam1=pow(max(.0,.5+.5*sin(a*25.+sin(a*12.7+t)+t)),5.);
 float beam2=pow(max(.0,.5+.5*sin(a*56.+sin(a*34.+t)+.77*t)),4.);
 float haze=.38+d*(.37+beam1*.79+beam2*.33);
 vec3 sea=vec3(.0003,.005,.014)+vec3(.016,.38,.47)*glow*haze;
 for(int i=0;i<3;i++){
    float j=float(i);
    float x=uv.x*6.+world.z*(.24+j*.36);
    float crest=-.247-j*.124+.083*sin(x*3.+j*3.)+.11*sin(x*.83-j*.34)+.029*sin(14.*x)+.012*sin(40.*x);
    sea=mix(sea,vec3(.0006,.008,.012),.62*(1.-smoothstep(crest-.024,crest+.018,uv.y)));
 }
 for(int k=0;k<16;k++){
   float i=float(k);
   float phase=mod(TIME*.061+i*.062+sin(i*12.)*.19+.16,3.4)-1.7;
   vec2 p=(uv+world.zy*.072-vec2(phase,.137+.093*sin(i*3.7)+.014*cos(i+TIME*.86)))/(0.46+fract(12.73*i)*.55);
   p.y+=p.x*.126+sin(TIME*4.+i)*smoothstep(.018,.073,-p.x)*.008;
   float body=length(p*vec2(20.,80.));
   float fin=max(abs(p.x+.052)*78.,abs(p.y)*61.+(p.x+.068)*42.);
   sea*=.37+.63*smoothstep(.77,1.21,min(body,fin));
 }
 for(int i=0;i<4;i++){
   float j=float(i)+1.;
   vec2 p=(uv+world.zy*(.057*j))*vec2(27.,21.)/j+vec2(.049*TIME*j,TIME*.079);
   float l=h(floor(p));float dist=length(fract(p)-vec2(l*.76+.11,fract(l*35.)*.65+.15));
   sea+=vec3(.17,.49,.52)*smoothstep(.68,.99,l)*(1.-smoothstep(.0,.036+.014*j,dist))*.75;
 }
 float drop=spray(uv0*21.)+spray(uv0*51.)*.71+spray(uv0*99.)*.46;
 float opacity=.5+rim*.54;
 float arc=c.y+.25*c.x*c.x-.34*ray.y; float strip=smoothstep(.66,.73,arc)*(1.-smoothstep(.75,.84,arc))*max(0.,1.-abs(c.x-.22+ray.z*.61)*2.1);
 vec3 glass=vec3(.078,.11,.126)*(dust.r*.29+strip*.56+max(drop,0.)*2.5)*opacity;
 float turb=purge_turbulence;
 if(turb>0.0){
    float churn=sin(uv.x*31.+TIME*3.7+sin(uv.y*17.-TIME*2.9))*sin(uv.y*27.-TIME*3.3);
    sea=mix(sea,sea*1.22+vec3(.020,.050,.055),clamp(turb*(.25+.15*churn),0.,.55));
    float bubbles=spray(uv0*37.+vec2(TIME*.09,-TIME*.12))*spray(uv0*61.-vec2(TIME*.05,TIME*.07));
    glass+=vec3(.060,.110,.120)*bubbles*turb*.9;
 }
 EMISSION=sea*(1.-rim*.78)*1.73+glass;
 ALBEDO=vec3(.001,.005,.009);
 ROUGHNESS=.17+.36*dust.r;
 METALLIC=.15; SPECULAR=.017+.014*rim;
}
