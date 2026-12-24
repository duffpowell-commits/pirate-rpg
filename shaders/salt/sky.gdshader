shader_type spatial; render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled,depth_draw_never;
// Salt's painted sky on a dome: gradient, sun glow, clouds.
uniform vec3 top:source_color; uniform vec3 midc:source_color; uniform vec3 hor:source_color; uniform float mh=.22; uniform vec3 sunc:source_color=vec3(1.); uniform vec3 sund=vec3(0.,.3,-1.); uniform float suns=.995; uniform float sune=.002; uniform vec3 glowc:source_color=vec3(1.,.8,.5); uniform float glow=.0; uniform float gp=8.;
uniform vec3 cl:source_color=vec3(1.); uniform vec3 cs:source_color=vec3(.8,.85,.95); uniform float camt=.5; uniform float csoft=.02; uniform vec2 cscale=vec2(3.,9.); uniform float ctop=.6; uniform float band=0.; uniform float seed=0.; uniform float puff=1.; uniform float drift=.004;
varying vec3 d; 
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); } float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); } float fb(vec2 p){ float s=0.,a=.5; for(int i=0;i<4;i++){ s+=a*n(p); p=p*2.03+7.1; a*=.5; } return s; }
void vertex(){ d=VERTEX; }
void fragment(){ vec3 v=normalize(d); float y=max(v.y,0.); if(band>0.) y=(floor(y*band)+smoothstep(.0,.08,fract(y*band)))/band; vec3 c=mix(hor,midc,smoothstep(0.,mh,y)); c=mix(c,top,smoothstep(mh,.95,y)); vec3 s=normalize(sund); float sd=dot(v,s); c+=glowc*glow*pow(max(sd,0.),gp);
 float az=atan(v.x,-v.z); vec2 p=vec2(az*cscale.x,v.y*cscale.y)+seed+vec2(TIME*drift,0.); float f=fb(p)+.25*fb(p*2.7); float m=smoothstep(camt,camt+csoft,f*(1.-smoothstep(ctop*.6,ctop,v.y))*1.+.0); float f2=fb(p+vec2(.10,.35)*puff)+.25*fb((p+vec2(.10,.35)*puff)*2.7); float lit=smoothstep(-.02,csoft*.5+.03,f-f2+.03); c=mix(c,mix(cs,cl,lit),m);
 c=mix(c,sunc,smoothstep(suns-sune,suns+sune,sd)*(1.-m*.6)); ALBEDO=c; }
