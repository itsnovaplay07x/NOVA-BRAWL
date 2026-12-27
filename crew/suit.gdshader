shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.);
uniform vec4 accent : source_color;
uniform float skin;
uniform bool protect_face;
uniform float shine;
uniform float solar=0.;
void fragment(){
 vec3 albedo=texture(paint,UV).rgb*tint.rgb;
 vec3 n=normalize(NORMAL);
 float l=dot(n,normalize(vec3(-.36,.75,.67)));
 float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
 float lum=dot(albedo,vec3(.27,.62,.11));
 vec3 ink=mix(vec3(lum),albedo,1.18);
 ink=max(ink,vec3(.0));
 vec3 color=mix(ink,mix(ink,accent.rgb*(.08+lum*1.5),.69),skin*(protect_face ? 1.-smoothstep(.28,.5,lum) : 1.));
 color=color*(.72+.34*smoothstep(-.25,.08,l)+.14*smoothstep(.55,.7,l))+.012;
 color+=shine*vec3(.31,.35,.58)*(1.-lum);
 color+=shine*pow(max(0.,dot(n,normalize(vec3(-.38,.42,.82)))),12.);
 if(solar>0. && skin>0.){
  float edge=smoothstep(.74,.82,sin((UV.x+UV.y)*53.+TIME*1.8));
  color+=accent.rgb*(.12+.38*edge+.35*rim)+vec3(.12,.08,.0)*edge;
 }
 ALBEDO=color+rim*(.15+.25*max(n.y,0.))*mix(vec3(.36,.59,1.),accent.rgb,.55);
}
