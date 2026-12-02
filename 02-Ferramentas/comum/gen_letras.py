# Gera as três letras da hora do projeto (Segmentos/LCD, Condensada, Itálico) com a altura de dígito pedida.
# Uso: python gen_letras.py <altura_px>   →  resources/fonts/hora_lcd|hora_cond|hora_ital (.fnt/.png) + fonts.xml
# A opção "Garmin" usa a letra do relógio (Graphics.FONT_NUMBER_HOT) e não precisa de ficheiros.
# Autor: Ivo Barbosa
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,"resources","fonts")
H=int(sys.argv[1]) if len(sys.argv)>1 else 56
os.makedirs(OUT,exist_ok=True)
S=4
AN="/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
RF="/usr/share/fonts/truetype/google-fonts/ofl/roboto/Roboto-Italic[wdth,wght].ttf"

def write(name, glyphs, lh):
    """glyphs: [(char, L-image, xoffset, yoffset, xadvance)]"""
    aw=512; x=y=1; rowh=0; places=[]
    for c,img,xo,yo,adv in glyphs:
        w,h=img.size
        if x+w+1>aw: x=1; y+=rowh+1; rowh=0
        places.append((c,img,x,y,xo,yo,adv)); x+=w+2; rowh=max(rowh,h)
    ah=1<<(y+rowh+1).bit_length()
    A=Image.new("RGBA",(aw,ah),(255,255,255,0))
    L=[f'info face="{name}" size={lh} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
       f'common lineHeight={lh} base={lh} scaleW={aw} scaleH={ah} pages=1 packed=0', f'page id=0 file="{name}.png"', f'chars count={len(places)}']
    for c,img,x,y,xo,yo,adv in places:
        A.paste(Image.new("RGBA",img.size,(255,255,255,255)),(x,y),img)
        L.append(f"char id={ord(c)} x={x} y={y} width={img.size[0]} height={img.size[1]} xoffset={xo} yoffset={yo} xadvance={adv} page=0 chnl=15")
    A.save(f"{OUT}/{name}.png"); open(f"{OUT}/{name}.fnt","w").write("\n".join(L)+"\n")

def from_ttf(name, font):
    bbs={c:font.getbbox(c,anchor="ls") for c in "0123456789:"}
    top=min(bbs[c][1] for c in "0123456789"); bot=max(bbs[c][3] for c in "0123456789")
    adv=int(round(max(font.getlength(d) for d in "0123456789"))); gl=[]
    for c,b in bbs.items():
        w=max(1,b[2]-b[0]); h=max(1,b[3]-b[1])
        m=Image.new("L",(w,h),0); ImageDraw.Draw(m).text((-b[0],-b[1]),c,font=font,fill=255,anchor="ls")
        if c==":": gl.append((c,m,b[0],b[1]-top,int(round(font.getlength(c)))))
        else: gl.append((c,m,b[0]+int(round((adv-font.getlength(c))/2)),b[1]-top,adv))
    write(name,gl,bot-top)

def fit(path, var=None):
    # tamanho de letra cujos dígitos têm altura H
    for sz in range(20,200):
        f=ImageFont.truetype(path,sz)
        if var: f.set_variation_by_axes(var)
        b=[f.getbbox(c,anchor="ls") for c in "0123456789"]
        if max(x[3] for x in b)-min(x[1] for x in b)>=H: return f
    return f

# --- Segmentos (LCD) ---
SEG={'0':'abcdef','1':'bc','2':'abged','3':'abgcd','4':'fgbc','5':'afgcd','6':'afgedc','7':'abc','8':'abcdefg','9':'abcdfg'}
SL=.12; W=round(H*0.57); T=max(3,round(H/7)); GP=max(2,round(H/11))
def segp(x,y,w,h,t):
    g=t*.55; hy=h/2
    P=lambda px,py:((x+px+(h-py)*SL)*S,(y+py)*S)
    raw={'a':[(g,0),(w-g,0),(w-t-g*.2,t),(t+g*.2,t)],'b':[(w,g),(w,hy-g),(w-t*.4,hy-g*.4),(w-t,hy-t/2-g*.2),(w-t,t+g*.2)],
     'c':[(w,hy+g),(w,h-g),(w-t,h-t-g*.2),(w-t,hy+t/2+g*.2),(w-t*.4,hy+g*.4)],'d':[(t+g*.2,h-t),(w-t-g*.2,h-t),(w-g,h),(g,h)],
     'e':[(0,hy+g),(t*.4,hy+g*.4),(t,hy+t/2+g*.2),(t,h-t-g*.2),(0,h-g)],'f':[(0,g),(t,t+g*.2),(t,hy-t/2-g*.2),(t*.4,hy-g*.4),(0,hy-g)],
     'g':[(t*.6+g*.3,hy-t/2),(w-t*.6-g*.3,hy-t/2),(w-t*.1-g*.3,hy),(w-t*.6-g*.3,hy+t/2),(t*.6+g*.3,hy+t/2),(t*.1+g*.3,hy)]}
    return raw
gw=int(W+H*SL)+2; gl=[]
for c in "0123456789":
    m=Image.new("L",(gw*S,H*S),0); md=ImageDraw.Draw(m)
    for k,pts in segp(0,0,W,H,T).items():
        if k in SEG[c]: md.polygon([((px+(H-py)*SL+1)*S,py*S) for px,py in pts],fill=255)
    gl.append((c,m.resize((gw,H),Image.LANCZOS),0,0,W+GP))
cw=round(T*1.5)+2; m=Image.new("L",(cw*S,H*S),0); md=ImageDraw.Draw(m)
for yy in (H*.3,H*.7):
    cx=cw/2+(H-yy)*SL*0.5; md.rectangle(((cx-T/2)*S,(yy-T/2)*S,(cx+T/2)*S,(yy+T/2)*S),fill=255)
gl.append((":",m.resize((cw,H),Image.LANCZOS),0,0,cw+GP))
write("hora_lcd",gl,H)
# --- Condensada (Anton) e Itálico (Roboto Black Italic) ---
from_ttf("hora_cond",fit(AN))
from_ttf("hora_ital",fit(RF,[900,75]))
open(f"{OUT}/fonts.xml","w").write('<fonts>\n'
  '    <font id="HoraLcd" filename="hora_lcd.fnt" antialias="true" />\n'
  '    <font id="HoraCond" filename="hora_cond.fnt" antialias="true" />\n'
  '    <font id="HoraItal" filename="hora_ital.fnt" antialias="true" />\n</fonts>\n')
print("letras da hora geradas, altura",H)
