import skia,sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont as inst
import io
def face(p,**ax):
    f=TTFont(p); inst(f,{a.axisTag:ax.get(a.axisTag,a.defaultValue) for a in f['fvar'].axes},inplace=True); b=io.BytesIO(); f.save(b); return skia.FontMgr().makeFromData(skia.Data.MakeWithCopy(b.getvalue()))
L=[('Anybody w100 900',face('fonts/Anybody.ttf',wght=900,wdth=100)),('Anybody w75 800',face('fonts/Anybody.ttf',wght=800,wdth=75)),('Anybody w85 800',face('fonts/Anybody.ttf',wght=800,wdth=85)),('Anybody w125 800',face('fonts/Anybody.ttf',wght=800,wdth=125)),('Tilt',face('fonts/TiltWarp.ttf')),('Saira w75 800',face('fonts/Saira.ttf',wght=800,wdth=75)),('Saira w100 800',face('fonts/Saira.ttf',wght=800,wdth=100)),('Rubik 800',face('fonts/Rubik.ttf',wght=800)),('BigSh 800',face('fonts/BigShoulders.ttf',wght=800)),('Hanken 500',face('fonts/HankenGrotesk.ttf',wght=550)),('Instr 550',face('fonts/InstrumentSans.ttf',wght=550)),('Sofia',face('fonts/SofiaSans.ttf',wght=600)),('Familjen',face('fonts/Familjen.ttf',wght=600))]
s=skia.Surface(1800,96*len(L)+20)
with s as c:
    c.clear(0xFF0F4A63); p=skia.Paint(Color=0xFFFFF6E6,AntiAlias=True)
    for i,(n,t) in enumerate(L):
        c.drawString('BIG WAVE 12,480 Free surf Settings Kickflip 1:47 ×2.5',20,80+i*96,skia.Font(t,60),p); c.drawString(n,1610,80+i*96,skia.Font(L[-4][1],18),p)
s.makeImageSnapshot().save('fontsheet.png')
