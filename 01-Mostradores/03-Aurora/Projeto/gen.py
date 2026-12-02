# Gera os recursos do mostrador "Aurora"
# Autor: Ivo Barbosa
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import math, os, uuid
OUT="AuroraFace"; R=OUT+"/resources"
for p in ["source","resources/drawables","resources/strings"]:
    os.makedirs(f"{OUT}/{p}",exist_ok=True)
RF="/usr/share/fonts/truetype/google-fonts/ofl/roboto/Roboto-Italic[wdth,wght].ttf"
def font(px,wght=900,wdth=75):
    f=ImageFont.truetype(RF,int(round(px))); f.set_variation_by_axes([wght,max(75,wdth)]); return f
N=260; C=130; S=4; W=N*S

def lerp(c1,c2,t): return tuple(int(c1[i]+(c2[i]-c1[i])*t) for i in range(3))
def grad_img(size,c1,c2,angle,box=None):
    """gradient over 'box' (x0,y0,x1,y1) in image coords"""
    w,h=size; g=Image.new("RGB",size); px=g.load()
    x0,y0,x1,y1=box if box else (0,0,w,h)
    a=math.radians(angle); dx,dy=math.cos(a),math.sin(a)
    bw,bh=x1-x0,y1-y0; L=abs(bw*dx)+abs(bh*dy); cx_,cy_=(x0+x1)/2,(y0+y1)/2
    for y in range(h):
        for x in range(w):
            t=((x-cx_)*dx+(y-cy_)*dy)/L+0.5; px[x,y]=lerp(c1,c2,min(max(t,0),1))
    return g

# ---------------- Background (static) ----------------
UNLIT_MINOR=(0,85,85); UNLIT_MAJOR=(85,85,85)
im=Image.new("RGB",(W,W)); d=ImageDraw.Draw(im)
cc,ce=(0,0,0),(0,0,0)   # fundo preto liso (ecrã MIP)
for r in range(W//2,0,-4):
    t=r/(W/2); col=lerp(cc,ce,t**1.6); d.ellipse((W/2-r,W/2-r,W/2+r,W/2+r),fill=col)
tex=Image.new("RGB",(W,W)); td=ImageDraw.Draw(tex)
for k in range(-W,2*W,6*S): td.line((k,0,k-W,W),fill=(14,14,14),width=S)
d=ImageDraw.Draw(im)   # sem textura (no ecrã MIP vira ruído)
for i in range(60):
    a=math.radians(i*6-90); major=i%5==0; r1=113 if major else 118
    d.line(((C+r1*math.cos(a))*S,(C+r1*math.sin(a))*S,(C+126*math.cos(a))*S,(C+126*math.sin(a))*S),
           fill=UNLIT_MAJOR if major else UNLIT_MINOR,width=S*(3 if major else 2))
d.line(((C+2)*S,(C-60)*S,(C+2)*S,(C+70)*S),fill=(40,80,90),width=S)
def T(x,y,txt,px,col,anchor="lm",wght=600):
    d.text((x*S,y*S),txt,font=font(px*S,wght,80),fill=col,anchor=anchor)
ROWS=[C-38,C-8,C+22]
def foot(x,y,c):
    d.ellipse(((x-5)*S,(y-6)*S,(x-1)*S,(y+2)*S),fill=c); d.ellipse(((x+1)*S,(y-3)*S,(x+5)*S,(y+5)*S),fill=c)
def heart(x,y,c):
    for ox in (-2.5,2.5): d.ellipse(((x+ox-3)*S,(y-4)*S,(x+ox+3)*S,(y+2)*S),fill=c)
    d.polygon([((x-5.5)*S,(y-0.5)*S),((x+5.5)*S,(y-0.5)*S),(x*S,(y+5)*S)],fill=c)
def batt(x,y,c):
    d.rounded_rectangle(((x-6)*S,(y-4)*S,(x+5)*S,(y+4)*S),radius=S,outline=c,width=S)
    d.rectangle(((x+5)*S,(y-2)*S,(x+7)*S,(y+2)*S),fill=c); d.rectangle(((x-4)*S,(y-2)*S,(x+2)*S,(y+2)*S),fill=c)
def sun(x,y,c):
    d.ellipse(((x-3)*S,(y-3)*S,(x+3)*S,(y+3)*S),fill=c)
    for i in range(8):
        a=math.pi*i/4; d.line(((x+5*math.cos(a))*S,(y+5*math.sin(a))*S,(x+8*math.cos(a))*S,(y+8*math.sin(a))*S),fill=c,width=2*S)
# (ícones, valores e barras das 3 linhas de dados são desenhados no código – personalizáveis)
sun(C-24,224,(255,220,0))
bg=im.resize((N,N),Image.LANCZOS)
bg.save(f"{R}/drawables/bg.png")

# (hora e barras são desenhadas no código: letra e cores escolhidas no menu – ver definicoes.txt)

# ---------------- Resource XML ----------------
bmps=['    <bitmap id="LauncherIcon" filename="launcher_icon.png" />',
      '    <bitmap id="Bg" filename="bg.png" dithering="none" />']
open(f"{R}/drawables/drawables.xml","w").write("<drawables>\n"+"\n".join(bmps)+"\n</drawables>\n")

# launcher icon
ic=Image.new("RGB",(40,40),(4,20,28)); idr=ImageDraw.Draw(ic)
idr.text((20,21),"A",font=font(30,900,75),fill=(0,230,200),anchor="mm"); ic.save(f"{R}/drawables/launcher_icon.png")

# strings, propriedades e definições: gen_definicoes (definicoes.txt); letras da hora: gen_letras (altura 61)

# Ajustar todas as imagens à paleta de 64 cores do ecrã (sem dithering)
import runpy, sys
sys.argv=["snap_mip.py", R]
runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "snap_mip.py"), run_name="__main__")
