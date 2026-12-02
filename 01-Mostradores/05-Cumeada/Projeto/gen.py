# Gera os recursos do mostrador "Cumeada" v3 (personalizável) (fēnix 7 Pro Solar, 260x260, ecrã MIP 64 cores)
# Autor: Ivo Barbosa
# Regras de legibilidade: só cores sólidas da paleta, sem rótulos minúsculos;
# o texto e os números pequenos são desenhados no código com os tipos de letra do relógio.
from PIL import Image, ImageDraw
import math, os, runpy, sys
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,"resources")
for p in ["drawables","strings"]: os.makedirs(f"{R}/{p}",exist_ok=True)
N=260; C=130; S=4; W=N*S
WH=(255,255,255); DK=(85,85,85); TE=(0,255,170); OR=(255,170,0); RE=(255,0,0); BL=(0,170,255); OR2=(255,85,0)

# ---------- fundo ----------
im=Image.new("RGB",(W,W),(0,0,0)); d=ImageDraw.Draw(im)
AR=125; AW=7; ABOX=((C-AR)*S,(C-AR)*S,(C+AR)*S,(C+AR)*S)
d.arc(ABOX,225-90,315-90,fill=DK,width=AW*S); d.arc(ABOX,45-90,135-90,fill=DK,width=AW*S)
for i in range(120):
    deg=i*3
    if 45<=deg<=135 or 225<=deg<=315: continue
    a=math.radians(deg-90); mj=i%10==0; r1=113 if mj else 118
    d.line(((C+r1*math.cos(a))*S,(C+r1*math.sin(a))*S,(C+125*math.cos(a))*S,(C+125*math.sin(a))*S),fill=WH if mj else DK,width=S*(2 if mj else 1))
d.line((C*S,150*S,C*S,206*S),fill=DK,width=S); d.line(((C-100)*S,177*S,(C+100)*S,177*S),fill=DK,width=S)
BAR_W=58
CH_X0,CH_X1,CH_YB,CH_H=C-54,C+30,226,14
d.line((CH_X0*S,CH_YB*S,CH_X1*S,CH_YB*S),fill=DK,width=S)
BY=240
bg=im.resize((N,N),Image.LANCZOS); bg.save(f"{R}/drawables/bg.png")

# ---------- dígitos da hora: polígonos (desenhados no código, para a cor ser escolhida no menu) ----------
SEG={'0':'abcdef','1':'bc','2':'abged','3':'abgcd','4':'fgbc','5':'afgcd','6':'afgedc','7':'abc','8':'abcdefg','9':'abcdfg'}
SL=.12
def segp(x,y,w,h,t):
    g=t*.55; hy=h/2
    P=lambda px,py:(round(x+px+(h-py)*SL),round(y+py))
    raw={'a':[(g,0),(w-g,0),(w-t-g*.2,t),(t+g*.2,t)],'b':[(w,g),(w,hy-g),(w-t*.4,hy-g*.4),(w-t,hy-t/2-g*.2),(w-t,t+g*.2)],
     'c':[(w,hy+g),(w,h-g),(w-t,h-t-g*.2),(w-t,hy+t/2+g*.2),(w-t*.4,hy+g*.4)],'d':[(t+g*.2,h-t),(w-t-g*.2,h-t),(w-g,h),(g,h)],
     'e':[(0,hy+g),(t*.4,hy+g*.4),(t,hy+t/2+g*.2),(t,h-t-g*.2),(0,h-g)],'f':[(0,g),(t,t+g*.2),(t,hy-t/2-g*.2),(t*.4,hy-g*.4),(0,hy-g)],
     'g':[(t*.6+g*.3,hy-t/2),(w-t*.6-g*.3,hy-t/2),(w-t*.1-g*.3,hy),(w-t*.6-g*.3,hy+t/2),(t*.6+g*.3,hy+t/2),(t*.1+g*.3,hy)]}
    return [[P(*p) for p in raw[k]] for k in "abcdefg"]
DW,DH,DT,GP=32,56,8,5; TY=78
tw=4*DW+4*GP+DT*1.5; x=C-tw/2-8; dx=[]; colon=[]
for i in range(4):
    if i==2:
        cw=DT*1.5
        for yy in (DH*.3,DH*.7):
            cx=x+cw/2+(DH-yy)*SL; colon.append([round(cx-DT/2),round(TY+yy-DT/2),DT,DT])
        x+=cw+GP
    dx.append(x); x+=DW+GP
SEC_X=int(x+1); SEC_Y=TY+DH-8
polys=[segp(dx[i],TY,DW,DH,DT) for i in range(4)]
masks=[sum(1<<"abcdefg".index(c) for c in SEG[str(n)]) for n in range(10)]

# ---------- ícone e XML ----------
ic=Image.new("RGB",(40,40),(0,0,0)); idr=ImageDraw.Draw(ic)
idr.polygon([(3,30),(12,16),(17,23),(24,10),(37,30)],fill=(0,170,170)); idr.line([(3,30),(12,16),(17,23),(24,10),(37,30)],fill=OR,width=2)
ic.save(f"{R}/drawables/launcher_icon.png")
B=['    <bitmap id="LauncherIcon" filename="launcher_icon.png" />','    <bitmap id="Bg" filename="bg.png" dithering="none" />']
open(f"{R}/drawables/drawables.xml","w").write("<drawables>\n"+"\n".join(B)+"\n</drawables>\n")
def mc(v):
    if isinstance(v,(list,tuple)): return "["+", ".join(mc(x) for x in v)+"]"
    return str(v)
L=["// Gerado automaticamente por gen.py – posições e polígonos","module CumeadaLayout {",
   "    // polígonos dos 7 segmentos (a..g) para cada uma das 4 posições da hora",
   f"    const SEG_POLYS = {mc(polys)};",
   "    // segmentos acesos por dígito 0..9 (bit 0 = a ... bit 6 = g)",
   f"    const DIGIT_MASK = {mc(masks)};",
   f"    const COLON = {mc(colon)};",
   f"    const SEC_X = {SEC_X}; const SEC_Y = {SEC_Y};", f"    const BAR_W = {BAR_W};",
   f"    const CH_X0 = {CH_X0}; const CH_X1 = {CH_X1}; const CH_YB = {CH_YB}; const CH_H = {CH_H};",
   f"    const BY = {BY};","}"]
open(os.path.join(HERE,"source","CumeadaLayout.mc"),"w").write("\n".join(L)+"\n")

# ---------- tipos de letra opcionais para a hora (escolhidos no menu "Letra da hora") ----------
# Só números grandes (altura dos dígitos ~56 px, como os segmentos); texto pequeno usa as letras do relógio.
from PIL import ImageFont
os.makedirs(f"{R}/fonts",exist_ok=True)
def hour_font(name,font):
    chars="0123456789:"
    bbs={c:font.getbbox(c,anchor="ls") for c in chars}
    top=min(bbs[c][1] for c in "0123456789"); bot=max(bbs[c][3] for c in "0123456789")
    aw=512; x=y=1; rowh=0; places=[]
    for c in chars:
        b=bbs[c]; w=max(1,b[2]-b[0]); h=max(1,b[3]-b[1])
        if x+w+1>aw: x=1; y+=rowh+1; rowh=0
        places.append((c,b,x,y,w,h)); x+=w+2; rowh=max(rowh,h)
    ah=1<<(y+rowh+1).bit_length()
    A=Image.new("RGBA",(aw,ah),(255,255,255,0))
    lines=[f'info face="{name}" size={bot-top} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
           f'common lineHeight={bot-top} base={bot-top} scaleW={aw} scaleH={ah} pages=1 packed=0',
           f'page id=0 file="{name}.png"', f'chars count={len(places)}']
    for c,b,x,y,w,h in places:
        m=Image.new("L",(w,h),0); ImageDraw.Draw(m).text((-b[0],-b[1]),c,font=font,fill=255,anchor="ls")
        A.paste(Image.new("RGBA",(w,h),(255,255,255,255)),(x,y),m)
        adv=int(round(font.getlength(c))) if c==":" else int(round(max(font.getlength(d) for d in "0123456789")))
        xo=b[0] if c==":" else b[0]+int(round((adv-font.getlength(c))/2))
        lines.append(f"char id={ord(c)} x={x} y={y} width={w} height={h} xoffset={xo} yoffset={b[1]-top} xadvance={adv} page=0 chnl=15")
    A.save(f"{R}/fonts/{name}.png"); open(f"{R}/fonts/{name}.fnt","w").write("\n".join(lines)+"\n")
hour_font("hora_cond",ImageFont.truetype("/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf",64))
fi=ImageFont.truetype("/usr/share/fonts/truetype/google-fonts/ofl/roboto/Roboto-Italic[wdth,wght].ttf",76); fi.set_variation_by_axes([900,75])
hour_font("hora_ital",fi)
open(f"{R}/fonts/fonts.xml","w").write('<fonts>\n    <font id="HoraCond" filename="hora_cond.fnt" antialias="true" />\n    <font id="HoraItal" filename="hora_ital.fnt" antialias="true" />\n</fonts>\n')

# paleta MIP
sys.argv=["snap_mip.py",R]; runpy.run_path(os.path.join(HERE,"snap_mip.py"),run_name="__main__")
print(SEC_X,SEC_Y)
