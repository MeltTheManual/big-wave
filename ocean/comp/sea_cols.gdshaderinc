// SEA, step 2 (compute, GLSL): Fourier transform along each column, then the maps. disp = movement x, y, z and fold. slope = slope x, slope z, slope^2, foam of whitecaps (it stays for some seconds).
layout(local_size_x=1,local_size_y=256) in;
layout(set=0,binding=2,std430) restrict readonly buffer BW{ vec4 work[]; };
layout(set=0,binding=3,rgba16f) uniform restrict writeonly image2DArray oD;
layout(set=0,binding=4,rgba16f) uniform restrict writeonly image2DArray oS;
layout(set=0,binding=5,std430) restrict buffer BF{ float cap[]; };
layout(push_constant,std430) uniform P{ float t; float dt; float a_,b_; };
shared vec4 A[256],B[256],A2[256],B2[256];
vec4 cm(vec4 z,vec2 w){ return vec4(z.x*w.x-z.y*w.y,z.x*w.y+z.y*w.x,z.z*w.x-z.w*w.y,z.z*w.y+z.w*w.x); }
void main(){
	uint i=gl_LocalInvocationID.y, L=gl_WorkGroupID.y, o=(L*256u+i)*256u+gl_WorkGroupID.x; A[i]=work[o*2u]; B[i]=work[o*2u+1u]; barrier();
	#define STEP(SA,SB,DA,DB,n) { uint r=(i/n)&3u,j=i/(n*4u)*n+i%n; float g=6.283185307*(float(j%n)/float(n*4u)+float(r)*0.25); vec4 a=SA[j],b=SB[j]; for(uint q=1u;q<4u;q++){ vec2 e=vec2(cos(g*float(q)),sin(g*float(q))); a+=cm(SA[j+q*64u],e); b+=cm(SB[j+q*64u],e); } DA[i]=a; DB[i]=b; } barrier();
	STEP(A,B,A2,B2,1u) STEP(A2,B2,A,B,4u) STEP(A,B,A2,B2,16u) STEP(A2,B2,A,B,64u)
	const float C=1.15; vec4 a=A[i],b=B[i]; float jx=1.0+C*b.z,jz=1.0+C*b.w,J=jx*jz-C*C*a.w*a.w; vec2 n=b.xy/vec2(max(jx,0.35),max(jz,0.35));
	float f=0.0; if(L<2u){ f=cap[o]*exp(-dt/(L==0u?3.2:1.4)); f=max(f,smoothstep(L==0u?0.60:0.72,L==0u?0.35:0.45,J)); cap[o]=f; }
	ivec3 p=ivec3(gl_WorkGroupID.x,i,L); imageStore(oD,p,vec4(C*a.y,a.x,C*a.z,J)); imageStore(oS,p,vec4(n,dot(n,n),f));
}
