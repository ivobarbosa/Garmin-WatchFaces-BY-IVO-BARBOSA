# "Dados": medium size font (Roboto Condensed Bold, SIL OFL) between the watch's XTINY (11 px capitals) and TINY (16 px).
# Usage: python dados_fonts.py <Roboto[wdth,wght].ttf> <Project>
# TEXT_JUSTIFY_VCENTER puts the middle of the capitals 3 px below y (the accents count for the height): see FaceText.draw.
# Also turns the time fonts (hora_*.png) into grey PNG without alpha: with alpha the compiler makes every edge pixel solid.
import os, re, sys
from PIL import Image, ImageDraw, ImageFont
TTF,P=sys.argv[1:3]
CH="0123456789%-.:°/+ ABCDEFGHIJKLMNOPQRSTUVWXYZÁÃÇÉÍÓabcdefghijklmnopqrstuvwxyz"
def fit(cap):
    for sz in range(6,60):
        f=ImageFont.truetype(TTF,sz); f.set_variation_by_axes([700,75])
        if -f.getbbox("H",anchor="ls")[1]>=cap: return f
def write(od,cap):
    f=fit(cap); pad=6; lh=cap+2*pad; x=y=1; rowh=0; pl=[]; aw=256
    for c in CH:
        b=f.getbbox(c,anchor="ls"); w=max(1,b[2]-b[0]); h=max(1,b[3]-b[1]); m=Image.new("L",(w,h),0)
        if c!=" ": ImageDraw.Draw(m).text((-b[0],-b[1]),c,font=f,fill=255,anchor="ls")
        if x+w+1>aw: x=1; y+=rowh+1; rowh=0
        pl.append((c,m,x,y,b[0],pad+cap+b[1],round(f.getlength(c)))); x+=w+2; rowh=max(rowh,h)
    A=Image.new("L",(aw,1<<(y+rowh+1).bit_length()),0)
    L=[f'info face="dados" size={lh} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
       f'common lineHeight={lh} base={pad+cap} scaleW={aw} scaleH={A.height} pages=1 packed=0','page id=0 file="dados.png"',f'chars count={len(pl)}']
    for c,m,x,y,xo,yo,adv in pl:
        A.paste(m,(x,y)); L.append(f"char id={ord(c)} x={x} y={y} width={m.width} height={m.height} xoffset={xo} yoffset={yo} xadvance={adv} page=0 chnl=15")
    A.save(od+"/dados.png"); open(od+"/dados.fnt","w",encoding="utf-8").write("\n".join(L)+"\n")
    print(od, {t:round(sum(f.getlength(c) for c in t)) for t in("07:50","28846","4398m","42.2km","QUA 16 DEZ")})
    p=od+"/fonts.xml"; s=open(p,encoding="utf-8").read()
    if 'id="Dados"' not in s: open(p,"w",encoding="utf-8").write(s.replace("</fonts>",'    <font id="Dados" filename="dados.fnt" antialias="true" />\n</fonts>'))
for r,cap in(("resources",14),("resources-round-240x240",13),("resources-round-280x280",15)):
    od=os.path.join(P,r,"fonts")
    if len(sys.argv)<4: write(od,cap)      # 3rd argument: only the time fonts
    for n in os.listdir(od):
        if n.endswith(".png") and n!="dados.png":
            im=Image.open(od+"/"+n)
            if im.mode=="RGBA": im.split()[-1].save(od+"/"+n)
