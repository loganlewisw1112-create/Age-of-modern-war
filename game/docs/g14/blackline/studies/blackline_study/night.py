# night.py : grade(img) -> img. Turns a finished day picture into a moonlit night: cold and dark, thin moon edges on black machines, while everything that burns or
# glows (flames, red lights, muzzle flashes, tracers, explosions) stays hot and really lights the ground and hulls round it. Plain PIL, no numpy. RGB or RGBA in, same mode out.
from PIL import Image, ImageChops as C, ImageFilter
def _night(gain):      # one curve per channel: soot stays soot, open ground goes to deep blue, only the bright edges keep a moon glint
    o=[]
    for v in range(256):
        x=v/255; y=0.022+0.44*x+0.95*max(0.0,x-0.60)**1.2
        o.append(min(255,int(255*y*gain+.5)))
    return o
MOON=_night(.50)+_night(.76)+_night(1.24)      # red, green, blue
def _ramp(a,b): return [min(255,max(0,int(255*(v-a)/(b-a)))) for v in range(256)]
WARM,CORE,BRIGHT=_ramp(58,112),_ramp(236,250),_ramp(96,150)
def _mul(k): return [min(255,int(v*k+.5)) for v in range(256)]*3
def heat(rgb):      # 0..255 mask of everything that shines by itself
    r,g,b=rgb.split(); top=C.lighter(r,g); warm=C.darker(C.subtract(top,b).point(WARM),top.point(BRIGHT))
    return C.lighter(warm,C.darker(r.point(CORE),C.subtract(r,b).point(_ramp(18,34))))
def grade(img):
    al=img.getchannel('A') if img.mode=='RGBA' else None; rgb=img.convert('RGB'); W=rgb.width; u=W/1800
    m=heat(rgb); hot=Image.composite(rgb,Image.new('RGB',rgb.size),m)
    # the light thrown: a tight one and a wide one, small lamps stay small because they hold few pixels. Gain is given in steps between blurs, so the faint far light has no bands
    sm=hot.resize((max(1,W//3),max(1,rgb.height//3)),Image.BOX); g=ImageFilter.GaussianBlur
    n1=sm.filter(g(3*u)); f1=n1.resize((max(1,W//8),max(1,rgb.height//8)),Image.BOX).filter(g(4*u)).point(_mul(1.7)); f2=f1.filter(g(8*u)).point(_mul(2.6))
    w2=f1.filter(g(9*u)).point(_mul(1.6)).filter(g(23*u)).point(_mul(1.8)); w2=w2.filter(g(6*u))
    near,far,wide=n1.point(_mul(1.9)).resize(rgb.size,Image.BILINEAR),f2.resize(rgb.size,Image.BICUBIC),w2.resize(rgb.size,Image.BICUBIC)
    light=C.add(C.add(near,far),wide)
    dark=rgb.point(MOON)
    lit=C.add(dark,C.multiply(rgb.point(_mul(1.25)),light))      # flames show the true colour of what they shine on
    lit=C.add(lit,C.add(near.point(_mul(.26)),far.point(_mul(.10))))      # haze round the light itself
    o=Image.composite(C.add(hot,near.point(_mul(.35))),lit,m)
    if al is not None: o.putalpha(al)
    return o
if __name__=='__main__':
    import sys,time
    im=Image.open(sys.argv[1]).convert('RGB'); t=time.time(); g=grade(im); print(im.size,round(time.time()-t,3),'s'); g.save(sys.argv[2])
