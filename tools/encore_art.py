"""Original pixel sprites for the Dead Air stage. Pillow is only used offline."""
from PIL import Image, ImageDraw
import math,random
ink='#0a061c'; navy='#251743'; plum='#623672'; purple='#9941ff'
pink='#ff2472'; rose='#ff82ba'; red='#ac154f'; white='#fff4df'
gold='#ffb327'; lemon='#ffff67'; mint='#89ffae'; sea='#1aae8d'; teal='#0a535e'
cyan='#22fafa'; blue='#227ccc'
def oval(x,y,w,h,c):
    d.ellipse((x-w,y-h,x+w,y+h),c)
def star(x,y,r,c):
    line((x-r,y,x+r,y),c)
    line((x,y-r,x,y+r),c)
def heart(x,y,c):
    poly([(x-5,y-2),(x-3,y-4),(x,y-2),(x+3,y-4),(x+5,y-2),(x+5,y),(x,y+5),(x-5,y)],c)
def record(x,y,r,t):
    for i,c in [(0,ink),(1,cyan),(2,ink),(4,plum),(5,ink)]:
        oval(x,y,r-i,r-i,c)
    for j in range(0,360,180):
        a=t*45+j
        d.arc((x-r+3,y-r+3,x+r-3,y+r-3),a,a+33,white,2)
    oval(x,y,r//3,r//3,pink)
    oval(x,y,1,1,lemon)
def boss(t):
    y=[1,4,-1,3][t]
    # Oversized headphones and jagged shock of hair.
    oval(48,30+y,24,25,ink)
    oval(48,30+y,22,23,gold)
    oval(48,30+y,20,21,navy)
    for x in (27,69):
        oval(x,34+y,7,12,ink)
        oval(x,34+y,5,10,pink)
        oval(x,34+y,2,8,cyan)
    for i in range(7):
        x=31+i*5
        h=abs(3-i)*3+2
        poly([(x-3,22+y),(x+2,h),(x+5,13),(x+9,h+3),(x+7,23+y)],pink)
        line((x+2,h,x,17),rose,2)
    oval(48,31+y,18,18,ink)
    oval(48,31+y,16,16,sea)
    oval(46,30+y,14,14,mint)
    box((38,39+y,58,52+y),ink)
    box((40,46+y,56,51+y),sea)
    for i in range(6):
        box((39+3*i,39+y,40+3*i,41+y+i%2),white)
    for i in range(5):
        box((41+3*i,46+y,42+3*i,47+y),white)
    poly([(46,37+y),(48,33+y),(51,37+y)],teal)
    line((31,25+y,65,25+y),ink,5)
    for x in (40,56):
        poly([(x-8,26+y),(x+8,26+y),(x+5,34+y),(x-4,34+y)],ink)
        line((x-5,27+y,x+4,27+y),pink,2)
        line((x+2,27+y,x-2,31+y),white)
    # Sequined tuxedo, gold chain and raised record.
    poly([(17,80),(21,53+y),(34,47+y),(47,58+y),(62,47+y),(76,54+y),(79,80)],ink)
    for side in (-1,1):
        x=48+side*20
        poly([(x,49+y),(48,72),(x,65),(x+side*5,73),(x+side*8,54+y)],purple)
        line((x,49+y,48,72),cyan,2)
        line((x,54+y,48,66),gold,2)
        h=(30 if t==2 else 49+side*(t%2*12-6))
        line([(x,58),(x+side*10,68),(x+side*14,h)],ink,14)
        line([(x,58),(x+side*10,68),(x+side*14,h)],pink,9)
        oval(x+side*14,h,6,7,mint)
        for j in (-3,0,3):
            line((x+side*14+j,h,x+side*14+j,h-11+abs(j)),sea,2)
        if t==2 or (side==-1 and t==1):
            record(x+side*14,h-10,12,t)
    oval(48,66,5,5,gold)
    star(48,66,4,white)
    # Floating console with a pair of decks and a grinning VU meter.
    box((8,73,87,90),ink)
    box((10,75,85,78),cyan)
    for x in (25,70):
        oval(x,75,14,4,ink)
        oval(x,75,10,2,plum)
        oval(x,75,4,1,pink)
    for i in range(18):
        h=2+(i*7+t*3)%8
        box((13+i*4,89-h,15+i*4,89),pink if h>=7 else cyan)
    if t==3:
        for x in (17,40,68,79): star(x,x%29+14,6,white)
def fan(t):
    # Adult zombie club fan in a varsity jacket, jeans and tall boots.
    b=t%2*2
    for s in [-1,1]:
        x=24+s*5
        q=x+s*(5 if t==0 else -3)
        h=60-(4 if (s==1)==(t==1) else 0)
        line((x,39,q,h),ink,9)
        line((x,39,q,h),purple,6)
        line((q,h-6,q,h,q+3*s,h),ink,6)
        line((q-3,h-6,q+3,h-6),pink,2)
        oval(24+s*10,13+b,6,11,red)
        oval(24+s*11,11+b,4,8,pink)
        line((24+s*11,5+b,24+s*14,12+b),rose,2)
    box((16,22+b,32,42),ink)
    box((17,22+b,31,38),pink)
    box((21,24+b,27,38),navy)
    heart(24,31+b,white)
    for s in (-1,1):
        h=10 if t==2 else (22+s*(t*8-5))
        line([(24+s*7,25+b),(24+s*14,31),(24+s*18,h)],ink,8)
        line([(24+s*7,25+b),(24+s*14,31),(24+s*18,h)],rose,5)
        oval(24+s*18,h,3,4,mint)
        if s>0:
            box((37,h-7,46,h+2),gold)
            oval(42,h-3,3,3,red)
    oval(24,14+b,10,11,ink)
    oval(24,15+b,8,9,mint)
    oval(24,8+b,9,5,pink)
    line((16,12+b,29,6+b),rose,3)
    for x in [20,28]:
        oval(x,15+b,3,2,ink)
        oval(x,15+b,1,1,gold)
    line((21,20+b,26,20+b),red,3)
    if t==3: star(24,16,9,white)
def missiles(t):
    if row==0:
        for x,y in [(11,21),(24,17)]:
            oval(x-3,y+1,6,5,ink)
            oval(x-3,y,5,4,pink)
            line((x,y,x,9),pink,4)
            line((x-1,y-2,x-1,9),white)
        line((9,9,26,5),pink,6)
        line((9,8,26,4),white,2)
        star(5,5+t*2,3,cyan)
    elif row==1:
        record(16,16,15,t)
    else:
        # Foil condom packet with crimped edges.
        box((3,4,28,27),gold)
        box((4,6,27,25),pink)
        for x in range(4,29,3): line((x,4,x,6),white); line((x,25,x,27),white)
        oval(16,16,10,10,red)
        oval(16,16,9,9,rose)
        oval(16,16,7,7,pink)
        heart(16,16,white)
        star(5+t*6,9,4,lemon)
def hands(t):
    x=24+(t%2)*5
    for c,w in [(ink,18),(purple,14),(navy,10)]:
        line((12,63,x,35),c,w)
    oval(x,31,10,13,ink)
    oval(x,31,8,11,'#f48261')
    for j in range(4):
        a=x-7+j*4
        h=5 if j==t else 13+abs(j-1)*2
        line((a,26,a+j-1,h),ink,6)
        line((a,26,a+j-1,h+1),'#ffba72',4)
    line((x+5,33,x+15,24),ink,8)
    line((x+5,33,x+15,24),'#ffba72',5)
    line((x-12,39,x+5,44),cyan,4)
def crowd(t):
    rng=random.Random(48)
    for i in range(12):
        x=i*9
        h=rng.randrange(17,29)
        c=rng.choice([navy,plum,ink])
        oval(x,h,4,5,c)
        line((x,h+5,x,40),c,9)
        for s in (-1,1):
            line((x,h+8,x+s*7,h-6),c,3)
            line((x+s*7,h-6,x+s*9,h-12),rng.choice([pink,cyan,gold]),2)
for name,w,h,cols,rows,draw in [('enemies/dead_air',96,96,4,1,boss),('enemies/fan',48,64,4,1,fan),('encore',32,32,4,3,missiles),('dance',48,64,4,1,hands),('crowd',96,40,1,1,crowd)]:
    sheet=Image.new('RGBA',(w*cols,h*rows))
    for row in range(rows):
        for i in range(cols):
            im=Image.new('RGBA',(w,h))
            d=ImageDraw.Draw(im)
            line,poly,box=d.line,d.polygon,d.rectangle
            draw(i)
            sheet.paste(im,(i*w,row*h))
    sheet.save('art/'+name+'.png',optimize=True)
