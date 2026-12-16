"""Original Club Nova bartender, drink badges and web, generated offline with Pillow."""
import math
from PIL import Image, ImageDraw

ink, plum, purple = '#0d061e', '#39204e', '#9142b8'
gold, cream, pink = '#ffaf37', '#fff6ca', '#ff2a89'
aqua, blue, deep = '#53fff5', '#218eae', '#173659'
skin, shade, lit = '#cf6252', '#85344d', '#ffac65'
colors = ['#ff4565', '#ffbe45', '#53efff', '#64ff9e', '#d886ff']
font = Image.open('art/type.png').getchannel('A')

def oval(x,y,a,b,c):
    d.ellipse((x-a,y-b,x+a,y+b),c)

def sign():
    d.rectangle((1,2,94,56),ink)
    for i,c in [(2,pink),(5,plum)]:
        d.rounded_rectangle((i,i+2,95-i,56-i),6,outline=c,width=2)
    for i,ch in enumerate('PERKS'):
        n = ord(ch)-32
        x,y = n%16*6,n//16*8
        mask = font.crop((x,y,x+5,y+7)).resize((15,21),Image.Resampling.NEAREST)
        for dy,c in [(3,'#af2654'),(0,gold)]:
            frame.paste(c,(5+i*18,13+dy,20+i*18,34+dy),mask)
    for i,c in enumerate(colors):
        x = 16+i*16
        d.rectangle((x-4,43,x+4,46),c)

def bartender(t):
    # Waistcoat, lapels and bow tie
    poly([(18,144),(20,116),(37,107),(55,107),(72,115),(77,144)],ink)
    poly([(20,144),(22,117),(40,108),(53,108),(70,116),(74,144)],purple)
    poly([(28,144),(31,114),(45,109),(64,114),(66,144)],deep)
    poly([(31,113),(44,140),(63,113),(50,106),(41,106)],cream)
    for x,s in [(32,-1),(61,1)]:
        line([(x,113),(x-3*s,125),(x-7*s,125),(45,143)],aqua,2)
    d.rectangle((40,99,52,112),shade)
    poly([(36,110),(55,118),(55,110),(36,118)],pink)
    oval(46,114,2,2,gold)
    # Pompadour and visor
    y = round(math.sin(t)*1.5)
    oval(46,87+y,17,20,ink)
    oval(46,91+y,14,17,shade)
    oval(43,91+y,11,15,skin)
    oval(60,94+y,3,4,lit)
    oval(61,100+y,1,3,gold)
    for x,h,r in [(56,80,8),(49,74,9),(40,73,9),(32,77,7)]:
        oval(x,h+y,r+2,r+2,ink)
        oval(x,h+y,r,r,blue)
        oval(x-1,h+y-2,r-1,r-2,aqua)
    line([(26,79+y),(35,80+y),(54,73+y)],deep,3)
    line([(30,85+y),(59,84+y)],ink,4)
    for x in (36,50):
        poly([(x-6,85+y),(x+6,85+y),(x+4,93+y),(x-4,93+y)],ink)
        line([(x-4,87+y),(x+3,87+y)],pink,2)
        line([(x+1,87+y),(x-2,90+y)],cream,1)
    line([(42,94+y),(40,96+y),(44,96+y)],lit)
    line([(38,100+y),(46,100+y),(50,98+y)],ink,3)
    line([(40,100+y),(46,100+y),(49,99+y)],cream)
    # Shaking a silver tin
    x,h = 76+round(5*math.cos(t)),99+round(9*math.sin(t))
    line([(65,118),(80,128),(x,h+5)],ink,16)
    line([(65,118),(80,128),(x,h+5)],skin,12)
    line([(65,118),(76,126)],cream,14)
    line([(x-6,h-15),(x+4,h+10)],ink,14)
    line([(x-6,h-15),(x+4,h+10)],blue,10)
    line([(x-8,h-15),(x+2,h+10)],aqua,4)
    line([(x-10,h-8),(x+2,h-13)],cream,3)
    oval(x+3,h+4,7,6,shade)
    for j in range(3):
        line([(x,h+j*3),(x+8,h+j*3-2)],lit,2)
    # Resting arm and neon cocktail
    line([(24,118),(17,135),(36,139)],ink,17)
    line([(24,118),(17,135),(36,139)],skin,12)
    line([(24,117),(19,128)],cream,14)
    line([(27,131),(25,142)],gold,4)
    oval(37,139,7,5,lit)
    line([(56,142),(68,142)],aqua,2)
    line([(62,141),(62,132)],cream,2)
    poly([(52,123),(72,123),(62,134)],aqua)
    poly([(55,125),(69,125),(62,132)],pink)
    oval(69,122,3,3,gold)

sheet = Image.new('RGBA',(768,144))
for i in range(8):
    frame = Image.new('RGBA',(96,144))
    d = ImageDraw.Draw(frame)
    poly,line = d.polygon,d.line
    sign()
    bartender(i*math.pi/4)
    sheet.paste(frame,(96*i,0))
sheet.save('art/bartender.png',optimize=True)

sheet = Image.new('RGBA',(80,16))
for i,c in enumerate(colors):
    frame = Image.new('RGBA',(16,16))
    d = ImageDraw.Draw(frame)
    poly,line = d.polygon,d.line
    d.rounded_rectangle((0,0,15,15),4,ink,c)
    if i==0:
        poly([(3,5),(5,3),(8,5),(10,3),(12,5),(12,8),(8,12),(3,8)],c)
        line([(6,7),(10,7)],cream)
        line([(8,5),(8,9)],cream)
    elif i==1:
        for x in (3,8):
            poly([(x,6),(x+2,3),(x+4,6),(x+4,10),(x,10)],c)
            line([(x,12),(x+4,12)],cream)
    elif i==2:
        d.arc((3,3,12,12),-15,135,c,2)
        d.arc((3,3,12,12),165,315,c,2)
        poly([(7,6),(11,6),(11,2)],cream)
        poly([(4,9),(8,9),(4,13)],cream)
    elif i==3:
        for y in (4,7,10):
            line([(3,y),(9,y)],c,2)
        line([(8,3),(12,7),(8,12)],cream,2)
    else:
        for x,u in ((3,6),(12,9)):
            for y,v in ((3,6),(6,7),(10,8),(13,9)):
                line([(x,y),(u,v)],c)
        oval(8,7,2,4,c)
        line([(7,8),(9,8)],ink)
    sheet.paste(frame,(16*i,0))
sheet.save('art/perk_icons.png',optimize=True)

web = Image.new('RGBA',(64,64))
d = ImageDraw.Draw(web)
def point(i,r):
    a = i*math.pi/5
    return round(31+r*math.cos(a)),round(31+r*math.sin(a))
for i in range(10):
    d.line([(31,31),point(i,31)],'#a480ff')
    for r in (9,17,26):
        d.line([point(i,r),point(i+.5,r*.82),point(i+1,r)],'#ecdfff')
    oval(*point(i,26),1,1,'#bdfaff')
web.save('art/web.png',optimize=True)
