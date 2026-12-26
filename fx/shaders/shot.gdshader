// The shots of the glove (a lance of clear water that glows) and the orange balls (hot iron). One slot per shot; the CPU writes its place and speed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
uniform sampler2D slot : filter_nearest, repeat_disable;   // SLOTS x 3: place, birth | velocity, time of the end (0 = it flies) | kind (0 shot, 1 strong, 2 ball), seed, strength, -
const int PER=40;                                          // 0 body, 1 halo, 2.. tail
varying vec2 v_q; varying flat vec4 v_a; varying flat vec4 v_b; varying vec3 v_w;   // a: part (0 lance, 1 halo, 2 drop, 3 ball, 4 hot halo, 5 spark), strength, seed, age.  b: free
void vertex(){ vec2 q=vec2(VERTEX.x,VERTEX.y*2.0-1.0); VERTEX=vec3(0.0,-5000.0,0.0); v_q=q; v_a=vec4(-1.0,0.0,0.0,0.0); v_b=vec4(0.0); int S=INSTANCE_ID/PER,j=INSTANCE_ID-S*PER; vec4 s2=texelFetch(slot,ivec2(S,2),0);
	if(s2.z>0.0){ vec4 s0=texelFetch(slot,ivec2(S,0),0),s1=texelFetch(slot,ivec2(S,1),0); vec3 cam=CAMERA_POSITION_WORLD; float age=fx_time-s0.w,gone=s1.w>0.0?fx_time-s1.w:0.0; bool fly_=s1.w<=0.0,ball=s2.x>1.5; float big=s2.x>0.5&&!ball?1.5:1.0; vec3 v=s1.xyz-cam_vel*0.9,D=normalize(s0.xyz-cam); float d=length(s0.xyz-cam),px=2.0*d/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y); vec3 r=v-D*dot(v,D); float side=length(r)/max(length(v),0.1); vec3 X=length(r)>0.05?normalize(r):normalize(cross(D,vec3(0.0,1.0,0.0))),Y=cross(D,X);
		if(j==0&&fly_){ if(ball){ float w=max(0.46*s2.z,px*4.0)*smoothstep(0.0,0.10,age); VERTEX=s0.xyz+(X*q.x+Y*q.y)*w; v_a=vec4(3.0,s2.z,s2.y,age); v_b.xyz=vec3(X.y,Y.y,-D.y); }
			else { float w=max(0.125*big,px*2.4),L=mix(w*1.6,min(length(v)*age,(5.5+3.0*big)*s2.z),side); VERTEX=s0.xyz+normalize(v)*0.0+X*((q.x*0.5-0.5)*L+w*0.9)+Y*(q.y*w); v_a=vec4(0.0,s2.z,s2.y,age); v_b=vec4(L/w,big,side,0.0); } }
		else if(j==1&&fly_){ float w=ball?1.9*s2.z*(1.0+0.10*sin(fx_time*38.0+s2.y*40.0)):0.70*big; w=max(w,px*(ball?13.0:9.0)); float l=ball?w:w*mix(1.0,2.6,side); VERTEX=lightPull(s0.xyz-X*(l-w)*0.8+X*(q.x*l)+Y*(q.y*w),s0.xyz,cam,l); v_a=vec4(ball?4.0:1.0,s2.z*smoothstep(0.0,0.08,age)*lightOpen(s0.xyz,cam),s2.y,age); v_b.w=d; }
		else if(j>1){ // the tail stays in the air: drops of water, or sparks of the hot iron
			float fj=float(j); vec3 h=hash32(vec2(fj*3.7+s2.y*61.0,s2.y*17.0+fj)); float T=ball?0.42:0.34,a=mod(h.x*T+fx_time,T),em=age-(a); // it left the body a seconds ago
			if(a>gone&&em>0.0){ vec3 u=cam_vel*0.82+(hash32(vec2(fj*1.9,floor((fx_time+h.x*T)/T)+s2.y*7.0))-0.5)*vec3(ball?5.0:3.4)*big; float ta=a; vec3 p0=s0.xyz-s1.xyz*(a-gone),p=p0+u*a+vec3(0.0,ball?-1.5:-4.5,0.0)*a*a; if(!ball&&big>1.2){ float an=(a*46.0+fj*3.1416); p+=(X.yzx*0.0+Y*cos(an)+D*sin(an))*0.30*smoothstep(0.0,0.08,a); }
				vec3 w3=u+vec3(0.0,-9.0,0.0)*a-cam_vel*0.85; float w=ball?max(0.016+0.02*h.y*h.y,px*0.8):max((0.008+0.022*h.y*h.y*h.y)*big,px*0.75); vec3 D2=normalize(p-cam),r2=ball?(s1.xyz-cam_vel)*0.5:w3; r2-=D2*dot(r2,D2); vec3 X2=length(r2)>0.05?normalize(r2):X,Y2=cross(D2,X2); float l=w+min(length(r2)*(ball?0.022:0.004),ball?0.5:w*1.2); VERTEX=p+X2*(q.x*l)+Y2*(q.y*w); v_a=vec4(ball?5.0:2.0,s2.z,h.z,a/T); } } }
	v_w=VERTEX; }
void fragment(){ float k=v_a.x,r=length(v_q); vec3 c=vec3(0.0); float al=0.0,day=0.35+0.65*clamp(dot(sky_low,vec3(0.4)),0.0,1.0); if(k<-0.5) discard;
	if(k<0.5){ // water lance: round head, thin tail that breaks into beads, white inside, dark teal at the rim so that it also reads before a white cloud
		float u=0.5-0.5*v_q.x,L=v_b.x,m=u*L; float head=sqrt(clamp(1.0-pow(1.0-clamp(m/1.1,0.0,1.0),2.0),0.0,1.0)); float wob=0.5+0.5*sin(m*1.5-fx_time*60.0+v_a.z*30.0),pr=head*mix(1.0,0.16,smoothstep(0.03,0.55,u))*(1.0-smoothstep(0.55,1.0,u)*0.9); pr*=mix(1.0,0.45+0.75*wob,smoothstep(0.12,0.6,u)); float y=v_q.y+0.18*sin(m*0.8-fx_time*34.0)*smoothstep(0.1,0.7,u); float d=abs(y)/max(pr,0.02); if(d>1.0) discard; float nz=sqrt(1.0-d*d),in_=pow(nz,2.2);
		al=smoothstep(1.0,0.80,d)*(1.0-smoothstep(0.80,1.0,u)); vec3 rim=vec3(0.02,0.42,0.42)*day*1.3+vec3(0.0,0.35,0.33),body=vec3(0.30,2.3,2.15),hot=vec3(5.5,7.6,7.3); c=mix(rim,mix(body,hot,smoothstep(0.72,1.0,in_)*(1.0-0.8*smoothstep(0.08,0.45,u))),smoothstep(0.05,0.75,in_)); c+=vec3(4.0)*smoothstep(0.10,0.0,abs(y/max(pr,0.02)+0.45))*(1.0-u)*0.5; c*=al; }
	else if(k<1.5){ float g=exp(-r*r*5.5)*smoothstep(1.0,0.45,r); c=vec3(0.10,0.95,0.86)*g*0.60*v_a.y; al=g*0.12*v_a.y; }
	else if(k<2.5){ float b=smoothstep(1.0,0.5,r),f=1.0-smoothstep(0.45,1.0,v_a.w); vec3 w=mix(vec3(0.95,2.3,2.2),vec3(0.10,0.70,0.66),smoothstep(0.3,0.95,r)); c=(w*mix(0.55,1.0,day)+vec3(0.10,0.9,0.85)*exp(-v_a.w*4.0))*b*f; al=b*f*0.9; }
	else if(k<3.5){ // a ball of iron: dark shell, hot cracks that turn, white fire in the deep ones
		if(r>1.0) discard; vec3 n=vec3(v_q,sqrt(1.0-r*r)); float a1=fx_time*5.0+v_a.z*20.0,a2=fx_time*3.1; vec3 o=vec3(n.x*cos(a1)-n.z*sin(a1),n.y,n.x*sin(a1)+n.z*cos(a1)); o=vec3(o.x,o.y*cos(a2)-o.z*sin(a2),o.y*sin(a2)+o.z*cos(a2)); float g1=gnoise(o.xy*2.3+o.z*1.7+v_a.z*9.0),g2=gnoise(o.yz*4.6-o.x*2.0); float cr=abs(g1+0.35*g2),seam=smoothstep(0.24,0.03,cr),deep=smoothstep(0.07,0.0,cr); float pu=0.85+0.25*sin(fx_time*38.0+v_a.z*40.0);
		vec3 iron=vec3(0.030,0.026,0.026)*(0.4+1.6*max(dot(n,normalize(vec3(0.3,0.8,0.5))),0.0))*(0.4+day)+vec3(0.55,0.07,0.01)*(0.35+0.65*n.z); c=iron+vec3(4.2,0.70,0.03)*seam*pu+vec3(4.0,2.6,0.8)*deep*pu; c+=vec3(1.9,0.22,0.01)*pow(1.0-n.z,2.0); al=smoothstep(1.0,0.93,r); c*=al; }
	else if(k<4.5){ float g=exp(-r*r*5.0)*smoothstep(1.0,0.75,r); c=vec3(1.9,0.30,0.012)*g*0.75*v_a.y; al=g*0.62*v_a.y; }
	else { float b=exp(-3.0*v_q.y*v_q.y)*(1.0-v_q.x*v_q.x),f=(1.0-v_a.w)*(1.0-v_a.w); c=mix(vec3(2.4,0.25,0.03),vec3(8.0,2.8,0.4),f)*b*f; al=b*f*0.6; }
	if((k>0.5&&k<1.5)||(k>3.5&&k<4.5)){ float mf=manFree(v_w,CAMERA_POSITION_WORLD,v_b.w); c*=mf; al*=mf; }
	if(max(al,c.g+c.r)<0.004) discard; ALBEDO=c; ALPHA=al; }
