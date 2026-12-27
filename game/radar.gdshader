shader_type spatial;
render_mode specular_disabled;
uniform vec2 radar_center = vec2(-.75, 1.61);
uniform float radar_radius = .363;
uniform float radar_phase = -1.0;
uniform float sonar_ping = 0.0;
varying vec3 pos;
void vertex(){pos=VERTEX;}
float line(float r){return 1.-smoothstep(.002,.012,abs(r));}
void fragment(){
 vec2 p=(vec2(-pos.z,pos.y)-radar_center)/radar_radius;
 float rad=length(p);
 float a=atan(p.y,p.x);
 float phase=radar_phase>=0.0?radar_phase:TIME*1.22;
 float d=mod(a+phase,TAU);
 float rings=line(fract(rad*5.)*.2)+line(p.x)+line(p.y);
 float ticks=step(.88,rad)*line(sin(a*48.)*.125);
 float sweep=exp(-d*3.)*.56+exp(-d*110.)*2.2;
 float dots=exp(-length(p-vec2(.37,.33))*66.)+exp(-length(p+vec2(.24,.602))*52.)+exp(-length(p+vec2(.17,-.28))*100.);
 float ping=sonar_ping;
 if(ping>0.0){
  float ring=1.0-smoothstep(0.0,0.10,abs(rad-0.88*ping));
  sweep+=ring*ping*0.75;
 }
 float f=(.095+.33*rings+.62*ticks+sweep+dots*4.)*(.91+.09*sin(p.y*270.));
 if(ping>0.0){f*=1.0+ping*0.35;}
 ALBEDO=vec3(.005,.036,.026); EMISSION=vec3(.053,1.,.57)*f*1.5;
 ROUGHNESS=.64; SPECULAR=0.0;
}
