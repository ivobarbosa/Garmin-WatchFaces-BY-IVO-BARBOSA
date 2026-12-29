# Aurora v3: small label/value fonts (Roboto, SIL OFL) for 240/260/280 px.
# Usage: python aurora_fonts.py <Roboto[wdth,wght].ttf> <out_dir>
# Writes <out>/260, <out>/240, <out>/280 with rotulo/valor/valorp (.fnt/.png). "base" = baseline, used with getFontAscent.
import os, sys
from PIL import Image, ImageDraw, ImageFont
TTF=sys.argv[1]; OUT=sys.argv[2]
SETS={"rotulo":("ABCDEFGHIJKLMNOPQRSTUVWXYZÁÉÍÓÚÂÊÔÃÕÇ0123456789./-% bpmkcal",650,75),
      "valor":("0123456789%-.:°km ",700,90),
      "valorp":("0123456789%-.:°km ",700,90)}
CAPS={"240":{"rotulo":9,"valor":15,"valorp":11},"260":{"rotulo":10,"valor":16,"valorp":12},"280":{"rotulo":11,"valor":18,"valorp":13}}
def font(sz,w,wd):
    f=ImageFont.truetype(TTF,sz);f.set_variation_by_axes([w,wd]);return f
def fit(cap,w,wd):
    for sz in range(6,80):
        f=font(sz,w,wd);b=f.getbbox("H",anchor="ls")
        if -b[1]>=cap: return f
def write(od,name,f,chars):
    bbs={c:f.getbbox(c,anchor="ls") for c in chars}
    top=min(b[1] for b in bbs.values()); bot=max(b[3] for b in bbs.values())
    lh=bot-top; base=-top
    aw=256; x=y=1; rowh=0; pl=[]
    for c in chars:
        b=bbs[c]; w=max(1,b[2]-b[0]); h=max(1,b[3]-b[1])
        m=Image.new("L",(w,h),0)
        if c!=" ": ImageDraw.Draw(m).text((-b[0],-b[1]),c,font=f,fill=255,anchor="ls")
        if x+w+1>aw: x=1;y+=rowh+1;rowh=0
        pl.append((c,m,x,y,b[0],b[1]-top,int(round(f.getlength(c))))); x+=w+2; rowh=max(rowh,h)
    ah=1<<(y+rowh+1).bit_length()
    A=Image.new("RGBA",(aw,ah),(255,255,255,0))
    L=[f'info face="{name}" size={lh} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
       f'common lineHeight={lh} base={base} scaleW={aw} scaleH={ah} pages=1 packed=0',f'page id=0 file="{name}.png"',f'chars count={len(pl)}']
    for c,m,x,y,xo,yo,adv in pl:
        A.paste(Image.new("RGBA",m.size,(255,255,255,255)),(x,y),m)
        L.append(f"char id={ord(c)} x={x} y={y} width={m.size[0]} height={m.size[1]} xoffset={xo} yoffset={yo} xadvance={adv} page=0 chnl=15")
    # grey PNG without alpha: with alpha the compiler makes every edge pixel solid and small letters clog
    A.split()[-1].save(f"{od}/{name}.png"); open(f"{od}/{name}.fnt","w",encoding="utf-8").write("\n".join(L)+"\n")
for res,caps in CAPS.items():
    od=os.path.join(OUT,res);os.makedirs(od,exist_ok=True)
    for name,(chars,w,wd) in SETS.items():
        write(od,name,fit(caps[name],w,wd),chars)
print("ok")
