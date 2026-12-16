"""Eight displacement steps for Club Nova's 32 px speaker cones."""
from math import hypot
from PIL import Image

sheet = Image.new('RGB',(128,64))

def mix(a,b,f):
    return tuple(round(x+(y-x)*f) for x,y in zip(bytes.fromhex(a),bytes.fromhex(b)))

for frame in range(8):
    p = frame/7
    for y in range(32):
        for x in range(32):
            dx,dy = x-15.5,y-15.5
            r = hypot(dx,dy)
            lit = max(0, -(dx+dy)/22)
            c = '0a0519'
            if r < 16:
                c = mix('362648','693675',lit)
            if r < 14.5:
                c = '0d071d'
            if r < 13.65:
                c = mix('25133b','573481',p*.72)
            if r < 11.6+1.65*p:
                c = mix('442353','ff2da4',p**2*(.48+lit*.52))
            if r < 10.6+p:
                c = mix('27143e','6532a0',p*.66)
            if r < 8.0+2.35*p:
                c = mix('15092b','311153',lit)
            if r < 6.8+2.35*p:
                c = mix('392150','a43dbe',p*lit)
            if r < 5.6+2.1*p:
                c = '0b0519'
            if r < 3.55+2.0*p:
                c = mix('fc1375','ff4aaf',p)
            if r < 1.3+2.25*p:
                c = mix('fc1375','ffd0ec',p)
            if p>.32 and 13.45<r<14.7 and abs(dx)<p*11:
                c = mix('503a86','2becff',p*.91)
            if abs(dx)==13.5 and abs(dy)==13.5:
                c = '59426a'
            sheet.putpixel((frame%4*32+x,frame//4*32+y),tuple(bytes.fromhex(c)) if isinstance(c,str) else c)
sheet.save('art/speakers.png',optimize=True)
