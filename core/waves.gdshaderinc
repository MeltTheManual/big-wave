// BIG WAVE - the wave model on the GPU. The same model runs on the CPU in the native core (native/src/field.cpp): change both together, then run python core/tests/run.py gpu.
// The Sim autoload fills the global parameters in every frame.
//   rest coordinate r = (x, zr): a drop of water keeps it while waves pass. World = wavePos(r, A, B, t).
//   waveA(i) = crest z, height, place of the break along x, size of the break.   waveB(i) = base steepness, seed, speed of the place, speed of the break
global uniform sampler2D g_waves : filter_nearest, repeat_disable;     // 8 x 4: rows A, B, A of the last frame, B of the last frame
global uniform sampler2D g_table0 : filter_nearest, repeat_disable;    // 512 x 192: forward shift, height, lip, foam
global uniform sampler2D g_table1 : filter_nearest, repeat_disable;    // 512 x 192: d shift, d height, water between here and the sun / H, open sky
global uniform vec4 g_quiet;      // quiet channel around a resting rider: strength 0..1, x, middle of the break zone z, -
global uniform vec4 g_time;       // game time s, time of the last frame, dt, time in the 240 s loop of the sea spectrum
global uniform vec4 g_rider;      // world position of the board, speed m/s
global uniform vec4 g_hull;       // rest x, rest zr, nose direction x, z
global uniform vec4 g_hull2;      // height of the board plane above the smooth water, tilt x, tilt z, 1 = in the water
global uniform vec4 g_sun_dir;    // direction TO the sun, w = 0
global uniform vec4 g_sun_color;  // linear light colour of the sun, w = energy
const int NWAVES=8;
vec4 waveA(int i){ return texelFetch(g_waves,ivec2(i,0),0); }
vec4 waveB(int i){ return texelFetch(g_waves,ivec2(i,1),0); }
vec4 waveA0(int i){ return texelFetch(g_waves,ivec2(i,2),0); }
vec4 waveB0(int i){ return texelFetch(g_waves,ivec2(i,3),0); }
float hash11(float p){ p=fract(p*0.1031); p*=p+33.33; p*=p+p; return fract(p); }
float hash12(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 hash22(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xx+q.yz)*q.zy); }
vec3 hash32(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973)); q+=dot(q,q.yxz+33.33); return fract((q.xxy+q.yzz)*q.zyx); }
/* gradient noise, about -1.0.1 */
float gr_(vec2 i,vec2 f,vec2 o){ return dot(hash22(i+o)*2.0-1.0,f-o); }
float gnoise(vec2 p){ vec2 i=floor(p),f=p-i,u=f*f*f*(f*(f*6.0-15.0)+10.0);
    return 1.5*mix(mix(gr_(i,f,vec2(0.0,0.0)),gr_(i,f,vec2(1.0,0.0)),u.x),mix(gr_(i,f,vec2(0.0,1.0)),gr_(i,f,vec2(1.0,1.0)),u.x),u.y); }


const float WL=104.0, WH0=11.0;
vec4 waveTab(sampler2D t, float u, float b){
  vec2 q=clamp(vec2(u,b/2.0),0.0,1.0)*vec2(511.0,191.0); vec2 fl=min(floor(q),vec2(510.0,190.0)); ivec2 i=ivec2(fl); vec2 w=q-fl;
  return mix(mix(texelFetch(t,i,0),texelFetch(t,i+ivec2(1,0),0),w.x),mix(texelFetch(t,i+ivec2(0,1),0),texelFetch(t,i+ivec2(1,1),0),w.x),w.y); }
float waveBend(float x){ return 5.0*sin(x*0.0113)+3.0*sin(x*0.0271+1.3); }
float phaseRaw(float a,float base){
  if(a>=75.0) return base; if(a>=28.0) return mix(0.37,base,(a-(28.0))/47.0);
  if(a>=8.0) return mix(0.455,0.37,(a-(8.0))/20.0);
  if(a>=-6.0) return mix(0.565,0.455,(a-(-6.0))/14.0);
  if(a>=-21.0) return mix(0.72,0.565,(a-(-21.0))/15.0);
  if(a>=-46.0) return mix(0.88,0.72,(a-(-46.0))/25.0);
  if(a>=-60.0) return mix(1.0,0.88,(a-(-60.0))/14.0);
  if(a>=-175.0) return mix(2.0,1.0,(a-(-175.0))/115.0);
  return 2.0; }
float peakDist(float x){ const float h=210.0; float q=(fract(x/420.0)-0.5)*420.0; float d=sqrt(q*q+144.0)-12.0, e=h-d; return h-(sqrt(e*e+144.0)-12.0); }
/* x = breaking phase b, y = height H, z = metres of open face ahead of the break */
vec3 wavePhase(float x, vec4 A, vec4 B){
  float a=peakDist(x-A.z)-A.w+1.5*sin(x*0.21+B.y)+0.6*sin(x*0.53+B.y*2.0);
  float qk=g_quiet.x*(1.0-smoothstep(45.0,210.0,abs(x-g_quiet.y)));
  return vec3((1.0-qk)*(phaseRaw(a-7.0,B.x)+2.0*phaseRaw(a-3.5,B.x)+2.0*phaseRaw(a,B.x)+2.0*phaseRaw(a+3.5,B.x)+phaseRaw(a+7.0,B.x))/8.0, A.y*(1.0-qk*0.97)*(1.0+0.085*sin(x*0.021+B.y*1.0)+0.06*sin(x*0.047+B.y*2.0)+0.028*sin(x*0.118+B.y*3.0)), a); }
/* x = height, yz = d/dx, d/dzr */
vec3 waveChop(vec2 r,float t){ vec3 s=vec3(0.0); float q;
  q=0.028*r.x+0.088*r.y-0.7*t+0.3; s+=0.17*vec3(sin(q),vec2(0.028,0.088)*cos(q));
  q=-0.062*r.x+0.128*r.y-0.9*t+2.1; s+=0.09*vec3(sin(q),vec2(-0.062,0.128)*cos(q));
  q=0.11*r.x+0.21*r.y-1.2*t+4.0; s+=0.03*vec3(sin(q),vec2(0.11,0.21)*cos(q));
  return s; }
float waveReach(float H){ return WH0*pow(clamp(H/7.0,0.0,1.0),1.5); }
struct WaveS { vec3 pos; vec3 tx; vec3 tz; vec3 n; float b,H,ahead,u,lip,foam,sunPath,skyVis,y01; };
float chopFade(float y01,float lip){ return mix(1.0,0.2,smoothstep(0.15,0.6,y01))*(1.0-lip); }
/* position of rest point (x,zr) in the cell of a wave with data A,B at time t */
vec3 wavePos(vec2 r, vec4 A, vec4 B, float t){
  vec3 ph=wavePhase(r.x,A,B); float u=(r.y-waveBend(r.x)-A.x)/WL+0.5; vec4 a=waveTab(g_table0,u,ph.x);
  return vec3(r.x, ph.y*a.y+waveChop(r,t).x*chopFade(a.y,a.z), r.y+waveReach(ph.y)*a.x); }
/* full state; tx = dP/dx, tz = dP/dzr, n = unit normal out of the water */
WaveS waveEval(vec2 r, vec4 A, vec4 B, float t){
  WaveS s; vec3 ph=wavePhase(r.x,A,B); float u=(r.y-waveBend(r.x)-A.x)/WL+0.5; vec4 a=waveTab(g_table0,u,ph.x), d=waveTab(g_table1,u,ph.x); vec3 c=waveChop(r,t)*chopFade(a.y,a.z);
  s.pos=vec3(r.x, ph.y*a.y+c.x, r.y+waveReach(ph.y)*a.x); s.tz=vec3(0.0, ph.y*d.y+c.z, 1.0+waveReach(ph.y)*d.x);
  const float e=0.25; vec3 p1=wavePhase(r.x+e,A,B), p0=wavePhase(r.x-e,A,B);
  vec4 a1=waveTab(g_table0,(r.y-waveBend(r.x+e)-A.x)/WL+0.5,p1.x), a0=waveTab(g_table0,(r.y-waveBend(r.x-e)-A.x)/WL+0.5,p0.x);
  s.tx=vec3(1.0, (p1.y*a1.y-p0.y*a0.y)/(2.0*e)+c.y, (waveReach(p1.y)*a1.x-waveReach(p0.y)*a0.x)/(2.0*e));
  s.n=normalize(cross(s.tz,s.tx)); s.b=ph.x; s.H=ph.y; s.ahead=ph.z; s.u=u; s.lip=a.z; s.foam=a.w; s.sunPath=d.z*ph.y; s.skyVis=d.w; s.y01=a.y; return s; }
/* wave whose cell holds the rest point, or -1 */
int waveCell(vec2 r){ float q=r.y-waveBend(r.x); for(int i=0;i<NWAVES;i++) if(abs(q-waveA(i).x)<=WL*0.5) return i; return -1; }
/* position of any rest point */
vec3 surfacePos(vec2 r,float t){ int i=waveCell(r); if(i<0) return vec3(r.x,waveChop(r,t).x,r.y); return wavePos(r,waveA(i),waveB(i),t); }
