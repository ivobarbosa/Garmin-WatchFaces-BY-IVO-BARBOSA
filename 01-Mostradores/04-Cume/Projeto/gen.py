# Gera os recursos do mostrador "Cume" (fēnix 7 Pro Solar, 260x260)
# Autor: Ivo Barbosa
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import math, os, random
OUT="CumeFace"; R=OUT+"/resources"
for p in ["source","resources/drawables","resources/strings"]:
    os.makedirs(f"{OUT}/{p}",exist_ok=True)
RF="/usr/share/fonts/truetype/google-fonts/ofl/roboto/Roboto-Italic[wdth,wght].ttf"
AN="/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
N=260; C=130; S=4; W=N*S
def rob(px,w=800,wd=80):
    f=ImageFont.truetype(RF,int(round(px))); f.set_variation_by_axes([w,max(75,wd)]); return f
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def grad(size,c1,c2,ang,box=None):
    w,h=size; g=Image.new("RGB",size); px=g.load(); x0,y0,x1,y1=box or (0,0,w,h)
    a=math.radians(ang); dx,dy=math.cos(a),math.sin(a); L=abs((x1-x0)*dx)+abs((y1-y0)*dy) or 1; cx,cy=(x0+x1)/2,(y0+y1)/2
    for y in range(h):
        for x in range(w):
            t=((x-cx)*dx+(y-cy)*dy)/L+.5; px[x,y]=lerp(c1,c2,min(max(t,0),1))
    return g
# Cores sólidas da paleta MIP (sem gradientes)
ORG1,ORG2=(255,170,0),(255,170,0); TEA1,TEA2=(0,255,170),(0,255,170)
GREY=(130,130,130)

# ---------------- fundo ----------------
im=Image.new("RGB",(W,W)); d=ImageDraw.Draw(im)
for r in range(W//2,0,-4):
    t=r/(W/2); d.ellipse((W/2-r,W/2-r,W/2+r,W/2+r),fill=lerp((34,30,28),(6,6,7),t**1.4))
topo=Image.new("L",(W,W),0); td=ImageDraw.Draw(topo)
for k in range(14):
    r0=18+k*9; pts=[]
    for j in range(121):
        a=2*math.pi*j/120; rr=r0*(1+0.18*math.sin(3*a+k*.4)+0.08*math.sin(7*a+k))
        pts.append(((C+60+rr*math.cos(a))*S,(C+30+rr*0.8*math.sin(a))*S))
    td.line(pts,fill=24,width=S)
im=Image.composite(Image.new("RGB",(W,W),(70,60,50)),im,topo); d=ImageDraw.Draw(im)
AR=124; AW=8
def arcbox(): return ((C-AR)*S,(C-AR)*S,(C+AR)*S,(C+AR)*S)
def draw_arc(dr,a0,a1,c1,c2,n=90):
    for k in range(n):
        t0=a0+(a1-a0)*k/n; t1=a0+(a1-a0)*(k+1)/n; lo,hi=sorted((t0,t1))
        dr.arc(arcbox(),lo-90,hi-90+.6,fill=lerp(c1,c2,k/n),width=AW*S)
d.arc(arcbox(),225-90,315-90,fill=(85,85,85),width=AW*S)
d.arc(arcbox(),45-90,135-90,fill=(85,85,85),width=AW*S)
for i in range(60):
    deg=i*6
    if 45<=deg<=135 or 225<=deg<=315: continue
    a=math.radians(deg-90); r1=112 if i%5==0 else 117
    d.line(((C+r1*math.cos(a))*S,(C+r1*math.sin(a))*S,(C+124*math.cos(a))*S,(C+124*math.sin(a))*S),
           fill=(200,200,200) if i%5==0 else (90,90,90),width=S*(2 if i%5==0 else 1))
def T(x,y,t,px,col,anc="mm",w=800): d.text((x*S,y*S),t,font=rob(px*S,w),fill=col,anchor=anc)
# ícones estáticos
def sunrise(x,y,c,up=True):
    d.pieslice(((x-6)*S,(y-6)*S,(x+6)*S,(y+6)*S),180,360,fill=c); d.line(((x-9)*S,(y+1)*S,(x+9)*S,(y+1)*S),fill=c,width=S)
    ay=y-10 if up else y-12
    d.polygon([(x*S,(ay-3 if up else ay+3)*S),((x-3)*S,ay*S),((x+3)*S,ay*S)],fill=c)
sunrise(C-54,40,ORG1,True); sunrise(C+14,40,(150,150,160),False)
def bolt(x,y,c): d.polygon([(p[0]*S,p[1]*S) for p in [(x+2,y-7),(x-4,y+1),(x,y+1),(x-2,y+7),(x+4,y-1),(x,y-1)]],fill=c)
def flame(x,y,c):
    d.ellipse(((x-4)*S,(y-2)*S,(x+4)*S,(y+6)*S),fill=c); d.polygon([((x-4)*S,(y+2)*S),((x+4)*S,(y+2)*S),((x+1)*S,(y-7)*S)],fill=c)
def stress(x,y,c): d.line([((x-6+i)*S,(y+3*math.sin(i*1.2))*S) for i in range(13)],fill=c,width=2*S)
def stairs(x,y,c):
    d.line([((x-6)*S,(y+5)*S),((x-6)*S,(y+1)*S),((x-2)*S,(y+1)*S),((x-2)*S,(y-3)*S),((x+2)*S,(y-3)*S),((x+2)*S,(y-7)*S),((x+6)*S,(y-7)*S)],fill=c,width=2*S)
LX=C-92; LROWS=[C-48,C-22,C+4,C+30]
# (ícones/valores da coluna esquerda e linha entre horas e minutos: desenhados no código – personalizáveis)
HX,HY=C+64,C+10
d.ellipse(((HX-20)*S,(HY-20)*S,(HX+20)*S,(HY+20)*S),fill=(20,20,22),outline=(255,85,0),width=2*S)
for ox in (-2.5,2.5): d.ellipse(((HX+ox-3)*S,(HY-13)*S,(HX+ox+3)*S,(HY-7)*S),fill=(255,60,60))
d.polygon([((HX-5.5)*S,(HY-9.5)*S),((HX+5.5)*S,(HY-9.5)*S),(HX*S,(HY-4)*S)],fill=(255,60,60))
def mount(x,y,c): d.polygon([((x-7)*S,(y+5)*S),((x-2)*S,(y-5)*S),((x+1)*S,(y-1)*S),((x+3)*S,(y-3)*S),((x+7)*S,(y+5)*S)],fill=c)
def foot(x,y,c): d.ellipse(((x-5)*S,(y-6)*S,(x-1)*S,(y+2)*S),fill=c); d.ellipse(((x+1)*S,(y-3)*S,(x+5)*S,(y+5)*S),fill=c)
def sunI(x,y,c):
    d.ellipse(((x-3)*S,(y-3)*S,(x+3)*S,(y+3)*S),fill=c)
    for i in range(8):
        a=math.pi*i/4; d.line(((x+5*math.cos(a))*S,(y+5*math.sin(a))*S,(x+8*math.cos(a))*S,(y+8*math.sin(a))*S),fill=c,width=2*S)
def bell(x,y,c):
    d.pieslice(((x-5)*S,(y-6)*S,(x+5)*S,(y+4)*S),180,360,fill=c); d.rectangle(((x-5)*S,(y-1)*S,(x+5)*S,(y+3)*S),fill=c)
    d.ellipse(((x-2)*S,(y+3)*S,(x+2)*S,(y+6)*S),fill=c)
sunI(C+44,C+44,(255,220,0)); bell(C+96,C+44,(200,200,200))
CH_X0,CH_X1,CH_YB,CH_H=C-80,C+80,206,20
d.line((CH_X0*S,CH_YB*S,CH_X1*S,CH_YB*S),fill=(70,70,70),width=S)
# (dados de baixo: ícones e valores desenhados no código – personalizáveis)
im.resize((N,N),Image.LANCZOS).save(f"{R}/drawables/bg.png")

# (arcos, hora e letras da hora: desenhados no código – ver definicoes.txt; letras: gen_letras, altura 51)

# ---------------- XML ----------------
B=['    <bitmap id="LauncherIcon" filename="launcher_icon.png" />',
   '    <bitmap id="Bg" filename="bg.png" dithering="none" />']
open(f"{R}/drawables/drawables.xml","w").write("<drawables>\n"+"\n".join(B)+"\n</drawables>\n")
ic=Image.new("RGB",(40,40),(20,18,16)); idr=ImageDraw.Draw(ic)
idr.polygon([(4,32),(16,10),(22,20),(27,14),(36,32)],fill=(255,120,20)); idr.line([(4,32),(36,32)],fill=(0,230,200),width=2)
ic.save(f"{R}/drawables/launcher_icon.png")

# strings, propriedades e definições: gen_definicoes (definicoes.txt)

# Ajustar todas as imagens à paleta de 64 cores do ecrã (sem dithering)
import runpy, sys
sys.argv=["snap_mip.py", R]
runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "snap_mip.py"), run_name="__main__")
