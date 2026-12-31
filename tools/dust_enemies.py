"""Build the original four-frame Dust billboard sheets from the project root."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
from math import sin, cos, pi

OUT = Path("art/enemies/de_dust_2x2")
INK, DARK, WHITE, GOLD = "#100b25", "#35213d", "#fff5ce", "#ffb03c"
RED, CYAN, BLUE = "#ff305a", "#52fbff", "#1685c5"
SAND, RUST, BROWN = "#eaa262", "#b75338", "#683034"

def box(x,y,r,b,c):
    d.rectangle((x,y,r,b),c)

def oval(x,y,w,h,c):
    d.ellipse((x-w,y-h,x+w,y+h),c)

def poly(c,*points):
    d.polygon(points,c)

def line(c,w,*points):
    d.line(points,c,w)

def limb(a,b,c,light,width=7):
    line(INK,width+2,a,b)
    line(c,width,a,b)
    line(light,max(1,width//3),(a[0]-1,a[1]),(b[0]-1,b[1]))

def boots(f,c,light):
    for side in (-1,1):
        k = (f*2-1)*side if f<2 else 0
        x = 32+side*(7+k)
        y = 57+k*2
        limb((32+side*5,38),(x,y),c,light,8)
        box(x-4,y-3,x+4,y+3,INK)
        box(x-3,y-2,x+3,y,DARK)
        line(light,1,(x-3,y),(x+2,y))

def mummy(f):
    boots(f,RUST,SAND)
    for s in [-1,1]:
        for j in range(4):
            x=32+s*7
            line(WHITE,2,(x-3,41+j*4),(x+3,43+j*4))
    for i in range(9):
        y = 18+i*3
        w = 10-i//3
        box(32-w,y,32+w,y+3,BROWN)
        line(SAND,3,(33-w,y),(31+w,y+2))
        line(WHITE,1,(33-w,y-1),(28+w,y+1))
    line(BROWN,4,(23,18),(40,36))
    line(GOLD,2,(22,18),(40,35))
    poly(SAND,(23,37),(32,39),(28,53),(23,46))
    box(23,36,40,39,DARK)
    box(29,35,34,40,GOLD)
    box(30,36,33,39,BLUE)
    y=7+(f==1)
    oval(32,y+5,8,9,BROWN)
    for j in (0,3,10,13):
        line(SAND,3,(26,y+j-1),(38,y+j))
        line(WHITE,1,(26,y+j-2),(35,y+j-1))
    box(25,y+4,39,y+8,INK)
    for x in (27,34): box(x,y+5,x+3,y+6,CYAN)
    line(WHITE,2,(25,y+2),(16,y+6),(9,y+4+f))
    line(GOLD,2,(40,17),(45,19),(44,24))
    a,b = (14,30+f*3),(48,28-f*3)
    if f==2: a,b=(21,33),(44,17)
    for shoulder,hand in [((22,21),a),((42,21),b)]:
        limb(shoulder,hand,RUST,SAND)
        oval(*hand,4,4,SAND)
        line(WHITE,2,(hand[0]-3,hand[1]),(hand[0]+3,hand[1]-1))
    x,y = (32,7) if f==2 else (52,12)
    limb((2*b[0]-x,2*b[1]-y),(x,y),BROWN,GOLD,4)
    poly("#796685",(x-4,y-4),(x+3,y-3),(x+9,y-7),(x+10,y+9),(x+3,y+5),(x-4,y+4))
    line(WHITE,2,(x+9,y-6),(x+10,y+8))
    box(x-2,y-4,x+1,y+5,GOLD)

def terrorist(f):
    boots(f,"#263855","#557297")
    poly(RUST,(20,17),(42,17),(46,29),(39,42),(24,42),(18,24))
    box(22,20,41,39,INK)
    for i in range(4):
        x=23+5*i
        box(x,27,x+3,35,"#4c4a48")
        box(x,27,x+3,29,"#a2a16c")
    line(RED,3,(19,18),(30,25),(43,18))
    y = 4+(f==0)
    oval(32,y+8,8,10,INK)
    oval(31,y+6,7,7,"#3e3851")
    box(24,y+6,40,y+10,INK)
    box(26,y+7,38,y+9,SAND)
    box(28,y+7,30,y+8,RED)
    box(35,y+7,37,y+8,RED)
    box(29,y+14,35,y+15,RUST)
    line(RED,2,(24,y+4),(40,y+3),(46,y+7))
    for s in (-1,1):
        k=s*(2*f-1) if f<2 else 0
        elbow=(32+s*15,29+k*3)
        hand=(32+s*(13 if f!=2 else 10),26+k*7 if f!=2 else 17)
        limb((32+s*10,21),elbow,BROWN,SAND)
        limb(elbow,hand,RUST,SAND)
        oval(*hand,4,4,INK)
        x,y=hand
        tip=(x+5*s,y-8)
        limb((x-2*s,y+3),tip,BROWN,GOLD,3)
        joint=(x+s*10,y-10 if f==2 else y-5)
        line(WHITE,1,tip,joint)
        for pt in [tip,joint]: oval(*pt,1,1,CYAN)
        limb(joint,(x+16*s,y-13) if f==2 else (x+14*s,y+6),BROWN,GOLD,3)

def steroidos(f):
    boots(f,INK,"#7a3554")
    poly(BROWN,(13,21),(22,12),(42,12),(51,21),(42,42),(22,42))
    for s in (-1,1):
        x = 32+s*7
        oval(x,21,9,7,RUST)
        oval(x-1,20,8,5,SAND)
        line(WHITE,1,(x-4,17),(x+2,16))
        for j in range(3):
            oval(32+4*s,30+4*j,3,2,SAND)
        x=32+s*17
        oval(x,20,8,7,BROWN)
        oval(x,19,7,6,SAND)
        oval(x-1,17,4,2,WHITE)
        x=32+22*s
        oval(x,28,7,9,RUST)
        oval(x-1,27,5,7,SAND)
        hand=(32+12*s,20) if f==2 else (32+20*s,41+s*(1-2*f)*2)
        limb((x,31),hand,RUST,SAND,11)
        oval(*hand,8,8,INK)
        oval(hand[0]-1,hand[1]-1,6,6,DARK)
        for j in range(3):
            u=hand[0]-5+j*4
            box(u,hand[1]-5,u+2,hand[1]-1,RED)
    box(21,40,43,44,INK)
    box(29,40,35,43,GOLD)
    box(25,4,39,16,RUST)
    box(26,4,37,14,SAND)
    box(26,3,38,5,INK)
    box(24,7,40,9,INK)
    box(26,8,38,8,CYAN)
    box(29,12,35,14,INK)
    line(WHITE,1,(29,12),(35,12))

def mage(f):
    poly("#42225b",(24,14),(40,14),(54,62),(10,62))
    poly("#8948b2",(24,18),(33,30),(17,59),(13,59))
    poly("#69398f",(35,19),(42,28),(48,58),(38,57))
    for s in [-1,1]:
        line(GOLD,2,(32+s*4,24),(32+s*9,58),(32+18*s,59))
        hand=(32+s*22,12 if f==2 else 32+s*(f*4-2))
        limb((32+s*9,22),hand,"#69398f","#aa62ca",9)
        oval(*hand,4,4,GOLD)
        x,y=hand
        oval(x,y-5,6 if f==2 else 4,6,RED)
        poly("#ff7426",(x-4,y-5),(x-3,y-11),(x,y-8),(x+2,y-12),(x+4,y-4))
        oval(x,y-4,2,4,WHITE)
    oval(32,13,11,12,"#713da6")
    oval(32,14,8,9,INK)
    for j in (4,8):
        line(GOLD,3,(22,j),(32,j+4),(42,j))
    poly(CYAN,(32,5),(35,9),(32,13),(29,9))
    box(26,14,30,15,GOLD)
    box(34,14,38,15,GOLD)
    line(GOLD,2,(22,18),(32,29),(42,18))
    poly(CYAN,(32,24),(36,29),(32,35),(28,29))
    line(GOLD,2,(23,39),(41,39))

def scorpion(f):
    # An articulated stinger arches above the claws.
    tail=[(48,38),(60,31),(66,22),(63,12),(55,7),(46,9),(41,15)]
    if f==2: tail=[(48,38),(59,30),(62,22),(56,17),(48,19),(44,26),(47,36)]
    for x,y in tail:
        oval(x,y,6,6,INK)
        oval(x,y,5,5,RUST)
        oval(x-1,y-2,4,2,GOLD)
    x,y=tail[-1]
    poly("#9dff4b",(x-5,y-2),(x+5,y+1),(x+2,y+12))
    for s in [-1,1]:
        for j in range(4):
            x=48+s*(24+j*4)
            y=25+j*7+(2*f-1)*s*2 if f<2 else 27+j*7
            line(INK,6,(48+s*8,36+j*3),(x,y),(x+s*6,y+11))
            line(GOLD,3,(48+s*8,36+j*3),(x,y),(x+s*6,y+9))
        x=48+s*(23 if f==2 else 32)
        y=51 if f==2 else 42+s*(f*4-2)
        limb((48+s*11,45),(x,y),BROWN,RUST,8)
        oval(x,y,11,10,BROWN)
        oval(x,y-2,10,7,RUST)
        for k in (-1,1):
            poly(GOLD,(x+3*k,y),(x+11*k,y-4),(x+11*k,y+6),(x+4*k,y+12),(x+6*k,y+4))
    oval(48,41,17,14,BROWN)
    for j in range(3):
        oval(48,34+6*j,11+j*2,6,RUST)
        line(GOLD,2,(39-j,32+6*j),(46,34+6*j),(56+j,32+6*j))
    oval(48,49,12,7,INK)
    for s in [-1,1]:
        line("#afff40",3,(48+8*s,46),(48+3*s,49))
        poly(WHITE,(48+3*s,53),(48+7*s,52),(48+4*s,60))

def drone(f):
    for s in (-1,1):
        for j in (0,1):
            x=48+s*(23+8*j)
            y=13+18*j
            limb((48,33),(x,y+5),DARK,BLUE,5)
            box(x-5,y,x+5,y+8,INK)
            box(x-4,y+2,x+4,y+5,CYAN)
            line("#54809b",3,(x-14,y),(x+14,y))
            line(WHITE,2,(x-13,y-(1-2*f)*2),(x+13,y+(1-2*f)*2))
        limb((48+9*s,38),(48+14*s,55),INK,BLUE,4)
        line(CYAN,2,(48+10*s,55),(48+20*s,55))
    poly(INK,(28,22),(39,14),(58,14),(68,22),(61,40),(48,49),(35,40))
    poly("#617490",(29,22),(41,15),(56,15),(67,22),(59,27),(37,27))
    line(WHITE,2,(34,21),(41,16),(55,16))
    box(36,28,60,33,RED)
    oval(48,31,10,10,DARK)
    oval(48,31,8,8,BLUE)
    oval(48,31,5,5,CYAN)
    oval(47,29,2,2,WHITE)
    if f==2:
        for i in range(8):
            a=i*pi/4
            line(CYAN,2,(48,32),(48+int(16*cos(a)),32+int(19*sin(a))),(48+int(21*cos(a+.2)),32+int(25*sin(a+.2))))
        oval(48,32,8,8,WHITE)

def sheet(name,draw,width):
    global d
    strip=Image.new("RGBA",(width*4,64))
    for frame in range(4):
        im=Image.new("RGBA",(width,64))
        d=ImageDraw.Draw(im)
        draw(0 if frame==3 else frame)
        alpha=im.getchannel("A")
        outlined=Image.new("RGBA",im.size,INK)
        outlined.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
        if frame==3:
            im=Image.blend(im,Image.new("RGBA",im.size,"#ffb1ba"),.68)
            im.putalpha(alpha)
        outlined.alpha_composite(im)
        strip.alpha_composite(outlined,(frame*width,0))
    strip.save(OUT/(name+".png"),optimize=True)

if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    for name,draw in [('mumiya',mummy),('terrorist',terrorist),('steroidos',steroidos),
                      ('scorpion',scorpion),('desert_mage',mage),('drone',drone)]:
        sheet(name,draw,96 if draw in (scorpion,drone) else 64)
