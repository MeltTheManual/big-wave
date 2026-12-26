// WATER: shape and light of the sea surface. Used by water.gdshader (patches) and water_near.gdshader (fine square around the rider).
#ifndef DETAIL
#define DETAIL 2
#endif
const int detail=DETAIL;               // quality level 0..3. ocean.gd makes one shader for each level, so work that is switched off costs nothing
// Light: fragment() makes all light that does not come straight from the sun (EMISSION) and two sun shares: sA goes through the water (a shadow only dims it), sB is hit directly. light() adds the sun with Godot's shadow.
#ifndef NO_SCREEN
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif
#ifdef GIANT
#ifdef NO_SCREEN
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif
uniform vec4 gi_c;                          // the giant: middle, radius of the sphere around it
uniform vec4 gi_eye;                        // the eye that looks at the camera, how much it does
uniform float gi_on=0.0;                    // 0..1 soft in and out
uniform float night_glow=0.0;                // small animals that shine where the water moves
#define SEEN_MAX 3.0
/* search lights: ocean.spots. p = lamp, radius of the spot | d = direction, strength | r = metres from lamp to the aim */
uniform int spot_n=0; uniform vec4 spot_p[4]; uniform vec4 spot_d[4]; uniform vec4 spot_r=vec4(0.0); uniform vec3 spot_col=vec3(1.0,0.74,0.46);
uniform float gi_clear=1.0;                 // 1 = normal water, 2 = twice as clear
#endif
// light of the day, from world.mood (docs/gauntlet/progress_world.md, MOODS). The values here are noon
uniform float fallen=0.0; uniform float low_sun=0.0;          // 0..1 low, warm sun (dawn, sunset): the flat sea shows large smooth ripples and more dark blue
uniform vec3 water_sun=vec3(1.0);                  // colour of the sun inside the water (crest, glow)
uniform vec3 water_flat=vec3(1.0);                 // the same for light that falls on flat water
uniform vec3 water_sig=vec3(0.36,0.19,0.165);      // loss of light per metre of water
uniform vec3 water_sky=vec3(1.0);                  // light of the sky inside the water
uniform vec3 foam_tint=vec3(1.0); uniform vec3 foam_sun=vec3(1.0); uniform float red_cap=1.0; uniform float glitter=1.0;
uniform sampler2D sky_tex_b : filter_linear_mipmap, repeat_enable; uniform float sky_mix=0.0;      // second mirror picture while the sky changes
#ifndef SEEN_MAX
#define SEEN_MAX 14.0          // m of water through which the legs of the surfer are seen. With the giant less: the giant has its own code
#endif
uniform sampler2D foam_a : ANISO, repeat_enable;       // lace, bubbles, patches, streaks along v
uniform sampler2D foam_n : ANISO, repeat_enable;       // slope x, slope y, hollow light
uniform sampler2D foam_b : ANISO, repeat_enable;       // raft of real bubbles, 0.8 m: slope x, slope y, light, order
uniform sampler2D foam_buf : filter_linear, repeat_disable;                        // foam that sticks to the water: fresh, old
uniform sampler2D wake_buf : filter_linear, repeat_disable;                        // wake: white, air, height, threads
uniform vec4 foam_rect; uniform vec4 wake_rect; uniform vec4 near_rect;            // centre x, z, 1/size | near: centre x, z, half size
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable; uniform vec4 sky_info=vec4(1024.0,0.0,1.0,0.0);
uniform vec3 amb[6];                                                               // light of the sky from +x -x +y -y +z -z (irradiance / pi)
uniform sampler2D mirror_tex : filter_linear, repeat_disable; uniform float mirror_on=0.0; uniform vec4 body;    // body = place of the surfer, radius
uniform int debug=0; uniform float under=0.0;
varying vec2 vRest; varying vec3 vPos; varying vec4 vT; varying vec4 vA; varying vec4 vB; varying vec4 vE; varying float vHt; varying float vCell; varying vec2 vPS;
varying vec3 sA; varying vec3 sB; varying vec3 vN2;

uniform vec4 bd_p; uniform vec4 bd_n; uniform vec3 bd_s;                         // board: centre, on | nose direction, planing 0..1 | side direction * (1), all in the plane of the water
uniform vec4 bd_up;                    // up direction of the deck, 1 = he stands (sitting, the tail may be under water)
uniform vec4 man;                      // place of the man who swims after a fall, 1 = he is at the surface: less foam and no lumps around him
uniform float bd_lean=0.0;                                                          // -1..1, + = the +side rail is pressed into the water
/* water around the hull: x = height m, y = foam 0..1, z = metres outside of the rail. The water meets the hull at the entry, climbs on the rails, is thrown outward and runs back into the wake */
float boardG(vec3 q){ return gnoise(vec2(dot(q,bd_n.xyz)*2.6+g_time.x*4.2,dot(q,bd_s)*5.0)); }                  // uneven water that runs back along the hull. (Rest coordinates pass at 18 m/s: a new value in every frame)
vec3 boardField(vec3 q,float g){
	float u=dot(q,bd_n.xyz),vs=dot(q,bd_s),v=abs(vs),sp=bd_n.w,hw=0.235*pow(max(1.0-pow(min(abs(u+0.05)/0.93,1.0),2.6),0.0),0.6),d=v-hw,en=mix(0.78,0.28,sp),wet=smoothstep(en+0.14,en-0.16,u),bk=max(en-u,0.0),fade=smoothstep(-2.6,-0.9,u),side=1.0+0.8*bd_lean*sign(vs);
	float off=0.030+0.13*bk*sp,wid=0.040+0.055*bk*(0.4+sp),r=(d-off)/wid,astern=smoothstep(-1.04,-0.92,u),ridge=exp(-r*r)*(1.0+0.7*g*sp)*mix(astern,1.0,sp); /* astern = 0 behind the tail: there is no hull, so no groove */ 
	float h=wet*fade*side*ridge*(0.012+sp*(0.045+0.040*min(bk,1.0))); h-=(1.0-smoothstep(-0.05,0.015,d))*0.018*wet*astern; h-=sp*0.055*exp(-v*v*22.0)*smoothstep(-0.78,-1.05,u)*fade;
	float f=(d-off*0.8)/(wid*1.7); return vec3(h,wet*fade*side*sp*exp(-f*f)*(0.45+0.65*min(bk*1.4,1.0)),d); }

uniform vec3 bd_x; uniform vec3 bd_z;                                               // axes of the drawn board: left side, nose
/* how far the board presses the water down at place q (from the centre of the board), m along the normal w of the water. Under the board and at its rail the water stays below the edge of the deck;
   beside it the surface rises in a soft slope, so nobody looks through a wall of water at the board */
float pressAt(vec3 q,vec3 w){
	float dn=max(dot(w,bd_up.xyz),0.35),t=dot(q,bd_up.xyz)/dn; vec3 f=q-w*t; float z=dot(f,bd_z),x=abs(dot(f,bd_x)),s=clamp(z/0.925,-1.0,1.0),a=abs(s),hw=s>0.03?0.236*pow(max(1.0-pow((s-0.03)/0.97,2.15),0.0),0.88):0.236*(1.0-0.60*pow((0.03-s)/1.03,2.5));      // same outline as surfer/board_shape.gd
	float d=length(vec2(max(x-hw,0.0),max(abs(z)-0.925,0.0))); if(d>3.0) return 0.0;
	float lv=(s>0.0?0.125*pow(a,2.7):0.05*pow(a,2.2))-0.022+0.38*0.061*(1.0-0.72*pow(a,2.6))-0.006,over=(t*dn-lv)/dn; if(over<=-0.05||over>1.0) return 0.0;           // lv = height of the rail
	float ss=1.0-bd_up.w,R=min(0.22+2.6*max(over,0.0),1.0)+ss*0.75,k=1.0-smoothstep(0.0,R,d); k=mix(k,k*k*(1.6-0.6*k),ss);           // when he sits the tail is up to 20 cm deep: a wide, flat hollow, like the back of a small wave
	 over-=d*0.10; return 0.5*(over+sqrt(over*over+0.00006))*k*bd_p.w*(1.0-smoothstep(0.6,1.0,over)); }                         // what is more than a metre above him is the wall or the roof of the tube

float trailOf(float x,int w,float d){ if(d<=8.0||d>=150.0||waveA(w).w<-75.0) return 0.0; vec3 ph=wavePhase(x,waveA(w),waveB(w)); return smoothstep(0.97,1.12,ph.x-0.02*sin(x*0.4))*smoothstep(150.0,45.0,d)*smoothstep(8.0,26.0,d); }
/* one point of the surface. w = wave cell or -1, sp = vertex distance in m */
/* height of the foam lumps on a broken wave, m */
float lumpAt(vec2 r){ return 0.55*(textureLod(foam_a,r/vec2(17.0,13.0),6.0).b-0.4)+0.34*(textureLod(foam_a,r/6.1+0.3,6.0).r-0.5); }
struct Sf { vec3 pos; vec4 T,A,B,E; float ht; vec2 ps; };
Sf surf(vec2 r,int w,int front,float hs,float skirt,float sp,vec3 cam,float sg){          // sg = -1 outer, +1 inner side of the lip, 0 = find it here
	vec3 n=vec3(0.0,1.0,0.0),tx=vec3(1.0,0.0,0.0),tz=vec3(0.0,0.0,1.0); float ch=1.0; vec2 rr=r; Sf o;
	if(w<0){ float cf=1.0-smoothstep(250.0,900.0,distance(r,cam.xz)); o.pos=vec3(r.x,waveChop(r,g_time.x).x*cf,r.y); o.T=vec4(0.0,0.0,0.0,1.0); o.A=vec4(0.0,1.0,1e3,-9.0); o.B=vec4(0.0,0.0,0.0,1.0); o.E=vec4(0.0,0.0,0.0,9.0); }
	else {
		vec4 A=waveA(w),B=waveB(w); A.y*=hs; float q=(r.y-waveBend(r.x)-A.x)/WH0,dq=q+1.2;
		if(abs(dq)<0.7){                                                    // ragged lip: fingers of water at the tip
			float b=wavePhase(r.x,A,B).x,k=smoothstep(0.40,0.58,b)*(1.0-smoothstep(0.90,1.0,b)); if(k>0.0){ float g=0.5+0.55*gnoise(vec2(r.x*0.21,B.y+g_time.x*0.10))+0.36*gnoise(vec2(r.x*0.67,B.y*2.0+g_time.x*0.2))+0.22*(1.0-smoothstep(18.0,45.0,distance(r,cam.xz)))*gnoise(vec2(r.x*1.9,B.y+g_time.x*0.3));
				rr.y+=(sg!=0.0?sg:(dq>=0.0?1.0:-1.0))*WH0*k*0.105*clamp(g,0.0,1.3)*exp(-abs(dq)/0.2); } }
		WaveS s=waveEval(rr,A,B,g_time.x); vec3 c=waveChop(rr,g_time.x); ch=chopFade(s.y01,s.lip); o.pos=s.pos;
		o.pos.y-=smoothstep(0.9,0.98,s.b)*(1.0-smoothstep(1.3,1.7,s.b))*0.07*s.H*s.y01; float cf=smoothstep(250.0,900.0,distance(o.pos.xz,cam.xz)); o.pos.y-=c.x*ch*cf+skirt*0.07;
		o.T=vec4(s.tx.yz-vec2(c.y*ch*cf,0.0),s.tz.yz-vec2(c.z*ch*cf,0.0)); o.A=vec4(s.b,s.H,s.ahead,q); o.B=vec4(s.lip,s.foam,s.sunPath,s.skyVis);
		float tr=trailOf(r.x,w,-q*WH0); if(front>=0) tr=max(tr,trailOf(r.x,front,WL-q*WH0)); o.E=vec4(tr,s.y01,ch,dq); n=s.n;
		float ltip=s.lip*smoothstep(0.52,0.78,s.b)*(1.0-smoothstep(0.92,1.0,s.b))*exp(-dq*dq*18.0),lf=max(s.foam*smoothstep(0.9,1.02,s.b),dq<-0.03?0.55*s.lip*smoothstep(0.56,0.80,s.b)*smoothstep(0.03,0.12,-dq):0.0); if(ltip>0.01||lf>0.01){ float h1=gnoise(vec2(r.x*0.16,B.y+g_time.x*0.10)),h2=gnoise(vec2(r.x*0.41+5.0,B.y+g_time.x*0.17)); o.pos+=vec3(0.0,0.6,0.8)*ltip*(h1*0.55+h2*0.16); o.pos.y+=lf*lumpAt(r); }
		{ float rim=smoothstep(0.88,1.0,s.y01)*smoothstep(0.26,0.40,s.b)*(1.0-smoothstep(0.62,0.80,s.b))*smoothstep(3.0,7.0,s.H); if(rim>0.0&&distance(o.pos,cam)<160.0){ float h1=gnoise(vec2(r.x*0.38,B.y+g_time.x*0.22)),h2=gnoise(vec2(r.x*1.15+7.0,B.y+g_time.x*0.45)),h3=(1.0-smoothstep(18.0,45.0,distance(r,cam.xz)))*gnoise(vec2(r.x*2.9+3.0,B.y+g_time.x*0.8)); o.pos+=vec3(0.0,1.0,0.7)*rim*(h1*0.20+h2*0.11+h3*0.06); } }          // the wind and small waves make the crest uneven: never a ruled line
		if(man.w>0.0){ float md=distance(o.pos.xz,man.xz); if(md<2.5) o.pos.y-=man.w*max(o.pos.y-(man.y+0.02),0.0)*step(o.pos.y,man.y+1.6)*smoothstep(2.2,0.6,md); }                     // the tip is never one straight line; foam on a broken wave has height tx=normalize(s.tx); tz=normalize(s.tz); ch*=1.0-skirt;
	}
	o.ht=0.0; o.ps=vec2(0.0); float d=distance(o.pos,cam); if(d<1100.0){                                        // wind waves, rings and wake on top of the big shape
		vec3 k=vec3(1.0-smoothstep(500.0,1100.0,d),1.0-smoothstep(30.0,90.0,d),1.0-smoothstep(9.0,20.0,d))*ch, a=seaDisp(r,sp,k); float m=hullAt(r); vec2 q=r-g_hull.xy; a=mix(a,vec3(0.0,g_hull2.x+dot(q,g_hull2.yz),0.0),m);
		if(d<60.0){ a.y+=rippleAt(r).x; vec2 wq=(r-wake_rect.xy)*wake_rect.z+0.5; if(all(lessThan(abs(wq-0.5),vec2(0.48)))) a.y+=textureLod(wake_buf,wq,0.0).z*(1.0-m); }
		o.ht=a.y; vec3 u=normalize(mix(vec3(0.0,1.0,0.0),n,smoothstep(0.8,0.35,n.y))); o.pos+=u*a.y+tx*a.x+tz*a.z; vec3 bq=o.pos-bd_p.xyz; if(bd_p.w>0.0&&dot(bq,bq)<18.0) { vec3 bf=boardField(bq,boardG(bq)); o.pos+=u*bd_p.w*bf.x; o.ps=vec2(0.0); vec3 w=cross(bd_n.xyz,bd_s); float pr=pressAt(o.pos-bd_p.xyz,w); if(pr>0.0){ const float e=0.03; o.ps=(vec2(pressAt(o.pos-bd_p.xyz+tx*e,w),pressAt(o.pos-bd_p.xyz+tz*e,w))-pr)/e; o.pos-=w*pr; } /* one direction for all points: on a hollow face the local normals point at each other and would throw the wall onto the deck */ } }       
	return o;
}
void vertex(){
	vec3 cam=CAMERA_POSITION_WORLD; Sf o; vec2 r; vCell=0.0;
#ifdef NEAR
	r=near_rect.xy+VERTEX.xz; int w=waveCell(r),fr=-1; vCell=float(w); if(w>=0) for(int i=0;i<NWAVES;i++) if(abs(waveA(i).x-waveA(w).x-WL)<1.0) fr=i;
	o=surf(r,w,fr,1.0,0.0,max(UV.x,UV.y),cam,0.0);
#else
	/* data of the patch: x0, size, wave (<0 = open sea), height scale | wave in front (or edge wave), distance of the next row set, z distance, z distance at which this patch size ends */
	mat4 M=MODEL_MATRIX; float x0=M[0][0],size=M[1][0],wv=M[2][0],hs=M[3][0],fr=M[0][1],D=M[1][1],zd=M[2][1],ms=M[3][1]; float x=x0+VERTEX.x*size,dx=abs(x-cam.x);
	float mx=smoothstep(1.55*size,1.95*size,dx); if(wv>=0.0) mx=max(mx,smoothstep(ms*0.8,ms,zd)); x-=UV.y*mx*size/32.0;
	float sx=size/32.0*(1.0+mx);
	if(wv<0.0){ float s=wv>-1.5?-1.0:1.0,d=3.0*(exp(VERTEX.y*8.1)-1.0)-0.04; r=vec2(x,waveA(int(fr+0.5)).x+waveBend(x)+s*(WL*0.5+d)); o=surf(r,-1,-1,1.0,0.0,max(sx,d*0.14+0.45),cam,0.0); }
	else { float my=smoothstep(D*0.72,D*0.96,length(vec2(dx,zd))),u=mix(VERTEX.y,VERTEX.z,my),sk=u<=0.0?-1.0:u>=1.0?1.0:0.0; int w=int(wv+0.5); r=vec2(x,waveA(w).x+waveBend(x)+(u-0.5)*WL+sk*0.6); o=surf(r,w,int(fr),hs,abs(sk),max(sx,UV.x*(1.0+my)),cam,u>0.3730669?1.0:-1.0); }
#endif
	vPS=o.ps; vRest=r; vPos=o.pos; vT=o.T; vA=o.A; vB=o.B; vE=o.E; vHt=o.ht;
	VERTEX=(VIEW_MATRIX*vec4(vPos,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0);
}

float sat(float x){ return clamp(x,0.0,1.0); }
#ifdef GIANT
/* way through the water from the surface to the giant in this direction, m. -1 = it is not there */
float giWay(vec2 uv,mat4 ip,mat4 iv,vec3 cam,float ds){ if(any(lessThan(uv,vec2(0.0)))||any(greaterThan(uv,vec2(1.0)))) return -2.0; float z=textureLod(depth_tex,uv,0.0).r; if(z<=1e-6) return -1.0; vec4 p=ip*vec4(uv*2.0-1.0,z,1.0); vec3 w=(iv*vec4(p.xyz/p.w,1.0)).xyz; { vec3 rd=normalize(w-cam),bc=body.xyz+vec3(0.0,0.7,0.0)-cam; if(length(bc-rd*dot(bc,rd))<1.7){ vec2 px=2.5/vec2(textureSize(depth_tex,0)); if(textureLod(depth_tex,uv+px,0.0).r<=1e-6||textureLod(depth_tex,uv-px,0.0).r<=1e-6||textureLod(depth_tex,uv+vec2(px.x,-px.y),0.0).r<=1e-6||textureLod(depth_tex,uv+vec2(-px.x,px.y),0.0).r<=1e-6) return -1.0; } }          /* at the outline of the surfer the depth is a mix of him and nothing */ 
	float d=distance(w,cam)-ds; if(d<-0.02||distance(w,body.xyz+vec3(0.0,0.5,0.0))<2.7) return -2.0; return distance(w,gi_c.xyz)>gi_c.w?-1.0:max(d,0.001); }          // -2 = something stands in front of the water: unknown
#endif
/* light inside foam bounces so often that it loses its colour: cool grey-white, never violet */
vec3 shade(vec3 a){ return mix(a,dot(a,vec3(0.2126,0.7152,0.0722))*vec3(1.30,1.56,1.70),0.88); }
/* foam_a in a frame p with its pixel steps gx, gy: may be used inside a branch */
vec4 tg(vec2 p,vec2 gx,vec2 gy,vec2 T,vec2 o){ return textureGrad(foam_a,p/T+o,gx/T,gy/T); }
vec3 skyAt(vec3 d,float lod){ vec2 uv=vec2(atan(d.x,-d.z)*0.15915494+sky_info.y,acos(clamp(d.y,-1.0,1.0))*0.31830989); return (sky_mix>0.0?mix(textureLod(sky_tex,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb,textureLod(sky_tex_b,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb,sky_mix):textureLod(sky_tex,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb); }
vec3 ambAt(vec3 n){ vec3 q=n*n; return (n.x>0.0?amb[0]:amb[1])*q.x+(n.y>0.0?amb[2]:amb[3])*q.y+(n.z>0.0?amb[4]:amb[5])*q.z; }
/* Small detail lives in rest coordinates, but the wave squeezes and stretches the water. ka, kb = two power-of-two scales that undo it, kf = blend between them */
struct Fr { vec2 gx,gy; float ka,kb,kf; };
vec2 rot(vec2 r,vec2 c,float k,float T){ return vec2(c.x*r.x+c.y*r.y*k,c.x*r.y*k-c.y*r.x)/T; }
vec4 smp(sampler2D m,Fr f,vec2 r,float T,vec2 c,vec2 mv){ vec4 a=textureGrad(m,rot(r,c,f.ka,T)+mv,rot(f.gx,c,f.ka,T),rot(f.gy,c,f.ka,T)); return f.kf>0.0?mix(a,textureGrad(m,rot(r,c,f.kb,T)+mv,rot(f.gx,c,f.kb,T),rot(f.gy,c,f.kb,T)),f.kf):a; }
/* slopes of one tile of the sea, turned by the unit vector c, scale T. What a pixel cannot show goes to var (roughness) */
vec4 seaTile(Fr f,int i,vec2 r,float T,vec2 c,float k){ float l=SL[i]*T; return textureGrad(g_sea_slope,vec3(rot(r,c,k,l)+SH,float(i)),rot(f.gx,c,k,l),rot(f.gy,c,k,l)); }
vec2 seaSlope(Fr f,int i,vec2 r,float T,vec2 c,float amp,bool scaled,inout float var,out float cap){ vec4 v=seaTile(f,i,r,T,c,scaled?f.ka:1.0); if(scaled&&f.kf>0.0) v=mix(v,seaTile(f,i,r,T,c,f.kb),f.kf); cap=v.w; var+=amp*amp*max(v.z-dot(v.xy,v.xy),0.0); return amp*vec2(c.x*v.x-c.y*v.y,c.y*v.x+c.x*v.y); }

#ifdef FLAT
void fragment(){ ALBEDO=vec3(0.0); EMISSION=vec3(0.0,0.1,0.1)+0.01*vPos.y; sA=vec3(0.0); sB=vec3(0.0); ALPHA=1.0; }
#else
void fragment(){
	vec3 V=CAMERA_POSITION_WORLD-vPos; float dist=length(V); V/=dist; vec3 L=g_sun_dir.xyz; float t=g_time.x; vec2 r=vRest,dx=dFdx(r),dy=dFdy(r),r0=r;
#ifndef NEAR
	if(near_rect.z>0.0&&all(lessThan(abs(r0-near_rect.xy),vec2(near_rect.z-0.35)))) discard;
#endif
	float b=vA.x,H=vA.y,q=vA.w,lip=vB.x,path=max(vB.z,0.0),sky=vB.w,y01=vE.y; bool open=vE.w>8.0||abs(fract(vCell+0.5)-0.5)>1e-3; float ch=vE.z; if(open) ch=1.0;
	// ---- lip: on both sides of the falling sheet the water runs to the tip. ld = metres from the tip
	float ld=open?99.0:abs(vE.w)*WH0; vec2 sh0=vec2(vPos.x,open?0.0:(vPos.y-1.6*(vPos.z-r.y+q*WH0))*0.55),sc_=sh0+vec2(0.0,mod(t*3.4,1060.0)),shx=dFdx(sh0),shy=dFdy(sh0);          // sc_ = metres on the falling sheet: along the crest, and down to the tip on both sides. Rest coordinates are stretched up to 16 times there. The pattern runs with the water
	float under_s=step(0.0,vE.w),thrown=smoothstep(0.45,0.6,b)*lip,onS=open?0.0:max(smoothstep(0.08,0.42,lip)*smoothstep(0.42,0.50,b)*(1.0-smoothstep(0.93,1.0,b)),smoothstep(0.88,0.95,b)*(1.0-smoothstep(1.10,1.30,b))*smoothstep(-2.6,-2.0,q)*smoothstep(0.75,0.25,q));
	float cut=open?0.0:lip*smoothstep(0.57,0.74,b)*(1.0-smoothstep(0.9,1.0,b))*smoothstep(0.06,-0.06,V.y),hole=1.0,alpha=1.0;                                        // the sheet gets thin toward the tip: first holes, then strings of water, then nothing
	if(cut>0.0&&ld<4.5){ float big=tg(sc_,shx,shy,vec2(17.0,13.0),vec2(0.7)).b,x=sc_.x+0.35*gnoise(sc_*vec2(0.45,0.30))+0.16*gnoise(sc_*vec2(1.7,0.9)),v=0.26*big+0.34*(0.5+0.62*gnoise(vec2(x*0.95,sc_.y*0.13)))+0.22*(0.5+0.62*gnoise(vec2(x*2.7+4.0,sc_.y*0.26)))+0.18*tg(vec2(x,sc_.y),shx,shy,vec2(2.1,5.3),vec2(0.3)).r,RR=cut*mix(2.1,2.4,under_s)*(0.45+0.9*big); hole=max(v,0.17)-0.93*pow(clamp(1.0-ld/max(RR,0.05),0.0,1.0),1.9); }             // long fingers, few holes
	{ float hw=max(fwidth(hole),1e-4); if(cut>0.0){ if(hole<0.0) discard; } }
	float rimE=cut>0.0?1.0-smoothstep(0.0,0.13,hole):0.0; vec2 rimG=vec2(dFdx(hole),dFdy(hole)); vec3 rimN=rimE>0.0?(INV_VIEW_MATRIX*vec4(normalize(vec3(-rimG.x,rimG.y,1e-5)),0.0)).xyz*rimE*rimE:vec3(0.0);
	// ---- frame of the surface
	vec3 X=vec3(1.0,vT.xy),Tz=vec3(0.0,vT.zw),N0=normalize(cross(Tz,X)); X=normalize(X-N0*dot(X,N0)); vec3 Z=cross(X,N0); bool below=dot(N0,V)<-0.02||(under>0.5&&dist>25.0); if(fallen>0.0&&!open&&under<0.5&&dot(N0,V)<0.0&&dist+7.0*(textureLod(foam_a,vPos.xz/5.3+vPos.y/7.0,1.5).r-0.5)<13.0*fallen) discard;          /* a fall: the camera passes through the sheet of the lip. The inner side of it, seen from very near, would cover the picture */
	bool inside=!open&&lip>0.3&&below,backS=false,turned=false; if(below&&!inside&&!open&&b>0.9&&under<0.5){ N0=-N0; below=false; } if(under<0.5&&below&&(!inside||b<0.68||(b<0.90&&ld<5.0))){ backS=!open&&lip>0.3; turned=b<0.68; N0=-N0; below=false; inside=false; }        // near the tip we look through holes at the back of the inner sheet: the same thin water, lit from the other side
	Fr f; { float k=clamp(log2(max(length(Tz),1e-3)),-2.0,4.0),fk=floor(k); f.ka=exp2(fk); f.kb=2.0*f.ka; f.kf=smoothstep(0.2,0.8,k-fk); if(f.kf>=1.0){ f.ka=f.kb; f.kf=0.0; } } f.gx=dx; f.gy=dy;
	float fp=sqrt(max(dot(dx,dx),dot(dy,dy))),face=smoothstep(0.06,0.4,y01)*smoothstep(-1.35,-1.1,q)*(1.0-smoothstep(0.95,1.1,b)),top=lip*smoothstep(-1.12,-1.25,q);
	// ---- small waves
	float var=0.00012,c0,c1,c2; vec4 bl=texture(foam_a,r/71.0,3.0),bw=texture(foam_a,vec2(r.x*0.83+r.y*0.56,r.y*0.83-r.x*0.56)/137.0+0.3,3.0);
	float gust=0.40+1.15*mix(bw.b,bl.b,0.4),calm=1.0-face*0.15-lip*0.45,stretch=clamp(length(Tz),0.6,3.0); { float k=vT.x*Z.y+vT.y*Z.z; calm/=1.0+1.6*k*k*(1.0-ch*0.4); }      // gusts: rough and smooth fields of 30 to 100 m. Sheared water shows less detail
	float hull=hullAt(r0),lf=low_sun*(1.0-face*(open?0.0:max(smoothstep(4.0,6.5,H),smoothstep(0.20,0.36,b))))*(1.0-max(lip,onS)*smoothstep(-3.2,-1.9,q)); vec2 s=seaSlope(f,0,r,1.0,vec2(1.0,0.0),mix(ch,1.0,0.36),false,var,c0),s1=seaSlope(f,1,r,1.0,vec2(1.0,0.0),mix(ch,1.0,0.75)*mix(1.0,gust,0.6)*1.1,false,var,c1);
	float far=smoothstep(detail>2?60.0:110.0,260.0,dist)*float(detail>1); if(far>0.0){ float cc; vec2 sr=seaSlope(f,0,r+31.0,0.77,vec2(0.8,0.6),mix(ch,1.0,0.36),false,var,cc); float w=smoothstep(0.42,0.58,bw.b); s=mix(s,mix(s,sr,w),far); c0=mix(c0,cc,w*far); }     // from far a second, turned copy hides the repeat of the tile
	s1*=1.0+0.45*lf; s=s+s1; s.y/=stretch; s*=1.0-hull;
	vec2 sS=s;
	float fi_=1.0-0.70*lf*smoothstep(4.0,16.0,dist);          /* near him the fine ripples stay: there the path of the sun breaks into sparkles */ { gust*=fi_; float a=calm*gust*1.25,ds=dist*(1.0+0.9*lf),w=detail>2?smoothstep(260.0,180.0,ds):smoothstep(170.0,110.0,ds); if(w>0.0) s+=seaSlope(f,2,r,1.0,vec2(1.0,0.0),a*w,true,var,c2); var+=0.0055*a*a*(1.0-w*w);                // far away these waves are only roughness
		a=calm*gust*1.05; w=(detail>2?smoothstep(70.0,45.0,ds):smoothstep(42.0,26.0,ds))*float(detail>0); if(w>0.0) s+=seaSlope(f,3,r,1.0,vec2(0.94,0.34),a*w,true,var,c2); var+=0.0046*a*a*(1.0-w*w); }
	float fr=detail>2?10.0:5.0; if(dist<fr&&detail>1){ float a=0.62*calm*gust*smoothstep(fr,fr*0.35,dist); s+=seaSlope(f,3,r+0.7,0.33,vec2(0.6,-0.8),a,true,var,c2); }                       // the finest wind ripples, 7 mm to 3 cm
	if(!open&&vB.y>0.05&&b>0.9){ const float e=0.35; float lf=vB.y*smoothstep(0.9,1.02,b)*(1.0-0.6*smoothstep(80.0,200.0,dist)); s+=lf*vec2(lumpAt(r+vec2(e,0.0))-lumpAt(r-vec2(e,0.0)),(lumpAt(r+vec2(0.0,e))-lumpAt(r-vec2(0.0,e)))/stretch)/(2.0*e); }
	vec2 sF=s-sS;
	vec4 rip=rippleAt(r0); s+=rip.yz*vec2(1.0,1.0/stretch); s+=g_hull2.yz*hull;
	// foam fields around the rider
	vec2 fq=(r0-foam_rect.xy)*foam_rect.z+0.5,fe=smoothstep(vec2(0.5),vec2(0.45),abs(fq-0.5)); vec2 fb=textureLod(foam_buf,fq,0.0).xy*fe.x*fe.y; vec4 wk=vec4(0.0); vec2 wq=(r0-wake_rect.xy)*wake_rect.z+0.5,we=smoothstep(vec2(0.5),vec2(0.45),abs(wq-0.5));
	if(we.x*we.y>0.0){ wk=textureLod(wake_buf,wq,0.0)*we.x*we.y; vec2 e=vec2(1.0/1024.0,0.0); if(wk.y>0.0) s+=vec2(textureLod(wake_buf,wq+e,0.0).z-textureLod(wake_buf,wq-e,0.0).z,(textureLod(wake_buf,wq+e.yx,0.0).z-textureLod(wake_buf,wq-e.yx,0.0).z)/stretch)*(1024.0*wake_rect.z*0.5)*we.x*we.y*(1.0-hull); }
	float bdf=0.0,bdo=0.0; { vec3 bq=vPos-bd_p.xyz; if(bd_p.w>0.0&&dot(bq,bq)<9.0){ float g=boardG(bq); vec3 b0=boardField(bq,g); const float e=0.012; s+=bd_p.w*vec2(boardField(bq+X*e,g).x-b0.x,boardField(bq+Z*e,g).x-b0.x)/e*0.9; bdf=b0.y*bd_p.w; bdo=bd_p.w*exp(-max(b0.z,0.0)*16.0)*smoothstep(1.1,0.85,abs(dot(bq,bd_n.xyz))); } }
	s-=vPS; float flow=0.5; float fln=detail>0&&!open?face*smoothstep(0.10,0.30,b)*smoothstep(95.0,45.0,dist)*(1.0-hull)*(1.0-0.75*lip):0.0; if(fln>0.0){ float hol=smoothstep(0.24,0.36,b)*(1.0-smoothstep(0.60,0.74,b)); fln*=(1.0-0.6*lf)*mix(0.36,1.0,smoothstep(0.44,0.60,b))*(0.30+1.0*smoothstep(0.25,0.80,bl.b*0.55+bw.b*0.45))*mix(1.0,0.30,smoothstep(1.4,2.8,length(Tz))); const float e=0.05; vec2 rf=vec2(r.x+0.7*gnoise(r*vec2(0.10,0.07))+0.12*gnoise(r*vec2(0.9,0.6)),r.y); vec2 q1=vec2(5.3,9.7),q2=vec2(2.3,4.1); float a0=tg(rf,dx,dy,q1,vec2(0.0)).a,a1=tg(rf+vec2(e,0.0),dx,dy,q1,vec2(0.0)).a,b0=0.5,b1=0.5; if(dist<(detail>2?95.0:28.0)){ float w=detail>2?1.0:smoothstep(28.0,18.0,dist); b0=mix(0.5,tg(rf,dx,dy,q2,vec2(0.4)).a,w); b1=mix(0.5,tg(rf+vec2(e*0.5,0.0),dx,dy,q2,vec2(0.4)).a,w); } s.x+=fln*((a1-a0)*0.034*(1.0-0.66*hol)/e+(b1-b0)*0.012*(1.0-0.48*hol)/(e*0.5)); flow=mix(0.5,a0*0.55+b0*0.45,fln); }          // the water is pulled up the face: fine lines along the flow
	vec3 n=normalize(N0-X*s.x-Z*s.y+rimN*1.5); if(below){ n=-n; }
	vec3 nS=normalize(N0-X*(s.x-sF.x*0.88)-Z*(s.y-sF.y*0.88)); if(below) nS=-nS;          // without the fine ripples: big things in the mirror stay smooth and steady
	{ vec3 a=dFdx(n),c=dFdy(n); var+=min(0.35*(dot(a,a)+dot(c,c)),0.05); }                                     // what changes between pixels is roughness: no fireflies
	float nv=dot(n,V),nv1=0.5*(nv+sqrt(nv*nv+0.024)); n=normalize(n+V*(nv1-nv)); nv=min(nv1,1.0); float sig=sqrt(var);  // smooth limit: no facets that face away
	if(vE.w<0.0) path=mix(path,2.6*smoothstep(0.12,-0.75,dot(N0,L)),smoothstep(0.0,0.5,lip)); else path=mix(path,min(path,0.40+0.13*ld),lip*0.9);      // the falling sheet is thin: light runs through the roof of the tube
	if(turned) path=min(path,0.6);                      // the back of the thin sheet, seen from the air: the same light runs through it
	// ---- light from inside the water
	vec3 Au=amb[2]; float mot=clamp(-s.y*1.5-s.x*0.5,-0.55,0.75); vec3 thru=exp(-water_sig*max(path*(1.0+0.30*mot)+1.25*mot*min(path,1.0),0.0)); float pn=max(path+2.4*(bl.b-0.5)*smoothstep(0.0,2.0,path),0.0),direct=mix(exp(-path*0.75),exp(-pn*pn*0.085),smoothstep(0.55,0.85,N0.y)),ndl=dot(n,L),ndl0=dot(N0,L);
	vec3 wsun=mix(water_sun,vec3(min(water_sun.r,water_sun.g*1.1),water_sun.gb),inside?1.0:smoothstep(0.92,1.06,b));          // the gold of a low sun is only for the thin crest: churned water keeps its cool colour
	float back=turned?0.85:smoothstep(0.30,-0.30,ndl0+0.25*(ndl-ndl0)),ph=0.42+1.4*pow(sat(dot(-V,normalize(L+n*0.45))),4.0),aniso=1.0+1.2*mot+1.5*(n.y-N0.y);
	vec3 body_a=Au*water_sky*mix(vec3(0.012,0.028,0.042),vec3(0.019,0.047,0.062),sky), body_s=water_flat*vec3(0.0006,0.0075,0.0092)*3.6*(1.0-direct)*smoothstep(0.35,0.8,N0.y), body_d=vec3(0.0); float farW=1.0-0.68*smoothstep(90.0,420.0,dist); const float K=3.6; { float sgx=sign(dFdx(vA.z)*dx.x+dFdy(vA.z)*dy.x); body_a*=(0.72+0.56*flow)*(detail>0&&!open?clamp(1.0+(1.0-sky)*5.2*dot(n-N0,vec3(sgx*0.80,0.45,0.35)),mix(0.40,0.74,smoothstep(0.24,0.36,b)*(1.0-smoothstep(0.60,0.74,b))),2.6):1.0); }
	body_s+=K*wsun*(thru*vec3(0.012,0.092,0.106)+exp(-1.5*(path+0.25))*vec3(0.045,0.135,0.095)*(0.35+ph))*ph*back*max(aniso,0.5)*(1.0-0.25*top)*(0.92+0.16*flow)*farW*(1.0-lf*mix(0.80,0.55,smoothstep(60.0,500.0,dist))); body_s+=K*wsun*vec3(0.010,0.052,0.048)*thrown*exp(-ld*1.6)*(1.0-smoothstep(0.9,1.0,b));
	body_d+=K*water_flat*direct*max(ndl0+1.5*(ndl-ndl0),0.0)*(vec3(0.0026,0.021,0.031)*(0.62+0.42*bl.b+0.38*bw.b)*(1.0+0.3*mot)+top*vec3(0.021,0.076,0.062));
	{ float to=pow(sat(dot(-V,normalize(L*vec3(1.0,0.25,1.0)))),3.0),thin=smoothstep(0.02,0.55,vHt+0.10)*(0.35+0.65*smoothstep(0.0,0.35,length(s))); body_s+=K*water_flat*vec3(0.005,0.040,0.037)*thin*(to*1.2+0.12)*(1.0-face)*exp(-path); }     // small crests with the sun behind them
	{ float rl=1.0+face*smoothstep(0.62,0.80,N0.y)*(1.0-smoothstep(0.30,0.36,b))*clamp(dot(s1,vec2(0.7,-1.8)),-0.13,0.15); body_s*=rl; body_d*=rl; body_a*=rl; }          // only on the flat part of a young wave: soft, long changes of the light
	// ---- how much foam
	const vec2 r1=vec2(1.0,0.0),r2=vec2(0.93,0.36); float lodW=sat(log2(max(fp,1e-4)*7.0)*0.25),up=smoothstep(0.10,1.0,y01),fst=face*smoothstep(0.12,0.32,b),tall=smoothstep(4.0,8.0,H)*(1.0-smoothstep(0.6,0.8,b)),rimY=open?0.0:smoothstep(0.945,1.0,y01)*tall;
	float roll=smoothstep(0.90,1.0,b)*(1.0-0.62*smoothstep(1.25,1.9,b))*smoothstep(1.55,0.75,q)*smoothstep(-1.6,-0.2,q),fbuf=max(smoothstep(0.55,1.0,fb.y)*0.56,smoothstep(0.06,0.90,fb.x)),caps=max(sat(c0*0.8+c1*0.35)*ch*(1.0-hull)*(0.35+0.6*bw.b)*0.75,rip.w*0.80);
	vec4 l1=vec4(0.5),l2=vec4(0.5); Fr fS; fS.gx=shx; fS.gy=shy; fS.ka=0.62; fS.kb=1.24; fS.kf=0.0; bool sheetF=onS+0.25*(bl.b-0.5)>0.5; float lace=0.5,cov=max(max(fbuf,caps),bdf*0.93),trail=0.0; bool foamy=!open&&(lip>0.003||fst>0.003||vE.x>0.003||vB.y>0.003||roll>0.003||rimY>0.003)||cov>0.003||wk.x>0.003;
	if(foamy){
		if(onS<0.99){ l1=smp(foam_a,f,r,5.3,r1,vec2(0.0)); l2=smp(foam_a,f,r,1.87,r2,vec2(0.37)); } if(onS>0.0){ l1=mix(l1,smp(foam_a,fS,sc_,5.3,r1,vec2(0.0)),onS); l2=mix(l2,smp(foam_a,fS,sc_,1.87,r2,vec2(0.37)),onS); } lace=l1.r*0.60+l2.r*0.40; float lacy=0.16*(l1.b-0.5)+0.10*(l1.r-0.5);
		if(fst>0.003){ float wx=1.4*gnoise(r*vec2(0.11,0.16))+(detail<1?0.0:0.42*gnoise(r*vec2(0.42,0.60)+7.0)); vec2 rs=vec2(r.x+wx,r.y); float lane=tg(rs,dx*5.0,dy*5.0,vec2(47.0,71.0),vec2(0.0)).a,thr=tg(rs,dx*2.0,dy*2.0,vec2(14.0,37.0),vec2(0.4)).a,den=smoothstep(0.25,0.80,bw.b*0.6+bl.b*0.4);      // foam pulled up the face: soft lanes of lace, dense here and thin there, with loose threads between them
			cov=max(cov,fst*(mix(0.22,0.80,den)*smoothstep(mix(0.72,0.36,up),mix(1.10,0.98,up),lane*0.72+thr*0.28+0.12*(l1.b-0.5))+0.13*up*smoothstep(0.55,1.0,thr))); }
		if(lip>0.003){ float cT=0.24+0.38*smoothstep(0.66,0.92,b)+1.25*exp(-ld*0.55)*smoothstep(0.47,0.58,b),cU=max(0.05+0.95*exp(-ld*mix(1.1,2.8,smoothstep(0.62,0.74,b))),0.92*smoothstep(-0.04,0.10,V.y)*smoothstep(0.44,0.54,b)*smoothstep(7.0,4.0,ld)); cov=max(cov,lip*smoothstep(0.42,0.58,b)*mix(cT,cU,under_s));
			if(under_s>0.5) body_s*=1.0-0.50*lip*smoothstep(1.0-cT-0.10,1.0-cT+0.35,lace); }                                              // seen from inside the tube: the foam on top of the roof is a pattern of shadows
		if(vE.x>0.003){ trail=vE.x*smoothstep(0.57+0.15*lf,0.82+0.10*lf,bl.b*0.26+bw.b*0.28+tg(r,dx,dy,vec2(37.0,23.0),vec2(0.0)).b*0.46+lacy); cov=max(cov,trail*0.58*(1.0-0.25*lf)); }
		if(vB.y>0.003){ float sheet=smoothstep(0.22+0.22*lf*smoothstep(-0.9,-2.0,q),0.74+0.16*lf*smoothstep(-0.9,-2.0,q),bl.b*0.45+tg(r,dx*30.0+vec2(0.6,0.0),dy*30.0+vec2(0.0,0.6),vec2(29.0),vec2(0.2)).b*0.55+lacy); cov=max(cov,vB.y*mix(1.0,0.30*(1.0-0.9*lf*smoothstep(-0.9,-2.0,q))+0.70*sheet,smoothstep(-0.4,-1.3,q))); }
		cov=max(cov,roll*(0.40+0.52*smoothstep(0.15,0.75,bl.b*0.6+bw.b*0.4+lacy)));
		if(rimY>0.003){ float tear=smp(foam_a,f,r,4.7,r1,vec2(t*0.02,0.0)).r*0.6+l2.r*0.4; cov=max(cov,rimY*smoothstep(0.50-0.34*rimY,0.92-0.34*rimY,tear+0.22*bw.b)*0.95); }          // the wind tears the thin top into broken foam
	}
	const vec2 r3=vec2(0.60,0.80); vec4 bb=vec4(0.5,0.5,0.8,0.5); float nearB=foamy&&detail>0?smoothstep(detail>1?17.0:11.0,4.0,dist):0.0,netN=foamy&&detail>1?smoothstep(detail>1?48.0:30.0,12.0,dist):0.0,l3=0.5; Fr fF=f; vec2 rF=r; if(sheetF){ fF=fS; rF=sc_; }
	if(nearB>0.0) bb=smp(foam_b,fF,rF,0.8,r3,vec2(0.0)); if(netN>0.0) l3=smp(foam_a,fF,rF,0.61,r3,vec2(0.11)).r;
	// foam has a thickness: thick white where it is pushed together, thin nets that tear open, single bubbles at the edge. th_ = 0 no foam, 1 = closed
	float wv=wk.x,c_=max(cov,min(wv*1.18,1.0))*(1.0-0.42*man.w*smoothstep(3.4,0.5,distance(vPos,man.xyz)+1.4*(l1.b-0.5))),grain=(l3-0.5)*0.46*netN+(bb.a-0.5)*0.16*nearB;
	float net=foamy?smoothstep(0.50,0.80,l2.r*mix(1.0,0.50,netN)+l3*0.50*netN)*smoothstep(0.05,0.40,c_)*(0.58+0.46*bl.b):0.0;                 // thin threads between the patches
	#define THICK(la) max(clamp(((la)+grain-1.0+c_*1.30)/0.72,0.0,1.4),net)*smoothstep(0.0,0.07,c_)
	float th_=mix(THICK(lace),c_*0.95,lodW),thS=th_; float sd=detail>1?70.0:22.0; if(foamy&&dist<sd&&detail>1&&c_<1.5){ float dl=mix(0.10,0.30,smoothstep(5.0,22.0,dist)); vec2 so=sheetF?vec2(L.x,L.y)*dl:L.xz*vec2(1.0,1.0/f.ka)*dl; float q1=smp(foam_a,fF,rF+so,5.3,r1,vec2(0.0)).r,q2=smp(foam_a,fF,rF+so,1.87,r2,vec2(0.37)).r; thS=mix(th_,mix(THICK(q1*0.60+q2*0.40),c_*0.95,lodW),smoothstep(sd,sd*0.6,dist)); }      // the foam between this place and the sun: higher foam throws a shadow on lower foam and into the water
	float fo=1.0-exp(-th_*th_*1.9-th_*0.40),foS=1.0-exp(-thS*2.0),wf=sat(wv*1.25);
	body_d*=1.0-0.55*foS*(1.0-fo); body_s*=1.0-0.22*foS*(1.0-fo); body_a*=1.0-0.18*foS*(1.0-fo);
	float aer=sat(max(max(fb.y*1.1,wk.y*0.8),max(vB.y,trail*0.8))*0.75+c_*0.45)*(0.10+1.25*smoothstep(0.18,0.85,l1.b*0.45+lace*0.40+l2.b*0.15)); aer*=1.0-0.70*lf*sat(1.0-2.0*max(fb.y,wk.y));          /* low sun: the old bubbles behind a wave must not colour the whole sea */ body_a+=shade(ambAt(vec3(0.0,1.0,0.0)))*vec3(0.050,0.130,0.115)*aer; body_d+=K*water_flat*direct*max(ndl0+0.25,0.0)*vec3(0.022,0.066,0.058)*aer; body_s+=K*wsun*vec3(0.006,0.024,0.021)*aer*back*(1.0-0.85*lf);    // air bubbles under the surface: milky, half clear water between the patches
	// ---- mirror of the sky
	float sv=clamp(sig,0.02,0.45),F=0.02+0.98*pow(1.0-nv,5.0*exp(-2.69*sv))/(1.0+22.7*pow(sv,1.5)); vec3 R=reflect(-V,n); float down=smoothstep(0.06,-0.30,R.y)*(1.0-smoothstep(0.0,0.35,N0.y*(below?-1.0:1.0))); R.y=abs(R.y)+sv*0.35+0.10*lf; R=normalize(R); vec3 refl=skyAt(R,log2(sky_info.x*(0.004+sv*0.20)));
	{ float zc=(q+0.05)*WH0,wfc=max(smoothstep(0.0,0.75,q),smoothstep(-1.12,-0.85,q)*smoothstep(0.98,0.80,y01)*smoothstep(1.1,0.95,b));                                                                       // water in front of a wave, and the face itself, mirror the wall and not the sky behind it
		if(!open&&wfc>0.0&&R.z<0.1){ float e=R.y/max(-R.z,0.02),w=max(H-vPos.y,0.0)/max(zc,1.0),k=sat(e/max(w,1e-3)); vec3 wall=Au*water_sky*vec3(0.012,0.036,0.05)+g_sun_color.rgb*g_sun_color.w*water_sun*vec3(0.003,0.055,0.07)*k*k; refl=mix(refl,wall,wfc*smoothstep(0.10,-0.34,R.z)*smoothstep(2.2,0.4,e/max(w,1e-3))*smoothstep(0.12,0.3,H/WH0)); } }
	refl.r=mix(refl.r,min(refl.r,refl.g*0.86),red_cap*smoothstep(0.35,-0.15,dot(normalize(R.xz+1e-5),normalize(L.xz))));                                  // away from the sun the mean of warm clouds and blue sky would be violet
	if(lf>0.0){ vec3 co=Au*water_sky*vec3(0.72,1.12,0.88); const vec3 LU=vec3(0.2126,0.7152,0.0722); float az=dot(normalize(R.xz+1e-5),normalize(L.xz)); refl=mix(refl,co*(dot(refl,LU)/max(dot(co,LU),1e-4))*0.80,lf*mix(0.62,0.18,smoothstep(50.0,450.0,dist))*(1.0-0.75*smoothstep(0.90,0.995,az))); }          // low sun: warm light only in its path, the ripples beside it mirror the cool sky above
	refl=mix(refl,Au*water_sky*vec3(0.16,0.21,0.22),0.85*smoothstep(0.05,0.45,R.z)*smoothstep(0.30,0.10,R.y));                     // toward the shore stands dark land in the haze, not a bright horizon
	refl=mix(Au*water_sky*vec3(0.018,0.055,0.06),refl,mix(sky,1.0,0.12)*smoothstep(0.0,0.5,sky+0.2));
	{ float tb=open?0.0:smoothstep(0.56,0.70,b)*(1.0-smoothstep(0.88,0.98,b))*(1.0-0.7*sky)*float(detail>0); if(tb>0.0){ float sg=sign(dFdx(vA.z)*dx.x+dFdy(vA.z)*dy.x); vec3 Ro=reflect(-V,n); float op=smoothstep(0.30,0.96,Ro.x*sg*0.90+Ro.z*0.42); refl=mix(refl,mix(skyAt(vec3(sg*0.85,0.22,0.45),5.0),Au*water_sky*vec3(0.55,1.0,1.0),0.45)*1.10,op*tb); F=mix(F,max(F,0.042),tb*op); } }                   // in the tube every small wave mirrors the bright opening
	refl=mix(refl,Au*water_sky*vec3(0.030,0.105,0.115)+g_sun_color.rgb*g_sun_color.w*water_sun*vec3(0.002,0.030,0.030)*direct,down);
	// ---- glitter of the sun
	vec3 hv=normalize(L+V),spec=vec3(0.0); float nh=sat(dot(n,hv)); if(nh>0.80&&direct>0.01&&!below){
		vec3 ng=n; float vg=var; if(detail>0&&dist>3.0){                                              // single sparkles: the small waves again, sharper than a pixel. Each pixel shows one of its many mirrors
			vec2 h1=textureGrad(g_sea_slope,vec3(r/SL.y+SH,1.0),dx*0.25/SL.y,dy*0.25/SL.y).xy-textureGrad(g_sea_slope,vec3(r/SL.y+SH,1.0),dx/SL.y,dy/SL.y).xy; vec2 h2=textureGrad(g_sea_slope,vec3(r/SL.z+SH,2.0),dx*0.20/SL.z,dy*0.20/SL.z).xy-(dist<260.0?textureGrad(g_sea_slope,vec3(r/SL.z+SH,2.0),dx/SL.z,dy/SL.z).xy:vec2(0.0));
			vec2 h=(h1*1.1+h2*1.25*calm*gust/fi_)*ch*(1.0-hull); ng=normalize(n-X*h.x-Z*h.y); vg=max(var-0.8*dot(h,h),var*0.35); vg+=0.0035*lf*smoothstep(8.0,30.0,dist); }
		float a2=clamp(1.25*vg+0.0006,0.0006,1.0),nh2=sat(dot(ng,hv)),dd=nh2*nh2*(a2-1.0)+1.0,Dg=a2/(3.14159*dd*dd),nl=max(dot(ng,L),0.0),k2=sqrt(a2)*0.5,vis=0.25/max((nl*(1.0-k2)+k2)*(nv*(1.0-k2)+k2),0.02),Fs=0.02+0.98*pow(1.0-sat(dot(hv,V)),5.0),q0=Dg*vis*Fs*nl*3.14159;
		spec=vec3(min(0.30*q0+0.055*q0*q0/(1.0+0.05*q0),14.0))*direct*glitter*(1.0+0.6*lf*smoothstep(8.0,30.0,dist)); }                                  // the mean is lower than in nature and the sparkles stay bright: a picture can not show the real contrast of 1 to 1000
	// ---- what is under the surface: the scene behind it, seen through the water
	vec3 seen=vec3(0.0),seenT=vec3(0.0); float touch=0.0;
#ifndef NO_SCREEN
	if(!below&&dist<(detail>1?60.0:25.0)&&distance(vPos,body.xyz)<body.w*1.4){ vec2 uv=SCREEN_UV; vec3 nvw=(VIEW_MATRIX*vec4(mix(n,nS,0.8)-mix(N0,vec3(0.0,1.0,0.0),0.3),0.0)).xyz; vec4 p=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,textureLod(depth_tex,uv,0.0).r,1.0); float way0=(p.z/p.w-VERTEX.z)*-dist/max(-VERTEX.z,0.01);
		vec2 od=nvw.xy*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,-1.0)*min(1.0,5.0/dist)*0.11,u2=uv; float way=way0;                   // two steps: the shift depends on how deep the thing is that we see, so things at the surface do not tear
		for(int i=0;i<2;i++){ vec2 u3=clamp(uv+od*sat(min(way,way0+0.6)*0.9),vec2(0.001),vec2(0.999)); vec4 p2=INV_PROJECTION_MATRIX*vec4(u3*2.0-1.0,textureLod(depth_tex,u3,0.0).r,1.0); float w3=(p2.z/p2.w-VERTEX.z)*-dist/max(-VERTEX.z,0.01); if(w3>0.0){ way=w3; u2=u3; } else { way=way0; u2=uv; break; } }
		if(way0>0.0&&way<SEEN_MAX){ seenT=exp(-vec3(0.95,0.34,0.30)*way*1.35); seen=textureLod(screen_tex,u2,0.0).rgb; if(detail>0&&way>0.06){ vec2 br=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.0)*min(0.030*way/max(dist,0.5),0.012); vec3 sm=seen; for(int i=0;i<8;i++){ float a=float(i)*2.399963,q9=sqrt((float(i)+0.7)/8.0); vec2 u4=u2+br*q9*vec2(cos(a),sin(a)); sm+=textureLod(screen_tex,u4,0.0).rgb; } seen=mix(seen,sm/9.0,smoothstep(0.06,0.25,way)); } }          /* deep things lose their hard edges: water scatters the light on the way */ touch=way0>0.0?exp(-way0*30.0):0.0; }
#endif
	// ---- mirror image of the surfer
	if(mirror_on>0.0&&distance(vPos,body.xyz)<body.w){ vec2 off=(VIEW_MATRIX*vec4(nS-N0,0.0)).xy*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,-1.0)*0.24*min(1.0,6.0/dist); vec2 mu=SCREEN_UV+off; mu.x=1.0-mu.x; vec4 mi=vec4(0.0); { vec2 bs=vec2(0.0035,0.021)*min(1.0,5.0/dist); float sw=0.0; for(int i=-3;i<=3;i++) for(int j=-1;j<=1;j+=2){ float y=float(i)/3.0,w=1.0-0.55*y*y; mi+=w*textureLod(mirror_tex,mu+bs*vec2(float(j)*(0.5+0.3*abs(y)),y+0.12*float(j)),0.0); sw+=w; } mi/=sw; }          /* small waves draw a mirror image long and soft */  vec2 bh=body.xz-CAMERA_POSITION_WORLD.xz; float behind=dot(vPos.xz-body.xz,normalize(bh+1e-5)); float e=mirror_on*smoothstep(body.w,body.w*0.65,distance(vPos,body.xyz))*smoothstep(0.30,-0.05,behind)*mi.a;            // the mirror camera also sees the legs under water: their image would lie on the water behind him
 refl=mix(refl,mi.rgb/max(mi.a,1e-3),e); spec*=1.0-0.85*e; }
#ifdef GIANT
	// ---- the giant inside the water
	{ vec3 oc=gi_c.xyz-vPos; float tca=dot(oc,-V),d2=dot(oc,oc)-tca*tca; if(gi_on>0.0&&!below&&d2<gi_c.w*gi_c.w&&tca>-gi_c.w){
		vec2 asp=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.0); vec3 cp=CAMERA_POSITION_WORLD; vec2 uv=SCREEN_UV+(VIEW_MATRIX*vec4(mix(n,nS,0.75)-N0,0.0)).xy*asp*vec2(1.0,-1.0)*0.085*min(1.0,9.0/dist);      // the waves of the surface bend the picture
		#define GW(u) giWay(u,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,cp,dist)
		float w0=GW(uv),m=0.0,way=0.0,kn=0.0,open_=0.0,shade_=0.0; vec3 gc=vec3(0.0); float br=clamp(0.026*max(w0>0.0?w0:8.0,0.6)/dist,0.0010,0.011),ne=0.0,stp=clamp(0.030/dist,0.0011,0.0040);                 // scattered light makes far parts soft
		{ vec3 oe=gi_eye.xyz-vPos; ne=gi_eye.w*smoothstep(2.6,0.7,length(oe-V*dot(oe,V))); br*=1.0-0.78*ne; }      /* the water in front of its eye is clear */
		vec2 q0=asp*br,p1=vec2(0.83,0.56)*q0,p2=vec2(-0.56,0.83)*q0; float a1=GW(uv+p1),a2=GW(uv+p2),a3=GW(uv-p1),a4=GW(uv-p2);
		if(w0>0.0){ m+=1.0; way+=w0; gc+=min(textureLod(screen_tex,uv,0.0).rgb,vec3(6.0)); } if(w0>-1.5) kn+=1.0;
		#define GT(w,u) if(w>-1.5) kn+=1.0; if(w>0.0){ m+=1.0; way+=w; gc+=min(textureLod(screen_tex,u,0.0).rgb,vec3(6.0)); }
		GT(a1,uv+p1) GT(a2,uv+p2) GT(a3,uv-p1) GT(a4,uv-p2)
		if(detail>1&&(ne<0.5||detail>2)&&m>0.0&&(m<5.0||detail>2||br>0.004)){ vec2 h1=vec2(0.10,0.50)*q0,h2=vec2(0.50,-0.10)*q0; float b1=GW(uv+h1),b2=GW(uv+h2),b3=GW(uv-h1),b4=GW(uv-h2); GT(b1,uv+h1) GT(b2,uv+h2) GT(b3,uv-h1) GT(b4,uv-h2) }       // more points where it is soft or at its edge
		if(m>0.0){ way/=m; gc/=m; } m/=max(kn,1.0);
		// toward the sun: a bright rim where the light passes the edge, and beams with shadow between them behind the body
		vec4 sp=PROJECTION_MATRIX*VIEW_MATRIX*vec4(L,0.0); vec2 su=(sp.xy/max(abs(sp.w),1e-3)*0.5*sign(sp.w)+0.5); su.y=1.0-su.y; vec2 sd=normalize((su-SCREEN_UV)/asp+1e-5)*asp*sign(sp.w);
		if(m>0.0){ float e6=GW(uv+sd*stp*6.0); if(m<1.0||(e6<0.0&&e6>-1.5)){ float ow=0.0; for(int i=1;i<=5;i++){ float w=GW(uv+sd*stp*float(i)),k9=1.0-float(i)*0.15; if(w>-1.5){ ow+=k9; if(w<0.0) open_+=k9; } } open_/=max(ow,1.0); open_=smoothstep(0.0,1.0,open_)*(0.35+0.65*smoothstep(0.15,0.75,bl.b*0.5+bw.b*0.5)); } }
		if(detail>0&&m<1.0){ const int ns=6; float sw=0.0; for(int i=1;i<=ns;i++){ float k8=float(i),w=1.0-k8*0.13; shade_+=w*(GW(uv+sd*0.030*k8)>0.0?1.0:0.0); sw+=w; } shade_/=max(sw,1.0); }
		m*=gi_on; shade_*=gi_on; float ext=0.026/gi_clear,hz=1.0-exp(-way*ext),beams=0.65+0.7*bl.a*bw.b*2.0; vec3 T=exp(-vec3(0.13,0.036,0.033)/gi_clear*way); T=mix(T,pow(T,vec3(0.35)),ne);
		vec3 veil=vec3(1.0-m*(1.0-hz)); body_s*=veil*(1.0-0.40*shade_*(1.0-m)*beams); body_a*=mix(veil,vec3(1.0),0.15); body_d*=mix(veil,vec3(1.0),0.10)*(1.0-0.30*shade_*(1.0-m));
		body_a+=m*gc*T*mix(vec3(0.62,0.95,0.96)*0.70,vec3(1.25),ne); { float mm=m*(1.0-0.22*face*(1.0-ne)); F*=1.0-0.80*mm; spec*=1.0-0.90*mm; refl*=1.0-0.35*mm; }          /* over its back the water is smooth and shows its shape instead of the sky */  float rim=m*open_; body_s+=K*water_sun*rim*T*vec3(0.017,0.058,0.050)*(0.35+back);
		if(w0>0.0&&w0<1.6){ vec2 fr=vPos.xz+vPos.y*0.7; float l=texture(foam_a,fr/3.1).r*0.6+texture(foam_a,fr/1.1).r*0.4; fo=max(fo,gi_on*smoothstep(1.6,0.0,w0)*smoothstep(0.30,0.75,l+0.5*smoothstep(0.8,0.0,w0))); } } }          // where it breaks the surface the water is white
#endif
	// ---- water = light from inside + mirror
	vec3 wa=mix(body_a,body_a*(1.0-seenT*0.85)+seen*seenT*0.92,1.0),ws=body_s*(1.0-seenT*0.7),wd=body_d*(1.0-seenT*0.7); wa=mix(wa,refl,F); ws=(ws+wd*0.55)*(1.0-F); wd=wd*0.45*(1.0-F)+spec;          // most light of clear water comes from below and from beside: a shadow is weak in it
	{ float thin=smoothstep(0.34,0.02,abs(dot(N0,V)))*smoothstep(0.86,0.99,y01)*tall*0.85; wa=mix(wa,Au*water_sky*vec3(0.07,0.13,0.10),thin); ws=mix(ws,K*water_sun*vec3(0.026,0.100,0.090)*(0.5+0.7*back),thin); wd*=1.0-thin; }     // thin water at the top edge
	if(rimE>0.0){ float gl=pow(sat(n.y*0.6+0.5),6.0),endW=smoothstep(0.045,0.0,hole)*0.75; wa=mix(wa,Au*water_sky*vec3(0.17,0.36,0.34),endW); ws=mix(ws,K*water_sun*vec3(0.020,0.060,0.054),endW); wd*=1.0-endW; wa+=(Au*water_sky*vec3(0.05,0.10,0.09)+skyAt(vec3(0.0,0.5,0.86),5.0)*0.30*gl)*rimE; ws+=K*water_sun*vec3(0.016,0.052,0.047)*rimE; }                                                   // the rim of a hole is a thin, rounded string of water: light gathers in it
	// ---- foam: a rough, thick film with bubbles, its own light, shadow and hollow places
	float fw=fo*0.97; vec3 fa=vec3(0.0),fs=vec3(0.0),fd=vec3(0.0);
	if(fw>0.003){
		vec4 n1=smp(foam_n,fF,rF,5.3,r1,vec2(0.0)),n2=smp(foam_n,fF,rF,1.87,r2,vec2(0.37)); vec2 e1=(n1.xy*2.0-1.0)*1.0,e2=(n2.xy*2.0-1.0)*1.1; e2=vec2(r2.x*e2.x-r2.y*e2.y,r2.y*e2.x+r2.x*e2.y); vec2 fs2=(e1+e2)*(1.0-lodW*0.7); fs2*=0.65+0.75*sat(th_); float occ=mix(n1.z*0.45+n2.z*0.55,0.5,lodW*0.8),selfS=sat((thS-th_)*0.9)*(1.0-0.6*lodW);
		if(nearB>0.0){ vec2 e3=(bb.xy*2.0-1.0)*1.35; fs2+=vec2(r3.x*e3.x-r3.y*e3.y,r3.y*e3.x+r3.x*e3.y)*nearB; }
		vec3 nf=normalize(N0-X*(s.x*1.0-fs2.x*0.62)-Z*(s.y*1.0-fs2.y*0.62)); float fl=dot(nf,L),wrap=max((fl+0.25)/1.25,0.0),bub=mix(0.12+1.72*occ,1.0,lodW*0.5); bub*=mix(1.0,(0.30+0.92*bb.b)*1.0,nearB); bub*=mix(0.80,1.10,sat(th_*0.9)); float bubS=1.0-0.74*selfS;
		vec3 thruF=exp(-path*vec3(1.1,0.62,0.52)); vec3 alb=vec3(0.80,0.82,0.815)*mix(vec3(0.66,0.80,0.80),vec3(1.0),sat(th_*1.05));
		fd=0.68*alb*wrap*thruF*bub*bubS*mix(1.0,direct,0.3); fs=alb*(K*mix(thru,vec3(0.55),lip)*mix(vec3(0.004,0.012,0.014),vec3(0.040,0.041,0.041),top)*back+0.10*thruF*(1.0-0.5*back)*mix(direct,1.0,0.25)); fa=alb*(shade(mix(ambAt(nf),amb[2],0.4))*mix(0.52,0.85,sky)+body_a*0.6)*bub*mix(1.0,bubS,0.45);
		if(nearB>0.0){ float g=pow(sat(dot(nf,hv)),70.0)*nearB; fd+=vec3(2.6*g)*direct; fa+=skyAt(normalize(reflect(-V,nf)*vec3(1.0,0.6,1.0)+vec3(0.0,0.45,0.0)),5.0)*0.05*nearB; fw*=1.0-nearB*0.55*smoothstep(0.62,0.40,bb.b)*(1.0-0.6*sat(th_)); }      // wet bubbles shine, and the big ones are clear
		float edge=smoothstep(0.0,0.5,fw); fa*=mix(vec3(0.62,0.80,0.84),vec3(1.0),edge); fd*=mix(vec3(0.58,0.80,0.82),vec3(1.0),edge); }          // wet edge: thin foam lets the water shine through
	{ float film=face*(1.0-sat(wf))*(1.0-lip)*(1.0-roll); fw*=1.0-film*mix(0.50,0.12,sat(th_)); fs+=film*body_s*0.80*(1.0-0.4*fw); }          // foam drawn up the face is a thin film: the glow of the wave comes through it
	if(backS){ fw*=0.62; fa*=vec3(0.42,0.60,0.60); fs*=vec3(0.45,0.80,0.76); fd*=0.35; }
	wa=mix(wa,fa*foam_tint,fw); ws=mix(ws,fs*foam_sun,fw); wd=mix(wd,fd*foam_sun,fw);
	wa*=1.0-0.45*bdo*(1.0-fw); wd*=1.0-0.35*bdo*(1.0-fw);                                                       // the hull takes the light of the sky from the water beside it
	if(touch>0.0){ float k=touch*0.5; wa=mix(wa,Au*0.30,k*0.35); wd=mix(wd,vec3(0.18),k*0.25); }                                                                     // thin bright line where the water climbs on the board and the skin
	if(inside){                                                                                                                                                                                                    // end of the tube: churned foam, bright near the top, almost black in the lower core
		vec2 w=vec2(vPos.z+0.35*vPos.x,vPos.y*1.15); float tt=t*0.35; vec2 wp=(texture(foam_a,w/13.0+vec2(0.0,tt*0.4)).br-0.5)*2.2; float p2=textureLod(foam_a,(w+wp*0.6)/3.4+vec2(-tt*0.3,tt*1.5),5.0).r;
		float hgt=smoothstep(-0.05,0.85,vPos.y/max(H,1.0)),k=smoothstep(0.02,0.62,-dot(N0,V)+0.45*(p2-0.5))*(1.0-fallen*smoothstep(34.0,10.0,dist)),o=mix(0.40,1.0,k); vec2 w2=(w+wp)/5.2+vec2(tt*0.5,tt*1.3); float u1=texture(foam_n,w2).z,u2=texture(foam_n,w2*2.7+0.3).z,b1=textureLod(foam_a,w2*0.55,5.5).b,b2=textureLod(foam_a,w2*0.55+vec2(0.0,0.11),5.5).b;
		float lump=clamp(0.5+1.6*(b1-b2)+0.7*(u1-0.5)+0.5*(u2-0.5),0.0,1.0),g=mix(0.05,0.70,hgt*hgt)*mix(0.55,1.25,lump)*mix(0.80,1.10,p2),dens=lump;                 // lumps that roll, lit from above through metres of foam and water; the foot is in shade
		wa=mix(Au*water_sky*vec3(0.02,0.07,0.08),shade(Au)*0.62,g)*o+wa*(1.0-k)*0.35; ws=vec3(0.020,0.058,0.054)*K*wsun*hgt*(0.6+0.8*dens)*o+ws*(1.0-k)*0.35; wd*=(1.0-k)*0.35; }
	else if(below){                                                                                                                                                                                             // the surface from below: a window to the sky, and total reflection around it
		vec3 T=refract(-V,n,1.33); float win=dot(T,T)>0.0?1.0:0.0; float upw=-V.y*0.5+0.5; vec3 deep=Au*water_sky*mix(vec3(0.008,0.040,0.062),vec3(0.05,0.19,0.21),upw*upw)+g_sun_color.rgb*g_sun_color.w*water_sun*vec3(0.004,0.030,0.032)*(0.3+1.6*pow(max(dot(-V,normalize(L*vec3(0.75,1.3,0.75))),0.0),4.0))*upw; float Fu=win>0.0?0.02+0.98*pow(1.0-sat(-dot(T,n)),5.0):1.0; vec3 up2=skyAt(normalize(vec3(T.x,abs(T.y)+0.02,T.z)),3.0); float fog=exp(-dist*0.09);
		wa=mix(deep,mix(up2*(1.0-Fu*0.9)*0.9+deep*Fu*0.9,Au*0.35,fw),fog); ws=mix(vec3(0.0),K*water_sun*vec3(0.01,0.05,0.05)*(0.3+win),fog); wd=vec3(0.0); }
#ifdef GIANT
	{ float li=textureLod(foam_buf,fq,0.0).z*fe.x*fe.y; vec3 teal=mix(vec3(0.02,0.42,0.95),vec3(0.06,0.95,0.80),sat(li*1.2+0.35*l1.b)); float lt=li*(0.18+0.55*lace+0.9*li*li);
		if(night_glow>0.0){ float mv=sat(0.95*sat(th_)*(0.35+0.65*fb.x+0.5*wf+0.5*lip)+0.55*sat(wv*1.3)+0.40*wk.y+0.35*fb.y*fb.y+0.9*bdf+0.5*onS*exp(-ld*0.8)+0.30*rip.w+0.35*rimY); float cells=smoothstep(0.10,0.95,lace*0.6+l3*0.4),drops=smoothstep(0.90,0.99,nearB>0.0?bb.a:l2.r)*sat(aer*1.4+face*0.18); lt+=night_glow*(mv*(0.16+1.5*cells*cells)+0.55*drops); }
		wa+=teal*lt*1.5; }
	if(spot_n>0){ float it=0.0,rag=((textureLod(foam_a,r/6.3+0.1,3.0).r-0.5)*0.6+(textureLod(foam_a,r/2.1,2.0).r-0.5)*0.4)*0.55; vec3 Ls=vec3(0.0);          // the lights are added first, then the water is lit once
		for(int i=0;i<spot_n;i++){ vec3 w=vPos-spot_p[i].xyz; float al=dot(w,spot_d[i].xyz),dd=length(w-al*spot_d[i].xyz)/spot_p[i].w+rag,k=step(0.5,al)*spot_d[i].w*exp(-dd*dd*1.5)*smoothstep(2.2,1.2,dd)*smoothstep(spot_r[i]+24.0,spot_r[i]+5.0,al)*smoothstep(-0.08,0.22,-dot(N0,spot_d[i].xyz)); it+=k; Ls-=k*spot_d[i].xyz; }
		if(it>0.002){ Ls=normalize(Ls); float nl=dot(n,Ls),g=sat(dot(n,normalize(Ls+V))),gl=0.55*pow(g,18.0)+5.0*pow(g,200.0),fl=max((mix(dot(N0,Ls),nl,1.4)+0.30)/1.30,0.0);          // light on the ripples, light inside the water, and foam that is much brighter than water
			wa+=2.0*it*spot_col*((1.0-fw)*(vec3(0.115,0.27,0.25)*(0.25+1.2*max(nl,0.0))*(0.75+0.5*flow)+vec3(gl))+fw*vec3(1.9,1.95,1.9)*fl*(0.55+0.65*sat(th_))+vec3(0.06,0.22,0.20)*aer); } }
#endif
	if(debug>0){ ws=vec3(0.0); wd=vec3(0.0); wa=debug==1?vec3(cov):debug==2?n*0.5+0.5:debug==3?vec3(path*0.1,direct,sky):debug==4?vec3(fb,wk.x):debug==5?vec3(0.5+vHt,0.5+rip.x*4.0,hull):debug==6?refl:debug==7?vec3(sig*3.0):debug==10?vec3(lf,face,y01):debug==11?vec3(b*0.5,open?1.0:0.0,-q*0.1):debug==12?vec3(low_sun,q*0.1,sky):debug==9?vec3(onS,inside?1.0:(below?0.5:0.0),under_s*lip):vec3(fract(vRest),0.0); }
	if(PROJECTION_MATRIX[3][3]>0.5){ ws=vec3(0.0); wd=vec3(0.0); wa=vec3(dot(vPos-bd_p.xyz,bd_up.xyz)+2.0,0.0,1.0); alpha=1.0; }                    // seen by a flat (orthogonal) camera: the test ocean/test_deck.gd reads the height of the drawn water above the board
	ALBEDO=vec3(1.0); METALLIC=0.0; ROUGHNESS=1.0; SPECULAR=0.0; ALPHA=alpha; EMISSION=wa; LIGHT_VERTEX=VERTEX+(VIEW_MATRIX*vec4((nS-N0)*(0.85*(1.0-0.75*fw))-N0*0.22*(1.0-fw),0.0)).xyz; sA=ws; sB=wd; NORMAL=normalize((VIEW_MATRIX*vec4(below?-N0:N0,0.0)).xyz);
}
#endif
void light(){ if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT+=LIGHT_COLOR*0.31830989*(sA*mix(0.50,1.0,ATTENUATION)+sB*ATTENUATION); }
