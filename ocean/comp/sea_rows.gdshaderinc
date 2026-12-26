// SEA, step 1 (compute, GLSL): moves all waves to time t and does the Fourier transform along each row. One work group = one row of one tile.
layout(local_size_x=256) in;
layout(set=0,binding=0,std430) restrict readonly buffer BH{ vec4 h0[]; };      // 4 tiles x 256 x 256: a(k), a(-k)
layout(set=0,binding=1,std430) restrict readonly buffer BK{ vec4 kw[]; };      // kx, kz, speed w, 1/k
layout(set=0,binding=2,std430) restrict writeonly buffer BW{ vec4 work[]; };   // two vec4 per point = 4 complex fields
layout(push_constant,std430) uniform P{ float t; float dt; float a,b; };
shared vec4 A[256],B[256],A2[256],B2[256];
vec2 im(vec2 z){ return vec2(-z.y,z.x); }
vec4 cm(vec4 z,vec2 w){ return vec4(z.x*w.x-z.y*w.y,z.x*w.y+z.y*w.x,z.z*w.x-z.w*w.y,z.z*w.y+z.w*w.x); }
void main(){
	uint i=gl_LocalInvocationID.x, o=(gl_WorkGroupID.y*256u+gl_WorkGroupID.x)*256u+i; vec4 h=h0[o],k=kw[o]; float w=k.z*t,c=cos(w),s=sin(w);
	vec2 H=vec2(h.x*c+h.y*s,h.y*c-h.x*s)+vec2(h.z*c+h.w*s,-(h.w*c-h.z*s)),I=im(H),X=I*k.x*k.w,Z=I*k.y*k.w,sx=I*k.x,sz=I*k.y,xx=im(X)*k.x,zz=im(Z)*k.y,xz=im(X)*k.y;   // h(k) e^-iwt + conj(h(-k)) e^iwt
	A[i]=vec4(H+im(X),Z+im(xz)); B[i]=vec4(sx+im(sz),xx+im(zz)); barrier();
	#define STEP(SA,SB,DA,DB,n) { uint r=(i/n)&3u,j=i/(n*4u)*n+i%n; float g=6.283185307*(float(j%n)/float(n*4u)+float(r)*0.25); vec4 a=SA[j],b=SB[j]; for(uint q=1u;q<4u;q++){ vec2 e=vec2(cos(g*float(q)),sin(g*float(q))); a+=cm(SA[j+q*64u],e); b+=cm(SB[j+q*64u],e); } DA[i]=a; DB[i]=b; } barrier();
	STEP(A,B,A2,B2,1u) STEP(A2,B2,A,B,4u) STEP(A,B,A2,B2,16u) STEP(A2,B2,A,B,64u)
	work[o*2u]=A[i]; work[o*2u+1u]=B[i];
}
