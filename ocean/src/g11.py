import sys; sys.path.insert(0,'src'); from ed import E
E('white.gdshader',[
 # white water closes over the place where the lip lands, before the lip snaps back
 ('return mix(ball,p,smoothstep(0.90,0.985,b)); }','return mix(ball,p,smoothstep(0.835,0.905,b)); }'),
 ('sqrt(smoothstep(0.80,0.90,b));','sqrt(smoothstep(0.76,0.84,b));'),
 ('float g=smoothstep(0.84,0.96,b),d=clamp','float g=smoothstep(0.79,0.89,b),d=clamp'),
 ('smoothstep(0.86,0.97,b)+0.05)','smoothstep(0.81,0.90,b)+0.05)'),
 ('ball=1.0-smoothstep(0.925,0.975,b)','ball=1.0-smoothstep(0.85,0.91,b)'),
 ('(b<0.80||b>1.99)','(b<0.76||b>1.99)'),('(b-0.80)/0.07-rg','(b-0.76)/0.07-rg'),
 # sun on foam: relief and shadow, not one white
 ('soft=max(nr,ball*0.8);','lit0=smoothstep(-0.05,0.35,dot(N,L))*(1.0-ball),soft=max(nr*(1.0-0.75*lit0),ball*0.8);'),
 ('clamp(dep*1.2+0.5-gr*0.5,0.0,1.0)),nr);','clamp(dep*1.2+0.5-gr*0.5,0.0,1.0)),nr*(1.0-lit0));'),
 ('sB=alb*max((ndl+wr)/(1.0+wr),0.0)*sh','sB=mix(1.0,0.60,lit0)*alb*max((ndl+wr)/(1.0+wr),0.0)*sh'),
 ('*(1.0-ball)*(1.0+1.3*nr)','*(1.0-ball)*(1.0+1.3*nr*(1.0-lit0))'),('*ao*(1.0+0.8*nr)+','*ao*(1.0+0.8*nr*(1.0-lit0))+'),
 # the back runs out into nets
 ('al*=born*(lp?1.0:smoothstep(0.0,0.06,v));','al*=born*(lp?1.0:smoothstep(0.0,0.06,v)*(1.0-smoothstep(0.60,0.92,v+(pat-0.5)*0.9+(gr-0.5)*0.55)));'),
])
