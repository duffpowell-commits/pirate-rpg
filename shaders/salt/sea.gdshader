shader_type spatial; render_mode unshaded,shadows_disabled,fog_disabled,cull_disabled;
// Salt's sea sheet: height in COLOR.r, crest in COLOR.g, noise in COLOR.b.
uniform vec3 deep:source_color; uniform vec3 midc:source_color; uniform vec3 lite:source_color; uniform vec3 foam:source_color; uniform vec3 hz:source_color; uniform float hz0=10.; uniform float hz1=60.; uniform float hard=1.; uniform float foamt=.72; uniform vec3 sunc:source_color=vec3(1.,.8,.5); uniform float glint=0.; uniform vec3 sund=vec3(0.,.2,-1.); uniform float lines=0.;
uniform float swell=.08; uniform float swell_pace=.8;
varying vec3 w; varying vec4 vc; varying vec3 nn;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; vc=COLOR; nn=NORMAL; float r=sin(TIME*swell_pace+w.x*.21+w.z*.13)*.5+sin(TIME*swell_pace*.63-w.z*.27)*.5; VERTEX.y+=r*swell; }
void fragment(){ vec3 V=normalize(CAMERA_POSITION_WORLD-w); vec3 n=normalize(nn); float t=vc.r*.75+vc.b*.25; float e=mix(.22,.012,hard); vec3 c=mix(deep,midc,smoothstep(.40-e,.40+e,t)); c=mix(c,lite,smoothstep(.62-e,.62+e,t)); 
 if(lines>0.){ float l=abs(fract(t*7.)-.5)*2.; c=mix(c,lite,lines*smoothstep(.80,.88,l)); }
 float f=vc.g+(vc.b-.5)*.35; c=mix(c,foam,smoothstep(foamt-e*.5,foamt+e*.5,f)); vec3 R=reflect(-V,n); float g=max(dot(R,normalize(sund)),0.); c+=sunc*glint*mix(pow(g,30.),smoothstep(.95,.955,g),hard*.8); float d=length(w-CAMERA_POSITION_WORLD); c=mix(c,hz,smoothstep(hz0,hz1,d)); ALBEDO=c; }
