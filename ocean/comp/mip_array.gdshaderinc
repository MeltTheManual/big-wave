// One mipmap step for all layers of an array texture (compute, GLSL): mean of 2 x 2 points.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform restrict readonly image2DArray src;
layout(set=0,binding=1,rgba16f) uniform restrict writeonly image2DArray dst;
void main(){ ivec3 p=ivec3(gl_GlobalInvocationID); ivec2 q=p.xy*2; imageStore(dst,p,0.25*(imageLoad(src,ivec3(q,p.z))+imageLoad(src,ivec3(q+ivec2(1,0),p.z))+imageLoad(src,ivec3(q+ivec2(0,1),p.z))+imageLoad(src,ivec3(q+ivec2(1,1),p.z)))); }
