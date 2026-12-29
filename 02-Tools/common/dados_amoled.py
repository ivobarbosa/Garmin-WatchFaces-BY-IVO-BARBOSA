# "Dados" font for the AMOLED sizes (390/416/454): same as dados_fonts.py, scaled. Usage: python dados_amoled.py <RobotoCondensed[wght].ttf> <Project>
import sys,re,os
from PIL import ImageFont
TTF,P=sys.argv[1:3]
s=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'dados_fonts.py'),encoding='utf-8').read().split('for r,cap in((')[0]
exec(s)
def fit(cap):
    for sz in range(6,90):
        f=ImageFont.truetype(TTF,sz)
        a=f.get_variation_axes(); f.set_variation_by_axes([700,75] if len(a)>1 else [700])
        if -f.getbbox("H",anchor="ls")[1]>=cap: return f
src=re.sub(r'pad=6;','pad=PAD;',s[s.index('def write'):]).replace('aw=256','aw=512'); exec(src)
for d,cap,PAD in(('390x390',21,9),('416x416',22,10),('454x454',24,11)):
    od=os.path.join(P,'resources-round-'+d,'fonts')
    if os.path.isdir(od): write(od,cap)
