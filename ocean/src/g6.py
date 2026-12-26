import sys; sys.path.insert(0,'src'); from ed import E
s=open('water.gdshaderinc').read(); i=s.index('float h1=textureLod(foam_a,vec2(r.x/9.0'); j=s.index('o.pos.y+=lf*lumpAt(r);',i)
s=s[:i]+'float h1=gnoise(vec2(r.x*0.16,B.y+g_time.x*0.10)),h2=gnoise(vec2(r.x*0.41+5.0,B.y+g_time.x*0.17)); o.pos+=vec3(0.0,0.6,0.8)*ltip*(h1*0.55+h2*0.16); '+s[j:]; open('water.gdshaderinc','w').write(s)
E('water.gdshaderinc',[
 ('skyAt(vec3(sg*0.85,0.22,0.45),5.0)*1.25,op*tb); F=mix(F,max(F,0.055),tb*op);','mix(skyAt(vec3(sg*0.85,0.22,0.45),5.0),Au*vec3(0.55,1.0,1.0),0.45)*0.95,op*tb); F=mix(F,max(F,0.036),tb*op);'),
])
E('white.gdshader',[
 ('rr=H*(0.030+0.085*smoothstep(0.58,0.90,b))','rr=H*(0.020+0.085*smoothstep(0.76,0.92,b))'),
 ('len=min(2.0*bb/max(aa,0.02),rr*5.0)','len=min(2.0*bb/max(aa,0.02),rr*2.2)'),
 ('max(n-0.40-0.42*rad*rad,0.0)','max(n-mix(0.56,0.42,smoothstep(0.74,0.90,b))-0.42*rad*rad,0.0)'),
])
