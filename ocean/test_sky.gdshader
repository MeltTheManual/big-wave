shader_type sky;
// Sky for the test scene only: clear air fitted to the reference pictures, soft clouds. The real sky is world/.
uniform float sun_e=2.6;
float h13(vec3 p){ p=fract(p*0.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n3(vec3 p){ vec3 i=floor(p),f=p-i; f=f*f*(3.0-2.0*f); return mix(mix(mix(h13(i),h13(i+vec3(1,0,0)),f.x),mix(h13(i+vec3(0,1,0)),h13(i+vec3(1,1,0)),f.x),f.y),mix(mix(h13(i+vec3(0,0,1)),h13(i+vec3(1,0,1)),f.x),mix(h13(i+vec3(0,1,1)),h13(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ float a=0.5,s=0.0; for(int i=0;i<6;i++){ s+=a*n3(p); p=p*2.03+7.1; a*=0.5; } return s; }
void sky(){ vec3 d=EYEDIR,S=normalize(vec3(-0.550738,0.420564,-0.720967)); float h=max(d.y,0.0),a=acos(clamp(dot(d,S),-1.0,1.0))*57.29578,z=dot(S.xz,d.xz)/max(length(S.xz)*length(d.xz),1e-4)*0.5+0.5; z*=z; z*=z*z; z*=z;
	vec3 c=max(vec3(0.002,0.024,0.01)+vec3(0.0829,0.8859,1.3279)*exp(-h*vec3(2.2,4.27,2.894))+vec3(1.7107,0.3543,0.0)*exp(-pow(a*0.08333+1e-4,1.791))+vec3(0.4789,1.0226,1.4956)*exp(-a*0.04834)+vec3(11.63,8.40,3.35)*exp(-a*0.3376)+vec3(5.955,3.485,1.29)*z*exp(-h*6.125)+vec3(0.6698,-0.2648,-0.824)*exp(-h*9.443),0.0);
	if(d.y>0.0){ vec3 p=vec3(d.x,0.0,d.z)/(d.y+0.16)*1.7; float q=fbm(p*vec3(1.0,1.0,1.0)+3.0)+0.30*fbm(p*3.7),m=smoothstep(0.70,0.92,q)*smoothstep(0.015,0.07,d.y)*0.9,e=fbm(p+vec3(S.x,0.0,S.z)*0.16+3.0)+0.30*fbm(p*3.7+S*0.3); float li=exp(-max(e-0.62,0.0)*4.0); c=mix(c,vec3(2.3,2.1,1.85)*(0.25+0.75*li)+c*0.15,m); }
	if(d.y<0.0) c*=0.35; COLOR=c; if(!AT_CUBEMAP_PASS) COLOR+=vec3(1.0,0.9,0.75)*sun_e*18.0*smoothstep(0.62,0.40,a); }
