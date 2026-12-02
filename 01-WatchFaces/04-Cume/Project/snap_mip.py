# Converts the images to the MIP screen palette (64 colours: 00/55/AA/FF per channel), without dithering.
import sys, glob, os
from PIL import Image
LV=(0,85,170,255)
LUT=[min(LV,key=lambda v:abs(v-i)) for i in range(256)]
def snap(path):
    im=Image.open(path)
    if im.mode=="RGBA":
        r,g,b,a=im.split(); im=Image.merge("RGBA",(r.point(LUT),g.point(LUT),b.point(LUT),a))
    else:
        im=im.convert("RGB"); im=Image.merge("RGB",[c.point(LUT) for c in im.split()])
    im.save(path)
d=sys.argv[1]
for p in glob.glob(f"{d}/drawables/*.png"): snap(p)
x=f"{d}/drawables/drawables.xml"; s=open(x).read().replace('dithering="floyd_steinberg"','dithering="none"'); open(x,"w").write(s)
print("ok",d)
