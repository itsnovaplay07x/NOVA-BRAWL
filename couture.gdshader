shader_type spatial;
render_mode cull_disabled;
uniform vec4 base : source_color;
uniform vec4 trim : source_color;
uniform int theme;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float l=dot(COLOR.rgb,vec3(.25,.6,.15));
 float hot=step(.7,COLOR.g)*step(.7,COLOR.b);
 vec3 c=mix(base.rgb,trim.rgb,smoothstep(.03,.75,l));
 float y=local.y+sin(local.x*6.)*.08;
 float mark=0.;
 if(theme==0){mark=step(.94,fract(y*4.+abs(local.x)*2.));}
 if(theme==1){mark=smoothstep(.5,.95,sin(y*11.+sin(local.x*12.+TIME*2.)));}
 if(theme==2){mark=step(.9,fract((local.y+floor(local.x*7.)*.05)*6.));}
 if(theme==3){mark=step(.96,fract(sin(dot(floor(local.xy*27.),vec2(15.3,61.1)))*128.));}
 if(theme==4){mark=step(.89,fract((local.y+abs(local.x)*.4)*4.));}
 c=mix(c,trim.rgb,mark*.65);
 if(l<.026)c=vec3(.028,.019,.075);
 if(hot>.5)c=mix(trim.rgb,vec3(1.),.6);
 ALBEDO=c*(theme==4?.57:.89);
 ROUGHNESS=.38;
 METALLIC=theme==0?.48:.15;
 EMISSION=trim.rgb*(mark*.17+hot*.11)*(.76+.24*sin(TIME*3.+y*3.));
}
