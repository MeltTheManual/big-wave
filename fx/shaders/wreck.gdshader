// Pieces of a broken machine: real parts of its model, cut by a ragged plane; the cut glows, cools down and lights the metal beside it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 sun_light; uniform vec3 sky_up; uniform vec3 sky_low; uniform float night = 0.0;
global uniform vec4 g_sun_dir;
uniform vec4 cut = vec4(0.0,0.0,1.0,-99.0);   // keep where dot(place, xyz) > w (metres of the model)
uniform float heat = 1.0;                     // 1 just broken .. 0 cold
uniform float size = 1.0;                     // width of the glowing band, m
varying vec3 v_p; varying vec3 v_n; varying vec3 v_w;
float h3(vec3 p){ p=fract(p*vec3(0.1031,0.1030,0.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
float n3(vec3 p){ vec3 i=floor(p),f=p-i; f=f*f*(3.0-2.0*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ v_p=VERTEX; v_n=(MODEL_MATRIX*vec4(NORMAL,0.0)).xyz; v_w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float n=n3(v_p*3.1/size)*0.65+n3(v_p*8.0/size)*0.35,e=dot(v_p,cut.xyz)-cut.w+(n-0.5)*0.9*size; if(e<0.0) discard;
	vec3 N=normalize(v_n)*(FRONT_FACING?1.0:-1.0),V=normalize(CAMERA_POSITION_WORLD-v_w); float nl=max(dot(N,g_sun_dir.xyz),0.0),fr=pow(1.0-abs(dot(N,V)),3.0),up=N.y*0.5+0.5; vec3 alb=mix(vec3(0.020,0.021,0.024),vec3(0.055,0.034,0.024),n);
	vec3 c=alb*(sun_light*nl+mix(sky_low,sky_up,up))+fr*mix(sky_low,sky_up,up)*0.22+sun_light*fr*0.10*(0.3+nl); vec3 H=normalize(g_sun_dir.xyz+V); c+=sun_light*pow(max(dot(N,H),0.0),30.0)*0.16;
	float edge=exp(-e*4.5/size),spots=smoothstep(0.64,0.86,n3(v_p*1.6/size+7.0)); float g=max(edge,spots*0.45*heat)*heat; c+=mix(vec3(1.5,0.14,0.01),vec3(5.0,1.35,0.12),g)*g*1.2; if(!FRONT_FACING) c+=vec3(1.1,0.20,0.02)*heat*0.7; ALBEDO=c; }
