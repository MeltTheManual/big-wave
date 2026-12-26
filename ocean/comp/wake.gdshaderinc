// WAKE (compute, GLSL): the ribbon of foam behind the board. It is drawn again in each frame while it gets wider, so its threads run along the path and move apart. x white foam, y air under water, z height m, w threads
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform restrict writeonly image2D dst;
layout(set=0,binding=1,std430) restrict readonly buffer N{ vec4 nd[]; };          // per point: x, z (relative), metres along the path, half width | age, strength, direction x, z (0 = start of a new piece)
layout(push_constant,std430) uniform P{ vec4 k; ivec4 n; } p;                      // texel, life | points
shared uint cnt; shared uint list[48];
vec2 h22(vec2 a){ vec3 q=fract(vec3(a.xyx)*vec3(0.1031,0.1030,0.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xx+q.yz)*q.zy); }
float g_(vec2 i,vec2 f,vec2 o){ return dot(h22(i+o)*2.0-1.0,f-o); }
float gn(vec2 a){ vec2 i=floor(a),f=a-i,u=f*f*f*(f*(f*6.0-15.0)+10.0); return 1.5*mix(mix(g_(i,f,vec2(0,0)),g_(i,f,vec2(1,0)),u.x),mix(g_(i,f,vec2(0,1)),g_(i,f,vec2(1,1)),u.x),u.y); }
void main(){
	ivec2 g=ivec2(gl_GlobalInvocationID.xy); float nn=float(imageSize(dst).x); if(gl_LocalInvocationIndex==0u) cnt=0u; barrier();
	vec2 mid=((vec2(gl_WorkGroupID.xy)*8.0+4.0)-0.5*nn)*p.k.x; float rad=6.0*p.k.x;
	for(int i=int(gl_LocalInvocationIndex)+1;i<p.n.x;i+=64){ vec4 a=nd[i*2-2],b=nd[i*2]; if(nd[i*2+1].z==0.0&&nd[i*2+1].w==0.0) continue; vec2 e=b.xy-a.xy; float t=clamp(dot(mid-a.xy,e)/max(dot(e,e),1e-6),0.0,1.0); if(distance(mid,a.xy+e*t)<rad+1.7*max(a.w,b.w)){ uint j=atomicAdd(cnt,1u); if(j<48u) list[j]=uint(i); } }
	barrier(); vec2 r=(vec2(g)+0.5-0.5*nn)*p.k.x; vec4 o=vec4(0.0); uint m=min(cnt,48u);
	for(uint j=0u;j<m;j++){ int i=int(list[j]); vec4 a=nd[i*2-2],b=nd[i*2],a1=nd[i*2-1],b1=nd[i*2+1];
		vec2 da=a1.zw,db=b1.zw; if(da==vec2(0.0)) da=db; float pa=dot(r-a.xy,da),pb=dot(r-b.xy,db); if(pa<0.0||pb>=0.0) continue; float t=pa/max(pa-pb,1e-5); vec2 c=mix(a.xy,b.xy,t),d=normalize(mix(da,db,t)); float hw=mix(a.w,b.w,t),v=dot(r-c,vec2(-d.y,d.x))/hw; if(abs(v)>1.65) continue;   // between the two cross lines of the piece
		float s=mix(a.z,b.z,t),age=mix(a1.x,b1.x,t),k=mix(a1.y,b1.y,t),q=abs(v),L=p.k.y;
		float bk=p.k.z-s, x=v*hw; if(bk<-1.0) bk=1e3;                                             // metres behind the board and beside the path
		float w1=gn(vec2(x*1.1+3.0,s*0.09)),w2=gn(vec2(x*3.3+0.8*gn(vec2(s*0.35,x*0.5)),s*0.16+9.0)),w3=gn(vec2(x*8.5+0.9*gn(vec2(s*0.8,x*1.3)),s*0.33+5.0)),e=gn(vec2(s*0.22,sign(v)*7.0))*0.55+gn(vec2(s*0.71+x*0.4,sign(v)*3.0))*0.45+0.30*gn(vec2(s*2.1,x*2.4)); e*=max(smoothstep(0.0,0.35,age),smoothstep(0.2,3.0,bk));
		float old=max(smoothstep(0.0,1.5,age),0.62*smoothstep(0.2,14.0,bk)),e2=max(e,-0.9)*(1.0-0.8*exp(-max(bk,0.0)*0.30))+0.30*exp(-max(bk,0.0)*0.30),edge=1.0-smoothstep(0.45+0.60*e2,1.05+0.60*e2,q),cord=exp(-(q-0.68)*(q-0.68)*16.0),str=0.55+0.55*w1+0.60*w2+0.45*w3;                       // long threads along the path; two cords where the water of both sides falls together
		float white=edge*mix(0.93,clamp((0.50+0.36*cord)*str*1.25,0.0,0.9),smoothstep(0.0,0.13,old))*(1.0-0.34*old)*(1.0-smoothstep(0.35*L,L,age+0.5*w1)),air=(1.0-smoothstep(0.70,1.62,q-0.3*e))*(1.0-smoothstep(0.35*L,L,age))*(0.75+0.35*w2);
		float bump=smoothstep(0.0,5.0,bk)*(0.035*exp(-age*1.3)*(exp(-(q-0.72)*(q-0.72)*22.0)-0.9*exp(-q*q*7.0))*(1.0+0.5*w2)+0.022*(w2*0.7+w3*0.5)*edge*exp(-age*0.8))*k; o=vec4(max(o.xy,vec2(white*(0.45+0.55*min(k*1.25,1.0)),air*k)),abs(bump)>abs(o.z)?bump:o.z,max(o.w,edge*k*(0.5+0.5*w3))); }
	imageStore(dst,g,o);
}
