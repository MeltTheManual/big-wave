// Shared code of all spray shaders: closed-form flight, light, wave shadow, soft edges. World space, metres, seconds.
#include "res://core/waves.gdshaderinc"
uniform float fx_time;                 // own clock (game time, restarted now and then so that floats stay exact)
uniform sampler2D tex_crest : filter_linear, repeat_disable;   // by phase b/2: u of the highest point, its y/H, forward shift of the tip, y/H of the tip
uniform vec3 sun_light;                // light of the sun on a white wall that faces it
uniform vec3 sky_up;                   // light of the sky from above and
uniform vec3 sky_low;                  // from the horizon and the water
uniform vec4 keep;                     // chest of the surfer, w = how much to thin the spray in front of him
uniform float night = 0.0;              // 0 day .. 1 night: spray is dark silver before a dark sky
uniform float glow_n = 0.0;             // night glow of the sea (ocean.night_glow): young water shines blue to teal
uniform vec3 cam_vel;
uniform float tube_in = 0.0;           // 1 = he and the camera are in the tube: then the strips of the lip and the crest would lie as lines across the roof
uniform float amount = 1.0;            // share of the instances for the quality level is set on the CPU; this lifts the density of the rest
const vec3 WIND=vec3(0.6,0.0,-9.0);
const vec3 LIFT=vec3(0.6,4.2,0.8);   // air at the crest: the wind climbs the face, rises over the edge and turns slow behind it
const float CEL=13.0, TIPU=0.0;

vec4 crestAt(float b){ return textureLod(tex_crest,vec2((clamp(b*0.5,0.0,1.0)*191.0+0.5)/192.0,0.5),0.0); }
/* place after a seconds: linear drag k, gravity g, air that moves with vel air */
vec3 fly(vec3 v0,float a,float k,float g,vec3 air){ vec3 vt=air+vec3(0.0,-g/k,0.0); return (v0-vt)*((1.0-exp(-k*a))/k)+vt*a; }
vec3 flyVel(vec3 v0,float a,float k,float g,vec3 air){ vec3 vt=air+vec3(0.0,-g/k,0.0); return vt+(v0-vt)*exp(-k*a); }
/* 1 = sun, 0 = in the shadow of a wave that stands between p and the sun */
float waveSun(vec3 p){ float v=1.0,far_=min(max(34.0,14.0*-g_sun_dir.z/max(g_sun_dir.y,0.05)),92.0);   /* a low sun makes long shadows */ for(int i=0;i<NWAVES;i++){ vec4 A=waveA(i); float dz=p.z-A.x-waveBend(p.x); if(dz<-2.0||dz>far_||A.y<2.0) continue; float q=max(dz,0.0)/-g_sun_dir.z; vec3 w=wavePhase(p.x+g_sun_dir.x*q,A,waveB(i));
	float top=w.y*crestAt(w.x).y, y=p.y+g_sun_dir.y*q; v=min(v,smoothstep(-2.6,0.8,y-top)); } return v; }
/* signed distance to the sea in metres, + = in the air. The ocean is not in the depth texture (it is drawn later), so it comes from the wave model: nearest point of the wave profile.
   The profile folds over at the lip, so first seven points along it are compared, then the best one is refined. Give the result to the pixels as a varying and fade there: then the line where a sprite cuts the water is always soft. */
float seaGap(vec3 p){ int i=waveCell(vec2(p.x,p.z)); if(i<0) return p.y; vec4 A=waveA(i),B=waveB(i); vec3 ph=wavePhase(p.x,A,B); float R=waveReach(ph.y),bend=waveBend(p.x)+A.x,zr=p.z,best=1e9,ch=waveChop(vec2(p.x,p.z-R*0.6),g_time.x).x; vec2 e=vec2(0.0),tz=vec2(0.0,1.0);
	for(int k=0;k<7;k++){ float z=p.z+1.0-R*0.42*float(k); vec4 a=waveTab(g_table0,(z-bend)/WL+0.5,ph.x); vec2 q=p.yz-vec2(ph.y*a.y+ch*chopFade(a.y,a.z),z+R*a.x); float d=dot(q,q); if(d<best){ best=d; zr=z; } }
	for(int k=0;k<4;k++){ float u=(zr-bend)/WL+0.5; vec4 a=waveTab(g_table0,u,ph.x),d=waveTab(g_table1,u,ph.x); e=p.yz-vec2(ph.y*a.y+ch*chopFade(a.y,a.z),zr+R*a.x); tz=vec2(ph.y*d.y,1.0+R*d.x); if(k<3) zr+=clamp(dot(e,tz)/max(dot(tz,tz),0.05),-1.6,1.6); }
	vec2 t=normalize(tz+vec2(0.0,1e-4)),n=vec2(t.y,-t.x); float g=dot(e,n); return clamp(g,-1.5,3.0); }
/* light and shadow of a whole splash: a round cloud of radius R and thickness K. gd = place relative to its middle. 1 = open to the sun, small = deep inside or behind it */
float cloudSun(vec3 gd,float R,float K){ vec3 q=gd/max(R,0.2); float s=dot(q,g_sun_dir.xyz),p2=max(dot(q,q)-s*s,0.0); return exp(-K*exp(-1.3*p2)*0.5*(1.0-tanh(1.7*s))); }
/* DROP FIELD (layer 9 of the sheet texture, see src/bake_drops.py): share of the pixel that is covered by drops when the water has the density D (0..1).
   The pattern is chosen so that its drops have about the same size on the screen (0.6 to 7 pixels), at least some mm in the world (kmax), and stay round also on a stretched strip.
   relief: xy = slope of the drop, z = its height. uv in metres or similar, dx dy = its derivatives. */
float dropField(sampler2DArray t,vec2 uv,vec2 dx,vec2 dy,float kmax,float D,out vec3 relief){ vec2 ax=max(vec2(length(vec2(dx.x,dy.x)),length(vec2(dx.y,dy.y)))*1024.0,1e-4); float k=clamp(0.30-log2(ax.x),-6.0,kmax),k0=floor(k),f=smoothstep(0.25,0.75,k-k0),kv=clamp(round(log2(ax.x/ax.y)),-5.0,5.0);
	vec2 s=vec2(1.0,exp2(kv))*exp2(k0); if(f>0.5) s*=2.0; vec4 a=textureGrad(t,vec3(uv*s+0.37*(k0+step(0.5,f)),9.0),dx*s,dy*s); float th=1.0-D,cov=smoothstep(th-0.05,th+0.09,a.a);
	if(f>0.02&&f<0.98){ vec2 s2=f>0.5?s*0.5:s*2.0; vec4 b=textureGrad(t,vec3(uv*s2+0.37*(k0+1.0-step(0.5,f)),9.0),dx*s2,dy*s2); float c2=smoothstep(th-0.05,th+0.09,b.a); cov=mix(cov,c2,f>0.5?1.0-f:f); }
	relief=vec3((a.xy-0.5)*2.0,a.z); float q=abs(dx.x*dy.y-dx.y*dy.x)*1048576.0/(ax.x*ax.y);   // seen edge-on the pattern would turn to long lines: show its mean there
	return mix(D*0.55,cov,smoothstep(0.12,0.45,q))*smoothstep(0.0,0.03,D); }
/* Pure light must not be cut by the sea like a flat card. The card is moved toward the camera on its own lines of sight: the picture stays the same, only its depth gets nearer. The surfer stays free in front of it: manFree.
   lightOpen: 0..1, how free the way from the light to the camera is, so that nothing shines through a wave. */
vec3 lightPull(vec3 v,vec3 p,vec3 cam,float r){ float d=max(length(p-cam),0.1),near_=max(d-4.0*r-0.5,d*0.45); return cam+(v-cam)*clamp(near_/d,0.1,1.0); }
float manFree(vec3 v,vec3 cam,float d){ vec3 S=keep.xyz-cam,D=normalize(v-cam); float e=length(S-D*dot(S,D)); return d<length(S)-0.3?1.0:1.0-0.92*smoothstep(1.35,0.45,e); }
float lightOpen(vec3 p,vec3 cam){ float m=1.0; for(int i=1;i<7;i++) m=min(m,smoothstep(-0.9,0.0,seaGap(mix(p,cam,float(i)/8.0)))); return m; }
/* thins what is between the camera and the surfer, so that he is never lost */
float keyhole(vec3 w,vec3 cam){ vec3 d=w-cam,S=keep.xyz-cam; float l=max(length(d),1e-3); d/=l; float al=dot(S,d),e=length(S-d*al); return 1.0-keep.w*smoothstep(1.75,0.65,e)*smoothstep(al+0.5,al-0.8,l); }
vec3 nightGlow(float young){ return glow_n*young*(0.25+0.75*young)*mix(vec3(0.02,0.30,0.80),vec3(0.10,0.95,0.90),young); }
/* Colour of spray. s = sun that arrives inside the cloud 0..1, a = sky 0..1, tau = thickness, V = from the camera to the spray, sun = 1 in the sun, 0 behind a wave.
   Thin water throws the sun strongly forward (silver rim against the sun), thick water is matt white. Behind a wave the light that comes through the wave is green. */
vec3 sprayColor(float s,float a,float up,float tau,vec3 V,float sun){ float c=dot(V,g_sun_dir.xyz),f=max(c,0.0),f2=f*f,f8=f2*f2*f2*f2; float thin=exp(-0.55*tau);
	float ph=0.62+0.12*c*c-0.06*c+(0.30*f2*f2+1.1*f8+2.2*f8*f8*f8)*(0.22+0.78*thin);
	vec3 direct=sun_light*mix(vec3(0.62,0.90,1.18),vec3(1.0),smoothstep(0.05,0.75,s*sun))*(ph*s*sun), through=sun_light*vec3(0.135,0.215,0.225)*((1.0-sun)*(0.35+0.75*s));
	vec3 c_=direct+through+mix(sky_low,sky_up,up)*(0.10+0.92*a);
	// against the sky: the bright sky and the clouds shine through the water from behind, so it is never a dark spot in front of them
	vec3 lift=(sun_light*vec3(0.27,0.30,0.34)+sky_low*0.60)*(0.62+0.55*min(s,1.0))*(1.0-0.72*night); return c_+max(lift-c_,0.0)*(0.85*smoothstep(-0.30,0.12,V.y)); }
