"""Pixel animation for Club Nova's resident DJ and booth meters."""
import math
from PIL import Image, ImageDraw

black='#0b061a'
navy='#211335'
plum='#59205f'
violet='#9a45fa'
pink='#ff2283'
rose='#ff85b1'
cyan='#27faff'
blue='#168abf'
cream='#fff3cb'
gold='#ffbd48'
skin='#ff955f'
warm='#c25153'
dark='#7d2a49'

def line(points,c,w=1):
    d.line(points,c,w,joint='curve')
def poly(points,c):
    d.polygon(points,c)
def box(x,y,u,v,c):
    d.rectangle((x,y,u,v),c)
def oval(x,y,a,b,c):
    d.ellipse((x-a,y-b,x+a,y+b),c)

def arm(points):
    line(points,black,12)
    line(points,plum,9)
    line([(x-2,y-2) for x,y in points],pink,5)
    line([(x-4,y-4) for x,y in points],rose,1)
    x,y=points[-1]
    oval(x,y,6,5,black)
    oval(x,y,5,4,warm)
    box(x-3,y-3,x+3,y,skin)
    for j in range(3):
        line((x-3+j*3,y,x-3+j*3,y+3),skin)
    line((x-3,y-3,x+2,y-3),cream)

def head(x,y,mouth):
    # Pompadour, headband and cans.
    oval(x,y+2,18,18,black)
    oval(x,y+2,17,17,cyan)
    oval(x,y+3,15,16,navy)
    poly((x-14,y+1,x-10,y-12,x+5,y-16,x+15,y-7,x+13,y+12,
          x+4,y+20,x-5,y+20,x-12,y+13),black)
    poly((x-11,y-3,x+10,y-6,x+11,y+9,x+5,y+17,x-2,y+18,x-9,y+12),dark)
    poly((x-9,y-3,x+8,y-4,x+10,y+9,x+4,y+15,x-4,y+15,x-8,y+11),skin)
    poly((x-12,y+1,x-18,y-6,x-13,y-6,x-15,y-12,x-4,y-12,x+6,y-18,
          x+6,y-14,x+16,y-15,x+13,y-7,x+8,y-3,x-7,y-2),black)
    poly((x-14,y-9,x-7,y-9,x+5,y-16,x+3,y-12,x+14,y-14,x+9,y-9,x-5,y-6),violet)
    line((x-11,y-10,x-6,y-10,x+4,y-16),rose,2)
    for side in [-1,1]:
        u=x+side*15
        box(u-4,y-3,u+4,y+9,black)
        box(u-3,y-2,u+3,y+8,blue)
        box(u-2,y-2,u+2,y+6,cyan)
        line((u,y,u,y+4),cream)
    # Wraparound mirrored shades.
    poly((x-12,y-1,x+12,y-1,x+10,y+7,x+3,y+7,x,y+4,x-3,y+7,x-10,y+7),black)
    line((x-11,y-1,x+11,y-1),cyan,2)
    for u in [x-8,x+3]:
        line((u,y+5,u+4,y+1),blue,2)
        line((u+2,y+5,u+6,y+1),cream)
    line((x,y+5,x-2,y+9,x+1,y+9),warm)
    if mouth==0:
        line((x-4,y+11,x+2,y+12,x+5,y+10),black,2)
    elif mouth==1:
        box(x-5,y+10,x+4,y+13,black)
        line((x-4,y+11,x+3,y+11),cream)
    else:
        oval(x,y+12,5 if mouth==2 else 3,4,black)
        if mouth==2: line((x-3,y+9,x+3,y+9),cream,2)
        line((x-1,y+14,x+1,y+14),pink)

def consoles(beat):
    poly((6,62,89,62,95,76,95,79,0,79,0,76),black)
    line((5,63,90,63),violet,2)
    for x in (20,75):
        for radius,height,c in [(16,7,blue),(14,6,navy),(10,4,black),(5,2,pink)]:
            oval(x,70,radius,height,c)
        a=beat*math.pi/4
        line((x+round(math.cos(a)*8),70+round(math.sin(a)*3),
              x+round(math.cos(a)*13),70+round(math.sin(a)*5)),cream,2)
    for k in range(4):
        x=38+k*6
        line((x,65,x,74),plum,2)
        y=67+(k*3+beat)%7
        box(x-1,y,x+2,y+1,[cyan,gold,pink,cream][k])
    line((0,78,95,78),cyan,2)

sheet=Image.new('RGBA',(8*96,3*80))
for f in range(24):
    im=Image.new('RGBA',(96,80))
    d=ImageDraw.Draw(im)
    performing=f<8
    pose=(f-12)//4
    x=48+([-4,-2,0,2,4,3,0,-3][f] if performing else (2 if pose==2 else 0))
    y=[25,22,20,23,25,22,20,23][f] if performing else (19 if pose==2 else 21)
    # White lapels, midnight undershirt and chain.
    poly((x-8,33,x+8,33,x+28,43,x+22,70,x-22,70,x-28,43),black)
    box(x-6,33,x+6,44,warm)
    for side in (-1,1):
        poly((x+side*8,35,x+side*27,43,x+side*21,66,x+side*7,66),pink)
        poly((x+side*8,35,x+side*17,41,x+side*13,46,x+side*17,48,
              x+side*6,63),cream if side<0 else rose)
        line((x+side*9,39,x+side*6,50,x,54),gold,2)
        line((x+side*24,44,x+side*20,63),plum,3)
    box(x-2,53,x+2,57,gold)
    head(x,y,f%4 if f>=12 else 0)
    consoles(f if performing else 0)
    if performing:
        left=[(17,67),(14,66),(19,65),(25,67),(29,70),(26,73),(20,72),(15,70)][f]
        right=[(59,68),(54,69),(48,67),(60,57),(74,38),(67,27),(65,24),(72,39)][f]
    elif pose==2:
        left=(10,13)
    elif pose==1:
        left=(x-17,y+4)
    else:
        left=(29,65)
    elbow=(11,57) if left[1]>40 else (8,36)
    arm([(x-21,45),elbow,left])
    if pose==2:
        box(5,3,9,13,black)
        box(6,4,8,13,skin)
        line((6,4,6,11),cream)
    if performing or f==8:
        if f==8: right=(67,66)
        arm([(x+21,45),(82,53) if right[1]<46 else (81,58),right])
    else:
        # Mic rises from the console, then stays at the corner of the mouth.
        mx,my=[(76,57),(68,46),(59,37)][f-9] if f<12 else (x+9,y+12)
        right=(mx+8,my+7)
        arm([(x+21,45),(82,54),right])
        line((mx+14,my+14,mx,my),black,7)
        line((mx+13,my+12,mx,my),violet,2)
        oval(mx,my,6,6,black)
        oval(mx,my,4,4,'#815993')
        line((mx-4,my+1,mx+1,my-4),cream,2)
        line((mx+1,my+6,mx+6,my+1),cyan,2)
        for j in range(3):
            line((mx+6+j*2,my+10+j*2,mx+10+j*2,my+6+j*2),skin,2)
        if f>=12 and f%4 in (1,2):
            for j in range(3):
                line((x-16,y+11+j*3,x-22,y+9+j*5),gold,2)
    sheet.paste(im,(f%8*96,f//8*80))
sheet.save('art/dj.png',optimize=True)

# Two bass pulses over eight frames, then a dim idle row.
meter=Image.new('RGBA',(96*9,42),black)
d=ImageDraw.Draw(meter)
for f in range(9):
    for i in range(16):
        x=f*96+1+i*6
        height=1 if f==8 else round(7+3*math.sin(i*1.8+f*math.pi/4)
                                     +2*math.cos((i-f)*math.pi/2))
        for j in range(12):
            y=37-3*j
            color=[cyan,violet,pink,gold][j//3] if j<height else navy
            box(x,y,x+3,y+1,color)
meter.save('art/dj_meter.png',optimize=True)
