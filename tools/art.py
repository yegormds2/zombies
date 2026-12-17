"""Rebuild original sprites, type, and tiled material in art/ using Pillow."""
from PIL import Image,ImageDraw
from pathlib import Path
import math,random
random.seed(83)
rnd=random.randint
def new(w,h,c=None):
    global im,d
    im=Image.new('RGBA',(w,h),c or (0,0,0,0))
    d=ImageDraw.Draw(im)
def box(x,y,u,v,c): d.rectangle((x,y,u,v),c)
def line(coords,c,w=1): d.line(coords,c,w)
def poly(coords,c): d.polygon(coords,c)
def save(name): im.save('art/'+name+'.png',optimize=True)
ink='#0b061c'
pink='#ff257e'
cyan='#33f9ff'
white='#fff7db'
gold='#ffab42'
purple='#8c50fd'
glyphs=dict(zip('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:/.-+$[]!%>_?= ', '''
0e11111f111111 1e11111e11111e 0f10101010100f 1e11111111111e 1f10101e10101f
1f10101e101010 0f10101711110f 1111111f111111 0e04040404040e 0702020212120c
11121418141211 1010101010101f 111b1515111111 11191513111111 0e11111111110e
1e11111e101010 0e11111115120d 1e11111e141211 0f10100e01011e 1f040404040404
1111111111110e 11111111110a04 1111111515150a 11110a040a1111 11110a04040404
1f01020408101f 0e11131519110e 040c040404040e 1e01010e10101f 1e01010e01011e
02060a121f0202 1f10101e01011e 0e10101e11110e 1f010204040808 0e11110e11110e
0e11110f01010e 00040400040400 01010204081010 00000000000606 0000001f000000
0004041f040400 040f140e051e04 0e08080808080e 0e02020202020e 04040404040004
19190204081313 00100804081000 0000000000001f 0e110102040004 00001f001f0000 00000000000000
'''.split()))
def label(x,y,s,c,scale=1,slant=0):
    for k,ch in enumerate(s):
        for j,bits in enumerate(bytes.fromhex(glyphs[ch])):
            for i in range(5):
                if bits&(16>>i):
                    a=x+(k*6+i)*scale+round((6-j)*slant)
                    b=y+j*scale
                    box(a,b,a+scale-1,b+scale-1,c)
new(16*6,6*8)
for i in range(32,128): label((i-32)%16*6,(i-32)//16*8,chr(i) if chr(i) in glyphs else '?','white')
save('type')
new(256,160,ink)
sheet=im
for i in range(32):
    new(32,32,ink)
    if i==0: box(0,0,31,31,'white')
    elif i==1:
        for y in range(0,32,8):
            for x in range(-8 if y%16 else 0,32,16):
                box(x,y,x+14,y+6,random.choice(['#452450','#442253','#382448']))
                line((x,y,x+14,y),'#683467')
                for _ in range(6): d.point((x+rnd(0,14),y+rnd(0,6)),'#54285c')
    elif i==2:
        box(1,1,30,30,'#39295b')
        line((1,30,1,1,30,1),'#624770')
        for _ in range(50): d.point((rnd(2,29),rnd(2,29)),'#483468')
    elif i==3:
        for a,c in enumerate(['#42509b','#ffffff','#8d96df','#6964c8','#474390','#302667']):
            box(a,a,31-a,31-a,c)
        for a in range(6,15): box(a,a,31-a,31-a,(48-a,38-a,103-a))
    elif i==4:
        box(0,0,31,31,'#291937')
        for y in range(2,31,4): box(2,y,29,y+1,'#140d24')
    elif i==5:
        box(1,1,30,30,'#763c57')
        box(4,4,27,27,'#3a2543')
        for x in range(5,28,5): box(x,5,x+3,26,'#532b40')
        line((4,4,27,27),'#a25155',3)
        line((4,27,27,4),'#a25155',3)
        for x in [2,29]:
            for y in [2,29]: box(x-1,y-1,x+1,y+1,'#ffaf60')
    elif i==6:
        for r,c in [(15,'#443259'),(13,ink),(11,'#241838'),(8,'#38204b'),(5,ink),(3,pink)]:
            d.ellipse((15-r,15-r,15+r,15+r),c)
    elif i==7:
        for y in range(0,32,4):
            box(0,y,31,y+2,'#4d245f')
            line((0,y,31,y),'#923570')
        for x in range(-8,32,8):
            poly((x,23,x+4,23,x+9,29,x+5,29),gold)
    elif i==8:
        for y in [13,29]:
            for x in range(2,31,5):
                c=random.choice([cyan,pink,gold,purple])
                top=y-rnd(5,9)
                box(x,top,x+2,y,c)
                line((x+1,top-3,x+1,top),c)
                box(x,top+2,x+2,top+3,ink)
            line((0,y+1,31,y+1),pink)
    elif i==9:
        for y in range(1,31,5):
            for x in range(1,31,5): box(x,y,x+2,y+1,random.choice(['#30183f','#64255b',gold,pink]))
    elif i==10:
        for r,c in [(15,'#682459'),(14,pink),(13,ink)]: d.rectangle((15-r,15-r,16+r,16+r),outline=c)
        label(5,8,'CLUB',cyan)
        label(5,18,'NOVA',pink)
    elif i==11:
        for y in range(32):
            if y>13 and y%4==0: continue
            w=int(math.sqrt(15.5**2-(15.5-y)**2))
            line((16-w,y,16+w,y),(255,223-y*6,80+y*3))
    elif i==12:
        for x in range(0,32,4):
            h=rnd(2,13)
            for y in range(h):
                box(x,30-2*y,x+2,31-2*y,[cyan,purple,pink][y//5])
    elif i==13:
        for j in range(0,32,4): line((0,j,31,j),'#442866')
        line((2,0,2,31),cyan)
        line((29,0,29,31),pink)
    elif i==16:
        box(0,0,31,31,'#110f34')
        d.rectangle((0,0,31,31),outline=cyan)
        poly((6,5,15,2,25,5,24,12,16,18,8,13),cyan)
        poly((9,7,15,5,22,7,21,11,16,15,10,11),'#235198')
        line((11,8,16,11,20,8),white,2)
        label(2,21,'ARMOR',white)
    elif i>=14:
        s=['SMG','AMMO','ARMOR','SHOT','RIFL','MOD','BAR','YARD','TECH','STOR','VOLT','NOVA','EXIT','VIP','POOL','2F','1F','3F'][i-14]
        c=[cyan,gold,'#49ffae',pink,cyan,purple][i%6]
        box(0,0,31,31,'#170d32')
        d.rectangle((1,1,30,30),outline=c)
        line((5,5,26,5),c)
        line((5,26,26,26),c)
        label(16-3*len(s),13,s,white)
        for j in [10,15,20]: line((j,21,j+2,21),c)
    sheet.paste(im,(i%8*32,i//8*32))
new(32,32,'#2c0c26')
d.rectangle((0,0,31,31),outline='#ff7339')
poly((16,3,19,9,26,6,23,13,29,16,21,17,19,22,15,18,9,22,10,16,3,13,10,11,8,5,14,9),'#ff7339')
poly((16,8,18,12,23,13,19,15,17,18,14,15,10,14,14,12),gold)
label(1,23,'BLAST',white)
sheet.paste(im,(0,128))
sheet.save('art/club.png')

# A gold supply case. The floating chevron stands out on the dance floor.
new(32,32)
poly((9,1,15,4,22,1,22,4,15,8,9,4),gold)
line((10,1,15,4,21,1),white)
box(6,10,25,14,ink)
box(8,11,23,13,gold)
box(1,13,30,30,ink)
box(2,14,29,28,gold)
box(3,16,28,27,'#733863')
box(5,15,26,28,ink)
line((3,14,28,14),white)
for x in (9,14,19):
    box(x,19,x+2,24,gold)
    box(x,25,x+2,25,white)
    d.point((x+1,18),white)
for x in [2,27]:
    box(x,19,x+2,21,white)
    box(x,27,x+2,30,cyan)
save('supply')
# The infected. Four poses per archetype, broken silhouettes, torn lapels, hot rim light.
enemy_dir = Path('art/enemies')
enemy_dir.mkdir(exist_ok=True)
enemy_names = ['clubgoer', 'runner', 'bouncer', 'mage', 'spider']
for k in range(3):
    new(192,64)
    sheet=im
    for f in range(4):
        new(48,64)
        neon=[cyan,pink,gold][k]
        mid=['#277a94','#b82a67','#bf4b2e'][k]
        deep=['#163457','#521444','#57283f'][k]
        skin=['#86fbc8','#ffae9a','#d5d4ab'][k]
        shade=['#32727b','#9d3956','#857568'][k]
        a=[10,8,15][k]
        j=1 if f==1 else 0
        for side in [-1,1]:
            x=24+side*(5+k)
            y=60 if (side<0)==bool(j) else 55
            end=x+side*(4 if k==1 else 2)
            line((x,34,x+side*3,46,end,y),ink,9+k)
            line((x,34,x+side*3,46,end,y),deep,6+k)
            line((x+side*3,35,x+side*6,46,end+side*3,y),mid,2)
            box(end-5,y-1,end+4,y+2,ink)
            box(end-4,y+2,end+3,y+2,neon)
            box(x-1,46,x+2,48,shade)
        poly((24-a,16+j,23,11,24+a,16+j,31+k,37,24,35,16-k,40),deep)
        poly((24-a,16+j,19,14,24,27,16,36),mid)
        poly((29,14,24+a,16,31+k,31,24,30),mid)
        poly((19,15,29,15,24,32),ink)
        for y in range(20,29,3): line((22,y,25,y+1),skin)
        for side in [-1,1]:
            x=24+side*a
            y=14 if f==2 else (34 if (side==1)==bool(j) else 25)
            z=24+side*(8 if f==2 else a+3)
            line((x,17+j,x+side*3,23,z,y),ink,8)
            line((x,17+j,x+side*3,23,z,y),mid,6)
            line((x,16+j,x+side*4,22,z,y),neon,2)
            box(z-3,y-2,z+2,y+3,shade)
            for u in [-3,0,2]: box(z+u,y-1,z+u+1,y+rnd(3,6),skin)
        x=23+j*2 if f!=3 else 20
        y=3+j
        box(x-6,y,x+5,y+10,ink)
        box(x-5,y+1,x+4,y+10,shade)
        box(x-4,y+2,x+2,y+12,skin)
        box(x-4,y+4,x+4,y+7,ink)
        for u in [-3,2]: box(x+u,y+5,x+u+1,y+6,'#ff164f' if k!=1 else cyan)
        box(x-3,y+9,x+3,y+12,ink)
        for u in [-2,0,1]: line((x+u,y+9,x+u,y+10),white)
        line((x+2,y+11,x+1,y+16),'#ff1440',2)
        if k==1: poly((x-3,y+2,x-4,0,x+6,0,x+2,y+3),neon)
        elif k==0: poly((x-6,y+5,x-8,y,x+5,y-2,x+6,y+2,x-3,y+2),deep)
        else:
            box(x-6,y-1,x+5,y+2,mid)
            box(x-7,y+2,x+6,y+3,neon)
            line((13,24,34,24),gold,2)
        line((x-5,y-1,x+3,y-2),neon)
        if f==3:
            for v in range(64):
                for u in range(48):
                    if im.getpixel((u,v))[3]: d.point((u,v),white if im.getpixel((u,v))[0]>45 else pink)
        sheet.paste(im,(48*f,0))
    sheet.save(enemy_dir / f'{enemy_names[k]}.png')
for k in [3,4]:
    new(192,64)
    sheet=im
    for f in range(4):
        new(48,64)
        if k==3:
            # Flared robe and ragged hem, exposed jaws and cast flames.
            y=1 if f==1 else 0
            poly((21,18,29,18,36,26,33,34,39,60,29,56,24,63,16,57,7,60,14,36,10,27),ink)
            poly((17,26,24,29,20,50,10,58),'#7132cb')
            poly((29,24,34,31,31,35,36,57,27,49),'#391b78')
            line((11,57,17,38,14,27,25,34,35,26,32,38,36,57),purple,2)
            for j in range(4): line((21,34+4*j,24,36+4*j,27,34+4*j),gold)
            poly((10,23,14,12+y,22,y,31,9+y,37,23,31,29,17,29),'#502397')
            line((10,23,14,12+y,22,y,31,9+y,37,23),'#d39aff',2)
            poly((14,23,23,9+y,33,23,28,28,19,28),ink)
            box(18,18+y,29,22+y,'#852c53')
            for side in [-1,1]:
                x=23+side*4
                box(x-1,19+y,x+1,20+y,gold)
                d.point((x,19+y),white)
                x=24+side*15
                h=15 if f==2 else 31+side*(2-y*4)
                line((24+side*8,28,x,35,x,h),ink,7)
                line((24+side*8,28,x,35,x,h),purple,4)
                box(x-3,h-3,x+3,h+1,'#ffcb8b')
                a=5 if f==2 else 3
                poly((x-a,h-4,x-a,h-8,x-2,h-6-a*2,x,h-9,x+3,h-4-a*2,x+a,h-4,x,h-2),'#ff4224')
                box(x-1,h-6-a//2,x+1,h-4,'#ffed59')
            for x in [20,22,24,27]:box(x,24+y,x,26+y,white)
            line((15,12+y,23,7+y,31,12+y),gold)
            box(22,6+y,24,10+y,pink)
        else:
            # Wide, low sprite. Opposite leg pairs alternate while scuttling.
            green='#9bff42'
            for side in [-1,1]:
                for i in range(4):
                    x=23+side*(19-i*2)
                    y=8+i*10+((i+f)%2)*5
                    toe=x+side*3
                    path=(23+side*5,30+i*3,x,y,toe,min(62,y+20))
                    line(path,ink,5)
                    line(path,'#148877',3)
                    line((x-side*2,y+4,x,y,toe,y+12),green)
            d.ellipse((12,4,35,42),ink,outline='#20c480',width=2)
            poly((17,12,23,17,30,12,24,26,22,26),green)
            y=24 if f==2 else 30
            d.ellipse((10,y,37,y+22),'#190d35',outline='#5bee8d',width=2)
            for side in [-1,1]:
                x=23+side*5
                box(x-2,y+6,x+2,y+11,pink)
                box(x,y+7,x+1,y+9,white)
                box(x+side*4,y+4,x+side*4+1,y+6,gold)
                poly((x-2,y+15,x+3,y+15,23+side*3,62),white if f==2 else green)
        if f==3:
            for v in range(64):
                for u in range(48):
                    if im.getpixel((u,v))[3]:d.point((u,v),white if im.getpixel((u,v))[0]>45 else pink)
        sheet.paste(im,(f*48,0))
    sheet.save(enemy_dir / f'{enemy_names[k]}.png')
# Eight poses per firearm. (64,30) is the shared flash anchor.
# At full aim (64,20) sits at the center of the viewport.
weapon_dir = Path('art/weapons')
weapon_dir.mkdir(exist_ok=True)
weapon_names = ['pistol', 'shotgun', 'smg', 'rifle', 'blade']
steel='#614879'
shade='#281c47'
rim='#b595cc'
for k in range(5):
    new(128 if k==4 else 128*8,120)
    sheet=im
    c=[cyan,gold,pink,'#9dff68',cyan][k]
    for frame in range(8 if k!=4 else 1):
        new(128,120)
        t=frame/7
        def hand(x,y,side):
            def pt(a,b): return (x+a*side,y+b)
            poly([pt(-14,8),pt(-6,-5),pt(11,-3),pt(20,8),pt(58,70),pt(6,70),pt(-8,24)],ink)
            poly([pt(-11,9),pt(-5,-3),pt(9,-1),pt(16,9),pt(10,17),pt(-3,21)],steel)
            for a in range(3):
                line([pt(-8+a*3,6+a*4),pt(4+a*3,1+a*4)],shade,3)
                line([pt(-8+a*3,5+a*4),pt(4+a*3,a*4)],rim)
            line([pt(-1,26),pt(21,15)],c,3)
            line([pt(3,33),pt(24,22)],shade,6)
            line([pt(4,35),pt(27,24)],steel)
        if k==4:
            hand(80,75,1)
            poly((37,7,59,25,88,72,70,84,43,36),ink)
            poly((39,11,56,25,84,72,71,80,45,35),cyan)
            poly((39,11,55,26,81,72,72,70),steel)
            line((39,11,71,78),white,2)
            line((57,86,94,63),pink,5)
            sheet.paste(im,(0,0))
            continue
        x=64
        b=x+round([19,26,22,24][k]*(1-t))
        y=30
        v=[65,76,68,74][k]-round(11*t)
        a=[8,10,9,8][k]
        w=[14,19,17,16][k]
        hand(b+8,v+16,1)
        if k: hand(x-10,56,-1)
        # Tapered body, two lit bevels, rear plate and recessed spine.
        poly((x-a-2,y,x+a+2,y,b+w+2,v,b+w+2,v+22,b+9,v+33,
              b-9,v+33,b-w-2,v+22,x-a-2,y+14),ink)
        poly((x-a,y,b-w,v,b-w,v+18,x-a,y+12),shade)
        line((x-a,y+5,b-w,v+8),c,2)
        line((x-a,y+9,b-w,v+14),steel,2)
        poly((x-a,y,x+a,y,b+w,v,b-w,v),steel)
        poly((x-a+3,y,x+a-3,y,b+w-5,v,b-w+5,v),shade)
        line((x-a,y,b-w,v),rim,2)
        line((x+a,y,b+w,v),c,2)
        line((x-a,y,x+a,y),rim)
        for j in range(5):
            q=0.31+j*0.12
            u=round(x+(b-x)*q)
            r=round(y+(v-y)*q)
            h=round(a+(w-a)*q)-4
            line((u-h,r,u+h,r),ink,3)
            line((u-h,r-1,u+h,r-1),steel)
        box(b-w,v,b+w,v+20,shade)
        box(b-w+3,v+4,b+w-3,v+17,ink)
        line((b-w,v,b+w,v),rim,2)
        for side in [-1,1]:
            line((b+side*(w-2),v+3,b+side*(w-2),v+14),steel,2)
        for j in range(3): box(b-7+j*6,v+8,b-5+j*6,v+12,c)
        if k==1:
            for side in [-1,1]:
                line((x+side*6,y,b+side*10,v-2),ink,7)
                line((x+side*6,y,b+side*10,v-2),'#bd5b42',4)
                line((x+side*6,y,b+side*10,v-2),gold)
            for j in range(4):
                u=round(x-a+(b-w-x+a)*(0.5+0.11*j))
                r=round(y+(v-y)*(0.5+0.11*j))
                line((u-4,r+3,u-1,r-1),'#ff693f',3)
        if k in [0,1]:
            # Illuminated front blade and U-shaped notch.
            box(x-2,23,x+2,31,ink)
            box(x-1,23,x+1,26,c)
            h=round(v-5-(v-32)*t)
            box(b-11,h+5,b+11,h+8,ink)
            for side in [-1,1]:
                u=b+side*8
                box(u-3,h-2,u+3,h+6,ink)
                box(u-1,h,u+1,h+2,c)
        else:
            # Open windows let the world remain visible through the reticle.
            u=round(b-3*(1-t))
            r=round(50-30*t)
            if k==2:
                d.rounded_rectangle((u-17,r-13,u+17,r+13),4,ink)
                d.rounded_rectangle((u-15,r-11,u+15,r+11),3,steel)
                d.rounded_rectangle((u-12,r-9,u+12,r+9),2,(0,0,0,0))
                line((u-7,r+11,u+7,r+11),c)
            else:
                for radius,color in [(20,ink),(18,steel),(16,ink),(14,(0,0,0,0))]:
                    d.ellipse((u-radius,r-radius,u+radius,r+radius),color)
                for side in [-1,1]:
                    line((u+side*15,r,u+side*10,r),c)
                    line((u,r+side*15,u,r+side*10),c)
                line((u-5,r-17,u+5,r-17),rim)
        sheet.paste(im,(frame*128,0))
    sheet.save(weapon_dir / f'{weapon_names[k]}.png')
# Title postcard. Reflections, skyline, radio towers and palms.
new(480,270,ink)
def grad(a,b,v): return tuple(round(i+(j-i)*v) for i,j in zip(a,b))
for y in range(189):
    c=grad((12,6,40),(75,21,118),y/100) if y<100 else grad((75,21,118),(255,75,112),(y-100)/89)
    line((0,y,479,y),c)
for i in range(225):
    x,y=rnd(0,479),rnd(0,120)
    d.point((x,y),random.choice(['#714292','#533487','#ae84dc',white]))
for x,y in [(208,28),(427,37),(237,92),(307,16),(35,10)]:
    line((x-2,y,x+2,y),cyan)
    line((x,y-3,x,y+3),white)
for y in range(-65,66):
    if y>0 and y%9<y//16+1:continue
    w=int(math.sqrt(65**2-y*y))
    line((352-w,109+y,352+w,109+y),grad((255,237,132),(255,29,107),(y+65)/130))
for layer in range(3):
    x=0
    while x<480:
        w=rnd(7,23)
        y=rnd(121+layer*15,178)
        if 250<x<291 or 395<x<422:y-=rnd(18,52)
        c=['#97367f','#4c206a','#170f39'][layer]
        box(x,y,x+w,189,c)
        if rnd(0,3)==1:
            box(x+3,y-5,x+w-3,y,c)
            line((x+4,y-17,x+4,y),c)
            d.point((x+4,y-18),pink)
        if layer:
            line((x,y,x,y+12),random.choice([pink,cyan,purple]))
            for a in range(x+3,x+w-1,4):
                for b in range(y+4,187,4):
                    if rnd(0,4)==0: line((a,b,a+1,b),random.choice([pink,gold,'#704bb8']))
        x+=w+1
for y in range(190,270):
    line((0,y,479,y),grad((78,31,111),(9,7,32),(y-190)/80))
    for i in range(14):
        x=rnd(0,479)
        line((x,y,x+rnd(1,15),y),random.choice(['#622f94','#150f44','#4e1a67']))
    x=352+rnd(-19,19)
    line((x-rnd(3,24),y,x+rnd(3,24),y),random.choice([pink,'#b03b91','#75317b']))
def palm(x,y,s):
    poly((x,y,x+3*s,y+47*s,x+29*s,270,x+46*s,270,x+8*s,y+46*s,x+3*s,y),ink)
    for sign in [-1,1]:
        for a in range(4):
            size=[55,78,61,32][a]*s
            angle=[-1,-0.38,0.19,0.6][a]
            for j in range(44):
                t=j/44
                u=x+sign*size*math.cos(angle)*t
                v=y+size*(math.sin(angle)*t+0.66*t*t)
                h=math.sin(t*math.pi)*rnd(8,19)*s
                line((u,v,u+sign*(h*0.32),v+h),ink,max(1,int(s*2)))
                if j<37:line((u,v,u+sign*2,v+1),ink,3)
save('skyline')
sky = im
new(480,270)
palm(446,71,1.18)
palm(248,147,0.68)
palm(465,134,0.85)
save('palms')
im = Image.alpha_composite(sky,im)
d = ImageDraw.Draw(im)
for x in range(228):
    for y in range(270):
        d.point((x,y),grad((7,5,26),im.getpixel((x,y))[:3],0.13+0.87*(x/228)**4))
save('dusk')
new(208,76)
for x,y,s,n in [(7,1,'NEON',6),(2,42,'OUTBREAK',4)]:
    for offset,c in [(5,ink),(3,'#6c205e'),(1,pink),(0,cyan if n==6 else white)]:
        label(x,y+offset,s,c,n,n/2.5)
    for v in range(y,y+7*n):
        for u in range(208):
            if im.getpixel((u,v))[:3] in [(51,249,255),(255,247,219)]:
                t=(v-y)/(7*n)
                c=grad((247,255,255),(26,182,255),t) if n==6 else grad((255,240,224),(255,44,139),t)
                d.point((u,v),c)
save('logo')
